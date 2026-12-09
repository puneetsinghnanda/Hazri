import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while anything still asks for it, and lets it sleep
/// once the last one lets go.
///
/// Several parts of the app want the screen on at once: a sitting, the bani
/// reader's Keep screen on, a saakhi's narration, a live group playing
/// (owner, 2026-12-08). Each holds it under its own name, so one letting go
/// (a sitting ending inside a live page) does not switch the screen off
/// under another that is still playing.
class ScreenAwake {
  ScreenAwake._();

  static final ScreenAwake instance = ScreenAwake._();

  /// What actually switches the screen lock. Replaced in tests.
  @visibleForTesting
  static Future<void> Function(bool on) apply = (on) => WakelockPlus.toggle(enable: on);

  final Set<String> _holders = {};
  bool _on = false;

  /// Who is holding the screen on now.
  Set<String> get holders => Set.unmodifiable(_holders);

  /// Whether the screen is being kept on.
  bool get isOn => _on;

  /// Holds the screen on under [who] when [on], lets go when not. Safe to
  /// call on every build: the platform is told only when the answer changes.
  void set(String who, bool on) {
    if (on) {
      _holders.add(who);
    } else {
      _holders.remove(who);
    }
    final want = _holders.isNotEmpty;
    if (want == _on) return;
    _on = want;
    unawaited(apply(want).catchError((Object e) {
      debugPrint('Hazri: screen lock not changed ($e)');
    }));
  }

  void hold(String who) => set(who, true);

  void release(String who) => set(who, false);

  @visibleForTesting
  void reset() {
    _holders.clear();
    _on = false;
  }
}
