import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/db/content_db.dart' show CalendarEventRow;
import '../../gurpurab/domain/calendar_display.dart';
import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../nitnem/domain/bani.dart';
import '../data/today_controller.dart';
import '../../../app/menu_sheet.dart';
import '../../hazri/data/hazri_controller.dart' show hazriTodayProvider;
import '../../hazri/ui/hazri_banner.dart' show hazriLine;
import '../domain/today_state.dart';
import '../../diary/ui/diary_screen.dart' show hazriStreakProvider;
import '../../../core/db/user_repository.dart' show HazriStreak;
import '../../../core/widgets/app_mark.dart';
import 'package:intl/intl.dart';
import '../../goals/data/goals_controller.dart';
import '../../goals/domain/day_verdict.dart';
import '../../goals/ui/set_goal_card.dart';
import '../../competition/data/competition_repository.dart' show competitionProvider;
import '../../competition/ui/comp_style.dart' show CompColors;
import '../../competition/ui/comp_today.dart';
import '../../quiz/ui/quiz_today_card.dart';
import '../../saakhi/ui/saakhi_library_screen.dart';
import '../../vichar/ui/vichar_card.dart';
import '../../vichar/domain/card_options.dart' show mainEventOn;
import '../../library/data/library_repository.dart';
import '../../library/domain/vichar_picture.dart';
import '../../profile/data/profile_controller.dart';
import '../../profile/ui/profile_banner.dart';
import '../../../core/db/user_db.dart' show GoalItem, ItemType;
import '../../../core/widgets/progress_ring.dart';

