import 'package:flutter/foundation.dart';

/// One recitation queued for playback.
@immutable
class PaathTrack {
  const PaathTrack({
    required this.baniId,
    required this.slug,
    required this.title,
    required this.nativeTitle,
    required this.assetPath,
    required this.duration,
    required this.route,
    this.subtitle,
  });

  final String baniId;
  final String slug;
  final String title;
  final String nativeTitle;

  /// The bundled asset key, e.g. `assets/audio/japji-sahib.ogg`, or the
  /// absolute path of a downloaded recitation kept on the phone.
  final String assetPath;
  final Duration duration;

  /// Where the mini player goes when tapped. Usually the reader for this bani,
  /// but Naam Simran has no reader and belongs on its own screen.
  final String route;

  /// The line under the bani's name in the notification and on the lock
  /// screen while nothing is being recited yet: "Morning Nitnem · 1 of 5"
  /// when it is one of a queue, else the Gurmukhi name (design 18).
  final String? subtitle;
}

/// The commands the app issues to whatever is playing the paath.
///
/// The media session implements this; tests substitute a fake. Keeping the
/// surface this small is what makes "pressing play actually starts the
/// recitation" something a test can assert without an audio device.
abstract interface class PaathPlayer {
  /// The slug of the bani currently loaded, or null when nothing is.
  String? get currentSlug;

  /// True when a track is loaded and ready to play. A player with no source
  /// accepts `play()` and does nothing, which is the failure this exists to
  /// make visible.
  bool get isLoaded;

  bool get isPlaying;

  int get queueLength;

  /// The playhead. Available synchronously so it can be read during dispose,
  /// where provider access is no longer allowed.
  Duration get position;

  Future<void> setQueue(List<PaathTrack> tracks, {int startIndex, Duration? at});

  /// Loads [track] alone, looped without a gap and parked at [at], for a
  /// live group (15-live-sangat LS6). A loop is never reported complete.
  Future<void> setLoop(PaathTrack track, {required Duration at});

  /// True while what is loaded is a live group's loop.
  bool get isLooping;

  /// True when the loaded recitation has played to its end and is parked
  /// there (06-nitnem RS3): opening that bani again starts it from 0:00.
  bool get isFinished;

  /// Starts playback and returns once it has started, not when it ends.
  Future<void> play();

  Future<void> pause();

  /// Ends the paath and clears the media session, which is what the mini
  /// player's close button does.
  Future<void> stop();

  Future<void> seek(Duration position);

  Future<void> setSpeed(double speed);

  /// 0 to 1; a live group's recording fades out before a new one starts
  /// (21-live-audio LA5).
  Future<void> setVolume(double volume);
}
