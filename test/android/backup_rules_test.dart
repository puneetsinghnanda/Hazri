import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// What Android's own backup may carry across a reinstall (PRD 1.9,
/// ARCHITECTURE §2.5, 01-accounts §8.3 R12).
///
/// Only Hazri's own settings file and `user.db`. Never Firebase's files: they
/// hold the install's anonymous sign-in, and restoring one made a reinstalled
/// phone start as the old install (2026-12-01: setup skipped, a profile made,
/// then "No profile found"). Each install signs in as itself.
void main() {
  const files = [
    'android/app/src/main/res/xml/data_extraction_rules.xml',
    'android/app/src/main/res/xml/full_backup_content.xml',
  ];

  for (final path in files) {
    group(path, () {
      final xml = File(path).readAsStringSync().replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
      final includes = RegExp(r'<include\s+domain="([^"]+)"\s+path="([^"]+)"\s*/>').allMatches(xml).toList();

      test('backs up only the settings file of shared preferences', () {
        final prefs = includes.where((m) => m.group(1) == 'sharedpref').map((m) => m.group(2)).toList();
        expect(prefs, isNotEmpty);
        expect(prefs, everyElement('FlutterSharedPreferences.xml'),
            reason: 'a whole-folder include also restores Firebase\'s sign-in');
      });

      test('still backs up user.db', () {
        expect(includes.any((m) => m.group(1) == 'root' && m.group(2) == 'app_flutter'), isTrue);
      });

      test('includes nothing of Firebase\'s', () {
        expect(xml.toLowerCase(), isNot(contains('firebase')));
        expect(includes.map((m) => m.group(1)), everyElement(isIn(['root', 'sharedpref'])));
      });
    });
  }
}