/// The Today tab (Design 09/10), or its elder-mode variant (Design 11).
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  /// The Sikh calendar card, for tests that check where it sits (§5.3).
  static const calendarKey = ValueKey('today-calendar');
  static const calendarLinkKey = ValueKey('today-calendar-link');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // T5: elder mode is a mode, not a screen. Sizes come from the elder
    // theme; the secondary cards (Vichar, Gurpurab) step aside.
    final elder = ref.watch(settingsProvider.select((s) => s.elderMode));
    final c = context.colors;
    final profile = ref.watch(profileControllerProvider);
    final hasBanner = profile is ProfileNone; // R10
    final streak = ref.watch(hazriStreakProvider).value;
    final streakView = streak == null ? null : streakCardView(streak, ref.watch(clockProvider).today());

    return Scaffold(
      backgroundColor: c.bg,
      body: PhoneWidth(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const _TodayAppBar(),
            // T11: the first card overlaps the band by 32 dp.
            Transform.translate(
              offset: const Offset(0, -32),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: HazriSize.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasBanner) ...[const ProfileBanner(), const SizedBox(height: 12)],
                    // T1, T12, design 2B (owner, 2026-12-11): the week card,
                    // with today's hazri in one line under its dots.
                    if (streak != null) ...[
                      _StreakCard(streak: streak, view: streakView),
                      const SizedBox(height: 12),
                    ],
                    const _GoalsCard(),
                    const SizedBox(height: 12),
                    _CtaButton(cta: ref.watch(todayCtaProvider)),
                    // §5.3 (owner, 2026-11-09): after the button, the Sikh
                    // calendar, then the quiz's calendar leaf ("Did you know?",
                    // QZ9 design 1A), then ਅੱਜ ਦਾ ਵਿਚਾਰ, then the quiz card
                    // (design D, QZ12) and the saakhis. The Vichar steps aside
                    // in elder mode (T5); the event, the quiz cards and the
                    // saakhis stay (T13, QZ9, SK15).
                    // T13 (owner, 2026-11-30): the day's event, in elder mode too.
                    const SizedBox(height: 12),
                    const _GurpurabCard(key: TodayScreen.calendarKey),
                    const SizedBox(height: 12),
                    const QuizTodayCard(),
                    if (!elder) ...[
                      const SizedBox(height: 12),
                      const VicharCard(),
                    ],
                    const SizedBox(height: 12),
                    const QuizPickCard(),
                    const SizedBox(height: 18),
                    const SaakhiTodayRow(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// T11, canvas option D: the navy band on Today only. Menu, the sunrise
/// mark and "Hazri", the person button; then the greeting and the date,
/// Gregorian and Nanakshahi.
class _TodayAppBar extends ConsumerWidget {
  const _TodayAppBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final dates = HazriDates.of(context);
    final now = ref.watch(clockProvider).now();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final band = dark ? c.card2 : c.primary;
    // QC17, design 1A: the band turns Shaheedi maroon while the competition
    // is announced.
    // H3 (owner, 2026-12-12): and while its rounds run and its results are
    // out, with the hero card inside it.
    final compView = ref.watch(competitionProvider);
    final rounds = compRoundsShowing(compView);
    final promo = compPromoShowing(compView) || rounds;
    const white = Colors.white;
    final calendar = ref.watch(nanakshahiCalendarProvider).value;
    final ns = calendar?.dateFor(DateTime(now.year, now.month, now.day));
    final date = [dates.longDate(now), ?ns?.labelWithYear(l.localeName)].join(' · ');

    Widget round(Widget child, String tooltip, VoidCallback onTap, {bool circle = false}) => Tooltip(
      message: tooltip,
      child: Material(
        color: white.withValues(alpha: 0.12),
        shape: circle ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        child: InkWell(
          customBorder: circle ? const CircleBorder() : null,
          borderRadius: circle ? null : BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox.square(dimension: 44, child: Center(child: child)),
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: promo ? null : band,
        gradient: promo ? CompColors.maroonGradient : null,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(HazriSize.gutter, MediaQuery.paddingOf(context).top + 10, HazriSize.gutter, rounds ? 48 : (promo ? 40 : 52)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              round(AppIcon(HazriIconData.menu, size: 20, color: white), l.menuTooltip, () => showMenuDrawer(context)),
              const SizedBox(width: 12),
              const AppMark(size: 28, arcColor: white, sunColor: Color(0xFFF2A24E)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(l.appBarTitle, style: HazriText.brand.copyWith(fontSize: 22, color: white)),
              ),
              round(
                const Icon(Icons.person, size: 22, color: white),
                l.profileTitle,
                () => context.push(Routes.profile),
                circle: true,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            greeting(l, ref.watch(profileControllerProvider)),
            style: HazriText.display22.copyWith(color: white, fontSize: 24),
          ),
          const SizedBox(height: 2),
          Text(date, style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.78), fontSize: 13)),
          // QC17, design 1A: before the first round the header itself
          // carries the competition.
          const CompHeaderBanner(),
          if (rounds) const CompTodayCard(inHeader: true),
        ],
      ),
    );
  }
}

/// What the streak card says (T12, owner 2026-11-25), or null to hide it.
///
/// The card stays while any day of its strip -- today and the six before --
/// has hazri, and goes once there has been none for seven days. With a run of
/// two days or more it says the run (`run`); below that it says how many of
/// the seven days had hazri, so a broken run is never shown as "0" or "1 in a
/// row".
@visibleForTesting
({int count, bool run})? streakCardView(HazriStreak streak, DateTime today) {
  if (streak.current >= 2) return (count: streak.current, run: true);
  var lit = 0;
  for (var i = 0; i < 7; i++) {
    if (streak.days.contains(localDateKey(today.subtract(Duration(days: i))))) lit++;
  }
  return lit == 0 ? null : (count: lit, run: false);
}

/// T12, canvas option Streak 3, with T1 folded in (design 2B, owner
/// 2026-12-11): the number over its caption and the last seven days, saffron
/// for a day that counts; today's dot carries a tick once today's hazri is
/// marked and is an empty saffron ring until then, and one line under the dots
/// says which ("Marked at 5:10 AM, with Japji Sahib", or not yet). With no
/// hazri in seven days it shows 0, grey dots and how hazri is marked.
/// Opens the Diary.
class _StreakCard extends ConsumerWidget {
  const _StreakCard({required this.streak, required this.view});

  final HazriStreak streak;
  final ({int count, bool run})? view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final today = ref.watch(clockProvider).today();
    final hazri = ref.watch(hazriTodayProvider);
    final marked = hazri.isMarked;
    final v = view;
    final days = [for (var i = 6; i >= 0; i--) today.subtract(Duration(days: i))];
    String initial(DateTime d) {
      try {
        return DateFormat('EEEEE', l.localeName).format(d);
      } on Object {
        return DateFormat('EEEEE').format(d);
      }
    }

    Widget dot(DateTime d) {
      final isToday = d == today;
      final lit = streak.days.contains(localDateKey(d)) || (isToday && marked);
      if (isToday && !lit) {
        return Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: v == null ? c.muted : c.kesri, width: 2),
          ),
        );
      }
      return Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(shape: BoxShape.circle, color: lit ? c.kesri : c.rule),
        alignment: Alignment.center,
        child: isToday && lit ? AppIcon(HazriIconData.check, size: 13, color: Colors.white) : null,
      );
    }

    return HazriCard(
      key: const ValueKey('today-week-card'),
      onTap: () => context.go(Routes.diary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.todayStreakDays(v?.count ?? 0),
                      style: HazriText.display22.copyWith(color: v == null ? c.muted : c.kesri, fontSize: 30, height: 1.1),
                    ),
                    Text(
                      v == null ? l.todayStreakNone : (v.run ? l.todayStreakCaption : l.todayStreakWeekCaption),
                      maxLines: 3,
                      style: HazriText.caption.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final d in days)
                      Column(
                        children: [
                          Text(
                            d == today ? l.todayStreakToday : initial(d),
                            maxLines: 1,
                            style: HazriText.caption.copyWith(
                              color: d == today ? c.kesriInk : c.muted,
                              fontSize: d == today ? 10 : 11,
                              fontWeight: d == today ? FontWeight.w700 : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          dot(d),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (marked) ...[
                AppIcon(HazriIconData.check, size: 14, color: c.sage),
                const SizedBox(width: 4),
              ],
              Flexible(
                child: Text(
                  marked ? hazriLine(context, ref, hazri) : (v == null ? l.hazriHow : l.hazriNotYet),
                  key: const ValueKey('today-hazri-line'),
                  textAlign: TextAlign.end,
                  style: HazriText.captionStrong.copyWith(color: marked ? c.sage : c.ink2, fontSize: 12.5),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Design 30's goals card.
///
/// A count, a ring, and one row per goal. The Phase 1 card drew a semicircular
/// day arc with the goals hung off it as nodes, which was handsome and asked
/// the reader to read a clock face to learn a number. This says the number.
///
/// Simran is one of the rows rather than a card of its own: a goal is a goal,
/// and splitting them by whether they are counted in paath or minutes put the
/// same question in two places on the same screen.
class _GoalsCard extends ConsumerStatefulWidget {
  const _GoalsCard();

  @override
  ConsumerState<_GoalsCard> createState() => _GoalsCardState();
}

/// How a row on the folded goal card is marked (design 1A).
enum GoalTag { now, missed, none }

/// Design 1A (owner, 2026-10-29): with more than three items in the goal,
/// the card shows at most three that are not yet met, in this order: the one
/// due now (the latest whose time has passed), the next one, the earliest
/// missed; then more of the next ones, then more of the missed. Items with no
/// time count as coming. Show all opens the full list in place.
@visibleForTesting
List<(GoalItem, GoalTag)> foldGoalRows(
  List<GoalItem> sorted, {
  required DateTime? Function(GoalItem) at,
  required bool Function(GoalItem) met,
  required DateTime now,
}) {
  final open = [
    for (final i in sorted)
      if (!met(i)) i,
  ];
  final due = [
    for (final i in open)
      if (at(i) != null && !at(i)!.isAfter(now)) i,
  ];
  final coming = [
    for (final i in open)
      if (!due.contains(i)) i,
  ];
  final missed = due.isEmpty ? <GoalItem>[] : due.sublist(0, due.length - 1);
  final picks = <(GoalItem, GoalTag)>[
    if (due.isNotEmpty) (due.last, GoalTag.now),
    if (coming.isNotEmpty) (coming.first, GoalTag.none),
    if (missed.isNotEmpty) (missed.first, GoalTag.missed),
    for (final i in coming.skip(1)) (i, GoalTag.none),
    for (final i in missed.skip(1)) (i, GoalTag.missed),
  ];
  return picks.take(3).toList();
}

class _GoalsCardState extends ConsumerState<_GoalsCard> {
  bool _expanded = false;

  /// "HH:mm" against [day], or null when the goal has no time set.
  static DateTime? _at(String? hhmm, DateTime day) {
    if (hhmm == null) return null;
    final parts = hhmm.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return DateTime(day.year, day.month, day.day, h, m);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final dates = HazriDates.of(context);
    final now = ref.watch(clockProvider).now();
    final banis = ref.watch(banisProvider).value ?? const <Bani>[];
    final rows = ref.watch(todayRowsProvider);

    if (rows.isLoading && !rows.hasValue) {
      return const HazriCard(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    // 04-goals §7.1: the Set Goal card until there is an item in scope.
    final items = ref.watch(itemsInScopeTodayProvider);
    if (items.isEmpty) return const SetGoalCard();
    final verdict = ref.watch(todayVerdictProvider);

    String nameOf(GoalItem item) => item.itemType == ItemType.simran
        ? l.goalNaamSimran
        : (banis.where((b) => b.id == item.baniId).map((b) => b.name(l.localeName)).firstOrNull ?? '');

    // Timed items in clock order, then the untimed ones.
    final sorted = [...items]
      ..sort((a, b) {
        final at = _at(a.reminderTime, now);
        final bt = _at(b.reminderTime, now);
        if (at == null && bt == null) return 0;
        if (at == null) return 1;
        if (bt == null) return -1;
        return at.compareTo(bt);
      });
    final fraction = verdict.itemsInScope == 0 ? 0.0 : verdict.itemsMet / verdict.itemsInScope;
    bool metOf(GoalItem i) => itemToday(i, rows.value).met;
    final folds = sorted.length > 3;
    final shown = folds && !_expanded
        ? foldGoalRows(sorted, at: (i) => _at(i.reminderTime, now), met: metOf, now: now)
        : [for (final i in sorted) (i, GoalTag.none)];
    final next = sorted.where((i) => !metOf(i) && (_at(i.reminderTime, now)?.isAfter(now) ?? false)).firstOrNull;

    return HazriCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => context.push(Routes.goals),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Eyebrow(l.goalWidgetTitle),
                      Text(
                        l.goalWidgetProgress(verdict.itemsMet, verdict.itemsInScope),
                        style: HazriText.display22.copyWith(color: c.ink, fontSize: 20),
                      ),
                      if (folds && next != null)
                        Text(
                          l.goalNextLine(nameOf(next), dates.timeCompact(_at(next.reminderTime, now)!)),
                          style: HazriText.caption.copyWith(color: c.muted),
                        ),
                    ],
                  ),
                ),
                ProgressRing(progress: fraction, size: 56, strokeWidth: 7, done: verdict.goalState == GoalState.met),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Divider(height: 1, color: c.rule),
          const SizedBox(height: 5),
          for (final (item, tag) in shown)
            _GoalRow(
              item: item,
              name: nameOf(item),
              progress: itemToday(item, rows.value),
              at: _at(item.reminderTime, now),
              tag: tag,
              dates: dates,
              onTap: () {
                if (item.itemType == ItemType.simran) {
                  context.go(Routes.simran);
                  return;
                }
                final bani = banis.where((b) => b.id == item.baniId).firstOrNull;
                if (bani != null) context.push(Routes.reader(bani.slug));
              },
            ),
          if (folds)
            Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: TextButton.styleFrom(
                    foregroundColor: c.kesriInk,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(0, 40),
                  ),
                  child: Text(
                    _expanded ? l.goalShowFewer : l.goalShowAll(sorted.length),
                    style: HazriText.captionStrong.copyWith(color: c.kesriInk, fontSize: 13.5),
                  ),
                ),
                const Spacer(),
                if (!_expanded && verdict.itemsMet > 0)
                  Text(
                    '${l.goalDoneCount(verdict.itemsMet)} ✓',
                    style: HazriText.caption.copyWith(color: c.sage, fontWeight: FontWeight.w600),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// One item on the goal widget: a small ring, its name, and how much (§7.1).
class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.item,
    required this.name,
    required this.progress,
    required this.at,
    required this.dates,
    required this.onTap,
    this.tag = GoalTag.none,
  });

  final GoalItem item;
  final String name;
  final ({int done, int target, bool met}) progress;
  final DateTime? at;
  final GoalTag tag;
  final HazriDates dates;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final fraction = progress.target == 0 ? 0.0 : (progress.done / progress.target).clamp(0.0, 1.0);
    final amount = item.itemType == ItemType.simran
        ? l.goalSimranMinutes(progress.done)
        : l.goalTimesOfTarget(progress.done, progress.target);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            ProgressRing(progress: fraction, size: 26, strokeWidth: 4, done: progress.met),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                style: HazriText.captionStrong.copyWith(color: c.ink, fontSize: 13.5),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              switch (tag) {
                GoalTag.now when at != null => '${l.goalNow} · ${dates.timeCompact(at!)}',
                GoalTag.missed when at != null => '${l.goalMissed} · ${dates.timeCompact(at!)}',
                _ => at == null || progress.met ? amount : '$amount · ${dates.timeCompact(at!)}',
              },
              style: HazriText.caption.copyWith(
                color: tag == GoalTag.now ? c.kesriInk : c.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CtaButton extends ConsumerWidget {
  const _CtaButton({required this.cta});

  final TodayCta? cta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    if (cta == null) {
      return const SizedBox(height: HazriSize.buttonMinHeight);
    }

    if (cta!.kind == TodayCtaKind.allDone) {
      return PrimaryButton(
        label: l.ctaAllDone,
        icon: HazriIconData.check,
        secondary: true,
        onPressed: () => context.go(Routes.diary),
      );
    }

    if (cta!.kind == TodayCtaKind.simran) {
      return PrimaryButton(
        label: l.simranBeginMinutes(cta!.minutes),
        icon: HazriIconData.simranDots,
        onPressed: () => context.go(Routes.simran),
      );
    }

    final bani = cta!.bani;
    final label = switch (cta!.kind) {
      TodayCtaKind.startNitnem => l.ctaStartNitnem,
      TodayCtaKind.continueBani => l.ctaContinueBani(bani!.name(l.localeName)),
      _ => l.ctaStartBani(bani!.name(l.localeName)),
    };
    final trailing = cta!.kind == TodayCtaKind.continueBani ? l.minutesLeft(cta!.minutes) : l.minutes(cta!.minutes);

    return PrimaryButton(
      label: label,
      icon: HazriIconData.play,
      trailing: trailing,
      onPressed: bani == null ? null : () => context.push(Routes.reader(bani.slug, line: cta!.line)),
    );
  }
}

/// The day's event on Today, option A (owner, 2026-11-30; 05-today.md
/// T13, design 113): the event's story picture on the left, the day and the
/// kind, the name, the story's first line, its reading time and the
/// Nanakshahi date, then Read the story and a small Sikh calendar link.
///
/// Always the next event however far ahead (it replaced the "within a week,
/// else today's date" card), and shown in elder mode too. Outside the
/// shipped calendar, with no event left, it is the calendar and today's
/// Nanakshahi date as before.
class _GurpurabCard extends ConsumerWidget {
  const _GurpurabCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final today = ref.watch(clockProvider).today();
    final events = ref.watch(calendarEventsProvider).value ?? const <CalendarEventRow>[];
    final calendar = ref.watch(nanakshahiCalendarProvider).value;
    final next = nextEventFrom(events, today);

    if (next == null) {
      return HazriCard(
        onTap: () => context.push(Routes.gurpurab),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: c.kesriSoft, borderRadius: BorderRadius.circular(14)),
              child: Center(child: AppIcon(HazriIconData.calendar, size: 22, color: c.kesriInk)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.gurpurabTitle,
                      style: HazriText.caption.copyWith(color: c.muted, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    calendar?.dateFor(today)?.labelWithYear(lang) ?? l.gurpurabNoData,
                    style: HazriText.bodyStrong.copyWith(color: c.ink),
                  ),
                ],
              ),
            ),
            AppIcon(HazriIconData.chevronRight, size: 18, color: c.muted),
          ],
        ),
      );
    }

    final day = DateTime.parse(next.date);
    final days = day.difference(today).inDays;
    final when = switch (days) {
      0 => l.today,
      1 => l.tomorrow,
      < 7 => DateFormat.EEEE(l.localeName).format(day),
      _ => l.libraryInDays(days),
    };
    final slug = next.vicharSlug;
    final entry = slug == null ? null : ref.watch(libraryEntryProvider(slug)).value;
    final picture = slug != null && storyPictures.containsKey(slug)
        ? 'assets/vichar/stories/${storyPictures[slug]}.jpg'
        : entry != null
        ? vicharPictureAssetFor(entry)
        : VicharPicture.dawn.asset;
    final line = entry == null ? '' : storyOpening(entry.summary);
    final ns = calendar?.dateFor(day);
    final meta = [
      if (entry != null) l.libraryMinutes(entry.minutes),
      if (ns != null) ns.labelWithYear(lang),
      HazriDates.of(context).dayMonth(day),
    ].join(' · ');
    void openStory() => context.push(slug != null ? Routes.libraryEntry(slug) : Routes.gurpurab);

    return HazriCard(
      onTap: openStory,
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(picture, width: 104, fit: BoxFit.cover, excludeFromSemantics: true),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                            decoration: BoxDecoration(color: c.kesri, borderRadius: BorderRadius.circular(999)),
                            child: Text(when, style: HazriText.captionStrong.copyWith(color: Colors.white)),
                          ),
                          Text(calendarKindLabel(l, next.kind),
                              style: HazriText.captionStrong.copyWith(color: c.kesriInk)),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(next.nameFor(lang), style: HazriText.bodyStrong.copyWith(color: c.ink, fontSize: 16.5)),
                      if (line.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          line,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: HazriText.bodySmall.copyWith(color: c.ink2, height: 1.35),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(meta, style: HazriText.caption.copyWith(color: c.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: c.rule),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: openStory,
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft, padding: EdgeInsets.zero),
                  child: Text(
                    slug != null ? l.todayEventReadStory : l.gurpurabTitle,
                    style: HazriText.bodyStrong.copyWith(color: c.kesriInk, fontSize: 14),
                  ),
                ),
              ),
              TextButton.icon(
                key: TodayScreen.calendarLinkKey,
                onPressed: () => context.push(Routes.gurpurab),
                icon: AppIcon(HazriIconData.calendar, size: 15, color: c.muted),
                label: Text(l.todayEventCalendar, style: HazriText.caption.copyWith(color: c.muted)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The next event from [today] on, however far ahead; on that date, its main
/// event (16-sharing.md VC5). Null when the calendar has none left.
CalendarEventRow? nextEventFrom(List<CalendarEventRow> events, DateTime today) {
  final key = DateFormat('yyyy-MM-dd').format(today);
  final upcoming = events.where((e) => !e.supplementary && e.date.compareTo(key) >= 0).toList();
  if (upcoming.isEmpty) return null;
  final first = upcoming.map((e) => e.date).reduce((a, b) => a.compareTo(b) <= 0 ? a : b);
  return mainEventOn(upcoming, DateTime.parse(first));
}

/// A story's opening for the card: its first sentence.
String storyOpening(String text) {
  final t = text.trim();
  final m = RegExp(r'^.+?[.।!?](?=\s|$)', dotAll: true).firstMatch(t);
  return (m?.group(0) ?? t).trim();
}
