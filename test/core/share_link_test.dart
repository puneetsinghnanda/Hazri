import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/platform/share_targets.dart';
import 'package:hazri/features/quiz/ui/quiz_share.dart';
import 'package:hazri/features/vichar/domain/vichar.dart';
import 'package:hazri/features/vichar/ui/vichar_share.dart';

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

  for (final campaign in kShortLinkPaths.keys) {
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

  test('every share point carries a Play short link (owner, 2026-12-15)', () {
    expect(kShortLinkPaths.keys, containsAll(['vichar_card', 'event_card', 'saakhi', 'quiz', 'competition', 'library']));
    expect(kShortLinkPaths.values.toSet(), hasLength(kShortLinkPaths.length), reason: 'two campaigns share a path');
  });

  test('a Vichar sent as text ends with the /v link', () async {
    final l = await L.delegate.load(const Locale('en'));
    const v = Vichar(idx: 0, gurmukhi: 'line', meaningPa: 'pa', meaningEn: 'en');
    expect(vicharAsText(l, v, 'en'), endsWith('\nhttps://hazri.me/v'));
  });

  test('a shared quiz score carries /k, not the web.app quiz page', () {
    expect(quizShareLink(), 'https://hazri.me/k');
  });
}
