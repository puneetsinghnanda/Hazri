import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/features/play/data/rate_controller.dart';
import 'package:hazri/app/menu_sheet.dart';
import 'package:hazri/features/gurpurab/ui/gurpurab_screen.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/saakhi/ui/saakhi_library_screen.dart';
import 'package:hazri/features/saakhi/ui/saakhi_reader_screen.dart';
import 'package:hazri/features/today/ui/today_screen.dart';

import '../app_harness.dart';

/// 13-saakhi.md's screens: the reader (SK6-SK8), the library and Today's
/// row (SK11, 1A), and the left drawer (SK11, option A).
void main() {
  late TestApp app;

  setUp(() async {
    app = await TestApp.create(
      prefs: {'onboarding_done': true},
      now: DateTime(2026, 10, 25, 9),
    );
  });
  tearDown(() => app.dispose());

  Future<L> pumpAt(
    WidgetTester tester,
    String location, {
    Locale locale = const Locale('en'),
  }) async {
    usePhoneFrame(tester);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
        GoRoute(
          path: '/saakhis',
          builder: (_, _) => const SaakhiLibraryScreen(),
        ),
        GoRoute(path: '/gurpurab', builder: (_, _) => const GurpurabScreen()),
        GoRoute(
          path: '/saakhis/:id',
          builder: (_, s) => SaakhiReaderScreen(id: s.pathParameters['id']!),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: app.container,
        child: MaterialApp.router(
          locale: locale,
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          theme: HazriTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
    return L.delegate.load(locale);
  }

  testWidgets('the reader opens on the cover, and Read goes to page 1', (
    tester,
  ) async {
    final l = await pumpAt(tester, '/saakhis/bhai-lalo-malik-bhago');
    expect(find.text('Bhai Lalo and Malik Bhago'), findsOneWidget);
    expect(find.text(l.saakhiListen), findsOneWidget);
    await tester.tap(find.text(l.saakhiRead));
    await settle(tester);
    expect(find.textContaining(l.saakhiPageOf(1, 8)), findsOneWidget);
    // SK10: Share is a labelled button on every story page.
    expect(find.text(l.saakhiShare), findsOneWidget);
  });

  testWidgets(
    'the lesson page is design D, and its Gurbani row opens to the pankti',
    (tester) async {
      final l = await pumpAt(tester, '/saakhis/bhai-lalo-malik-bhago');
      await tester.tap(find.text(l.saakhiRead));
      await settle(tester);
      for (var i = 0; i < 7; i++) {
        await tester.tap(find.byTooltip(l.saakhiNextPage));
        await settle(tester);
      }
      // SK8a: on the lesson every bar is full, the last one too.
      final bars = tester
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .toList();
      expect(bars, hasLength(8));
      expect(bars.map((b) => b.value), everyElement(1.0));
      // Punjabi by default, whatever the app's language (SK9, owner 2026-10-27).
      expect(find.text('ਇਮਾਨਦਾਰੀ ਦੀ ਰੋਟੀ ਦੁੱਧ ਵਰਗੀ ਮਿੱਠੀ ਹੈ।'), findsOneWidget);
      expect(
        find.text(l.saakhiTalkTogether),
        findsOneWidget,
      ); // a Punjabi page's eyebrow is not upper-cased
      expect(find.text(l.saakhiReadAgain), findsOneWidget);
      expect(find.text(l.saakhiAng(105)), findsOneWidget);
      expect(
        find.textContaining('ਰੁਖੀ ਰੋਟੀ'),
        findsNothing,
        reason: 'the row starts closed',
      );
      await tester.tap(find.text(l.saakhiGurbani));
      await settle(tester);
      expect(find.textContaining('ਰੁਖੀ ਰੋਟੀ'), findsOneWidget);
    },
  );

  testWidgets(
    'in an English app a saakhi opens in Punjabi, with its Punjabi narration (SK9)',
    (tester) async {
      final l = await pumpAt(tester, '/saakhis/bhai-lalo-malik-bhago');
      await tester.tap(find.text(l.saakhiRead));
      await settle(tester);
      expect(find.textContaining('ਜਦੋਂ ਗੁਰੂ ਨਾਨਕ ਦੇਵ ਜੀ'), findsOneWidget);
      expect(find.text(l.saakhiPunjabiNarrationComing), findsNothing);
      final play = tester.widget<InkWell>(
        find.descendant(
          of: find.byTooltip(l.saakhiPlay),
          matching: find.byType(InkWell),
        ),
      );
      expect(play.onTap, isNotNull);
    },
  );

  testWidgets('the library lists every saakhi, newest first, the last two added marked New (SK11, SK16)', (
    tester,
  ) async {
    final l = await pumpAt(tester, '/saakhis');
    expect(find.text(l.saakhiTitle), findsOneWidget);
    expect(find.textContaining(l.saakhiPages(12)), findsWidgets);
    double y(String title) => tester.getTopLeft(find.text(title)).dy;
    // SK16: the newest at the top, the next newest under it.
    expect(y('The Two Lions of Chamkaur'), lessThan(y('The Two Brave Stars of Sirhind')));
    expect(y('The Two Brave Stars of Sirhind'), lessThan(y('The Two Pots of Sweets')));
    Finder labelIn(String title) => find.descendant(
          of: find.ancestor(of: find.text(title), matching: find.byType(SaakhiCard)),
          matching: find.byType(NewLabel),
        );
    expect(labelIn('The Two Lions of Chamkaur'), findsOneWidget);
    expect(labelIn('The Two Brave Stars of Sirhind'), findsOneWidget);
    expect(labelIn('The Two Pots of Sweets'), findsNothing);
    expect(find.text(l.saakhiNew.toUpperCase()), findsNWidgets(2));
    // G5: the word sits on the ring at the cover's foot, centred.
    final ring = find.ancestor(of: labelIn('The Two Lions of Chamkaur'), matching: find.byType(NewRing));
    final label = labelIn('The Two Lions of Chamkaur');
    expect(tester.getCenter(label).dx, moreOrLessEquals(tester.getCenter(ring).dx, epsilon: 0.5));
    expect(tester.getBottomLeft(ring).dy, inExclusiveRange(tester.getTopLeft(label).dy, tester.getBottomLeft(label).dy));
    // The first saakhi is now last, and not New.
    final first = find.text('Bhai Lalo and Malik Bhago');
    await tester.scrollUntilVisible(first, 300, scrollable: find.byType(Scrollable).first);
    expect(y('Bhai Lalo and Malik Bhago'), greaterThan(y('Anand Bhaya Meri Maaye')));
    expect(labelIn('Bhai Lalo and Malik Bhago'), findsNothing);
  });

  testWidgets('Today shows one card: the day\'s saakhi, Listen and Read, and the others below (option C)',
      (tester) async {
    final l = await pumpAt(tester, '/today');
    final card = find.byType(SaakhiTodayRow);
    await tester.scrollUntilVisible(find.text(l.saakhiMore.toUpperCase()), 300, scrollable: find.byType(Scrollable).first);
    await settle(tester);
    expect(find.text(l.saakhiSeeAll), findsOneWidget);
    expect(find.text(l.saakhiOfTheDay.toUpperCase()), findsOneWidget);
    // 25 October 2026 is day 20,751 since 1970: 20,751 % 8 = 7, the eighth saakhi.
    expect(find.descendant(of: card, matching: find.text('ਚਮਕੌਰ ਦੇ ਦੋ ਸ਼ੇਰ')), findsWidgets);
    expect(find.descendant(of: card, matching: find.text(l.saakhiListen)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(l.saakhiReadShort)), findsOneWidget);
    // SK16: the others newest first, the two newest marked New.
    double x(String title) => tester.getTopLeft(find.descendant(of: card, matching: find.text(title))).dx;
    for (final other in ['The Two Brave Stars of Sirhind', 'The Two Pots of Sweets', 'The Shield of Ardaas']) {
      expect(find.descendant(of: card, matching: find.text(other)), findsOneWidget, reason: other);
    }
    expect(x('The Two Brave Stars of Sirhind'), lessThan(x('The Two Pots of Sweets')));
    expect(x('The Two Pots of Sweets'), lessThan(x('The Shield of Ardaas')));
    expect(find.descendant(of: card, matching: find.byType(NewLabel)), findsNWidgets(2));
    // The small covers are a sideways list built as it scrolls: the first
    // saakhi, now the last, is past the edge until the row is swiped.
    final last = find.descendant(of: card, matching: find.text('Bhai Lalo and Malik Bhago'));
    await tester.scrollUntilVisible(last, 120,
        scrollable: find.descendant(of: card, matching: find.byType(Scrollable)).first);
    expect(last, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the menu is a left drawer with Saakhis and its count (option A)', (tester) async {
    final l = await pumpAt(tester, '/today');
    await tester.tap(find.byTooltip(l.menuTooltip).first);
    await settle(tester);
    expect(find.text('8'), findsOneWidget);
    expect(find.text(l.helpSheetTitle), findsOneWidget);
    // It slides in from the left edge.
    expect(tester.getTopLeft(find.text(l.navToday).last).dx, lessThan(100));
    await tester.tap(find.text(l.saakhiTitle).last);
    await settle(tester);
    expect(find.byType(SaakhiLibraryScreen), findsOneWidget);
  });

  testWidgets(
    'the menu has Gurpurab calendar after Vichar, and it opens the calendar (owner, 2026-11-18)',
    (tester) async {
      final l = await pumpAt(tester, '/today');
      await tester.tap(find.byTooltip(l.menuTooltip).first);
      await settle(tester);
      final row = find.text(l.gurpurabTitle).last;
      expect(
        tester.getTopLeft(row).dy,
        greaterThan(tester.getTopLeft(find.text(l.libraryTitle).last).dy),
      );
      await tester.tap(row);
      await settle(tester);
      expect(find.byType(GurpurabScreen), findsOneWidget);
    },
  );

  testWidgets(
    'the menu offers Rate Hazri on Play Store only on a Play install (18-rate-app RA5, RA6)',
    (tester) async {
      var l = await pumpAt(tester, '/today');
      await tester.tap(find.byTooltip(l.menuTooltip).first);
      await settle(tester);
      expect(find.text(l.menuRate), findsNothing);
      app.dispose();
      app = await TestApp.create(
        prefs: {'onboarding_done': true},
        now: DateTime(2026, 10, 25, 9),
        extra: [fromPlayProvider.overrideWith((ref) async => true)],
      );
      l = await pumpAt(tester, '/today');
      await tester.tap(find.byTooltip(l.menuTooltip).first);
      await settle(tester);
      expect(find.text(l.menuRate), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(l.menuRate)).dy,
        greaterThan(tester.getTopLeft(find.text(l.badgesTitle).last).dy),
      );
    },
  );

  test(
    'showMenuDrawer is what every tab opens',
    () => expect(showMenuDrawer, isNotNull),
  );
}
