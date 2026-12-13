// 07-simran §4.7, NC1-NC13: the Waheguru counter.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/user_db.dart';
import 'package:hazri/core/db/user_repository.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/platform/screen_awake.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/core/time/clock.dart';
import 'package:hazri/features/simran/data/naam_counter.dart';
import 'package:hazri/features/simran/ui/naam_count_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Fixture {
  _Fixture(this.c, this.clock, this.db, this.prefs);
  final ProviderContainer c;
  final FixedClock clock;
  final UserDb db;
  final SharedPreferences prefs;

  UserRepository get repo => c.read(userRepositoryProvider);
  NaamCounter get counter => c.read(naamCounterProvider.notifier);
  int get count => c.read(naamCounterProvider).count;

  void later([int ms = 400]) => clock.instant = clock.now().add(Duration(milliseconds: ms));
}

Future<_Fixture> _fixture({DateTime? at, Map<String, int> rows = const {}}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final clock = FixedClock(at ?? DateTime(2026, 12, 13, 6)); // a Sunday
  final db = UserDb.memory();
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    clockProvider.overrideWithValue(clock),
    userDbProvider.overrideWithValue(db),
  ]);
  final f = _Fixture(c, clock, db, prefs);
  for (final e in rows.entries) {
    await f.repo.setNaamCount(e.key, e.value);
  }
  addTearDown(() async {
    c.dispose();
    await db.close();
  });
  return f;
}

