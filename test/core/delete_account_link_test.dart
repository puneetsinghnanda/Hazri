import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/backend/backend.dart';
import 'package:hazri/features/about/ui/privacy_screen.dart';
import 'package:hazri/core/backend/api_exception.dart';
import 'package:hazri/features/audio/data/notification_access.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:hazri/features/profile/domain/profile.dart';

import '../app_harness.dart';
import '../features/notification_access_test.dart' show FakeSystemSettings;

/// The way to ask for an account's deletion from inside the app, which Google
/// Play asks of an app with accounts (`01-accounts.md` §12, 2026-10-30).
void main() {
  test('the deletion page is not on a host the app claims as an App Link', () {
    // The manifest's autoVerify filter has no path restriction, so a link to
    // any path on one of its hosts opens Hazri, not a browser: the row would
    // send somebody straight back to the screen they tapped it on.
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final claimed = RegExp(r'android:host="([^"]+)"')
        .allMatches(manifest)
        .map((m) => m.group(1)!)
        .toSet();
    expect(claimed, contains(Uri.parse(kSiteBase).host),
        reason: 'the regex should find the App Link hosts');
    expect(claimed, isNot(contains(Uri.parse(kDeleteAccountUrl).host)));
    expect(kDeleteAccountUrl, startsWith('https://'));
  });

  group('Privacy & my data', () {
    late TestApp app;
    late _Settings settings;

    setUp(() async {
      settings = _Settings();
      app = await TestApp.create(extra: [
        systemSettingsProvider.overrideWithValue(settings),
      ]);
    });

    tearDown(() => app.dispose());

    Future<void> tapDelete(WidgetTester tester) async {
      usePhoneFrame(tester);
      await tester.pumpWidget(app.wrapRouted(const PrivacyScreen()));
      await settle(tester);
      final row = find.text('Delete my account and data');
      await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
      // Fully on screen, not just built: a longer page can leave it under the edge.
      await tester.ensureVisible(row);
      await settle(tester);
      await tester.tap(row);
      await settle(tester);
    }

    testWidgets('the delete row opens the website deletion page', (tester) async {
      await tapDelete(tester);
      expect(settings.urls, [kDeleteAccountUrl]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('with no browser it says where the page is', (tester) async {
      settings.opens = false;
      await tapDelete(tester);
      expect(settings.urls, [kDeleteAccountUrl]);
      expect(find.textContaining('hazri.me/delete-account'), findsWidgets);
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  _deleteInApp();
}

/// 01-accounts §13.11 (2026-12-12): with a profile, it is deleted in the app.
void _deleteInApp() {
  group('Privacy & my data, with a profile', () {
    late TestApp app;
    late _Settings settings;
    late _Profile profile;

    setUp(() async {
      settings = _Settings();
      profile = _Profile();
      app = await TestApp.create(extra: [
        systemSettingsProvider.overrideWithValue(settings),
        profileControllerProvider.overrideWith(() => profile),
      ]);
    });

    tearDown(() => app.dispose());

    Future<void> tapDelete(WidgetTester tester) async {
      usePhoneFrame(tester);
      await tester.pumpWidget(app.wrapRouted(const PrivacyScreen()));
      await settle(tester);
      final row = find.text('Delete my account and data');
      await tester.scrollUntilVisible(row, 200, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(row);
      await settle(tester);
      // The row says what stays, not that a website opens.
      expect(find.text('Your diary stays on this phone'), findsOneWidget);
      expect(find.textContaining('hazri.me'), findsNothing);
      await tester.tap(row);
      await settle(tester);
    }

    testWidgets('asks once, then deletes it in the app, and no website opens', (tester) async {
      await tapDelete(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byKey(const Key('privacy-delete-confirm')));
      await settle(tester);
      expect(profile.deletes, 1);
      expect(settings.urls, isEmpty);
      expect(find.text('Your account and its data are gone'), findsOneWidget);
    });

    testWidgets('Cancel deletes nothing', (tester) async {
      await tapDelete(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(profile.deletes, 0);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('no connection: says so, and the profile is kept', (tester) async {
      profile.fail = true;
      await tapDelete(tester);
      await tester.tap(find.byKey(const Key('privacy-delete-confirm')));
      await settle(tester);
      expect(profile.deletes, 1);
      expect(find.text("Can't reach the sangat right now"), findsOneWidget);
      expect(find.text('Your account and its data are gone'), findsNothing);
    });
  });
}

class _Profile extends ProfileController {
  int deletes = 0;
  bool fail = false;

  @override
  ProfileState build() => ProfileLoaded(Profile.fromJson(const {
        'profileId': 'p1',
        'name': 'Harpreet Kaur',
        'email': 'harpreet@example.com',
        'phone': null,
        'cityId': 'new_delhi',
        'emailVerified': true,
        'createdAt': '2026-10-08T00:00:00Z',
      }), isStale: false);

  @override
  Future<void> deleteMine() async {
    deletes++;
    if (fail) throw const NetworkException('offline');
  }
}

class _Settings extends FakeSystemSettings {
  bool opens = true;

  @override
  Future<bool> openUrl(String url) async {
    await super.openUrl(url);
    return opens;
  }
}
