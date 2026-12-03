import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../core/backend/api_client.dart';
import '../../../core/backend/api_exception.dart';
import '../../../core/settings/settings_controller.dart';
import '../../audio/data/recitation_downloads.dart' show AccumulatorSink;
import '../../profile/data/profile_controller.dart';
import '../domain/live_group.dart';

/// Where a live group's downloaded recording is kept (21-live-audio LA1).
/// Overridden in tests.
final liveAudioDirProvider = FutureProvider<Directory>((ref) async {
  final support = await getApplicationSupportDirectory();
  final dir = Directory('${support.path}/live');
  if (!dir.existsSync()) dir.createSync(recursive: true);
  return dir;
});

/// The client the downloads use. Overridden in tests.
final liveAudioHttpProvider = Provider<http.Client>((ref) => http.Client());

/// A live group's downloaded recording, kept and checked (LA1, LA9).
@immutable
class KeptLiveAudio {
  const KeptLiveAudio({required this.version, required this.path, required this.length, this.reported = false});

  final int version;
  final String path;
  final Duration length;

  /// The server has counted this phone for it (LA11).
  final bool reported;

  KeptLiveAudio copyWith({bool? reported}) =>
      KeptLiveAudio(version: version, path: path, length: length, reported: reported ?? this.reported);

  Map<String, Object?> toJson() =>
      {'version': version, 'path': path, 'lengthMs': length.inMilliseconds, 'reported': reported};

  static KeptLiveAudio? fromJson(Object? j) {
    if (j is! Map) return null;
    final v = j['version'];
    final p = j['path'];
    final ms = j['lengthMs'];
    if (v is! int || p is! String || ms is! int || ms <= 0) return null;
    return KeptLiveAudio(version: v, path: p, length: Duration(milliseconds: ms), reported: j['reported'] == true);
  }
}

/// What a live page plays: the downloaded recording when there is a good one,
/// else the one in the APK (LA1, LA3).
@immutable
class LivePlayable {
  const LivePlayable(this.path, this.length, {this.version});

  final String path;
  final Duration length;

  /// Null for the recording in the APK.
  final int? version;

  bool get bundled => version == null;
}

final liveAudioProvider = NotifierProvider<LiveAudioStore, Map<String, KeptLiveAudio>>(LiveAudioStore.new);

/// The downloaded recordings of the live groups (21-live-audio.md): at most
/// one per group beside the one in the APK, replaced when the server names a
/// newer version, checked before it is kept, dropped in silence when anything
/// is wrong with it (CLAUDE.md rule 8), and reported once with a profile.
class LiveAudioStore extends Notifier<Map<String, KeptLiveAudio>> {
  static const key = 'live_audio_v1';

  /// Versions the player refused in this session: fetched again once, at the
  /// next check, but not every two minutes for as long as the page is open.
  final _refused = <String, int>{};
  Future<void>? _running;

  /// The file the player has loaded, which is never deleted under it: a
  /// looping player may open it again at each repeat. Set by LiveListener.
  String? inUse;

  @override
  Map<String, KeptLiveAudio> build() {
    final raw = ref.read(sharedPreferencesProvider).getString(key);
    if (raw == null) return const {};
    try {
      final j = jsonDecode(raw) as Map<String, Object?>;
      return {
        for (final e in j.entries)
          if (KeptLiveAudio.fromJson(e.value) case final k?) e.key: k,
      };
    } on Object {
      return const {};
    }
  }

  Future<void> _save(Map<String, KeptLiveAudio> next) async {
    state = next;
    await ref
        .read(sharedPreferencesProvider)
        .setString(key, jsonEncode({for (final e in next.entries) e.key: e.value.toJson()}));
  }

  /// What [def]'s page plays now (LA1): the kept file if it is still on the
  /// phone, else the APK's recording.
  LivePlayable playable(LiveGroupDef def) {
    final k = state[def.id];
    if (k != null && File(k.path).existsSync()) return LivePlayable(k.path, k.length, version: k.version);
    return LivePlayable(def.assetPath, def.length);
  }

  /// The player refused the kept file (LA3): it is deleted, the APK's
  /// recording plays, and the version is fetched again at the next check.
  Future<void> refused(String groupId) async {
    final k = state[groupId];
    if (k == null) return;
    debugPrint('Hazri: live audio $groupId v${k.version} refused by the player; the bundled one plays');
    _refused.update('$groupId/${k.version}', (n) => n + 1, ifAbsent: () => 1);
    await _save({...state}..remove(groupId));
    _delete(k.path);
  }

