import 'package:flutter/foundation.dart';

/// What the Sangat tab shows while a part of the tour plays (22-noor §1).
enum NoorStage { discover, live, builtIn, mine, invite, group }

/// A stretch of a clip during which one widget is lit (22-noor §1). The
/// times were set by eye; a cue that is early or late is corrected here.
@immutable
class NoorCue {
  const NoorCue(this.from, this.to, this.spot);

  /// Seconds into the clip.
  final double from;
  final double to;

  /// The [NoorSpot] id lit while it lasts.
  final String spot;
}

@immutable
class NoorStep {
  const NoorStep({required this.clip, required this.stage, required this.cues, required this.face});

  /// The owner's number for the clip: S01, S02, S03, S05 ... (S04 and S09
  /// were made and not wanted).
  final String clip;
  final NoorStage stage;
  final List<NoorCue> cues;

  /// Where Noor's face is in the 540 x 960 clip at its start: the centre and
  /// the side of the square the bubble shows (NR12).
  final ({double x, double y, double side}) face;

  String get asset => 'assets/noor/sangat-s$clip.mp4';

  /// The cue lit at [seconds], or null.
  String? cueAt(double seconds) {
    for (final c in cues) {
      if (seconds >= c.from && seconds < c.to) return c.spot;
    }
    return null;
  }

  /// The face square at [seconds]: the clip's camera moves in over its first
  /// ten seconds, so the square widens with it and the face keeps its size.
  ({double x, double y, double side}) faceAt(double seconds) {
    final k = 1 + 0.28 * (seconds / 10).clamp(0.0, 1.0);
    return (x: face.x, y: face.y, side: face.side * k);
  }
}

/// The clips are 540 x 960.
const noorClipWidth = 540.0;
const noorClipHeight = 960.0;

const _face = (x: 270.0, y: 285.0, side: 230.0);

/// The Sangat tour, in order (22-noor §1, owner 2026-12-03).
const noorSangatTour = <NoorStep>[
  NoorStep(
    clip: '01',
    stage: NoorStage.discover,
    face: (x: 270, y: 318, side: 250),
    cues: [NoorCue(2.7, 7.9, 'tabs')],
  ),
  NoorStep(
    clip: '02',
    stage: NoorStage.discover,
    face: _face,
    cues: [NoorCue(1, 4, 'l1'), NoorCue(4, 7, 'l2'), NoorCue(7, 10.1, 'l3')],
  ),
  NoorStep(
    clip: '03',
    stage: NoorStage.live,
    face: _face,
    cues: [NoorCue(1, 5, 'count'), NoorCue(5, 10.1, 'from')],
  ),
  NoorStep(
    clip: '05',
    stage: NoorStage.builtIn,
    face: _face,
    cues: [NoorCue(1, 4, 'b1'), NoorCue(4, 6.5, 'b2'), NoorCue(6.5, 8.5, 'b3'), NoorCue(8.5, 10.1, 'join')],
  ),
  NoorStep(
    clip: '06',
    stage: NoorStage.mine,
    face: _face,
    cues: [NoorCue(1, 5, 'create'), NoorCue(5, 10.1, 'ex')],
  ),
  NoorStep(
    clip: '07',
    stage: NoorStage.invite,
    face: _face,
    cues: [NoorCue(1, 3.5, 'lang'), NoorCue(3.5, 6.5, 'wa'), NoorCue(6.5, 8.5, 'msg'), NoorCue(8.5, 10.1, 'code')],
  ),
  NoorStep(
    clip: '08',
    stage: NoorStage.group,
    face: _face,
    cues: [NoorCue(1.5, 4, 'ring'), NoorCue(4, 8.5, 'globe'), NoorCue(8.5, 10.1, 'figs')],
  ),
];
