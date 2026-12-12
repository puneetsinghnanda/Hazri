import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The iPhone project (iOS, 2026-12-12; docs/ios-release.md). Nothing here
/// can run Xcode, and every one of these fails in silence on an iPhone or at
/// App Store review rather than at build time: paath that stops when the
/// screen locks, pushes that never arrive, a link that opens Safari, an
/// export question on every upload. So each is held here.
void main() {
  String read(String path) => File(path).readAsStringSync();
  final plist = read('ios/Runner/Info.plist');
  final pbx = read('ios/Runner.xcodeproj/project.pbxproj');
  final entitlements = read('ios/Runner/Runner.entitlements');

  /// The `<array>` of strings under [key] in a plist.
  List<String> arrayOf(String xml, String key) {
    final m = RegExp('<key>$key</key>\\s*<array>(.*?)</array>', dotAll: true).firstMatch(xml);
    expect(m, isNotNull, reason: 'no $key');
    return [for (final s in RegExp('<string>(.*?)</string>').allMatches(m!.group(1)!)) s.group(1)!];
  }

  bool? boolOf(String xml, String key) {
    final m = RegExp('<key>$key</key>\\s*<(true|false)/>').firstMatch(xml);
    return m == null ? null : m.group(1) == 'true';
  }

  test('the bundle id is the Android application id', () {
    final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);').allMatches(pbx).map((m) => m.group(1)).toSet();
    expect(ids, containsAll(['app.hazri']));
    expect(read('android/app/build.gradle.kts'), contains('applicationId = "app.hazri"'));
  });

  test('iPhone only, portrait only, as on Android', () {
    expect(RegExp(r'TARGETED_DEVICE_FAMILY = ([^;]+);').allMatches(pbx).map((m) => m.group(1)).toSet(), {'1'});
    expect(arrayOf(plist, 'UISupportedInterfaceOrientations'), ['UIInterfaceOrientationPortrait']);
  });

  test('paath plays on with the screen locked, and pushes reach the app (PRD 1.8)', () {
    expect(arrayOf(plist, 'UIBackgroundModes'), containsAll(['audio', 'remote-notification']));
  });

  test('the three languages, and the name Hazri', () {
    expect(arrayOf(plist, 'CFBundleLocalizations'), unorderedEquals(['en', 'pa', 'hi']));
    expect(plist, contains('<key>CFBundleDisplayName</key>\n\t<string>Hazri</string>'));
  });

  test('only exempt encryption, so no export question at each upload', () {
    expect(boolOf(plist, 'ITSAppUsesNonExemptEncryption'), isFalse);
  });

  test('rule 4: analytics ships off and no advertising signals', () {
    expect(boolOf(plist, 'FIREBASE_ANALYTICS_COLLECTION_ENABLED'), isFalse);
    expect(boolOf(plist, 'GOOGLE_ANALYTICS_DEFAULT_ALLOW_AD_PERSONALIZATION_SIGNALS'), isFalse);
    // No App Tracking Transparency prompt is needed because nothing tracks.
    expect(plist, isNot(contains('NSUserTrackingUsageDescription')));
    final privacy = read('ios/Runner/PrivacyInfo.xcprivacy');
    expect(boolOf(privacy, 'NSPrivacyTracking'), isFalse);
    expect(privacy, contains('<key>NSPrivacyTrackingDomains</key>\n\t<array/>'));
  });

  test('every resource the build needs is in the project', () {
    for (final f in ['GoogleService-Info.plist', 'PrivacyInfo.xcprivacy']) {
      expect(RegExp('$f in Resources').allMatches(pbx).length, 2, reason: '$f: a build file and a Resources entry');
    }
    expect(RegExp(r'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;').allMatches(pbx).length, 3,
        reason: 'Debug, Release and Profile');
    expect(File('ios/Runner/PrivacyInfo.xcprivacy').existsSync(), isTrue);
  });

  test('pushes are production, which TestFlight and the App Store are', () {
    expect(entitlements, contains('<key>aps-environment</key>\n\t<string>production</string>'));
  });

  test('Universal Links claim the same hosts as the Android App Link filter, and not hazri.me', () {
    final ios = arrayOf(entitlements, 'com.apple.developer.associated-domains')
        .map((d) => d.replaceFirst('applinks:', ''))
        .toSet();
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    final android = RegExp(r'android:host="([^"]+)"').allMatches(manifest).map((m) => m.group(1)!).toSet();
    expect(ios, android);
    // kDeleteAccountUrl and every page meant for a browser live on hazri.me.
    expect(ios, isNot(contains('hazri.me')));
  });

  group('apple-app-site-association', () {
    final file = File('public/.well-known/apple-app-site-association');

    test('is JSON naming this app for every path', () {
      final j = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      final details = ((j['applinks']! as Map)['details']! as List).cast<Map<String, Object?>>();
      expect(details, hasLength(1));
      final ids = (details.single['appIDs']! as List).cast<String>();
      expect(ids, hasLength(1));
      // TEAMID.bundle: the Team ID is ten characters from the developer
      // account (docs/ios-release.md step 2) or the placeholder until then.
      expect(ids.single, matches(RegExp(r'^([A-Z0-9]{10}|APPLE_TEAM_ID)\.app\.hazri$')));
      final components = (details.single['components']! as List).cast<Map<String, Object?>>();
      expect(components.single['/'], '/*');
    });

    test('is served as JSON with no extension, and not ignored by the deploy', () {
      final config = jsonDecode(read('firebase.json')) as Map<String, dynamic>;
      final hosting = (config['hosting'] as List).cast<Map<String, dynamic>>().singleWhere((h) => h['target'] == 'public');
      final headers = (hosting['headers'] as List).cast<Map<String, dynamic>>();
      final aasa = headers.singleWhere((h) => h['source'] == '/.well-known/apple-app-site-association');
      expect((aasa['headers'] as List).cast<Map<String, dynamic>>().single, {'key': 'Content-Type', 'value': 'application/json'});
      // An iPhone downloads the AAC Sukhmani Sahib as MP4, Android the Ogg.
      String typeOf(String source) => ((headers.singleWhere((h) => h['source'] == source)['headers'] as List)
          .cast<Map<String, dynamic>>()
          .singleWhere((x) => x['key'] == 'Content-Type'))['value'] as String;
      expect(typeOf('/audio/*.ogg'), 'audio/ogg');
      expect(typeOf('/audio/*.m4a'), 'audio/mp4');
    });
  });

  test('the app icon is the launcher\'s mark, opaque, as the App Store requires', () {
    final contents = jsonDecode(read('ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json')) as Map;
    final marketing = (contents['images'] as List).cast<Map>().singleWhere((i) => i['idiom'] == 'ios-marketing');
    final png = File('ios/Runner/Assets.xcassets/AppIcon.appiconset/${marketing['filename']}').readAsBytesSync();
    // IHDR: width, height, then bit depth and colour type; 2 is RGB, no alpha.
    expect(png.sublist(16, 24), [0, 0, 4, 0, 0, 0, 4, 0]);
    expect(png[25], 2, reason: 'an App Store icon with an alpha channel is refused at upload');
  });

  test('the iPhone build swaps in the AAC recordings and checks the Firebase config', () {
    final yaml = read('codemagic.yaml');
    expect(yaml, contains('cp -R ios/audio/assets/. assets/'));
    expect(yaml, contains('rm -f assets/audio/*.ogg assets/live/*.ogg'));
    expect(yaml, contains('bundle_identifier: app.hazri'));
    expect(yaml, contains('submit_to_testflight: true'));
    // The same Flutter as the Android build.
    final flutter = RegExp(r"FLUTTER_VERSION: '([^']+)'").firstMatch(read('.github/workflows/build.yml'))!.group(1);
    expect(yaml, contains('flutter: $flutter'));
  });
}
