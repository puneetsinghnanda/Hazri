import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/settings_controller.dart';
import '../../../core/time/clock.dart';
import 'play_store.dart';

/// Where an in-app update stands (17-app-updates, option B).
sealed class AppUpdateState {
  const AppUpdateState();
}

class NoUpdate extends AppUpdateState {
  const NoUpdate();
}

class UpdateDownloading extends AppUpdateState {
  const UpdateDownloading(this.fraction);

  /// 0 to 1, or null before Play has said how big it is.
  final double? fraction;
}

class UpdateReady extends AppUpdateState {
  const UpdateReady();
}

/// AU1-AU8, option B (owner, 2026-11-29): at most once a day, at a calm
/// moment, Play's own sheet; the download in a quiet bar; Restart, or the
/// install when Hazri next goes to the background.
class AppUpdateController extends Notifier<AppUpdateState> {
  static const kChecked = 'app_update_checked_v1';
  static const kDeclined = 'app_update_declined_v1';

  /// AU3 B: after No thanks, Play is not asked again for this many days.
  static const declinedDays = 3;

  StreamSubscription<PlayEvent>? _events;

  PlayStore get _play => ref.read(playStoreProvider);

  @override
  AppUpdateState build() {
    _events = _play.events.listen(_onEvent);
    ref.onDispose(() => _events?.cancel());
    return const NoUpdate();
  }

  String get _today => localDateKey(ref.read(clockProvider).today());

  void _onEvent(PlayEvent e) {
    switch (e) {
      case UpdateAnswered(accepted: false):
        unawaited(ref.read(sharedPreferencesProvider).setString(kDeclined, _today));
      case UpdateAnswered():
        state = const UpdateDownloading(null);
      case UpdateProgress(status: 'downloading', :final done, :final total):
        state = UpdateDownloading(total > 0 ? (done / total).clamp(0.0, 1.0) : null);
      case UpdateProgress(status: 'downloaded'):
        state = const UpdateReady();
      case UpdateProgress(status: 'failed' || 'canceled'):
        state = const NoUpdate();
      case UpdateProgress():
        break;
    }
  }

  /// AU1, AU6: called at app start and on resume; [calm] says Today is showing
  /// and nothing is playing or sitting. Checks Play once a day at most.
  Future<void> maybeCheck({required bool calm}) async {
    if (!calm || state is! NoUpdate) return;
    if (!await _play.isFromPlay()) return;
    final prefs = ref.read(sharedPreferencesProvider);
    final today = _today;
    if (prefs.getString(kChecked) == today) return;
    final info = await _play.checkUpdate();
    await prefs.setString(kChecked, today);
    if (info.downloaded) {
      state = const UpdateReady();
      return;
    }
    if (!info.available) return;
    final declined = prefs.getString(kDeclined);
    if (declined != null && _daysBetween(declined, today) < declinedDays) return;
    await _play.startUpdate();
  }

  /// AU5: Restart.
  Future<void> restart() => _play.completeUpdate();

  /// AU5: Hazri going to the background with the update downloaded installs
  /// it, so nobody needs a second tap.
  Future<void> onBackground() async {
    if (state is UpdateReady) await _play.completeUpdate();
  }

  static int _daysBetween(String a, String b) => DateTime.parse(b).difference(DateTime.parse(a)).inDays;
}

final appUpdateControllerProvider =
    NotifierProvider<AppUpdateController, AppUpdateState>(AppUpdateController.new);
