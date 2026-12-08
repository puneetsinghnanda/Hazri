import 'dart:convert';

import 'package:flutter/foundation.dart';

/// 23-live-captions.md LC7: how the words look, chosen on the admin website
/// from a fixed set.
enum LiveCaptionSize { small, medium, large }

enum LiveCaptionColour { white, saffron, gold }

enum LiveCaptionPlace { top, middle, bottom }

T _pick<T extends Enum>(List<T> values, Object? raw, T fallback) {
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return fallback;
}

@immutable
class LiveCaptionStyle {
  const LiveCaptionStyle({
    this.size = LiveCaptionSize.medium,
    this.colour = LiveCaptionColour.white,
    this.place = LiveCaptionPlace.middle,
    this.next = true,
    this.shade = false,
  });

  final LiveCaptionSize size;
  final LiveCaptionColour colour;
  final LiveCaptionPlace place;

  /// The next line shown faded under the current one.
  final bool next;

  /// A dark rounded band behind the words.
  final bool shade;

  /// Gurmukhi size in logical pixels (LC7: 20, 24, 30).
  double get fontSize => switch (size) {
        LiveCaptionSize.small => 20,
        LiveCaptionSize.medium => 24,
        LiveCaptionSize.large => 30,
      };

  /// ARGB, as the admin's preview draws them.
  int get argb => switch (colour) {
        LiveCaptionColour.white => 0xFFFFFFFF,
        LiveCaptionColour.saffron => 0xFFF2A24E,
        LiveCaptionColour.gold => 0xFFF2C27A,
      };

  /// Where the words' middle sits, as a share of the page's height.
  double get centreAt => switch (place) {
        LiveCaptionPlace.top => 0.36,
        LiveCaptionPlace.middle => 0.52,
        LiveCaptionPlace.bottom => 0.70,
      };

  factory LiveCaptionStyle.fromJson(Object? raw) {
    final j = raw is Map ? raw : const {};
    return LiveCaptionStyle(
      size: _pick(LiveCaptionSize.values, j['size'], LiveCaptionSize.medium),
      colour: _pick(LiveCaptionColour.values, j['colour'], LiveCaptionColour.white),
      place: _pick(LiveCaptionPlace.values, j['place'], LiveCaptionPlace.middle),
      next: j['next'] is bool ? j['next'] as bool : true,
      shade: j['shade'] is bool ? j['shade'] as bool : false,
    );
  }
}

/// A line and when it starts in the loop (LC2). An empty one is a pause.
@immutable
class LiveCaptionLine {
  const LiveCaptionLine(this.at, this.text);

  final Duration at;
  final String text;
}

/// A live recording's caption file, as the admin's Done wrote it (LC11).
@immutable
class LiveCaptions {
  const LiveCaptions({required this.version, required this.rev, required this.style, required this.lines});

  final int version;
  final int rev;
  final LiveCaptionStyle style;

  /// In order of their start.
  final List<LiveCaptionLine> lines;

  /// The file's text, or null when it is not a caption file this app reads
  /// (LC17: the page then shows no words).
  static LiveCaptions? parse(String text) {
    try {
      final j = jsonDecode(text);
      if (j is! Map || j['format'] != 1) return null;
      final version = j['version'];
      final rev = j['rev'];
      final raw = j['lines'];
      if (version is! int || rev is! int || raw is! List) return null;
      final lines = <LiveCaptionLine>[];
      for (final l in raw) {
        if (l is! Map) return null;
        final t = l['t'];
        final words = l['text'];
        if (t is! num || t < 0 || words is! String) return null;
        final at = Duration(microseconds: (t * 1000000).round());
        if (lines.isNotEmpty && at <= lines.last.at) return null;
        lines.add(LiveCaptionLine(at, words));
      }
      return LiveCaptions(version: version, rev: rev, style: LiveCaptionStyle.fromJson(j['style']), lines: lines);
    } on Object {
      return null;
    }
  }

  /// The line showing at [position]: the last that has started, or -1
  /// before the first (LC2).
  int indexAt(Duration position) {
    var lo = 0;
    var hi = lines.length - 1;
    var found = -1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (lines[mid].at <= position) {
        found = mid;
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return found;
  }
}

/// The caption file GET /live names beside a recording (LC11).
@immutable
class LiveCaptionsInfo {
  const LiveCaptionsInfo({required this.rev, required this.url, required this.size, required this.sha256});

  final int rev;
  final String url;
  final int size;
  final String sha256;

  static LiveCaptionsInfo? fromJson(Object? j) {
    if (j is! Map) return null;
    final rev = j['rev'];
    final url = j['url'];
    final size = j['size'];
    final sha = j['sha256'];
    if (rev is! int || url is! String || size is! int || size <= 0 || sha is! String) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return null;
    return LiveCaptionsInfo(rev: rev, url: url, size: size, sha256: sha.toLowerCase());
  }
}
