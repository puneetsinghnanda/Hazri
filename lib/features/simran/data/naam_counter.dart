import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_controller.dart';
import '../../../core/time/clock.dart';

/// Today's count of Waheguru, tapped on the Simran tab's counter sheet
/// (`07-simran.md` §4.7, NC1-NC10; owner, 2026-12-13, option C).
@immutable
class NaamCount {
  const NaamCount({required this.day, required this.count});

  /// The local date the count belongs to (`localDateKey`).
  final String day;

  /// How many times Waheguru was tapped that day.
  final int count;

  /// NC4: a mala is 108.
  static const malaSize = 108;

  /// Whole malas finished.
  int get malas => count ~/ malaSize;

  /// Beads into the mala now being counted, 0-107.
  int get bead => count % malaSize;

  /// The mala now being counted, from 1.
  int get mala => malas + 1;

  Map<String, Object> toJson() => {'day': day, 'count': count};

  @override
  bool operator ==(Object other) =>
      other is NaamCount && other.day == day && other.count == count;

  @override
  int get hashCode => Object.hash(day, count);

  @override
  String toString() => 'NaamCount($day, $count)';
}

/// What a tap did, so the sheet knows which pulse to give (NC6).
enum NaamTap {
  /// Counted one.
  counted,

  /// Counted one and finished a mala.
  mala,

  /// Too soon after the last one, so not counted (NC5).
  ignored,
}

/// Holds today's count, kept under `naam_count_v1` on every change so
/// nothing waits for a Save (NC2). Never sent anywhere (NC10).
class NaamCounter extends Notifier<NaamCount> {
  static const key = 'naam_count_v1';

  /// NC5: two taps closer than this are one tap that bounced.
  static const minGap = Duration(milliseconds: 120);

  DateTime? _lastTap;

  Clock get _clock => ref.read(clockProvider);

  String get _today => localDateKey(_clock.now());

  @override
  NaamCount build() => _read();

  NaamCount _read() {
    final today = _today;
    final raw = ref.read(sharedPreferencesProvider).getString(key);
    if (raw != null) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        final day = json['day'] as String;
        final count = (json['count'] as num).toInt();
        // NC3: a count from another day is not today's.
        if (day == today && count >= 0) return NaamCount(day: day, count: count);
      } catch (e) {
        debugPrint('Hazri: naam count unreadable, starting at 0 ($e)');
      }
    }
    return NaamCount(day: today, count: 0);
  }

  /// The count as it stands now, starting again at 0 if the day has turned
  /// while the sheet was open (NC3).
  NaamCount refresh() {
    if (state.day != _today) state = NaamCount(day: _today, count: 0);
    return state;
  }

  void _write(NaamCount next) {
    state = next;
    ref.read(sharedPreferencesProvider).setString(key, jsonEncode(next.toJson()));
  }

  /// One Waheguru (NC1). Taps inside [minGap] of the last are ignored (NC5).
  NaamTap add() {
    final now = _clock.now();
    final last = _lastTap;
    if (last != null && now.difference(last).abs() < minGap) return NaamTap.ignored;
    _lastTap = now;
    final current = refresh();
    final next = NaamCount(day: current.day, count: current.count + 1);
    _write(next);
    return next.bead == 0 ? NaamTap.mala : NaamTap.counted;
  }

  /// Takes the last one back (NC7). Never below 0.
  void takeBack() {
    final current = refresh();
    if (current.count == 0) return;
    _write(NaamCount(day: current.day, count: current.count - 1));
  }

  /// Back to 0 for today, after the person confirms (NC8).
  void reset() => _write(NaamCount(day: _today, count: 0));
}

final naamCounterProvider =
    NotifierProvider<NaamCounter, NaamCount>(NaamCounter.new);

/// NC6: whether each tap vibrates; on unless the person turns it off.
class NaamHaptics extends Notifier<bool> {
  static const key = 'naam_haptics_v1';

  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(key) ?? true;

  void toggle() {
    state = !state;
    ref.read(sharedPreferencesProvider).setBool(key, state);
  }
}

final naamHapticsProvider = NotifierProvider<NaamHaptics, bool>(NaamHaptics.new);
