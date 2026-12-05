import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/backend/crash_reporter.dart';
import 'package:hazri/core/db/user_db.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/features/settings/ui/settings_screen.dart';
import 'package:path/path.dart' as p;

import '../app_harness.dart';

/// docs/features/19-crash-reports.md: what reaches the developer, and that
/// the reader controls it.
class FakeReporter implements CrashReporter {
  final enabled = <bool>[];
  final errors = <({String error, bool fatal, String? reason})>[];
  final logs = <String>[];

  @override
  Future<void> setEnabled(bool on) async => enabled.add(on);

  @override
  Future<void> recordError(Object error, StackTrace? stack, {required bool fatal, String? reason}) async =>
      errors.add((error: '$error', fatal: fatal, reason: reason));

  @override
  void log(String message) => logs.add(message);
}

void main() {
  late FakeReporter fake;
  setUp(() => crashReporter = fake = FakeReporter());
  tearDown(() => crashReporter = const NoCrashReporter());

  test('CR1: an error nothing caught, in a widget or anywhere else, is reported as fatal', () {
    final savedFlutter = FlutterError.onError;
    final savedPlatform = PlatformDispatcher.instance.onError;
    try {
      FlutterError.onError = (_) {};
      installCrashHandlers(fake);
      FlutterError.onError!(FlutterErrorDetails(exception: StateError('build failed'), stack: StackTrace.current));
      expect(PlatformDispatcher.instance.onError!(ArgumentError('async failed'), StackTrace.current), isTrue);
      expect(fake.errors.map((e) => (e.error, e.fatal)), [
        ('Bad state: build failed', true),
        ('Invalid argument(s): async failed', true),
      ]);
    } finally {
      FlutterError.onError = savedFlutter;
      PlatformDispatcher.instance.onError = savedPlatform;
    }
  });

  test('CR2, CR3: a recovered problem is non-fatal and carries its type and place, never its message', () {
    reportRecovered('profile check', const FormatException('Akshnoor Kaur, Ludhiana'));
    expect(fake.errors.single.fatal, isFalse);
    expect(fake.errors.single.error, 'FormatException in profile check');
    expect(fake.errors.single.reason, 'profile check');
    expect(fake.errors.single.error, isNot(contains('Akshnoor')));
  });

  test('CR2: a diary database set aside is reported, as non-fatal', () async {
    final dir = Directory.systemTemp.createTempSync('hazri_cr');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'user.db'))..writeAsStringSync('garbage' * 300);
    await UserDb.setAsideIfUnreadable(file);
    expect(fake.errors.single.fatal, isFalse);
    expect(fake.errors.single.reason, 'user.db unreadable, set aside');
  });

  testWidgets('CR4: on by default; the Settings switch turns it off at once and stays off', (tester) async {
    final l = await L.delegate.load(const Locale('en'));
    final app = await TestApp.create(prefs: {'onboarding_done': true}, extra: [crashReporterProvider.overrideWithValue(fake)]);
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    expect(app.container.read(settingsProvider).crashReportsEnabled, isTrue);
    await tester.pumpWidget(app.wrapRouted(const SettingsScreen()));
    await settle(tester);
    final row = find.text(l.settingsCrashReports);
    await tester.dragUntilVisible(row, find.byType(Scrollable).first, const Offset(0, -300));
    final toggle = find.descendant(of: find.ancestor(of: row, matching: find.byType(Row)).first, matching: find.byType(Switch));
    expect(tester.widget<Switch>(toggle).value, isTrue);
    await tester.ensureVisible(toggle);
    await settle(tester);
    await tester.tap(toggle);
    await settle(tester);
    expect(fake.enabled, [false]);
    expect(app.container.read(settingsProvider).crashReportsEnabled, isFalse);
    expect(app.container.read(sharedPreferencesProvider).getBool(SettingsController.kCrashReports), isFalse);
  });
}
