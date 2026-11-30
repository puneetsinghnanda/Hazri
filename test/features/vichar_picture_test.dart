import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/features/library/domain/library_entry.dart';
import 'package:hazri/features/library/domain/vichar_picture.dart';

LibraryEntry _e(String label, {String id = 'x'}) =>
    LibraryEntry(id: id, kind: EntryKind.day, title: 't', label: label);

/// Design 122: the picture beside an entry, by its kind of day
/// (docs/vichar-content.md Library).
void main() {
  test('the monthly days are Harmandir Sahib under the moon', () {
    for (final l in ['Masya', 'Puranmashi', 'Sangrand']) {
      expect(vicharPictureFor(_e(l)), VicharPicture.night, reason: l);
    }
  });

  test('the Gurgaddi of Sri Guru Granth Sahib Ji is the palki; '
      'every other Gurgaddi, Prakash and Joti Jot is light', () {
    expect(
      vicharPictureFor(_e('Gurgaddi', id: 'gurta-gaddi-diwas-guru-granth-sahib-ji')),
      VicharPicture.palki,
    );
    for (final l in ['Gurgaddi', 'Prakash Purab', 'Joti Jot']) {
      expect(vicharPictureFor(_e(l, id: 'gurgaddi-purab-guru-angad-dev-ji')),
          VicharPicture.guruLight, reason: l);
    }
  });

  test('Shaheedi and the days in history are the Shaheed Singh; '
      'anything else is the dawn', () {
    expect(vicharPictureFor(_e('Shaheedi')), VicharPicture.shaheed);
    expect(vicharPictureFor(_e('Day in history')), VicharPicture.shaheed);
    for (final l in ['Birth anniversary', 'Jor Mela', 'Festival', 'Special day', '']) {
      expect(vicharPictureFor(_e(l)), VicharPicture.dawn, reason: l);
    }
  });

  test('every picture is a bundled file', () {
    for (final p in VicharPicture.values) {
      expect(File(p.asset).existsSync(), isTrue, reason: p.asset);
    }
  });

  group('the story pictures (owner, 2026-11-30)', () {
    final stories = <String, String>{
      for (final f in Directory('tools/site/articles').listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
        for (final a in (jsonDecode(f.readAsStringSync()) as List).cast<Map<String, Object?>>())
          a['slug']! as String: f.path,
    };

    test('every mapped story exists, and every picture is a bundled file', () {
      for (final MapEntry(key: slug, value: name) in storyPictures.entries) {
        expect(stories, contains(slug), reason: 'no story $slug');
        expect(File('assets/vichar/stories/$name.jpg').existsSync(), isTrue, reason: name);
      }
    });

    test('every picture in the folder is used', () {
      final used = storyPictures.values.toSet();
      for (final f in Directory('assets/vichar/stories').listSync().whereType<File>()) {
        final name = f.uri.pathSegments.last.replaceAll('.jpg', '');
        expect(used, contains(name), reason: '$name is bundled and never shown');
      }
    });

    test('a story with its own picture shows it; one without keeps its kind of day', () {
      expect(
        vicharPictureAssetFor(_e('Prakash Purab', id: 'prakash-purab-guru-gobind-singh-ji')),
        'assets/vichar/stories/guru-gobind-singh-ji.jpg',
      );
      expect(vicharPictureAssetFor(_e('Masya', id: 'not-a-story')), VicharPicture.night.asset);
      expect(
        vicharPictureAssetFor(_e('Prakash Purab', id: 'pehla-prakash-purab-guru-granth-sahib-ji')),
        'assets/vichar/stories/guru-granth-sahib-ji.jpg',
      );
    });

    test('the website reads the same list (tools/vichar/story_pictures.json)', () {
      final site = (jsonDecode(File('tools/vichar/story_pictures.json').readAsStringSync()) as Map).cast<String, String>();
      expect(site, storyPictures);
      for (final name in storyPictures.values.toSet()) {
        expect(File('public/img/stories/$name.jpg').existsSync(), isTrue, reason: 'website $name');
        expect(File('public/img/stories/og/$name.jpg').existsSync(), isTrue, reason: 'preview $name');
      }
    });

    test('every story has a picture of its own', () {
      final left = stories.keys.where((s) => !storyPictures.containsKey(s)).toSet();
      expect(left, isEmpty);
    });
  });
}
