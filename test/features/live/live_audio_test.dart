import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/features/audio/data/audio_controller.dart';
import 'package:hazri/features/live/data/live_audio.dart';
import 'package:hazri/features/live/data/live_controller.dart';
import 'package:hazri/features/live/domain/live_group.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../app_harness.dart';
import '../profile/profile_fakes.dart';

/// 21-live-audio.md §3 at the seams the rules live at: GET /live names a
/// recording, the phone fetches, checks and keeps it, plays it, falls back
/// to the APK's in silence, and reports it once with a profile.
void main() {
  late FakeServer server;
  late Directory dir;
  late List<String> fetched;
  late Map<String, List<int>> files;

  List<int> bytesOf(String s) => utf8.encode(s * 500);

  Map<String, Object?> audio(int version, List<int> body, {String? sha, double seconds = 40}) => {
        'version': version,
        'url': 'https://storage.test/live/mool-mantar/$version.ogg',
        'size': body.length,
        'sha256': sha ?? sha256.convert(body).toString(),
        'seconds': seconds,
      };

  Map<String, Object?> liveBody(Map<String, Object?>? moolAudio, {bool withAudioKey = true}) => {
        'builtAt': '2026-12-03T06:00:00Z',
        'groups': [
          for (final d in liveGroups)
            {
              'id': d.id,
              'listening': 0,
              'cities': 0,
              'cityIds': const [],
              'members': 0,
              'minutesToday': 0,
              'minutesMonth': 0,
              'joins': const [],
              'memberRows': const [],
              'joined': false,
              if (withAudioKey) 'audio': d.id == 'mool-mantar' ? moolAudio : null,
            },
        ],
      };

  setUp(() {
    server = FakeServer();
    server.on('GET', '/profile', 404, errorJson('NO_PROFILE'));
    server.on('GET', '/sangat/groups/mine', 200, {'groups': []});
    server.on('GET', '/sangat/groups/built-in', 200, {'groups': []});
    server.on('GET', '/live', 200, liveBody(null));
    server.on('POST', '/live/mool-mantar/audio-downloaded', 200, {'result': 'COUNTED'});
    dir = Directory.systemTemp.createTempSync('live-audio');
    fetched = [];
    files = {};
  });
  tearDown(() => dir.deleteSync(recursive: true));

  late TestApp app;
  late FakePaathPlayer player;

  Future<void> start({bool profile = false, http.Client? storage}) async {
    if (profile) server.on('GET', '/profile', 200, {'profile': profileJson()});
    player = FakePaathPlayer();
    app = await TestApp.create(
      prefs: {'onboarding_done': true},
      extra: [
        ...server.overrides(),
        paathPlayerProvider.overrideWithValue(player),
        liveAudioDirProvider.overrideWith((ref) async => dir),
        liveAudioHttpProvider.overrideWithValue(storage ??
            MockClient((req) async {
              fetched.add(req.url.toString());
              final b = files[req.url.toString()];
              return b == null ? http.Response('no', 404) : http.Response.bytes(b, 200);
            })),
      ],
    );
    addTearDown(app.dispose);
    app.container.read(profileControllerProvider);
    await Future<void>.delayed(const Duration(milliseconds: 100));
  }

  Future<void> check() async {
    await app.container.read(liveStatusProvider.notifier).refresh();
    // refresh() starts the sync without waiting for it.
    await app.container.read(liveAudioProvider.notifier).sync(app.container.read(liveStatusProvider).groups);
  }

  final mool = liveGroupById('mool-mantar')!;
  List<String> kept() => dir.listSync().map((e) => e.path.split('/').last).toList()..sort();
  LivePlayable playable() => app.container.read(liveAudioProvider.notifier).playable(mool);

  test('a new version is fetched, checked, kept and played; the APK one before it (LA1, LA6, LA9)', () async {
    await start();
    expect(playable().bundled, isTrue);
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    expect(fetched, ['https://storage.test/live/mool-mantar/2.ogg']);
    expect(kept(), ['mool-mantar-2.ogg']);
    expect(playable().version, 2);
    expect(playable().length, const Duration(seconds: 40));

    await app.container.read(liveListenerProvider.notifier).listen(mool, title: 'Mool Mantar');
    expect(player.queued.single.assetPath, '${dir.path}/mool-mantar-2.ogg');
    expect(player.queued.single.duration, const Duration(seconds: 40));
    expect(player.position, lessThan(const Duration(seconds: 40)));

    // The same version again asks for nothing.
    await check();
    expect(fetched, hasLength(1));
    // Kept across a restart of the app.
    expect(app.container.read(sharedPreferencesProvider).getString(LiveAudioStore.key), contains('"version":2'));
  });

  test('a version that does not match its checksum or size is never kept (LA9)', () async {
    await start();
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2, sha: sha256.convert(utf8.encode('other')).toString())));
    await check();
    expect(kept(), isEmpty, reason: 'no file and no .part');
    expect(playable().bundled, isTrue);
    server.on('GET', '/live', 200, liveBody({...audio(2, v2), 'size': v2.length + 1}));
    await check();
    expect(kept(), isEmpty);
  });

  test('a failed download leaves the kept version playing, and is tried at the next check (LA2)', () async {
    await start();
    final v2 = bytesOf('version two ');
    final v3 = bytesOf('version three ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    server.on('GET', '/live', 200, liveBody({...audio(3, v3), 'url': 'https://storage.test/live/mool-mantar/3.ogg'}));
    await check(); // 404: not there yet
    expect(playable().version, 2);
    files['https://storage.test/live/mool-mantar/3.ogg'] = v3;
    await check();
    expect(playable().version, 3);
    // Version 2's file goes at the next check, as nothing is playing it.
    await check();
    expect(kept(), ['mool-mantar-3.ogg']);
  });

  test('Remove on the server: the APK recording plays again and the file goes (LA4)', () async {
    await start();
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    // An answer from before uploads says nothing, and changes nothing.
    server.on('GET', '/live', 200, liveBody(null, withAudioKey: false));
    await check();
    expect(playable().version, 2);
    server.on('GET', '/live', 200, liveBody(null));
    await check();
    expect(playable().bundled, isTrue);
    await check();
    expect(kept(), isEmpty);
  });

  test('a file the player refuses: the APK recording plays at once, in silence (LA3)', () async {
    await start();
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    player.refuse.add('${dir.path}/mool-mantar-2.ogg');
    await app.container.read(liveListenerProvider.notifier).listen(mool, title: 'Mool Mantar');
    expect(player.queued.single.assetPath, 'assets/live/mool-mantar.ogg');
    expect(player.isPlaying, isTrue);
    expect(playable().bundled, isTrue);
    expect(kept(), isEmpty);
    // Fetched again at the next check; a second refusal ends it for the session.
    await check();
    expect(fetched, hasLength(2));
  });

  test('a file deleted from under the app: the APK recording plays (LA3)', () async {
    await start();
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    File('${dir.path}/mool-mantar-2.ogg').deleteSync();
    await app.container.read(liveListenerProvider.notifier).listen(mool, title: 'Mool Mantar');
    expect(player.queued.single.assetPath, 'assets/live/mool-mantar.ogg');
  });

  test('a new version while playing takes over; the old file stays until it stops sounding (LA5)', () async {
    await start();
    await app.container.read(liveListenerProvider.notifier).listen(mool, title: 'Mool Mantar');
    expect(player.queued.single.assetPath, 'assets/live/mool-mantar.ogg');
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    // Not cut at once: still the APK's until the switch.
    expect(player.queued.single.assetPath, 'assets/live/mool-mantar.ogg');
    await app.container.read(liveListenerProvider.notifier).switchNow(mool);
    expect(player.queued.single.assetPath, '${dir.path}/mool-mantar-2.ogg');
    expect(player.isPlaying, isTrue);
    expect(player.volume, 1);

    final v3 = bytesOf('version three ');
    files['https://storage.test/live/mool-mantar/3.ogg'] = v3;
    server.on('GET', '/live', 200, liveBody({...audio(3, v3), 'url': 'https://storage.test/live/mool-mantar/3.ogg'}));
    await check();
    await check();
    expect(kept(), ['mool-mantar-2.ogg', 'mool-mantar-3.ogg'], reason: 'version 2 is playing');
    await app.container.read(liveListenerProvider.notifier).switchNow(mool);
    await check();
    expect(kept(), ['mool-mantar-3.ogg']);
  });

  test('counted once with a profile, and never without one (LA11)', () async {
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await start();
    await check();
    expect(playable().version, 2, reason: 'downloaded without a profile too (LA8)');
    expect(server.requests.where((r) => r.contains('audio-downloaded')), isEmpty);
  });

  test('with a profile: reported once, and again at the next check if it failed (LA11)', () async {
    final v2 = bytesOf('version two ');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    server.on('POST', '/live/mool-mantar/audio-downloaded', 500, errorJson('INTERNAL'));
    await start(profile: true);
    await check();
    server.on('POST', '/live/mool-mantar/audio-downloaded', 200, {'result': 'COUNTED'});
    await check();
    await check();
    expect(server.requests.where((r) => r == 'POST /live/mool-mantar/audio-downloaded'), hasLength(2));
    expect(app.container.read(liveAudioProvider)['mool-mantar']!.reported, isTrue);
  });
}
