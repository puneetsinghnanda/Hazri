import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/user_db.dart';
import 'package:hazri/core/db/user_repository.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/features/today/ui/today_screen.dart';

import '../app_harness.dart';

/// Today's hazri on Today: since 2026-12-11 (design 2B) one line under the
/// week card's dots, not a card of its own (05-today T1, T12). It is shown
/// to everybody, never behind the sangat, which is opt-in (rule 4).
void main() {
  late TestApp app;

  Future<L> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    app = await TestApp.create(
      prefs: {'onboarding_done': true},
      now: DateTime(2026, 11, 20, 9, 0),
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    await tester.pumpWidget(app.wrapRouted(const TodayScreen(), locale: locale));
    await settle(tester);
    return L.delegate.load(locale);
  }

  String line(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('today-hazri-line'))).data!;

  Future<void> complete(WidgetTester tester, DateTime on) async {
    await app.container.read(userRepositoryProvider).logCompletion(
          baniId: 'japji',
          slot: BaniSlotValue.morning,
          source: CompletionSource.reader,
          on: on,
        );
    // drift's query and its watch both run on the real event loop, which the
    // fake clock in `settle` does not advance. Without this the widget is
    // rebuilt before the row exists.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await settle(tester);
  }

  testWidgets('T1, 2B: somebody new sees the week card at 0 and how hazri is marked', (tester) async {
    // Shown to everybody, whether or not they ever join the sangat (rule 4).
    final l = await pump(tester);
    expect(find.byKey(const ValueKey('today-week-card')), findsOneWidget);
    expect(find.text(l.todayStreakNone), findsOneWidget);
    expect(line(tester), l.hazriHow);
    expect(find.text(l.sangatBannerTitle), findsNothing);
  });

  testWidgets('T1, 2B: with hazri earlier in the week, today says "not yet", never "missed"', (tester) async {
    final l = await pump(tester);
    await complete(tester, DateTime(2026, 11, 19, 6, 10));
    expect(line(tester), l.hazriNotYet);
  });

  testWidgets('T1, 2B: one completed bani marks the hazri in the week card, and no second card', (tester) async {
    final l = await pump(tester);
    await complete(tester, DateTime(2026, 11, 20, 5, 52));
    expect(line(tester), startsWith('Marked at'));
    expect(find.text(l.hazriMarked), findsNothing, reason: 'the separate hazri card went (2B)');
    expect(find.text(l.hazriNotYet), findsNothing);
  });

  for (final locale in [const Locale('en'), const Locale('pa'), const Locale('hi')]) {
    testWidgets('the week card does not overflow in ${locale.languageCode}',
        (tester) async {
      await pump(tester, locale: locale);
      await complete(tester, DateTime(2026, 11, 20, 5, 52));
      expect(tester.takeException(), isNull);
    });
  }
}
