import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/user_db.dart';
import 'package:hazri/core/db/user_repository.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/core/time/clock.dart';
import 'package:hazri/features/quiz/ui/quiz_today_card.dart';
import 'package:hazri/features/saakhi/ui/saakhi_library_screen.dart';
import 'package:hazri/features/today/ui/today_screen.dart';
import 'package:hazri/features/vichar/ui/vichar_card.dart';

import '../app_harness.dart';

/// 05-today §5.5: the app bar, the streak card and elder mode.
void main() {
  late L l;
  setUpAll(() async => l = await L.delegate.load(const Locale('en')));

  Future<TestApp> pump(WidgetTester tester, {bool elder = false, int nitnemDays = 0}) async {
    final app = await TestApp.create(
      prefs: {'onboarding_done': true, if (elder) 'elder_mode': true},
      now: DateTime(2026, 10, 8, 9),
    );
    addTearDown(app.dispose);
    final repo = app.container.read(userRepositoryProvider);
    final clock = app.container.read(clockProvider) as FixedClock;
    for (var i = nitnemDays - 1; i >= 0; i--) {
      clock.instant = DateTime(2026, 10, 8 - i, 6);
      await repo.logCompletion(baniId: 'JAPJ', slot: BaniSlotValue.morning, source: CompletionSource.reader);
    }
    clock.instant = DateTime(2026, 10, 8, 9);
    usePhoneFrame(tester);
    await tester.pumpWidget(app.wrapRouted(const TodayScreen()));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(tester);
    return app;
  }

  testWidgets('T11: the band carries Hazri and the greeting', (tester) async {
    await pump(tester);
    expect(find.text(l.appBarTitle), findsOneWidget);
    expect(find.text(l.profileWelcome), findsOneWidget);
    expect(find.byTooltip(l.profileTitle), findsOneWidget);
  });

  testWidgets('T-t: twelve days of Nitnem → the streak card says 12', (tester) async {
    await pump(tester, nitnemDays: 12);
    expect(find.text(l.todayStreakDays(12)), findsOneWidget);
    expect(find.text(l.todayStreakCaption), findsOneWidget);
  });

  testWidgets('T-v: under two days → no streak card, nothing said', (tester) async {
    await pump(tester, nitnemDays: 1);
    expect(find.text(l.todayStreakCaption), findsNothing);
  });

  testWidgets('T-m: elder mode is the same tree — hazri and the goal card stay', (tester) async {
    await pump(tester, elder: true);
    expect(find.text(l.appBarTitle), findsOneWidget);
    expect(find.text(l.goalSetCardTitle), findsOneWidget);
    // 13-saakhi SK15 (owner, 2026-10-27): the saakhis stay in elder mode.
    expect(find.byType(SaakhiTodayRow, skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // §5.3 (owner, 2026-11-09): the Sikh calendar above "Did you know?", and
  // ਅੱਜ ਦਾ ਵਿਚਾਰ under it, then the quiz card and the saakhis.
  testWidgets('§5.3: calendar, Did you know?, Vichar, quiz card, saakhis, in that order', (tester) async {
    await pump(tester);
    double top(Finder f) => tester.getTopLeft(f).dy;
    final calendar = top(find.byKey(TodayScreen.calendarKey, skipOffstage: false));
    final leaf = top(find.byType(QuizTodayCard, skipOffstage: false));
    final vichar = top(find.byType(VicharCard, skipOffstage: false));
    final quiz = top(find.byType(QuizPickCard, skipOffstage: false));
    final saakhis = top(find.byType(SaakhiTodayRow, skipOffstage: false));
    expect(calendar, lessThan(leaf), reason: 'the calendar sits above Did you know?');
    expect(leaf, lessThan(vichar), reason: 'Today\'s Vichar sits under Did you know?');
    expect(vichar, lessThan(quiz));
    expect(quiz, lessThan(saakhis));
  });

  testWidgets('§5.3, T5, T13: in elder mode the Vichar steps aside and the day\'s event stays', (tester) async {
    await pump(tester, elder: true);
    expect(find.byKey(TodayScreen.calendarKey, skipOffstage: false), findsOneWidget);
    expect(find.byType(VicharCard, skipOffstage: false), findsNothing);
    expect(find.byType(QuizTodayCard, skipOffstage: false), findsOneWidget);
  });

  // Owner, 2026-11-18: an event on the calendar card opens the Vichar page
  // that tells its story (calendar_event.vichar_slug, content version 12);
  // with no event this week, the calendar.
  Future<List<String>> tapCalendar(WidgetTester tester, DateTime now, {String? expectText, Key? tapKey}) async {
    final app = await TestApp.create(prefs: {'onboarding_done': true}, now: now);
    addTearDown(app.dispose);
    final opened = <String>[];
    usePhoneFrame(tester);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: app.container,
      child: MaterialApp.router(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        theme: HazriTheme.light(),
        routerConfig: GoRouter(routes: [
          GoRoute(path: '/', builder: (_, _) => const TodayScreen()),
          GoRoute(path: '/library/:id', builder: (_, s) {
            opened.add('/library/${s.pathParameters['id']}');
            return const SizedBox();
          }),
          GoRoute(path: '/gurpurab', builder: (_, _) {
            opened.add('/gurpurab');
            return const SizedBox();
          }),
        ]),
      ),
    ));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(tester);
    final card = find.byKey(TodayScreen.calendarKey, skipOffstage: false);
    await tester.ensureVisible(card);
    await settle(tester);
    if (expectText != null) {
      expect(find.descendant(of: card, matching: find.text(expectText)), findsOneWidget);
    }
    await tester.tap(tapKey == null ? card : find.byKey(tapKey));
    await settle(tester);
    return opened;
  }

  testWidgets('an event on the calendar card opens its Vichar page', (tester) async {
    // 10 October 2026: Bhai Taru Singh Ji's birth anniversary is the next event.
    expect(await tapCalendar(tester, DateTime(2026, 10, 8, 9)), ['/library/bhai-taru-singh-ji']);
  });

  testWidgets('T13: an event more than a week away still shows, says how far, and opens its story', (tester) async {
    // 29 December 2026: the next event is on 7 January, nine days off.
    final l = await L.delegate.load(const Locale('en'));
    final opened = await tapCalendar(tester, DateTime(2026, 12, 29, 9), expectText: l.libraryInDays(9));
    expect(opened.single, startsWith('/library/'));
  });

  testWidgets('T13: today\'s event says Today, and Sikh calendar opens the calendar', (tester) async {
    final l = await L.delegate.load(const Locale('en'));
    final opened = await tapCalendar(
      tester,
      DateTime(2026, 11, 30, 9),
      expectText: l.today,
      tapKey: TodayScreen.calendarLinkKey,
    );
    expect(opened, ['/gurpurab']);
  });

  testWidgets('with no event left in the calendar, the card opens the calendar', (tester) async {
    // Past the shipped calendar there are no events, so the card shows the date.
    expect(await tapCalendar(tester, DateTime(2027, 6, 1, 9)), ['/gurpurab']);
  });

  for (final dark in [false, true]) {
    testWidgets('lays out at 390×844 ${dark ? 'dark' : 'light'}', (tester) async {
      final app = await TestApp.create(prefs: {'onboarding_done': true});
      addTearDown(app.dispose);
      usePhoneFrame(tester);
      await tester.pumpWidget(app.wrapRouted(const TodayScreen(), dark: dark));
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
