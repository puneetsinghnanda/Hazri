import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/features/badges/domain/badges.dart';
import 'package:hazri/features/badges/ui/badge_award.dart';
import 'package:hazri/features/badges/ui/badge_widgets.dart';

import '../app_harness.dart';

/// 12-badges AN1 and AN4, design 148 (B-16a): the medal, the banner, the
/// petals and the sheet; one haptic as the medal lands; a tap outside skips
/// to the end and a second closes it; reduce motion shows the end at once.
void main() {
  late L l;
  setUpAll(() async => l = await L.delegate.load(const Locale('en')));

  late List<String> haptics;
  setUp(() {
    haptics = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform,
        (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments as String);
      return null;
    });
  });

  Future<void> open(WidgetTester tester, {bool reduceMotion = false}) async {
    final app = await TestApp.create(prefs: {'onboarding_done': true});
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    await tester.pumpWidget(app.wrap(
      Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showBadgeEarnedSheet(context, BadgeId.abhyasi),
            child: const Text('open'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pump();
  }

  double bannerOpacity(WidgetTester tester) => tester
      .widget<Opacity>(find.ancestor(of: find.text(l.badgeAwardBanner), matching: find.byType(Opacity)).first)
      .opacity;

  testWidgets('B-16a: the medal drops, the banner and the sheet say what was earned; one haptic as it lands',
      (tester) async {
    await open(tester);
    expect(find.byType(BadgeAward), findsOneWidget);
    expect(haptics, isEmpty, reason: 'nothing before the medal lands');
    await tester.pump(const Duration(milliseconds: 600));
    expect(haptics, isEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    await tester.pump(BadgeAward.total);
    await tester.pump();
    expect(find.text(l.badgeAwardBanner), findsOneWidget);
    expect(find.text('Abhyasi'), findsOneWidget);
    expect(find.text(l.badgeEarnedSee), findsOneWidget);
    expect(haptics, hasLength(1), reason: 'once');
    await tester.pumpAndSettle(); // the moment ends; nothing keeps animating
    await tester.tap(find.text(l.badgeEarnedDone));
    await tester.pump();
    expect(find.byType(BadgeAward), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a tap outside the sheet skips to the end, and a second tap closes it', (tester) async {
    await open(tester);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tapAt(const Offset(195, 120));
    await tester.pump();
    expect(find.byType(BadgeAward), findsOneWidget);
    expect(bannerOpacity(tester), 1, reason: 'skipped to the last frame');
    await tester.tapAt(const Offset(195, 120));
    await tester.pumpAndSettle();
    expect(find.byType(BadgeAward), findsNothing);
  });

  testWidgets('reduce motion: the last frame at once, no haptic', (tester) async {
    await open(tester, reduceMotion: true);
    await tester.pump();
    expect(bannerOpacity(tester), 1);
    await tester.pump(BadgeAward.total);
    expect(haptics, isEmpty);
  });
}
