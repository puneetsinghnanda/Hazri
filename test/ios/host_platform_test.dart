import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/content_db.dart';
import 'package:hazri/core/db/content_repository.dart';
import 'package:hazri/core/platform/host_platform.dart';
import 'package:hazri/features/live/domain/live_group.dart';

/// ARCHITECTURE §1.4 (iOS, 2026-12-12): one code base, and the few places an
/// iPhone differs from Android.
void main() {
  group('HostPlatform', () {
    test('Android and iOS are told apart; anything else behaves as Android', () {
      expect(HostPlatform.of(TargetPlatform.android), HostPlatform.android);
      expect(HostPlatform.of(TargetPlatform.iOS), HostPlatform.ios);
      expect(HostPlatform.of(TargetPlatform.linux), HostPlatform.other);
      for (final h in [HostPlatform.android, HostPlatform.other]) {
        expect(h.isApple, isFalse);
        expect(h.hasPlay, isTrue);
        expect(h.hasScheduledBackgroundWork, isTrue);
      }
      expect(HostPlatform.ios.isApple, isTrue);
      expect(HostPlatform.ios.hasPlay, isFalse);
      // BK5: an iPhone's backup is the catch-up at app open.
      expect(HostPlatform.ios.hasScheduledBackgroundWork, isFalse);
    });

    test('a test run is Android unless it says otherwise', () {
      expect(HostPlatform.current, isNot(HostPlatform.ios));
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      expect(HostPlatform.current, HostPlatform.ios);
    });
  });

  group('playablePath', () {
    test('Android plays the Ogg it ships, untouched', () {
      for (final h in [HostPlatform.android, HostPlatform.other]) {
        expect(playablePath('assets/audio/japji-sahib.ogg', h), 'assets/audio/japji-sahib.ogg');
        expect(playablePath('assets/live/mool-mantar.ogg', h), 'assets/live/mool-mantar.ogg');
      }
    });

    test('an iPhone plays the AAC copy under the same name', () {
      expect(playablePath('assets/audio/japji-sahib.ogg', HostPlatform.ios), 'assets/audio/japji-sahib.m4a');
      expect(playablePath('assets/live/mool-mantar.ogg', HostPlatform.ios), 'assets/live/mool-mantar.m4a');
      expect(playablePath('sukhmani-sahib.OGG', HostPlatform.ios), 'sukhmani-sahib.m4a');
    });

    test('what already plays on an iPhone is left alone', () {
      expect(playablePath('assets/saakhi/the-saint-soldier.pa.m4a', HostPlatform.ios),
          'assets/saakhi/the-saint-soldier.pa.m4a');
      expect(playablePath('assets/noor/sangat-s05.mp4', HostPlatform.ios), 'assets/noor/sangat-s05.mp4');
      expect(playablePath('/data/x/naam-simran-3.m4a', HostPlatform.ios), '/data/x/naam-simran-3.m4a');
    });
  });

  group('AudioTrackForHost', () {
    const download = AudioTrackRow(
      id: 'sukhmani-sahib_sgpc',
      baniVersionId: 'v',
      pack: 'download',
      file: 'sukhmani-sahib.ogg',
      durationMs: 1000,
      bytes: 100,
      sha256: 'ogg-sum',
      appleBytes: 140,
      appleSha256: 'aac-sum',
    );
    const bundled = AudioTrackRow(
      id: 'japji-sahib_sgpc',
      baniVersionId: 'v2',
      pack: 'bundled',
      file: 'japji-sahib.ogg',
      bytes: 50,
    );

    test('Android: the row as it is', () {
      expect(download.forHost(HostPlatform.android), download);
      expect(bundled.forHost(HostPlatform.other), bundled);
    });

    test('an iPhone downloads the AAC copy and checks it against its own size and sum', () {
      final r = download.forHost(HostPlatform.ios);
      expect(r.file, 'sukhmani-sahib.m4a');
      expect(r.bytes, 140);
      expect(r.sha256, 'aac-sum');
      expect(r.pack, 'download');
      expect(r.durationMs, 1000);
    });

    test('an iPhone plays a bundled one from its .m4a, with no Ogg size to check', () {
      final r = bundled.forHost(HostPlatform.ios);
      expect(r.file, 'japji-sahib.m4a');
      expect(r.bytes, isNull);
    });
  });

  group('LiveAudioInfo for an iPhone (21-live-audio LA17)', () {
    Map<String, Object?> json({Object? apple}) => {
          'version': 3,
          'url': 'https://firebasestorage.googleapis.com/v0/b/x/o/live%2Fmool-mantar%2F3.ogg?alt=media',
          'size': 1000,
          'sha256': 'ABC',
          'seconds': 128.65,
          'apple': ?apple,
        };

    test('Android keeps the Ogg, with or without an AAC copy', () {
      final a = LiveAudioInfo.fromJson(json(apple: {'url': 'https://h/a.m4a', 'size': 1200, 'sha256': 'DEF'}))!;
      expect(a.forHost(HostPlatform.android), same(a));
      final b = LiveAudioInfo.fromJson(json())!;
      expect(b.forHost(HostPlatform.android), same(b));
    });

    test('an iPhone takes the AAC copy: same version and length, its own file and checksum', () {
      final a = LiveAudioInfo.fromJson(json(apple: {'url': 'https://h/a.m4a', 'size': 1200, 'sha256': 'DEF'}))!;
      final i = a.forHost(HostPlatform.ios)!;
      expect(i.version, 3);
      expect(i.url, 'https://h/a.m4a');
      expect(i.size, 1200);
      expect(i.sha256, 'def');
      expect(i.length, a.length);
    });

    test('an iPhone with no AAC copy keeps the bundled loop', () {
      expect(LiveAudioInfo.fromJson(json())!.forHost(HostPlatform.ios), isNull);
      expect(LiveAudioInfo.fromJson(json(apple: null))!.forHost(HostPlatform.ios), isNull);
    });

    test('a malformed AAC copy is no copy, and the Ogg is still read for Android', () {
      for (final bad in <Object?>[
        {'url': 'http://h/a.m4a', 'size': 1, 'sha256': 'x'},
        {'url': 'https://h/a.m4a', 'size': 0, 'sha256': 'x'},
        {'url': 'https://h/a.m4a', 'size': 1},
        'https://h/a.m4a',
      ]) {
        final a = LiveAudioInfo.fromJson(json(apple: bad));
        expect(a, isNotNull, reason: '$bad');
        expect(a!.apple, isNull, reason: '$bad');
        expect(a.forHost(HostPlatform.ios), isNull, reason: '$bad');
      }
    });
  });
}
