import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_controller.dart';
import '../../competition/domain/competition.dart' show CompPhase;
import 'play_store.dart';

/// 18-rate-app RA1-RA7 (owner, 2026-11-29): Play's rating card on every
/// seventh hazri day, at a calm moment, at most four times, and never again
/// once the menu's Rate row has been used. Play never tells an app whether a
/// review was written (18 §1), so those two are the only stops there are.
class RateController {
  RateController(this._ref);

  final Ref _ref;

  static const kAskedAt = 'rate_asked_at_v1';
  static const kAsks = 'rate_asks_v1';
  static const kDone = 'rate_done_v1';
  static const maxAsks = 4;
  static const every = 7;

  /// RA1, RA4: whether a hazri count of [hazriDays] calls for the card now.
  bool due(int hazriDays) {
    final prefs = _ref.read(sharedPreferencesProvider);
    if (prefs.getBool(kDone) ?? false) return false;
    if ((prefs.getInt(kAsks) ?? 0) >= maxAsks) return false;
    final milestone = hazriDays ~/ every * every;
    return milestone >= every && milestone > (prefs.getInt(kAskedAt) ?? 0);
  }

  /// RA1, RA2: called at a calm moment ([calm]) with today's hazri count.
  /// True when Play was asked.
  Future<bool> maybeAsk({required bool calm, required int hazriDays}) async {
    if (!calm || !due(hazriDays)) return false;
    final play = _ref.read(playStoreProvider);
    if (!await play.isFromPlay()) return false;
    final prefs = _ref.read(sharedPreferencesProvider);
    await prefs.setInt(kAskedAt, hazriDays ~/ every * every);
    await prefs.setInt(kAsks, (prefs.getInt(kAsks) ?? 0) + 1);
    await play.requestReview();
    return true;
  }

  static const kCompAsked = 'rate_comp_asked_v1';

  /// RA8 (owner, 2026-12-13): the competition's two moments, once each per
  /// competition: `round2` once the reader has played two rounds while it is
  /// live, `results` on the first look at the page once the answers are out
  /// (after at least one round). A results ask also covers a round-2 ask not
  /// yet made. Apart from the hazri asks (RA4); stopped by the Rate row (RA5).
  String? compMoment({required String compId, required CompPhase phase, required int roundsPlayed}) {
    if (compId.isEmpty) return null;
    final prefs = _ref.read(sharedPreferencesProvider);
    if (prefs.getBool(kDone) ?? false) return null;
    final asked = prefs.getStringList(kCompAsked) ?? const <String>[];
    if (phase == CompPhase.results && roundsPlayed >= 1 && !asked.contains('$compId:results')) return 'results';
    if (phase == CompPhase.live &&
        roundsPlayed >= 2 &&
        !asked.contains('$compId:round2') &&
        !asked.contains('$compId:results')) {
      return 'round2';
    }
    return null;
  }

  /// RA8, RA2: called with the competition page on top and nothing playing
  /// ([calm]). True when Play was asked.
  Future<bool> maybeAskForCompetition({
    required bool calm,
    required String compId,
    required CompPhase phase,
    required int roundsPlayed,
  }) async {
    final moment = compMoment(compId: compId, phase: phase, roundsPlayed: roundsPlayed);
    if (!calm || moment == null) return false;
    final play = _ref.read(playStoreProvider);
    if (!await play.isFromPlay()) return false;
    final prefs = _ref.read(sharedPreferencesProvider);
    final asked = [...?prefs.getStringList(kCompAsked), '$compId:$moment'];
    if (moment == 'results') asked.add('$compId:round2');
    await prefs.setStringList(kCompAsked, asked);
    await play.requestReview();
    return true;
  }

  /// RA5: the menu's Rate row was used; Hazri never asks by itself again.
  Future<void> rated() => _ref.read(sharedPreferencesProvider).setBool(kDone, true);
}

final rateControllerProvider = Provider<RateController>((ref) => RateController(ref));

/// RA5, RA6: the menu shows Rate Hazri on Play only on a Play install.
final fromPlayProvider = FutureProvider<bool>((ref) => ref.watch(playStoreProvider).isFromPlay());

/// Hazri's page on the Play Store (RA5): the Play app, or the web page.
const kPlayListing = 'https://play.google.com/store/apps/details?id=app.hazri';