  static void _delete(String path) {
    try {
      final f = File(path);
      if (f.existsSync()) f.deleteSync();
    } on Object catch (e) {
      debugPrint('Hazri: live audio not deleted ($e)');
    }
  }

  /// Deletes every file that is neither kept nor playing (LA2): a replaced
  /// or removed recording goes at the first check after it stops sounding.
  Future<void> _sweep() async {
    final dir = await ref.read(liveAudioDirProvider.future);
    final keep = {for (final k in state.values) k.path, if (inUse != null) inUse!};
    for (final f in dir.listSync().whereType<File>()) {
      if (!keep.contains(f.path) && !f.path.endsWith('.part')) _delete(f.path);
    }
  }

  /// Brings the phone in line with what GET /live said (LA2, LA4, LA6): one
  /// group at a time, a failure left for the next check. Never throws.
  Future<void> sync(Map<String, LiveGroupStatus> groups) => _running ??= _sync(groups).whenComplete(() => _running = null);

  Future<void> _sync(Map<String, LiveGroupStatus> groups) async {
    try {
      await _sweep();
    } on Object catch (e) {
      debugPrint('Hazri: live audio sweep failed ($e)');
    }
    for (final def in liveGroups) {
      final g = groups[def.id];
      if (g == null || !g.audioKnown) continue;
      try {
        final want = g.audio;
        final have = state[def.id];
        if (want == null) {
          if (have != null) await _save({...state}..remove(def.id));
          continue;
        }
        if (have != null && have.version == want.version && File(have.path).existsSync()) {
          if (!have.reported) await _report(def.id, have);
          continue;
        }
        // Refused twice by the player: not fetched again this session.
        if ((_refused['${def.id}/${want.version}'] ?? 0) >= 2) continue;
        final kept = await _download(def.id, want);
        if (kept == null) continue;
        await _save({...state, def.id: kept});
        await _report(def.id, kept);
      } on Object catch (e) {
        debugPrint('Hazri: live audio ${def.id} not updated ($e)');
      }
    }
  }

  /// Fetches [a] to a `.part`, checks its size and SHA-256 (LA9), and only
  /// then gives it its name. Null when it could not be had.
  Future<KeptLiveAudio?> _download(String groupId, LiveAudioInfo a) async {
    final dir = await ref.read(liveAudioDirProvider.future);
    final name = '$groupId-${a.version}.ogg';
    final part = File('${dir.path}/$name.part');
    IOSink? sink;
    try {
      final res = await ref.read(liveAudioHttpProvider).send(http.Request('GET', Uri.parse(a.url)));
      if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
      sink = part.openWrite();
      final digest = AccumulatorSink<Digest>();
      final hasher = sha256.startChunkedConversion(digest);
      var received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        hasher.add(chunk);
        received += chunk.length;
        if (received > a.size) throw StateError('longer than ${a.size}');
      }
      await sink.close();
      sink = null;
      hasher.close();
      if (received != a.size) throw StateError('size $received, not ${a.size}');
      final sum = digest.events.single.toString();
      if (sum != a.sha256) throw StateError('checksum $sum');
      final kept = part.renameSync('${dir.path}/$name');
      return KeptLiveAudio(version: a.version, path: kept.path, length: a.length);
    } on Object catch (e) {
      debugPrint('Hazri: live audio $groupId v${a.version} not downloaded ($e)');
      return null;
    } finally {
      await sink?.close();
      if (part.existsSync()) part.deleteSync();
    }
  }

  /// POST /live/:id/audio-downloaded, with a profile only (LA11); tried
  /// again at the next check when it does not get through.
  Future<void> _report(String groupId, KeptLiveAudio k) async {
    if (ref.read(profileControllerProvider) is! ProfileLoaded) return;
    try {
      await ref.read(apiClientProvider).post('/live/$groupId/audio-downloaded', {'version': k.version});
    } on ApiException catch (e) {
      // A version the server no longer knows is not counted, and not asked again.
      if (e.code != 'NOT_FOUND') {
        debugPrint('Hazri: live audio report not sent ($e)');
        return;
      }
    } on Object catch (e) {
      debugPrint('Hazri: live audio report not sent ($e)');
      return;
    }
    final now = state[groupId];
    if (now != null && now.version == k.version) await _save({...state, groupId: now.copyWith(reported: true)});
  }
}
