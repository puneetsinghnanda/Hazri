import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/features/competition/domain/competition.dart';
import 'package:hazri/features/reminders/domain/reminder_plan.dart';

/// 24-quiz-competition: the phone's side of the rules (QC2, QC10, QC18).
void main() {
  Competition comp({String? lastCall = '21:00'}) => Competition.fromJson({
    'id': 'sahibzade-2026',
    'status': 'PUBLISHED',
    'title': {'en': 'Sahibzade Shaheedi Quiz', 'pa': 'ਸਾਹਿਬਜ਼ਾਦੇ ਸ਼ਹੀਦੀ ਕੁਇਜ਼'},
    'subtitle': {'en': ''},
    'prizes': {'en': 'Books'},
    'promoFromDay': '2026-12-15',
    'resultsUntilDay': '2026-12-31',
    'reminderMorning': '07:00',
    'reminderLastCall': lastCall,
    'rounds': [
      for (var n = 1; n <= 8; n++)
        {
          'n': n,
          'day': '2026-12-${(20 + n).toString().padLeft(2, '0')}',
          'title': {'en': 'Round title $n'},
          if (n == 2) 'reminder': {'en': 'Remember the Sirsa'},
        },
    ],
  });

  test('QC2: the phase follows the IST day, so a kept copy moves on', () {
    final c = comp();
    expect(c.phaseOn('2026-12-10'), CompPhase.upcoming);
    expect(c.phaseOn('2026-12-15'), CompPhase.promo);
    expect(c.phaseOn('2026-12-20'), CompPhase.promo);
    expect(c.phaseOn('2026-12-21'), CompPhase.live);
    expect(c.phaseOn('2026-12-28'), CompPhase.live);
    expect(c.phaseOn('2026-12-29'), CompPhase.results);
    expect(c.phaseOn('2026-12-31'), CompPhase.results);
    expect(c.phaseOn('2027-01-01'), CompPhase.past);
    expect(c.answersDay, '2026-12-29');
    expect(c.roundOn('2026-12-23')?.n, 3);
    expect(c.roundOn('2026-12-29'), isNull);
  });

  test('QC2: the IST day turns at 18:30 UTC', () {
    expect(istDayOf(DateTime.utc(2026, 12, 20, 18, 29)), '2026-12-20');
    expect(istDayOf(DateTime.utc(2026, 12, 20, 18, 30)), '2026-12-21');
    expect(istDayStart('2026-12-21'), DateTime.utc(2026, 12, 20, 18, 30));
    expect(addIstDays('2026-12-31', 1), '2027-01-01');
  });

  test('the time is shown in minutes and seconds', () {
    expect(formatCompTime(52000), '52s');
    expect(formatCompTime(112000), '1m 52s');
  });

  test('QC10: seconds to pass the one above only on the same points', () {
    CompBoardRow row(int place, int points, int ms) => CompBoardRow(place: place, name: 'A', points: points, timeMs: ms);
    final same = CompBoard(played: 3, rows: const [], above: row(25, 130, 341000), me: row(26, 130, 352000));
    expect(same.secondsToPass, 11);
    final more = CompBoard(played: 3, rows: const [], above: row(25, 140, 341000), me: row(26, 130, 352000));
    expect(more.secondsToPass, isNull);
  });

  test('QC18: each round day at the morning time, the last call only when not played', () {
    final c = comp();
    final now = DateTime(2026, 12, 22, 8);
    final r = compRemindersFrom(c, now, {2});
    // Round 2's morning has passed and it is played, so nothing for it.
    expect(r.where((x) => x.round.n == 2), isEmpty);
    expect(r.where((x) => x.round.n == 1), isEmpty);
    expect(r.first.round.n, 3);
    expect(r.first.at, DateTime(2026, 12, 23, 7));
    expect(r.where((x) => x.lastCall).length, 6);
    expect(compRemindersFrom(comp(lastCall: null), now, const {}).where((x) => x.lastCall), isEmpty);
  });

  test('QC18: the planner posts them on their own channel and opens the competition', () async {
    final l = await L.delegate.load(const Locale('en'));
    final now = DateTime(2026, 12, 20, 22);
    PlannerInput input(Set<NotificationKind> enabled) => PlannerInput(
      now: now,
      enabled: enabled,
      items: const [],
      todayCompletions: const [],
      todaySittings: const [],
      banis: const {},
      competition: [
        PlannerCompReminder(n: 1, at: DateTime(2026, 12, 21, 7), name: 'Sahibzade Shaheedi Quiz', roundTitle: 'Leaving', lastCall: false),
        PlannerCompReminder(n: 1, at: DateTime(2026, 12, 21, 21), name: 'Sahibzade Shaheedi Quiz', roundTitle: 'Leaving', lastCall: true),
        PlannerCompReminder(
          n: 2,
          at: DateTime(2026, 12, 22, 7),
          name: 'Sahibzade Shaheedi Quiz',
          roundTitle: 'Sirsa',
          lastCall: false,
          text: 'Remember the Sirsa',
        ),
      ],
    );
    final planned = ReminderPlanner.plan(l, input({NotificationKind.competition}));
    expect(planned, hasLength(3));
    expect(planned.every((p) => p.kind == NotificationKind.competition && p.route == '/competition'), isTrue);
    expect(planned.first.title, 'Sahibzade Shaheedi Quiz · Round 1');
    expect(planned[1].body, contains('Last call'));
    expect(planned[2].body, 'Remember the Sirsa');
    expect(planned.map((p) => p.notificationId).toSet(), hasLength(3));
    // Switched off, nothing.
    expect(ReminderPlanner.plan(l, input(const {})), isEmpty);
  });

  test('QC18a: a morning after a missed round names it, once an earlier round was played', () async {
    final c = comp();
    final now = DateTime(2026, 12, 22, 8);
    // Played round 1, not round 2 (today): round 3's morning names round 2.
    final r = compRemindersFrom(c, now, {1}).where((x) => !x.lastCall).toList();
    expect(r.first.round.n, 3);
    expect(r.first.missed, 2);
    expect(r.first.left, c.rounds.length - 2);
    // Never played: no "missed" words, the admin's stand.
    expect(compRemindersFrom(c, now, const {}).every((x) => x.missed == null), isTrue);
    // Played round 2 too: nothing missed before round 3.
    expect(compRemindersFrom(c, now, {1, 2}).firstWhere((x) => x.round.n == 3).missed, isNull);

    final l = await L.delegate.load(const Locale('en'));
    final planned = ReminderPlanner.plan(
      l,
      PlannerInput(
        now: now,
        enabled: {NotificationKind.competition},
        items: const [],
        todayCompletions: const [],
        todaySittings: const [],
        banis: const {},
        competition: [
          PlannerCompReminder(
            n: 3,
            at: DateTime(2026, 12, 23, 7),
            name: 'Sahibzade Shaheedi Quiz',
            roundTitle: 'Chamkaur',
            lastCall: false,
            text: 'Admin words',
            missed: 2,
            left: 6,
          ),
          PlannerCompReminder(
            n: 8,
            at: DateTime(2026, 12, 28, 7),
            name: 'Sahibzade Shaheedi Quiz',
            roundTitle: 'Sirhind',
            lastCall: false,
            missed: 7,
            left: 1,
          ),
        ],
      ),
    );
    expect(planned[0].body, 'You missed round 2. Round 3 is open till midnight, with 6 rounds left.');
    expect(planned[1].body, 'You missed round 7. Round 8 is open till midnight, the last round.');
  });
}
