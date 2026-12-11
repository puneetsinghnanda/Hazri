import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/api_exception.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/time/clock.dart';
import '../../profile/data/profile_controller.dart';
import '../../reminders/data/reminders_controller.dart';
import '../domain/competition.dart';

/// The competition's calls (ARCHITECTURE §6.7a). The schedule is read with
/// the anonymous sign-in by every install; anyone plays, the boards need a profile (QC4a).
class CompetitionApi {
  CompetitionApi(this._api, this._prefs);

  final ApiClient _api;
  final SharedPreferences _prefs;

  /// The last answer of GET /competition, kept for the reminders and to
  /// show at once (QC18).
  static const savedKey = 'competition_v1';

  Map<String, Object?>? saved() {
    final raw = _prefs.getString(savedKey);
    if (raw == null) return null;
    try {
      return Map<String, Object?>.from(jsonDecode(raw) as Map);
    } on Object {
      return null;
    }
  }

  Future<Map<String, Object?>> fetch() async {
    final j = await _api.get('/api/v1/competition');
    await _prefs.setString(savedKey, jsonEncode(j));
    return j;
  }

  Future<CompStep> start(String id, int n) async =>
      CompStep.fromJson(await _api.post('/api/v1/competition/${Uri.encodeComponent(id)}/rounds/$n/start'));

  Future<CompStep> answer(String id, int n, int index, String? choice) async => CompStep.fromJson(
    await _api.post('/api/v1/competition/${Uri.encodeComponent(id)}/rounds/$n/answer', {'index': index, 'choice': choice}),
  );

  Future<CompBoard> board(String id, String round) async => CompBoard.fromJson(
    await _api.get('/api/v1/competition/${Uri.encodeComponent(id)}/board', query: {'round': round}),
  );

  Future<List<CompAnswerRound>> answers(String id) async {
    final j = await _api.get('/api/v1/competition/${Uri.encodeComponent(id)}/answers');
    return [
      for (final r in (j['rounds'] as List? ?? const []))
        if (r is Map<String, Object?>) CompAnswerRound.fromJson(r),
    ];
  }
}

final competitionApiProvider = Provider<CompetitionApi>(
  (ref) => CompetitionApi(ref.watch(apiClientProvider), ref.watch(sharedPreferencesProvider)),
);

/// What the screens show: the competition and, with a profile, my standing.
@immutable
class CompView {
  const CompView({this.competition, this.me, required this.today});

  final Competition? competition;
  final CompMe? me;

  /// Today in IST, by the phone's clock.
  final String today;

  CompPhase get phase => competition?.phaseOn(today) ?? CompPhase.upcoming;
  CompRound? get todaysRound => competition?.roundOn(today);
  bool playedToday(CompRound r) => me?.rounds[r.n]?.done == true;

  static CompView parse(Map<String, Object?>? j, String today) {
    if (j == null) return CompView(today: today);
    final c = j['competition'];
    final m = j['me'];
    return CompView(
      competition: c is Map<String, Object?> ? Competition.fromJson(c) : null,
      me: m is Map<String, Object?> ? CompMe.fromJson(m) : null,
      today: today,
    );
  }
}

/// The kept copy at once and a fresh one behind it, at app open and when a
/// screen asks (QC18). A failed fetch keeps the copy; nothing is said.
class CompetitionController extends Notifier<CompView> {
  bool _fetching = false;

  String _today() => istDayOf(ref.read(clockProvider).now());

  @override
  CompView build() {
    // A new profile changes what "me" is.
    ref.watch(profileProvider.select((p) => p?.profileId));
    scheduleMicrotask(refresh);
    return CompView.parse(ref.read(competitionApiProvider).saved(), _today());
  }

  Future<void> refresh() async {
    if (_fetching) return;
    _fetching = true;
    try {
      final j = await ref.read(competitionApiProvider).fetch();
      state = CompView.parse(j, _today());
      // QC18: the reminders follow the schedule just fetched.
      ref.read(reminderSchedulerProvider).requestReschedule();
    } on ApiException catch (e) {
      debugPrint('Hazri: competition ($e)');
    } on NetworkException catch (e) {
      debugPrint('Hazri: competition offline ($e)');
    } on Object catch (e) {
      debugPrint('Hazri: competition ($e)');
    } finally {
      _fetching = false;
    }
  }
}

final competitionProvider = NotifierProvider<CompetitionController, CompView>(CompetitionController.new);

final compBoardProvider = FutureProvider.autoDispose.family<CompBoard, (String, String)>(
  (ref, key) => ref.watch(competitionApiProvider).board(key.$1, key.$2),
);

final compAnswersProvider = FutureProvider.autoDispose.family<List<CompAnswerRound>, String>(
  (ref, id) => ref.watch(competitionApiProvider).answers(id),
);

/// QC17: the promotion sheet once a day. The IST day it was last shown.
const compPromoShownKey = 'competition_promo_shown_v1';
