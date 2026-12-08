import 'dart:convert';

import 'package:flutter/foundation.dart';

/// 23-live-captions.md LC7: how the words look, chosen on the admin website
/// from a fixed set.
enum LiveCaptionSize { small, medium, large, xlarge }

enum LiveCaptionColour { white, cream, saffron, gold, sky }

/// Noto Serif Gurmukhi, or the rounded Baloo Paaji 2.
enum LiveCaptionFont { serif, rounded }

enum LiveCaptionWeight { regular, bold }

/// How a new line arrives: fading in, rising into place, with a light that
/// passes along it as it is said, or at once.
enum LiveCaptionEffect { fade, rise, sweep, none }

/// What sits behind the words.
enum LiveCaptionBand { none, dark, light }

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
    this.font = LiveCaptionFont.serif,
    this.weight = LiveCaptionWeight.regular,
    this.effect = LiveCaptionEffect.fade,
    this.band = LiveCaptionBand.none,
    this.place = LiveCaptionPlace.middle,
    this.next = true,
    this.glow = false,
  });

  final LiveCaptionSize size;
  final LiveCaptionColour colour;
  final LiveCaptionFont font;
  final LiveCaptionWeight weight;
  final LiveCaptionEffect effect;
  final LiveCaptionBand band;
  final LiveCaptionPlace place;

  /// The next line shown faded under the current one.
  final bool next;

  /// A soft light of the words' own colour round the letters.
  final bool glow;

  /// Gurmukhi size in logical pixels (LC7: 20, 24, 30, 36).
  double get fontSize => switch (size) {
        LiveCaptionSize.small => 20,
        LiveCaptionSize.medium => 24,
        LiveCaptionSize.large => 30,
        LiveCaptionSize.xlarge => 36,
      };

  /// ARGB, as the admin's preview draws them.
  int get argb => switch (colour) {
        LiveCaptionColour.white => 0xFFFFFFFF,
        LiveCaptionColour.cream => 0xFFFFF3D6,
        LiveCaptionColour.saffron => 0xFFF2A24E,
        LiveCaptionColour.gold => 0xFFF2C27A,
        LiveCaptionColour.sky => 0xFFBFE0FF,
      };

  String get fontFamily => switch (font) {
        LiveCaptionFont.serif => 'NotoSerifGurmukhi',
        LiveCaptionFont.rounded => 'BalooPaaji2',
      };

  int get fontWeight => weight == LiveCaptionWeight.bold ? 700 : 500;

  /// Where the words' middle sits, as a share of the page's height.
  double get centreAt => switch (place) {
        LiveCaptionPlace.top => 0.36,
        LiveCaptionPlace.middle => 0.52,
        LiveCaptionPlace.bottom => 0.66,
      };

  factory LiveCaptionStyle.fromJson(Object? raw) {
    final j = raw is Map ? raw : const {};
    return LiveCaptionStyle(
      size: _pick(LiveCaptionSize.values, j['size'], LiveCaptionSize.medium),
      colour: _pick(LiveCaptionColour.values, j['colour'], LiveCaptionColour.white),
      font: _pick(LiveCaptionFont.values, j['font'], LiveCaptionFont.serif),
      weight: _pick(LiveCaptionWeight.values, j['weight'], LiveCaptionWeight.regular),
      effect: _pick(LiveCaptionEffect.values, j['effect'], LiveCaptionEffect.fade),
      band: _pick(LiveCaptionBand.values, j['band'], LiveCaptionBand.none),
      place: _pick(LiveCaptionPlace.values, j['place'], LiveCaptionPlace.middle),
      next: j['next'] is bool ? j['next'] as bool : true,
      glow: j['glow'] is bool ? j['glow'] as bool : false,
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

  /// How far through line [index] [position] is, 0 to 1: up to the next
  /// line's start, or the loop's end [length] for the last (LC7's sweep).
  double progressAt(int index, Duration position, Duration length) {
    if (index < 0 || index >= lines.length) return 0;
    final from = lines[index].at;
    final to = index + 1 < lines.length ? lines[index + 1].at : length;
    final span = (to - from).inMicroseconds;
    if (span <= 0) return 1;
    return ((position - from).inMicroseconds / span).clamp(0.0, 1.0);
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
