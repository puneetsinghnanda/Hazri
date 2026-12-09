import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/settings/settings_controller.dart';
import 'package:hazri/features/audio/data/audio_controller.dart';
import 'package:hazri/features/live/data/live_audio.dart';
import 'package:hazri/features/live/data/live_controller.dart';
import 'package:hazri/features/live/domain/live_captions.dart';
import 'package:hazri/features/live/domain/live_group.dart';
import 'package:hazri/features/live/ui/live_captions_view.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../app_harness.dart';
import '../profile/profile_fakes.dart';

/// 23-live-captions.md §3: the caption file fetched, checked and kept beside
/// the recording (LC11-LC13, LC17), and the line the page shows (LC2, LC14,
/// LC15).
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

  List<int> captionFile(int version, int rev, List<(double, String)> lines, {Map<String, Object?>? style}) => utf8.encode(jsonEncode({
        'format': 1,
        'group': 'mool-mantar',
        'version': version,
        'rev': rev,
        'style': style ?? {'size': 'large', 'colour': 'gold', 'place': 'bottom', 'next': true, 'shade': false},
        'lines': [for (final (t, text) in lines) {'t': t, 'text': text}],
      }));

  Map<String, Object?> captioned(int version, List<int> body, int rev, List<int> caps) => {
        ...audio(version, body),
        'captions': {
          'rev': rev,
          'url': 'https://storage.test/live/mool-mantar/$version.captions.$rev.json',
          'size': caps.length,
          'sha256': sha256.convert(caps).toString(),
        },
      };

  KeptLiveAudio? keptMool() => app.container.read(liveAudioProvider)['mool-mantar'];

  test('the file: parsed, its style read, the line at a moment found (LC2, LC7)', () {
    final c = LiveCaptions.parse(utf8.decode(captionFile(4, 2, [(0.5, 'one'), (3.25, 'two'), (8, '')])))!;
    expect(c.version, 4);
    expect(c.rev, 2);
    expect(c.style.size, LiveCaptionSize.large);
    expect(c.style.fontSize, 30);
    expect(c.style.colour, LiveCaptionColour.gold);
    expect(c.style.place, LiveCaptionPlace.bottom);
    expect(c.indexAt(Duration.zero), -1);
    expect(c.indexAt(const Duration(milliseconds: 500)), 0);
    expect(c.indexAt(const Duration(milliseconds: 3249)), 0);
    expect(c.indexAt(const Duration(milliseconds: 3250)), 1);
    expect(c.indexAt(const Duration(seconds: 30)), 2, reason: 'an empty line is a pause');
    // A style it does not know is the default.
    expect(LiveCaptionStyle.fromJson({'size': 'huge', 'colour': 'red'}).fontSize, 24);
    final all = LiveCaptionStyle.fromJson({
      'size': 'xlarge',
      'colour': 'sky',
      'font': 'rounded',
      'weight': 'bold',
      'effect': 'sweep',
      'band': 'light',
      'next': false,
      'glow': true,
    });
    expect(all.fontSize, 36);
    expect(all.argb, 0xFFBFE0FF);
    expect(all.fontFamily, 'BalooPaaji2');
    expect(all.fontWeight, 700);
    expect(all.effect, LiveCaptionEffect.sweep);
    expect(all.band, LiveCaptionBand.light);
    expect(all.next, isFalse);
    expect(all.glow, isTrue);
    // The sweep's progress: through line 1 from 3.25 s to the pause at 8 s,
    // and the last line runs to the loop's end.
    expect(c.progressAt(1, const Duration(milliseconds: 5625), const Duration(seconds: 40)), closeTo(0.5, 1e-9));
    expect(c.progressAt(2, const Duration(seconds: 24), const Duration(seconds: 40)), closeTo(0.5, 1e-9));
    expect(c.progressAt(-1, Duration.zero, const Duration(seconds: 40)), 0);
  });

  test('a file this app cannot read is nothing (LC17)', () {
    expect(LiveCaptions.parse('not json'), isNull);
    expect(LiveCaptions.parse(jsonEncode({'format': 2, 'version': 1, 'rev': 1, 'lines': []})), isNull);
    expect(
      LiveCaptions.parse(jsonEncode({
        'format': 1,
        'version': 1,
        'rev': 1,
        'lines': [
          {'t': 3, 'text': 'a'},
          {'t': 2, 'text': 'b'},
        ],
      })),
      isNull,
      reason: 'out of order',
    );
  });

  test('the line follows the player when it sounds, the clock when it does not, and only its own version (LC14, LC15)', () {
    final c = LiveCaptions.parse(utf8.decode(captionFile(4, 1, [(0, 'a'), (10, 'b'), (20, 'c')])))!;
    final now = DateTime.utc(2026, 12, 8, 18, 30, 15); // 00:00:15 IST
    // Sounding: the player's position, wrapped at the loop's length.
    expect(
      liveCaptionAt(
        captions: c,
        captionsVersion: 4,
        sounding: true,
        soundingVersion: 4,
        soundingPosition: const Duration(seconds: 45), // 5 s into the second time round
        soundingLength: const Duration(seconds: 40),
        now: now,
      )!.index,
      0,
    );
    // An older recording still sounding while version 4 waits: no words.
    expect(
      liveCaptionAt(
        captions: c,
        captionsVersion: 4,
        sounding: true,
        soundingVersion: 3,
        soundingPosition: const Duration(seconds: 12),
        soundingLength: const Duration(seconds: 40),
        pageVersion: 4,
        pageLength: const Duration(seconds: 40),
        now: now,
      ),
      isNull,
    );
    // Sound off: the shared clock, 15 s into the loop.
    expect(
      liveCaptionAt(
        captions: c,
        captionsVersion: 4,
        sounding: false,
        pageVersion: 4,
        pageLength: const Duration(seconds: 40),
        now: now,
      )!.index,
      1,
    );
    // The bundled recording has none.
    expect(liveCaptionAt(captions: c, captionsVersion: 4, sounding: false, pageLength: mool.length, now: now), isNull);
  });

  test('fetched right after the recording, checked and kept beside it (LC11, LC13)', () async {
    await start();
    final v2 = bytesOf('version two ');
    final caps = captionFile(2, 1, [(0.5, 'one'), (3, 'two')]);
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    files['https://storage.test/live/mool-mantar/2.captions.1.json'] = caps;
    server.on('GET', '/live', 200, liveBody(captioned(2, v2, 1, caps)));
    await check();
    expect(fetched, ['https://storage.test/live/mool-mantar/2.ogg', 'https://storage.test/live/mool-mantar/2.captions.1.json']);
    expect(kept(), ['mool-mantar-2.captions.1.json', 'mool-mantar-2.ogg']);
    expect(keptMool()!.captionsRev, 1);
    final read = app.container.read(liveCaptionsFileProvider(keptMool()!.captionsPath!))!;
    expect(read.lines.map((l) => l.text), ['one', 'two']);
    // Kept across a restart.
    expect(app.container.read(sharedPreferencesProvider).getString(LiveAudioStore.key), contains('"captionsRev":1'));
    // Nothing new: nothing fetched.
    await check();
    expect(fetched, hasLength(2));
  });

  test('a correction is fetched alone, and the old file goes (LC11, LC13)', () async {
    await start();
    final v2 = bytesOf('version two ');
    final rev1 = captionFile(2, 1, [(0.5, 'one')]);
    final rev2 = captionFile(2, 2, [(0.9, 'one')]);
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    files['https://storage.test/live/mool-mantar/2.captions.1.json'] = rev1;
    files['https://storage.test/live/mool-mantar/2.captions.2.json'] = rev2;
    server.on('GET', '/live', 200, liveBody(captioned(2, v2, 1, rev1)));
    await check();
    server.on('GET', '/live', 200, liveBody(captioned(2, v2, 2, rev2)));
    await check();
    expect(fetched.where((u) => u.endsWith('.ogg')), hasLength(1), reason: 'the recording is not fetched again');
    expect(keptMool()!.captionsRev, 2);
    await check();
    expect(kept(), ['mool-mantar-2.captions.2.json', 'mool-mantar-2.ogg']);
  });

  test('a caption file that fails: the recording plays without words and it is tried again (LC13)', () async {
    await start();
    final v2 = bytesOf('version two ');
    final caps = captionFile(2, 1, [(0.5, 'one')]);
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    server.on('GET', '/live', 200, liveBody(captioned(2, v2, 1, caps)));
    await check(); // the caption file is not there yet: 404
    expect(playable().version, 2);
    expect(keptMool()!.captionsPath, isNull);
    files['https://storage.test/live/mool-mantar/2.captions.1.json'] = caps;
    await check();
    expect(keptMool()!.captionsRev, 1);
  });

  test('a caption file that does not match its checksum, or cannot be read, is never kept (LC13, LC17)', () async {
    await start();
    final v2 = bytesOf('version two ');
    final bad = utf8.encode('{"format":1,"version":2,"rev":1,"lines":"no"}');
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    files['https://storage.test/live/mool-mantar/2.captions.1.json'] = bad;
    server.on('GET', '/live', 200, liveBody({
      ...captioned(2, v2, 1, bad),
      'captions': {
        'rev': 1,
        'url': 'https://storage.test/live/mool-mantar/2.captions.1.json',
        'size': bad.length,
        'sha256': sha256.convert(utf8.encode('other')).toString(),
      },
    }));
    await check();
    expect(keptMool()!.captionsPath, isNull);
    expect(kept(), ['mool-mantar-2.ogg']);
    server.on('GET', '/live', 200, liveBody(captioned(2, v2, 1, bad)));
    await check();
    expect(keptMool()!.captionsPath, isNull, reason: 'the checksum matches, but it is not a caption file');
    expect(kept(), ['mool-mantar-2.ogg']);
  });

  test('no captions on the server: the phone drops its file (LC12)', () async {
    await start();
    final v2 = bytesOf('version two ');
    final caps = captionFile(2, 1, [(0.5, 'one')]);
    files['https://storage.test/live/mool-mantar/2.ogg'] = v2;
    files['https://storage.test/live/mool-mantar/2.captions.1.json'] = caps;
    server.on('GET', '/live', 200, liveBody(captioned(2, v2, 1, caps)));
    await check();
    server.on('GET', '/live', 200, liveBody(audio(2, v2)));
    await check();
    expect(keptMool()!.captionsPath, isNull);
    await check();
    expect(kept(), ['mool-mantar-2.ogg']);
  });

  test('an app from before captions keeps its recording when the answer carries them (LC18)', () async {
    // The kept record written by the earlier app has no caption keys.
    expect(
      KeptLiveAudio.fromJson({'version': 2, 'path': '/x/mool-mantar-2.ogg', 'lengthMs': 40000, 'reported': true})!.captionsPath,
      isNull,
    );
    expect(LiveAudioInfo.fromJson({...audio(2, bytesOf('x')), 'captions': null})!.captions, isNull);
  });
}
