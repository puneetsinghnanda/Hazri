import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/api_exception.dart';
import '../../../core/db/content_repository.dart';
import '../../../core/settings/settings_controller.dart';
import '../../profile/data/profile_controller.dart';
import '../domain/simran_presence.dart';

/// Attendance and the globe (07-simran §4.2, §4.3).
class PresenceService {
  PresenceService(this._ref);

  final Ref _ref;
  static const kAttendance = 'presence_attendance_v1';
  static const kSnapshot = 'presence_snapshot_v1';

  /// When today's mark succeeded, by the phone's clock (CT1): until a
  /// snapshot built after it arrives, the globe still has you under Here
  /// today.
  static const kAttendanceAt = 'presence_attendance_at_v1';

  bool _calling = false;

  /// AT1–AT4: once per IST day, only with a profile, fire and forget. The
  /// flag is set only on success, so a failure is retried at the next start
  /// or resume.
  Future<void> markAttendance() async {
    if (_ref.read(profileControllerProvider) is! ProfileLoaded) return;
    final prefs = _ref.read(sharedPreferencesProvider);
    final today = istDay();
    if (prefs.getString(kAttendance) == today || _calling) return;
    _calling = true;
    try {
      await _ref.read(apiClientProvider).post('/presence/attendance', const <String, Object?>{});
      await prefs.setString(kAttendanceAt, DateTime.now().toUtc().toIso8601String());
      await prefs.setString(kAttendance, today);
      _ref.invalidate(markedTodayProvider);
    } on ApiException catch (e) {
      debugPrint('Hazri: attendance refused ($e)');
    } on NetworkException {
      // Retried at the next start or resume.
    } finally {
      _calling = false;
    }
  }

  /// GB1: the shared snapshot; the copy on the phone is kept for next time
  /// (GB3). Throws on failure so the caller keeps what it had.
  Future<GlobeSnapshot> fetchGlobe() async {
    final j = await _ref.read(apiClientProvider).get('/presence/globe');
    await _ref.read(sharedPreferencesProvider).setString(kSnapshot, jsonEncode(j));
    return GlobeSnapshot.fromJson(j);
  }

  GlobeSnapshot? savedGlobe() {
    final raw = _ref.read(sharedPreferencesProvider).getString(kSnapshot);
    if (raw == null) return null;
    try {
      return GlobeSnapshot.fromJson(jsonDecode(raw) as Map<String, Object?>);
    } on Object {
      return null;
    }
  }
}

final presenceServiceProvider = Provider<PresenceService>(PresenceService.new);

/// Whether this install's attendance is marked for today's IST day.
final markedTodayProvider = Provider<bool>(
  (ref) => ref.watch(sharedPreferencesProvider).getString(PresenceService.kAttendance) == istDay(),
);

/// When today's mark was made, or null for a mark kept before the time was.
final markedAtProvider = Provider<DateTime?>((ref) {
  ref.watch(markedTodayProvider);
  return DateTime.tryParse(
      ref.read(sharedPreferencesProvider).getString(PresenceService.kAttendanceAt) ?? '');
});

/// The globe as the screen draws it: the last snapshot, when it was fetched
/// or saved, and whether the last fetch failed (GB3).
@immutable
class GlobeState {
  const GlobeState({this.snapshot, this.fetchedAt, this.failing = false});

  final GlobeSnapshot? snapshot;
  final DateTime? fetchedAt;
  final bool failing;
}

class GlobeController extends Notifier<GlobeState> {
  @override
  GlobeState build() {
    final saved = ref.read(presenceServiceProvider).savedGlobe();
    return GlobeState(snapshot: saved, fetchedAt: saved?.builtAt);
  }

  Future<void> refresh() async {
    try {
      final s = await ref.read(presenceServiceProvider).fetchGlobe();
      state = GlobeState(snapshot: s, fetchedAt: DateTime.now());
    } on Object catch (e) {
      debugPrint('Hazri: globe not fetched ($e)');
      state = GlobeState(snapshot: state.snapshot, fetchedAt: state.fetchedAt, failing: true);
    }
  }
}

final globeProvider = NotifierProvider<GlobeController, GlobeState>(GlobeController.new);

/// City positions from `content.db`, by id: the 92, and any other city a
/// globe has asked for ([CityCache.want]).
final cityPositionsProvider = Provider<Map<String, ({double lat, double lon})>>((ref) {
  final rows = ref.watch(cityCacheProvider);
  return {for (final c in rows.values) c.id: (lat: c.lat, lon: c.lon)};
});

/// What the painter draws: the dots (§2.1, SZ1), their threads and arcs (DR6
/// to DR8) and the live total that matches them (CT2), recomputed only when
/// the snapshot, the profile or the mark change.
@immutable
class GlobeDrawing {
  const GlobeDrawing({
    required this.dots,
    required this.threads,
    required this.arcs,
    required this.liveTotal,
    required this.hereTotal,
    this.youLive = false,
  });

  final List<GlobeDot> dots;

  /// Your attendance is marked today, so you count as live (TT2).
  final bool youLive;
  final List<GlobeThread> threads;
  final List<List<double>> arcs;
  final int liveTotal;

  /// CT3: the blue dots added up.
  final int hereTotal;
}

final globeDrawingProvider = Provider<GlobeDrawing>((ref) {
  final snapshot = ref.watch(globeProvider.select((g) => g.snapshot)) ?? GlobeSnapshot.empty;
  final marked = ref.watch(markedTodayProvider) && snapshot.day == istDay();
  final yourCity = ref.watch(profileProvider.select((p) => p?.cityId));
  // A city beyond the 92 is read when the snapshot first names it (01-accounts §5.2).
  ref.read(cityCacheProvider.notifier).want([...snapshot.cities.keys, ?yourCity]);
  final countedLive = yourCity != null &&
      snapshotCountsYou(snapshot, marked: marked, markedAt: ref.watch(markedAtProvider));
  final dots = globeDots(
    snapshot,
    ref.watch(cityPositionsProvider),
    yourCityId: yourCity,
    countedLive: countedLive,
  );
  final threads = globeThreads(dots);
  return GlobeDrawing(
    dots: dots,
    threads: threads,
    arcs: globeArcs(dots, threads),
    liveTotal: globeLiveTotal(snapshot, marked: yourCity != null && marked, countedLive: countedLive),
    hereTotal: globeHereTotal(snapshot, hasCity: yourCity != null, countedLive: countedLive),
    youLive: yourCity != null && marked,
  );
});

/// City names by id, in the app's language, for the tap on a dot (TT1).
final cityNamesProvider = Provider.family<Map<String, String>, String>((ref, lang) {
  final rows = ref.watch(cityCacheProvider).values;
  return {
    for (final c in rows)
      c.id: switch (lang) {
        'pa' => c.namePa.isNotEmpty ? c.namePa : c.nameEn,
        'hi' => c.nameHi.isNotEmpty ? c.nameHi : c.nameEn,
        _ => c.nameEn,
      },
  };
});