/// Lets the counter read today's row.
Future<void> _loaded(_Fixture f) async {
  f.c.read(naamCounterProvider);
  for (var i = 0; i < 5; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  group('NaamCounter', () {
    test('NC2: every tap is written to user.db at once, under today', () async {
      final f = await _fixture();
      await _loaded(f);
      expect(f.counter.add(), NaamTap.counted);
      f.later();
      f.counter.add();
      await _loaded(f);
      expect(f.count, 2);
      expect(await f.repo.naamCountOn('2026-12-13'), 2);
    });

    test('NC2: a count kept earlier today carries on', () async {
      final f = await _fixture(rows: {'2026-12-13': 257});
      await _loaded(f);
      final n = f.c.read(naamCounterProvider);
      expect(n.count, 257);
      expect(n.malas, 2);
      expect(n.bead, 41);
    });

    test('NC2: taps made before the row is read are added to it, not lost', () async {
      final f = await _fixture(rows: {'2026-12-13': 10});
      f.c.read(naamCounterProvider);
      f.counter.add(); // before the read finishes
      await _loaded(f);
      expect(f.count, 11);
      expect(await f.repo.naamCountOn('2026-12-13'), 11);
    });

    test('NC3: yesterday\'s count is not today\'s', () async {
      final f = await _fixture(rows: {'2026-12-12': 500});
      await _loaded(f);
      expect(f.count, 0);
    });

    test('NC3: midnight passing with the sheet open starts again at 0', () async {
      final f = await _fixture(at: DateTime(2026, 12, 13, 23, 59, 59));
      await _loaded(f);
      f.counter.add();
      f.clock.instant = DateTime(2026, 12, 14, 0, 0, 1);
      f.counter.add();
      await _loaded(f);
      expect(f.c.read(naamCounterProvider), const NaamCount(day: '2026-12-14', count: 1));
      expect(await f.repo.naamCountOn('2026-12-13'), 1);
      expect(await f.repo.naamCountOn('2026-12-14'), 1);
    });

    test('NC4, NC6: the 108th tap finishes a mala', () async {
      final f = await _fixture(rows: {'2026-12-13': 107});
      await _loaded(f);
      expect(f.counter.add(), NaamTap.mala);
      expect(f.c.read(naamCounterProvider).malas, 1);
      f.later();
      expect(f.counter.add(), NaamTap.counted);
    });

    test('NC5: a second tap inside 120 ms is a bounce and is not counted', () async {
      final f = await _fixture();
      await _loaded(f);
      f.counter.add();
      f.later(60);
      expect(f.counter.add(), NaamTap.ignored);
      f.later(120);
      expect(f.counter.add(), NaamTap.counted);
      expect(f.count, 2);
    });

    test('NC7: take one back, never below 0', () async {
      final f = await _fixture();
      await _loaded(f);
      f.counter.add();
      f.counter.takeBack();
      f.counter.takeBack();
      await _loaded(f);
      expect(f.count, 0);
      expect(await f.repo.naamCountOn('2026-12-13'), 0);
    });

    test('NC8: start again clears today only', () async {
      final f = await _fixture(rows: {'2026-12-12': 30, '2026-12-13': 40});
      await _loaded(f);
      f.counter.reset();
      await _loaded(f);
      expect(f.count, 0);
      expect(await f.repo.naamCountOn('2026-12-13'), 0);
      expect(await f.repo.naamCountOn('2026-12-12'), 30);
    });

    test('NC6: vibration is on until turned off, and stays off', () async {
      final f = await _fixture();
      expect(f.c.read(naamHapticsProvider), isTrue);
      f.c.read(naamHapticsProvider.notifier).toggle();
      expect(f.prefs.getBool(NaamHaptics.key), isFalse);
    });

    test('NC12: the week is Monday to Sunday of this week, 0 for a day with none', () async {
      final f = await _fixture(rows: {
        '2026-12-06': 999, // last Sunday: not this week
        '2026-12-07': 324,
        '2026-12-10': 540,
        '2026-12-13': 257,
      });
      final week = await f.c.read(naamWeekProvider.future);
      expect([for (final d in week) d.day], [
        '2026-12-07', '2026-12-08', '2026-12-09', '2026-12-10', '2026-12-11', '2026-12-12', '2026-12-13',
      ]);
      expect([for (final d in week) d.count], [324, 0, 0, 540, 0, 0, 257]);
    });

    test('NC13: all time is every day together, and follows each change', () async {
      final f = await _fixture(rows: {'2026-11-02': 12000, '2026-12-13': 223});
      expect(await f.c.read(naamTotalProvider.future), 12223);
      final seen = <int>[];
      f.c.listen(naamTotalProvider, (_, next) {
        if (next.hasValue) seen.add(next.value!);
      });
      await _loaded(f);
      f.counter.add();
      await _loaded(f);
      expect(seen.last, 12224);
    });
  });

  group('The sheet', () {
    setUp(() {
      ScreenAwake.apply = (on) async {};
      ScreenAwake.instance.reset();
    });
    tearDown(ScreenAwake.instance.reset);

    Future<_Fixture> pumpBar(WidgetTester tester, {Map<String, int> rows = const {}}) async {
      late _Fixture f;
      await tester.runAsync(() async {
        f = await _fixture(rows: rows);
      });
      await tester.pumpWidget(UncontrolledProviderScope(
        container: f.c,
        child: MaterialApp(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          theme: HazriTheme.dark(),
          home: const Scaffold(
            backgroundColor: Colors.black,
            body: Align(alignment: Alignment.bottomCenter, child: NaamCountBar()),
          ),
        ),
      ));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      return f;
    }

    Future<void> open(WidgetTester tester) async {
      await tester.tap(find.byKey(const ValueKey('naam-count-bar')));
      await tester.pumpAndSettle();
    }

    Future<void> tapPad(WidgetTester tester, _Fixture f) async {
      f.later();
      await tester.tap(find.byKey(const ValueKey('naam-pad')));
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets('NC1, NC9: the bar opens the sheet, the pad counts, the down arrow closes it (NC1a)', (tester) async {
      final f = await pumpBar(tester);
      expect(find.text('0 today'), findsOneWidget);
      await open(tester);
      expect(ScreenAwake.instance.holders, contains(NaamCountSheet.awakeHolder));
      // E1: the first time, what to do.
      expect(find.text('Tap here for each Waheguru'), findsOneWidget);

      await tapPad(tester, f);
      await tapPad(tester, f);
      expect(f.count, 2);
      expect(find.text('today · 2 of 108'), findsOneWidget);

      expect(find.byKey(const ValueKey('naam-done')), findsNothing, reason: 'owner, 2026-12-13: no Done button');
      await tester.tap(find.byKey(const ValueKey('naam-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('naam-pad')), findsNothing);
      expect(ScreenAwake.instance.holders, isNot(contains(NaamCountSheet.awakeHolder)));
      expect(find.text('2 today'), findsOneWidget);
    });

    testWidgets('NC6: the vibration switch is named and turns off and on', (tester) async {
      final f = await pumpBar(tester);
      await open(tester);
      expect(find.text('Vibrate'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('naam-haptics')));
      await tester.pump();
      expect(f.c.read(naamHapticsProvider), isFalse);
      expect(f.count, 0, reason: 'the switch is not a tap on the pad');
    });

    testWidgets('NC5: a touch with two fingers counts nothing', (tester) async {
      final f = await pumpBar(tester);
      await open(tester);
      final pad = tester.getCenter(find.byKey(const ValueKey('naam-pad')));
      final one = await tester.startGesture(pad);
      final two = await tester.startGesture(pad + const Offset(40, 0));
      await one.up();
      await two.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(f.count, 0);
    });

    testWidgets('NC7: holding the pad takes one back instead of counting', (tester) async {
      final f = await pumpBar(tester);
      await open(tester);
      await tapPad(tester, f);
      await tapPad(tester, f);
      expect(f.count, 2);
      final hold = await tester.startGesture(tester.getCenter(find.byKey(const ValueKey('naam-pad'))));
      await tester.pump(const Duration(milliseconds: 700));
      await hold.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(f.count, 1);
    });

    testWidgets('NC7, NC8: Take one back; holding it asks before starting today again',
        (tester) async {
      final f = await pumpBar(tester);
      await open(tester);
      await tapPad(tester, f);
      await tapPad(tester, f);
      await tester.tap(find.byKey(const ValueKey('naam-take-back')));
      await tester.pump();
      expect(f.count, 1);

      await tester.longPress(find.byKey(const ValueKey('naam-take-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('naam-reset-cancel')));
      await tester.pumpAndSettle();
      expect(f.count, 1);
      await tester.longPress(find.byKey(const ValueKey('naam-take-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('naam-reset-yes')));
      await tester.pumpAndSettle();
      expect(f.count, 0);
    });

    testWidgets('NC13: all time shows under today once there is any', (tester) async {
      await pumpBar(tester, rows: {'2026-11-02': 12223, '2026-12-13': 257});
      await open(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      expect(find.byKey(const ValueKey('naam-total')), findsOneWidget);
      expect(find.text('12,480'), findsOneWidget);
      expect(find.text('2 malas'), findsOneWidget);
    });

    testWidgets('L2 (owner, 2026-12-13): "today · N of 108" sits below the count, not on it', (tester) async {
      await pumpBar(tester, rows: {'2026-12-13': 257});
      await open(tester);
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      final count = tester.getRect(find.byKey(const ValueKey('naam-today')));
      final of108 = tester.getRect(find.textContaining('of 108'));
      expect(of108.top, greaterThanOrEqualTo(count.bottom), reason: 'they overlapped in round 4');
      expect(count.overlaps(of108), isFalse);
    });

    testWidgets('NC12: Week shows the week, or what to do when it is empty', (tester) async {
      final f = await pumpBar(tester);
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('naam-tab-week')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('naam-week-empty')), findsOneWidget);

      await tester.runAsync(() => f.repo.setNaamCount('2026-12-10', 540));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump();
      expect(find.byKey(const ValueKey('naam-week')), findsOneWidget);
      expect(find.text('540'), findsWidgets);
    });
  });
}
