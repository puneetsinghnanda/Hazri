import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/platform/share_targets.dart';

/// VC15 (owner, 2026-12-02): a shared card carries a short hazri.me link,
/// and Firebase Hosting turns it into Play's listing with the campaign. The
/// two halves live in different files, Dart and `firebase.json`, and a link
/// whose redirect is missing answers the website's 404 page with nothing to
/// say it is broken; so each short path is held against its redirect here.
void main() {
  final hosting = ((jsonDecode(File('firebase.json').readAsStringSync()) as Map<String, dynamic>)['hosting']
          as List<dynamic>)
      .cast<Map<String, dynamic>>()
      .singleWhere((h) => h['target'] == 'public');
  final redirects = (hosting['redirects'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();

  for (final campaign in ['vichar_card', 'event_card']) {
    test('$campaign: a short hazri.me link that Hosting sends to Play', () {
      final link = playShareLink(campaign);
      expect(link.length, lessThan(25), reason: link);
      final uri = Uri.parse(link);
      // Not kSiteBase: its every path is an App Link and would open Hazri.
      expect(uri.host, 'hazri.me');
      final r = redirects.where((r) => r['source'] == uri.path).toList();
      expect(r, hasLength(1), reason: 'no redirect for ${uri.path} in firebase.json');
      expect(r.single['destination'], playShareTarget(campaign));
      expect(r.single['type'], 302);
      // A file or folder of that name in public/ would be served instead.
      expect(FileSystemEntity.typeSync('public${uri.path}'), FileSystemEntityType.notFound);
    });
  }
}
