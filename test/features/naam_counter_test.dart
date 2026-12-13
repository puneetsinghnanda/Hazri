// 07-simran §4.7, NC1-NC10: the Waheguru counter.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/platform/screen_awake.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/core/time/clock.dart';
import 'package:hazri/features/simran/data/naam_counter.dart';
import 'package:hazri/features/simran/ui/naam_count_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(ProviderContainer, FixedClock, SharedPreferences)> _container({
  Map<String, Object> prefs = const {},
  DateTime? at,
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  final sp = await SharedPreferences.getInstance();
  final clock = FixedClock(at ?? DateTime(2026, 12, 13, 6));
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(sp),
    clockProvider.overrideWithValue(clock),
  ]);
  addTearDown(c.dispose);
  return (c, clock, sp);
}

void main() {
  group('NaamCounter', () {
    test('NC2: every tap is kept at once, with today\'s date', () async {
      final (c, clock, sp) = await _container();
      final counter = c.read(naamCounterProvider.notifier);
      expect(counter.add(), NaamTap.counted);
      clock.instant = clock.now().add(const Duration(milliseconds: 300));
      counter.add();
      expect(c.read(naamCounterProvider).count, 2);
      expect(jsonDecode(sp.getString(NaamCounter.key)!), {'day': '2026-12-13', 'count': 2});
    });

    test('NC2: a count kept earlier today carries on', () async {
      final (c, _, _) = await _container(prefs: {
        NaamCounter.key: jsonEncode({'day': '2026-12-13', 'count': 257}),
      });
      final n = c.read(naamCounterProvider);
      expect(n.count, 257);
      expect(n.malas, 2);
      expect(n.bead, 41);
      expect(n.mala, 3);
    });

    test('NC3: yesterday\'s count is not today\'s', () async {
      final (c, _, _) = await _container(prefs: {
        NaamCounter.key: jsonEncode({'day': '2026-12-12', 'count': 500}),
      });
      expect(c.read(naamCounterProvider).count, 0);
    });

    test('NC3: midnight passing with the sheet open starts again at 0', () async {
      final (c, clock, _) = await _container(at: DateTime(2026, 12, 13, 23, 59, 59));
      final counter = c.read(naamCounterProvider.notifier);
      counter.add();
      clock.instant = DateTime(2026, 12, 14, 0, 0, 1);
      counter.add();
      expect(c.read(naamCounterProvider), const NaamCount(day: '2026-12-14', count: 1));
    });

    test('NC3: an unreadable value starts at 0 without a word', () async {
      final (c, _, _) = await _container(prefs: {NaamCounter.key: 'not json'});
      expect(c.read(naamCounterProvider).count, 0);
    });

    test('NC4, NC6: the 108th tap finishes a mala', () async {
      final (c, clock, _) = await _container(prefs: {
        NaamCounter.key: jsonEncode({'day': '2026-12-13', 'count': 107}),
      });
      expect(c.read(naamCounterProvider.notifier).add(), NaamTap.mala);
      expect(c.read(naamCounterProvider).malas, 1);
      clock.instant = clock.now().add(const Duration(seconds: 1));
      expect(c.read(naamCounterProvider.notifier).add(), NaamTap.counted);
    });

    test('NC5: a second tap inside 120 ms is a bounce and is not counted', () async {
      final (c, clock, _) = await _container();
      final counter = c.read(naamCounterProvider.notifier);
      counter.add();
      clock.instant = clock.now().add(const Duration(milliseconds: 60));
      expect(counter.add(), NaamTap.ignored);
      clock.instant = clock.now().add(const Duration(milliseconds: 120));
      expect(counter.add(), NaamTap.counted);
      expect(c.read(naamCounterProvider).count, 2);
    });

    test('NC7: take one back, never below 0', () async {
      final (c, _, _) = await _container();
      final counter = c.read(naamCounterProvider.notifier);
      counter.add();
      counter.takeBack();
      counter.takeBack();
      expect(c.read(naamCounterProvider).count, 0);
    });

    test('NC8: start again clears today', () async {
      final (c, _, sp) = await _container(prefs: {
        NaamCounter.key: jsonEncode({'day': '2026-12-13', 'count': 40}),
      });
      c.read(naamCounterProvider.notifier).reset();
      expect(c.read(naamCounterProvider).count, 0);
      expect(jsonDecode(sp.getString(NaamCounter.key)!)['count'], 0);
    });

    test('NC6: vibration is on until turned off, and stays off', () async {
      final (c, _, sp) = await _container();
      expect(c.read(naamHapticsProvider), isTrue);
      c.read(naamHapticsProvider.notifier).toggle();
      expect(sp.getBool(NaamHaptics.key), isFalse);
    });
  });

  group('The sheet', () {
    late List<bool> awake;
    late Future<void> Function(bool) original;

    setUp(() {
      awake = [];
      original = ScreenAwake.apply;
      ScreenAwake.apply = (on) async => awake.add(on);
      ScreenAwake.instance.reset();
    });
    tearDown(() {
      ScreenAwake.apply = original;
      ScreenAwake.instance.reset();
    });

    Future<ProviderContainer> pumpBar(WidgetTester tester) async {
      final (c, clock, _) = await _container();
      // The real clock would let two test taps land inside NC5's gap.
      clock.instant = DateTime(2026, 12, 13, 6);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: c,
        child: MaterialApp(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          home: const Scaffold(
            backgroundColor: Colors.black,
            body: Align(alignment: Alignment.bottomCenter, child: NaamCountBar()),
          ),
        ),
      ));
      return c;
    }

    void later(ProviderContainer c) {
      final clock = c.read(clockProvider) as FixedClock;
      clock.instant = clock.now().add(const Duration(milliseconds: 400));
    }

    testWidgets('NC1: the bar opens the sheet; a tap on the pad counts one; Done keeps it',
        (tester) async {
      final c = await pumpBar(tester);
      expect(find.text('0 today'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('naam-count-bar')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('naam-pad')), findsOneWidget);
      // NC9: the screen is held on while the sheet is open.
      expect(ScreenAwake.instance.holders, contains(NaamCountSheet.awakeHolder));

      await tester.tap(find.byKey(const ValueKey('naam-pad')));
      later(c);
      await tester.tap(find.byKey(const ValueKey('naam-pad')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.read(naamCounterProvider).count, 2);

      await tester.tap(find.byKey(const ValueKey('naam-done')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('naam-pad')), findsNothing);
      expect(ScreenAwake.instance.holders, isNot(contains(NaamCountSheet.awakeHolder)));
      expect(find.text('2 today'), findsOneWidget);
    });

    testWidgets('NC5: a touch with two fingers counts nothing', (tester) async {
      final c = await pumpBar(tester);
      await tester.tap(find.byKey(const ValueKey('naam-count-bar')));
      await tester.pumpAndSettle();
      final pad = tester.getCenter(find.byKey(const ValueKey('naam-pad')));
      final one = await tester.startGesture(pad);
      final two = await tester.startGesture(pad + const Offset(40, 0));
      await one.up();
      await two.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.read(naamCounterProvider).count, 0);
    });

    testWidgets('NC7: holding the pad takes one back instead of counting', (tester) async {
      final c = await pumpBar(tester);
      await tester.tap(find.byKey(const ValueKey('naam-count-bar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('naam-pad')));
      later(c);
      await tester.tap(find.byKey(const ValueKey('naam-pad')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.read(naamCounterProvider).count, 2);

      final hold = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('naam-pad'))));
      await tester.pump(const Duration(milliseconds: 700));
      await hold.up();
      await tester.pump(const Duration(milliseconds: 500));
      expect(c.read(naamCounterProvider).count, 1);
    });

    testWidgets('NC8: start again asks first', (tester) async {
      final c = await pumpBar(tester);
      await tester.tap(find.byKey(const ValueKey('naam-count-bar')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('naam-pad')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('naam-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(c.read(naamCounterProvider).count, 1);
      await tester.tap(find.byKey(const ValueKey('naam-reset')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, 'Start again').last);
      await tester.pumpAndSettle();
      expect(c.read(naamCounterProvider).count, 0);
    });
  });
}
