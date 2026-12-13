import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/content_db.dart';
import 'package:hazri/core/db/content_repository.dart';
import 'package:hazri/core/platform/host_platform.dart';
import 'package:hazri/features/live/domain/live_group.dart';

/// The iPhone's recordings (ARCHITECTURE §1.4, iOS 2026-12-12): every Ogg the
/// app ships has an AAC copy that `codemagic.yaml` swaps in, under the name
/// `playablePath` asks for, as long as the Ogg. A recording changed without
/// `tools/ios/build_apple_audio.py` being run again fails here, not on an
/// iPhone.
void main() {
  /// The playing length of an MP4 in seconds: the edit list's duration when
  /// there is one (what the iPhone plays), else the movie header's.
  double mp4Seconds(Uint8List b) {
    final d = ByteData.sublistView(b);
    int? timescale;
    int? movie;
    int? edit;
    void walk(int start, int end) {
      var i = start;
      while (i + 8 <= end) {
        var size = d.getUint32(i);
        final type = String.fromCharCodes(b.sublist(i + 4, i + 8));
        var header = 8;
        if (size == 1) {
          size = d.getUint64(i + 8);
          header = 16;
        }
        if (size < header || i + size > end) break;
        final body = i + header;
        switch (type) {
          case 'moov' || 'trak' || 'edts':
            walk(body, i + size);
          case 'mvhd':
            final v1 = b[body] == 1;
            timescale = d.getUint32(body + (v1 ? 20 : 12));
            movie = v1 ? d.getUint64(body + 24) : d.getUint32(body + 16);
          case 'elst':
            final v1 = b[body] == 1;
            final n = d.getUint32(body + 4);
            var sum = 0;
            for (var k = 0; k < n; k++) {
              final e = body + 8 + k * (v1 ? 20 : 12);
              sum += v1 ? d.getUint64(e) : d.getUint32(e);
            }
            edit = sum;
        }
        i += size;
      }
    }

    walk(0, b.length);
    expect(timescale, isNotNull, reason: 'no mvhd');
    return (edit ?? movie!) / timescale!;
  }

  File appleCopy(String assetPath) => File('ios/audio/${playablePath(assetPath, HostPlatform.ios)}');

  test('every bundled Ogg has its iPhone copy, and nothing else is there', () {
    final oggs = [
      for (final dir in ['assets/audio', 'assets/live'])
        for (final f in Directory(dir).listSync().whereType<File>())
          if (f.path.endsWith('.ogg')) f.path,
    ];
    expect(oggs, isNotEmpty);
    for (final ogg in oggs) {
      expect(appleCopy(ogg).existsSync(), isTrue, reason: '$ogg: run python3 tools/ios/build_apple_audio.py');
    }
    final copies = Directory('ios/audio').listSync(recursive: true).whereType<File>().map((f) => f.path).toSet();
    expect(copies, {for (final o in oggs) appleCopy(o).path});
  });

  test('each copy is an MP4 the iPhone plays', () {
    for (final f in Directory('ios/audio').listSync(recursive: true).whereType<File>()) {
      final b = f.readAsBytesSync();
      expect(String.fromCharCodes(b.sublist(4, 8)), 'ftyp', reason: f.path);
    }
  });

  test('a live loop\'s copy is its length to the millisecond, so every phone is at the same place', () {
    for (final def in liveGroups) {
      final secs = mp4Seconds(appleCopy(def.assetPath).readAsBytesSync());
      expect((secs - def.length.inMicroseconds / 1e6).abs(), lessThan(0.001), reason: def.id);
    }
  });

  test('a recitation\'s copy is as long as its timings, so the highlighted line is the one heard', () async {
    final db = ContentDb(NativeDatabase(File('assets/content/content.db')));
    addTearDown(db.close);
    final tracks = await ContentRepository(db).audioTracksByBani();
    final bundled = tracks.values.where((t) => t.pack == 'bundled').toList();
    expect(bundled, hasLength(8));
    for (final t in bundled) {
      final secs = mp4Seconds(appleCopy('assets/audio/${t.file}').readAsBytesSync());
      expect((secs * 1000 - t.durationMs!).abs(), lessThan(50), reason: t.file);
    }
  });

  test('Sukhmani Sahib\'s iPhone download is the file content.db names, to the byte', () async {
    final db = ContentDb(NativeDatabase(File('assets/content/content.db')));
    addTearDown(db.close);
    final repo = ContentRepository(db, host: HostPlatform.ios);
    final downloads = (await repo.audioTracksByBani()).values.where((t) => t.pack == 'download').toList();
    expect(downloads, isNotEmpty);
    for (final t in downloads) {
      expect(t.file, endsWith('.m4a'));
      final f = File('public/audio/${t.file}');
      expect(f.existsSync(), isTrue, reason: '${f.path}: run tools/ios/build_apple_audio.py, then the content pipeline');
      expect(f.lengthSync(), t.bytes);
      expect(sha256.convert(f.readAsBytesSync()).toString(), t.sha256);
      final ogg = File('public/audio/${t.file.replaceAll('.m4a', '.ogg')}');
      final secs = mp4Seconds(f.readAsBytesSync());
      expect(ogg.existsSync(), isTrue);
      expect((secs * 1000 - t.durationMs!).abs(), lessThan(50), reason: t.file);
    }
  });
}
