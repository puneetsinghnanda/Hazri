import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/user_repository.dart';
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

/// Holds today's count. Every change is written to `user.db` at once
/// (`naam_counts`), so nothing waits for a Save (NC2). With a profile it goes
/// to the server only in the weekly backup (NC10).
class NaamCounter extends Notifier<NaamCount> {
  /// NC5: two taps closer than this are one tap that bounced.
  static const minGap = Duration(milliseconds: 120);

  DateTime? _lastTap;

  /// Taps made before today's row was read, added to it when it arrives.
  int _early = 0;
  bool _loaded = false;

  Clock get _clock => ref.read(clockProvider);
  UserRepository get _repo => ref.read(userRepositoryProvider);

  String get _today => localDateKey(_clock.now());

  @override
  NaamCount build() {
    final day = _today;
    _loaded = false;
    _early = 0;
    unawaited(_load(day));
    return NaamCount(day: day, count: 0);
  }

  Future<void> _load(String day) async {
    int stored;
    try {
      stored = await _repo.naamCountOn(day);
    } catch (e) {
      debugPrint('Hazri: naam count not read ($e)');
      stored = 0;
    }
    if (state.day != day) return;
    _loaded = true;
    if (_early != 0) {
      _write(NaamCount(day: day, count: math.max(0, stored + _early)));
      _early = 0;
    } else {
      state = NaamCount(day: day, count: stored);
    }
  }

  /// The count as it stands now, starting again at 0 if the day has turned
  /// while the sheet was open (NC3).
  NaamCount refresh() {
    final today = _today;
    if (state.day != today) {
      _early = 0;
      _loaded = true; // a new day has no row yet
      state = NaamCount(day: today, count: 0);
    }
    return state;
  }

  void _write(NaamCount next) {
    state = next;
    if (!_loaded) return;
    unawaited(_repo.setNaamCount(next.day, next.count).catchError((Object e) {
      debugPrint('Hazri: naam count not saved ($e)');
    }));
  }

  void _step(int by) {
    final current = refresh();
    if (!_loaded) _early += by;
    _write(NaamCount(day: current.day, count: math.max(0, current.count + by)));
  }

  /// One Waheguru (NC1). Taps inside [minGap] of the last are ignored (NC5).
  NaamTap add() {
    final now = _clock.now();
    final last = _lastTap;
    if (last != null && now.difference(last).abs() < minGap) return NaamTap.ignored;
    _lastTap = now;
    _step(1);
    return state.bead == 0 ? NaamTap.mala : NaamTap.counted;
  }

  /// Takes the last one back (NC7). Never below 0.
  void takeBack() {
    if (refresh().count == 0) return;
    _step(-1);
  }

  /// Back to 0 for today, after the person confirms (NC8).
  void reset() {
    final current = refresh();
    if (!_loaded) _early = -current.count;
    _write(NaamCount(day: current.day, count: 0));
  }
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

/// NC12: one day of the week shown on the Week tab.
typedef NaamDay = ({String day, int count});

/// NC12: Monday to Sunday of the week holding today, oldest first, and the
/// count of each day (0 for a day with no row). Read again after each change.
final naamWeekProvider = StreamProvider<List<NaamDay>>((ref) async* {
  final repo = ref.watch(userRepositoryProvider);
  final clock = ref.watch(clockProvider);
  Future<List<NaamDay>> read() async {
    final today = clock.today();
    final monday = today.subtract(Duration(days: today.weekday - DateTime.monday));
    final days = [for (var i = 0; i < 7; i++) localDateKey(monday.add(Duration(days: i)))];
    final counts = await repo.naamCountsBetween(days.first, days.last);
    return [for (final d in days) (day: d, count: counts[d] ?? 0)];
  }

  yield await read();
  await for (final _ in repo.naamChanged) {
    yield await read();
  }
});

/// NC13: every Waheguru counted on this phone, all days together.
final naamTotalProvider = StreamProvider<int>((ref) async* {
  final repo = ref.watch(userRepositoryProvider);
  yield await repo.naamTotal();
  await for (final _ in repo.naamChanged) {
    yield await repo.naamTotal();
  }
});

/// NC14: one day's count for the Diary's day screen, by `localDateKey`.
final naamOnDayProvider = StreamProvider.family<int, String>((ref, day) async* {
  final repo = ref.watch(userRepositoryProvider);
  yield await repo.naamCountOn(day);
  await for (final _ in repo.naamChanged) {
    yield await repo.naamCountOn(day);
  }
});
