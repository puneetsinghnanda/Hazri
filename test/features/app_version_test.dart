import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/platform/app_version.dart';
import 'package:hazri/features/about/ui/about_screen.dart';
import 'package:hazri/features/settings/ui/settings_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../app_harness.dart';

/// The version a phone shows is the installed one, with its build number
/// (owner, 2026-11-29: "1.0.0 (320)"), never a constant typed into Dart.
void main() {
  test('the version name and the build number, as they are shown', () {
    expect(formatAppVersion('1.0.0', '320'), '1.0.0 (320)');
    expect(formatAppVersion('1.0.0', ''), '1.0.0');
    expect(formatAppVersion('', '320'), '');
  });

  test('the release is 1.0.3', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains(RegExp(r'^version: 1\.0\.3\+', multiLine: true)));
  });

  testWidgets('Settings and About show the installed version and build', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'Hazri', packageName: 'app.hazri', version: '1.0.0', buildNumber: '320', buildSignature: '');
    final l = await L.delegate.load(const Locale('en'));
    for (final screen in const [SettingsScreen(), AboutScreen()]) {
      final app = await TestApp.create(prefs: {'onboarding_done': true});
      addTearDown(app.dispose);
      usePhoneFrame(tester);
      await tester.pumpWidget(app.wrapRouted(screen));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await settle(tester);
      final text = find.text(l.settingsVersion('1.0.0 (320)'));
      await tester.dragUntilVisible(text, find.byType(Scrollable).first, const Offset(0, -300));
      expect(text, findsOneWidget, reason: '${screen.runtimeType}');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
