import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/content_db.dart' show BaniSlot;
import '../../../core/db/content_repository.dart';
import '../../../core/db/user_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/solar.dart';
import '../../competition/data/competition_repository.dart' show CompetitionApi;
import '../../competition/domain/competition.dart';
import '../../gurpurab/domain/calendar_display.dart';
import '../../nitnem/domain/bani.dart';
import '../../goals/domain/day_verdict.dart';
import '../domain/reminder_plan.dart';
import '../../profile/data/profile_controller.dart';
import 'notification_switches.dart';
import 'reminder_service.dart';

/// Where a place is, for sunrise and sunset.
@immutable
class SunLocation {
  const SunLocation({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// The place sunrise and sunset are worked out for: the profile's city, or
/// none. Without a profile nothing guesses one (03-first-run CY3).
final sunLocationProvider = FutureProvider<SunLocation?>((ref) async {
  final cityId = ref.watch(profileProvider.select((p) => p?.cityId));
  if (cityId == null) return null;
  final city = await ref.watch(contentRepositoryProvider).city(cityId);
  return city == null ? null : SunLocation(latitude: city.lat, longitude: city.lon);
});

/// When each slot of the day begins, for the Nitnem list and Today's call to
/// action (05-today T4). Amrit Vela is 90 minutes before sunrise, the evening
/// slot at sunset, bedtime three and a half hours after it, held between
/// 21:00 and 23:30; fixed fallbacks where the sun does not rise or set.
final slotTimesProvider = FutureProvider<Map<BaniSlot, DateTime>>((ref) async {
  final at = await ref.watch(sunLocationProvider.future);
  final today = ref.watch(clockProvider).today();
  DateTime fixed(int h, int m) => DateTime(today.year, today.month, today.day, h, m);
  final sunrise = at == null ? null : SolarService.sunrise(today, at.latitude, at.longitude)?.toLocal();
  final sunset = at == null ? null : SolarService.sunset(today, at.latitude, at.longitude)?.toLocal();
  final morning = sunrise == null
      ? fixed(4, 30)
      : roundToNearestMinutes(sunrise.subtract(const Duration(minutes: 90)), 5);
  final evening = sunset == null ? fixed(18, 30) : roundToNearestMinutes(sunset, 5);
  var bedtime = sunset == null
      ? fixed(22, 0)
      : roundToNearestMinutes(sunset.add(const Duration(hours: 3, minutes: 30)), 5);
  if (bedtime.isBefore(fixed(21, 0))) bedtime = fixed(21, 0);
  if (bedtime.isAfter(fixed(23, 30))) bedtime = fixed(23, 30);
  return {BaniSlot.morning: morning, BaniSlot.evening: evening, BaniSlot.bedtime: bedtime};
});

final reminderSchedulerProvider = Provider<ReminderScheduler>((ref) {
  final scheduler = ReminderScheduler(ref);
  // RM3, CM2: every completion, sitting, Diary edit and goal change re-plans.
  ref.read(userRepositoryProvider).onChanged = scheduler.requestReschedule;
  return scheduler;
});

/// Turns the day's state into pending notifications (02-notifications §6).
class ReminderScheduler {
  ReminderScheduler(this._ref);

  final Ref _ref;
  Timer? _debounce;

  /// While a Simran sitting runs, nothing fires before it ends (CM5).
  DateTime? _quietUntil;

  void setQuietUntil(DateTime? until) {
    _quietUntil = until;
    requestReschedule();
  }

  /// Coalesces a burst of writes (a Diary − and its outbox row, a goal edit)
  /// into one re-plan.
  void requestReschedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => unawaited(reschedule()));
  }

  /// Re-plans the whole rolling window (CM2). Asks for the permission first:
  /// Android shows its dialog only while it has no recorded answer (F6).
  Future<void> reschedule() async {
    final service = _ref.read(reminderServiceProvider);
    if (!await service.notificationsAllowed()) {
      await service.requestNotificationPermission();
    }
    if (!await service.notificationsAllowed()) {
      // Still refused. Nothing can arrive; the Notifications screen says so.
      await service.cancelAll();
      return;
    }

    final input = await buildInput();
    final l = await L.delegate.load(_ref.read(settingsProvider).locale);
    final planned = ReminderPlanner.plan(l, input);
    await service.replaceSchedule(planned,
        channelNames: channelNames(l), dismiss: ReminderPlanner.metToday(input));
  }

  static Map<NotificationKind, String> channelNames(L l) => {
        NotificationKind.amritVela: l.notifChannelAmritVela,
        NotificationKind.goalBani: l.notifChannelGoals,
        NotificationKind.calendar: l.notifChannelCalendar,
        NotificationKind.hazriNudge: l.notifChannelHazri,
        NotificationKind.sangat: l.notifChannelSangat,
        NotificationKind.competition: l.notifChannelCompetition,
      };

  /// QC18: the competition's reminders from the schedule kept by the last
  /// GET /competition. Nothing when there is none or it is not visible.
  List<PlannerCompReminder> _competitionReminders(DateTime now, String lang) {
    final raw = _ref.read(sharedPreferencesProvider).getString(CompetitionApi.savedKey);
    if (raw == null) return const [];
    try {
      final j = jsonDecode(raw) as Map<String, Object?>;
      final cj = j['competition'];
      if (cj is! Map<String, Object?>) return const [];
      final comp = Competition.fromJson(cj);
      final me = j['me'] is Map<String, Object?> ? CompMe.fromJson(j['me']! as Map<String, Object?>) : null;
      final played = {for (final e in (me?.rounds ?? const <int, CompMyRound>{}).entries) if (e.value.done) e.key};
      return [
        for (final r in compRemindersFrom(comp, now, played))
          PlannerCompReminder(
            n: r.round.n,
            at: r.at,
            name: comp.title.of(lang),
            roundTitle: r.round.title.of(lang),
            lastCall: r.lastCall,
            text: r.round.reminder?.of(lang),
            missed: r.missed,
            left: r.left,
          ),
      ];
    } on Object catch (e) {
      debugPrint('Hazri: competition reminders ($e)');
      return const [];
    }
  }

  /// Everything [ReminderPlanner.plan] reads, from the databases and settings.
  Future<PlannerInput> buildInput() async {
    final repo = _ref.read(userRepositoryProvider);
    final content = _ref.read(contentRepositoryProvider);
    final clock = _ref.read(clockProvider);
    final lang = _ref.read(settingsProvider).locale.languageCode;
    final today = clock.today();

    final banis = await content.banis();
    final names = {for (final Bani b in banis) b.id: b.name(lang)};
    final todayCompletions = await repo.completionsOn(today);
    final rows = await repo.dayRows(today);

    final overrides = await repo.eventOverrides();
    final events = [
      for (final e in await content.calendarEvents())
        PlannerEvent(
          id: e.id,
          date: e.date,
          kind: e.kind,
          name: e.nameFor(lang),
          remind: overrides[e.id] ?? e.defaultRemind,
        ),
    ];

    // CM4: the streak through today, only once today's hazri is marked.
    final hazriToday = hazriFrom(todayCompletions, rows.sittings);
    final streak = hazriToday ? (await repo.hazriStreak()).current : null;

    // AV4 and the Friday nudge: only with a profile (CY3).
    final profile = _ref.read(profileProvider);
    final city = profile == null ? null : await content.city(profile.cityId);
    final cityName = city == null
        ? null
        : switch (lang) {
            'pa' => city.namePa,
            'hi' => city.nameHi,
            _ => city.nameEn,
          };

    return PlannerInput(
      now: clock.now(),
      profileName: profile?.name,
      cityName: cityName,
      sunrise: city == null
          ? null
          : (d) => SolarService.sunrise(d, city.lat, city.lon)?.toLocal(),
      enabled: _ref.read(notificationSwitchesProvider),
      items: rows.items,
      todayCompletions: rows.completions,
      todaySittings: rows.sittings,
      banis: names,
      events: events,
      streakThroughToday: streak,
      quietUntil: _quietUntil,
      competition: _competitionReminders(clock.now(), lang),
    );
  }
}
