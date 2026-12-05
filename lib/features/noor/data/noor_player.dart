import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';

/// Plays Noor's clips (22-noor). Behind an interface (CLAUDE.md rule 6), so
/// the tour is tested with [FakeNoorPlayer]-style fakes and the video plugin
/// runs only on a phone.
abstract class NoorPlayer {
  /// Opens [asset] and plays it from the start; false if it cannot be opened.
  Future<bool> open(String asset);

  /// Readies [asset] so the next [open] of it starts without a gap.
  Future<void> preload(String asset);

  Future<void> play();
  Future<void> pause();

  /// Where the clip is, and how long it is.
  ValueListenable<Duration> get position;
  Duration get duration;

  /// Called once each time a clip plays to its end.
  set onEnded(VoidCallback? callback);

  /// The picture, at the clip's own 540 x 960.
  Widget view();

  Future<void> dispose();
}

/// A new player for each tour.
final noorPlayerFactoryProvider = Provider<NoorPlayer Function()>((ref) => VideoNoorPlayer.new);

/// [NoorPlayer] on `video_player` (ExoPlayer on Android). Two controllers:
/// the one playing and the next part, readied while this one plays.
class VideoNoorPlayer implements NoorPlayer {
  VideoPlayerController? _now;
  VideoPlayerController? _next;
  String? _nextAsset;
  bool _ended = false;
  VoidCallback? _onEnded;
  final _position = ValueNotifier(Duration.zero);
  final _showing = ValueNotifier<VideoPlayerController?>(null);

  @override
  set onEnded(VoidCallback? callback) => _onEnded = callback;

  @override
  ValueListenable<Duration> get position => _position;

  @override
  Duration get duration => _now?.value.duration ?? Duration.zero;

  void _tick() {
    final c = _now;
    if (c == null) return;
    _position.value = c.value.position;
    if (!_ended && c.value.isCompleted) {
      _ended = true;
      _onEnded?.call();
    }
  }

  @override
  Future<void> preload(String asset) async {
    if (_nextAsset == asset) return;
    final old = _next;
    _next = null;
    _nextAsset = asset;
    await old?.dispose();
    final c = VideoPlayerController.asset(asset);
    _next = c;
    try {
      await c.initialize();
    } on Object catch (e) {
      debugPrint('Hazri: Noor could not ready $asset ($e)');
      if (_next == c) {
        _next = null;
        _nextAsset = null;
      }
      await c.dispose();
    }
  }

  @override
  Future<bool> open(String asset) async {
    VideoPlayerController c;
    if (_nextAsset == asset && _next != null) {
      c = _next!;
      _next = null;
      _nextAsset = null;
    } else {
      c = VideoPlayerController.asset(asset);
    }
    try {
      if (!c.value.isInitialized) await c.initialize();
    } on Object catch (e) {
      debugPrint('Hazri: Noor could not open $asset ($e)');
      await c.dispose();
      return false;
    }
    final old = _now;
    old?.removeListener(_tick);
    _now = c;
    _ended = false;
    _position.value = Duration.zero;
    c.addListener(_tick);
    await c.play();
    _showing.value = c;
    await old?.dispose();
    return true;
  }

  @override
  Future<void> play() async => _now?.play();

  @override
  Future<void> pause() async => _now?.pause();

  @override
  Widget view() => ValueListenableBuilder<VideoPlayerController?>(
    valueListenable: _showing,
    builder: (context, c, _) => c == null ? const SizedBox.expand() : VideoPlayer(c),
  );

  @override
  Future<void> dispose() async {
    _onEnded = null;
    _now?.removeListener(_tick);
    final now = _now;
    final next = _next;
    _now = null;
    _next = null;
    _showing.value = null;
    await now?.dispose();
    await next?.dispose();
  }
}
