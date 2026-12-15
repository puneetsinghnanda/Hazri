import 'dart:io';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/share_targets.dart';
import '../domain/vichar.dart';

/// The plain-text form, which As text on Make a card sends (16-sharing.md
/// VC1, PRD 4.15): the line, its meaning, where it is from, and Play's short
/// link (owner, 2026-12-15).
String vicharAsText(L l, Vichar v, String language) {
  final buffer = StringBuffer()
    ..writeln(v.gurmukhi)
    ..writeln()
    ..writeln(v.meaningIn(language));
  if (language != 'en' && v.hasEnglish) buffer.writeln(v.meaningEn);
  buffer
    ..writeln()
    ..writeln('— ${l.vicharSource}')
    ..writeln(l.shareCardFooter)
    ..write(playShareLink('vichar_card'));
  return buffer.toString();
}

/// Writes the card under a name of its own and removes the earlier ones.
///
/// It was always `vichar.png`, and Android's share sheet keeps the preview it
/// made for a name: a phone that had shared the first, dark card went on
/// previewing that one while the cream card went out (2026-10-10). A new
/// name every time means the preview is drawn from the file being sent.
Future<File> writeShareImage(Directory dir, List<int> png, DateTime now) async {
  for (final old in dir.listSync().whereType<File>()) {
    final name = old.uri.pathSegments.last;
    if (name.startsWith('vichar') && name.endsWith('.png')) {
      try {
        old.deleteSync();
      } on FileSystemException {
        // Still open in another app; the next share tries again.
      }
    }
  }
  return File.fromUri(Uri.file('${dir.path}/vichar-${now.millisecondsSinceEpoch}.png')).writeAsBytes(png, flush: true);
}
