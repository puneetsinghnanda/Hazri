import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What Google Play says about an update (17-app-updates AU2).
class UpdateInfo {
  const UpdateInfo({this.available = false, this.downloaded = false});
  final bool available;
  final bool downloaded;
}

/// A download's progress, or Play's answer to its update sheet.
sealed class PlayEvent {
  const PlayEvent();
}

class UpdateProgress extends PlayEvent {
  const UpdateProgress(this.status, {this.done = 0, this.total = 0});

  /// `downloading`, `downloaded`, `installing`, `failed`, `canceled`, `pending`.
  final String status;
  final int done;
  final int total;
}

class UpdateAnswered extends PlayEvent {
  const UpdateAnswered(this.accepted);
  final bool accepted;
}

/// Google Play's in-app updates and rating card, behind an interface
/// (CLAUDE.md rule 6) so the rules can be tested with a fake. The real one is
/// Hazri's own Android code (`PlayCore.kt`); nothing in it sends anything for
/// Hazri, it talks only to the Play Store app on the phone.
abstract interface class PlayStore {
  /// Installed from the Play Store (AU-5, RA6).
  Future<bool> isFromPlay();
  Future<UpdateInfo> checkUpdate();

  /// Shows Play's own update sheet (AU3, option B). True when it showed.
  Future<bool> startUpdate();

  /// Installs a downloaded update (AU5); Hazri restarts.
  Future<void> completeUpdate();

  /// Asks Play for its rating card; Play decides whether it shows (18 §1).
  Future<void> requestReview();
  Stream<PlayEvent> get events;
}

class ChannelPlayStore implements PlayStore {
  ChannelPlayStore() {
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'updateState':
          final m = (call.arguments as Map).cast<String, Object?>();
          _events.add(UpdateProgress(
            m['status'] as String? ?? 'pending',
            done: (m['done'] as num?)?.toInt() ?? 0,
            total: (m['total'] as num?)?.toInt() ?? 0,
          ));
        case 'updateAccepted':
          _events.add(UpdateAnswered(call.arguments == true));
      }
      return null;
    });
  }

  static const _channel = MethodChannel('app.hazri/play');
  final _events = StreamController<PlayEvent>.broadcast();

  Future<T?> _call<T>(String method) async {
    try {
      return await _channel.invokeMethod<T>(method);
    } on Object {
      // No Android side (tests, another platform): nothing to update or rate.
      return null;
    }
  }

  @override
  Future<bool> isFromPlay() async => await _call<bool>('isFromPlay') ?? false;

  @override
  Future<UpdateInfo> checkUpdate() async {
    final m = (await _call<Map<Object?, Object?>>('checkUpdate'))?.cast<String, Object?>();
    return UpdateInfo(available: m?['available'] == true, downloaded: m?['downloaded'] == true);
  }

  @override
  Future<bool> startUpdate() async => await _call<bool>('startUpdate') ?? false;

  @override
  Future<void> completeUpdate() async => _call<bool>('completeUpdate');

  @override
  Future<void> requestReview() async => _call<bool>('requestReview');

  @override
  Stream<PlayEvent> get events => _events.stream;
}

final playStoreProvider = Provider<PlayStore>((ref) => ChannelPlayStore());
