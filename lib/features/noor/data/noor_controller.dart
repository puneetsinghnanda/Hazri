import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_controller.dart';
import '../domain/noor_tour.dart';
import 'noor_player.dart';

/// Where the tour is: [index] is the part playing (null when there is no
/// tour), [cue] the widget lit (22-noor §1).
@immutable
class NoorTourState {
  const NoorTourState({this.index, this.paused = false, this.cue});

  final int? index;
  final bool paused;
  final String? cue;

  bool get running => index != null;
  NoorStep? get step => index == null ? null : noorSangatTour[index!];
}

final noorTourProvider = NotifierProvider<NoorTourController, NoorTourState>(NoorTourController.new);

/// 22-noor NR1-NR11: plays the Sangat tour part by part.
class NoorTourController extends Notifier<NoorTourState> {
  /// NR1: set when the tour first starts, on the phone only.
  static const kSeen = 'noor_sangat_seen_v1';

  NoorPlayer? _player;

  /// Bumped by every move, so an open that finishes late does not act.
  int _turn = 0;

  @override
  NoorTourState build() {
    ref.onDispose(() => unawaited(_player?.dispose()));
    return const NoorTourState();
  }

  NoorPlayer? get player => _player;

  bool get seen => ref.read(sharedPreferencesProvider).getBool(kSeen) ?? false;

  /// NR1, NR3: the whole tour from part 1.
  Future<void> start() async {
    if (state.running) return;
    await ref.read(sharedPreferencesProvider).setBool(kSeen, true);
    final p = ref.read(noorPlayerFactoryProvider)();
    _player = p;
    p.onEnded = next;
    p.position.addListener(_tick);
    await _go(0);
  }

  Future<void> _go(int i) async {
    final turn = ++_turn;
    final p = _player;
    if (p == null) return;
    if (i >= noorSangatTour.length) return close();
    state = NoorTourState(index: i);
    final ok = await p.open(noorSangatTour[i].asset);
    if (turn != _turn) return;
    if (!ok) {
      // NR-9: a part that cannot be opened is passed over quietly.
      debugPrint('Hazri: Noor passed over part ${i + 1}');
      return _go(i + 1);
    }
    if (i + 1 < noorSangatTour.length) unawaited(p.preload(noorSangatTour[i + 1].asset));
  }

  void _tick() {
    final step = state.step;
    final p = _player;
    if (step == null || p == null) return;
    final cue = step.cueAt(p.position.value.inMilliseconds / 1000);
    if (cue != state.cue) state = NoorTourState(index: state.index, paused: state.paused, cue: cue);
  }

  /// NR10: Pause and Play.
  Future<void> pause() async {
    if (!state.running || state.paused) return;
    state = NoorTourState(index: state.index, paused: true, cue: state.cue);
    await _player?.pause();
  }

  Future<void> resume() async {
    if (!state.running || !state.paused) return;
    state = NoorTourState(index: state.index, cue: state.cue);
    await _player?.play();
  }

  /// NR10: Skip, and the end of a clip.
  Future<void> next() async {
    final i = state.index;
    if (i == null) return;
    await _go(i + 1);
  }

  /// NR10, NR11: × and leaving the tab.
  Future<void> close() async {
    _turn++;
    final p = _player;
    _player = null;
    state = const NoorTourState();
    if (p != null) {
      p.position.removeListener(_tick);
      await p.dispose();
    }
  }

  /// The share of the whole tour heard so far, for the ring (NR10).
  double progress() {
    final i = state.index;
    final p = _player;
    if (i == null || p == null) return 0;
    final ms = p.duration.inMilliseconds;
    final part = ms <= 0 ? 0.0 : (p.position.value.inMilliseconds / ms).clamp(0.0, 1.0);
    return (i + part) / noorSangatTour.length;
  }
}
