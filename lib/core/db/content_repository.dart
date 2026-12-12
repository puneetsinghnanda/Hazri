import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/audio/domain/timings.dart';
import '../../features/nitnem/domain/bani.dart';
import '../../features/simran/domain/simran_track.dart';
import '../../features/vichar/domain/vichar.dart';
import '../platform/host_platform.dart';
import '../settings/app_settings.dart';
import '../time/clock.dart';
import '../time/nanakshahi.dart';
import 'content_db.dart';

/// The recording this phone can play (ARCHITECTURE §1.4).
extension AudioTrackForHost on AudioTrackRow {
  /// On an iPhone: the `.m4a` copy, with its own size and checksum for a
  /// downloaded one. Everywhere else: this row as it is.
  AudioTrackRow forHost(HostPlatform host) => host.isApple
      ? copyWith(file: playablePath(file, host), bytes: Value(appleBytes), sha256: Value(appleSha256))
      : this;
}

/// Set during bootstrap in `main.dart`.
final contentDbProvider = Provider<ContentDb>(
  (ref) => throw UnimplementedError('ContentDb must be overridden at startup'),
);

final contentRepositoryProvider = Provider<ContentRepository>(
  (ref) => ContentRepository(ref.watch(contentDbProvider), host: ref.watch(hostPlatformProvider)),
);

/// Every read of the bundled content database.
class ContentRepository {
  ContentRepository(this._db, {this.host = HostPlatform.other});

  /// Which phone this is: an iPhone is given the AAC copy of every
  /// recitation (`AudioTrackForHost`).
  final HostPlatform host;

  final ContentDb _db;

  /// All banis in display order, each carrying its default version.
  Future<List<Bani>> banis() async {
    final rows = await (_db.select(_db.banis)
          ..orderBy([(t) => OrderingTerm(expression: t.sort)]))
        .get();
    final versions = await (_db.select(_db.baniVersions)
          ..where((v) => v.isDefault.equals(true)))
        .get();
    final byBani = {for (final v in versions) v.baniId: v};
    return [
      for (final r in rows)
        Bani.fromRow(
          r,
          versionId: byBani[r.id]?.id,
          lineCount: byBani[r.id]?.lineCount ?? 0,
        ),
    ];
  }

  Future<Bani?> baniBySlug(String slug) async {
    final row = await (_db.select(_db.banis)..where((b) => b.slug.equals(slug)))
        .getSingleOrNull();
    if (row == null) return null;
    final version = await (_db.select(_db.baniVersions)
          ..where((v) => v.baniId.equals(row.id) & v.isDefault.equals(true)))
        .getSingleOrNull();
    return Bani.fromRow(row, versionId: version?.id, lineCount: version?.lineCount ?? 0);
  }

  Future<Bani?> baniById(String id) async {
    final row = await (_db.select(_db.banis)..where((b) => b.id.equals(id)))
        .getSingleOrNull();
    if (row == null) return null;
    final version = await (_db.select(_db.baniVersions)
          ..where((v) => v.baniId.equals(row.id) & v.isDefault.equals(true)))
        .getSingleOrNull();
    return Bani.fromRow(row, versionId: version?.id, lineCount: version?.lineCount ?? 0);
  }

  /// Every line of a bani version, with its meanings attached.
  ///
  /// Japji is 385 lines, so this is one query for the lines and one for all
  /// their meanings rather than a query per line.
  Future<List<GurbaniLine>> lines(String baniVersionId) async {
    final lineRows = await (_db.select(_db.lines)
          ..where((l) => l.baniVersionId.equals(baniVersionId))
          ..orderBy([(l) => OrderingTerm(expression: l.idx)]))
        .get();
    if (lineRows.isEmpty) return const [];

    final ids = lineRows.map((l) => l.id).toList();
    final meaningRows =
        await (_db.select(_db.meanings)..where((m) => m.lineId.isIn(ids))).get();

    final byLine = <int, List<LineMeaning>>{};
    for (final m in meaningRows) {
      final lang = switch (m.lang) {
        'pa' => MeaningLanguage.pa,
        'hi' => MeaningLanguage.hi,
        _ => MeaningLanguage.en,
      };
      // The primary entry comes first so `meaningIn` finds it without sorting.
      final list = byLine.putIfAbsent(m.lineId, () => []);
      final entry = LineMeaning(
        text: m.body,
        lang: lang,
        isCommentary: m.kind == 'commentary',
        sourceId: m.sourceId,
        note: m.note,
      );
      if (m.isAlt) {
        list.add(entry);
      } else {
        list.insert(0, entry);
      }
    }

    return [for (final r in lineRows) GurbaniLine.fromRow(r, byLine[r.id] ?? const [])];
  }

  Future<List<SourceRow>> sources() =>
      (_db.select(_db.sources)..orderBy([(s) => OrderingTerm(expression: s.kind)])).get();

  /// The 92 cities the picker opens on (01-accounts §5.2), by name.
  Future<List<CityRow>> cities() => (_db.select(_db.cities)
        ..where((c) => c.kind.equals('core'))
        ..orderBy([(c) => OrderingTerm(expression: c.nameEn)]))
      .get();

  Future<CityRow?> city(String id) =>
      (_db.select(_db.cities)..where((c) => c.id.equals(id))).getSingleOrNull();

  /// The rows for [ids], for the globes' dots and names; ids not in the
  /// list are left out.
  Future<List<CityRow>> citiesByIds(Iterable<String> ids) async {
    final list = ids.toSet().toList();
    final out = <CityRow>[];
    for (var i = 0; i < list.length; i += 500) {
      out.addAll(await (_db.select(_db.cities)..where((c) => c.id.isIn(list.skip(i).take(500)))).get());
    }
    return out;
  }

  /// The picker's search (01-accounts §5.2): every listed city (the 92 and
  /// the world's of 15,000 people or more, never a time zone's point) whose
  /// name in any of its languages holds [query]; names starting with it
  /// first, then the 92, then by population.
  Future<List<CityRow>> searchCities(String query, {int limit = 60}) async {
    final q = foldCityQuery(query);
    if (q.isEmpty) return cities();
    final e = q.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');
    final rows = await _db.customSelect(
      "SELECT * FROM city WHERE kind != 'tz' AND search LIKE ?1 ESCAPE '\\' "
      "ORDER BY (search LIKE ?2 ESCAPE '\\' OR search LIKE ?3 ESCAPE '\\') DESC, "
      "kind = 'core' DESC, population DESC, name_en LIMIT ?4",
      variables: [
        Variable.withString('%$e%'),
        Variable.withString('%| $e%'),
        Variable.withString('% $e%'),
        Variable.withInt(limit),
      ],
      readsFrom: {_db.cities},
    ).get();
    return [for (final r in rows) _db.cities.map(r.data)];
  }

  /// Where a city typed by hand is placed: the phone's time zone's point
  /// (`tz:<zone>`, 01-accounts §5.2), or null when the list has no such zone.
  Future<CityRow?> cityForTimeZone(String tz) => city('tz:$tz');

  Future<List<CalendarEventRow>> calendarEvents() =>
      (_db.select(_db.calendarEvents)..orderBy([(e) => OrderingTerm(expression: e.date)])).get();

  Future<NanakshahiCalendar> nanakshahiCalendar() async {
    final rows = await (_db.select(_db.nanakshahiMonths)
          ..orderBy([(m) => OrderingTerm(expression: m.startDate)]))
        .get();
    return NanakshahiCalendar([
      for (final r in rows)
        NanakshahiMonth(
          year: r.nsYear,
          idx: r.idx,
          nameEn: r.nameEn,
          namePa: r.namePa,
          nameHi: r.nameHi,
          start: DateTime.parse(r.startDate),
          days: r.days,
        ),
    ]);
  }

  /// The recitation for a bani version, or null when none has shipped.
  Future<AudioTrackRow?> audioTrack(String baniVersionId) =>
      (_db.select(_db.audioTracks)..where((t) => t.baniVersionId.equals(baniVersionId)))
          .getSingleOrNull()
          .then((t) => t?.forHost(host));

  /// Every bani that has a recording, keyed by bani id.
  Future<Map<String, AudioTrackRow>> audioTracksByBani() async {
    final tracks = await _db.select(_db.audioTracks).get();
    final versions = await _db.select(_db.baniVersions).get();
    final baniOf = {for (final v in versions) v.id: v.baniId};
    return {
      for (final t in tracks)
        if (baniOf[t.baniVersionId] != null) baniOf[t.baniVersionId]!: t.forHost(host),
    };
  }

  /// The line of Gurbani for [date], out of the whole cycle (PRD 1.11).
  Future<Vichar?> vicharFor(DateTime date) async {
    final count = await _db.vichars.count().getSingle();
    if (count == 0) return null;
    final row = await (_db.select(_db.vichars)
          ..where((v) => v.idx.equals(VicharCycle.indexFor(date, count))))
        .getSingleOrNull();
    return row == null
        ? null
        : Vichar(
            idx: row.idx,
            gurmukhi: row.gurmukhi,
            meaningPa: row.meaningPa,
            meaningEn: row.meaningEn,
          );
  }

  /// The Naam Simran recitation, or null in a build without one.
  Future<SimranTrack?> simranTrack() async {
    final row = await _db.select(_db.simranTracks).getSingleOrNull();
    if (row == null) return null;
    return SimranTrack.fromJson(
      jsonDecode(row.json) as Map<String, dynamic>,
      id: row.id,
      file: row.file,
    );
  }

  /// The line and word timings for a track (PRD §7.3).
  Future<BaniTimings?> timings(String audioTrackId) async {
    final row = await (_db.select(_db.timings)
          ..where((t) => t.audioTrackId.equals(audioTrackId)))
        .getSingleOrNull();
    return row == null ? null : BaniTimings.tryDecode(row.json);
  }

  Future<QuoteRow?> quote(String id) =>
      (_db.select(_db.quotes)..where((q) => q.id.equals(id))).getSingleOrNull();

  Future<String?> meta(String key) async {
    final row = await (_db.select(_db.metas)..where((m) => m.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }
}

/// All banis, loaded once.
final banisProvider = FutureProvider<List<Bani>>(
  (ref) => ref.watch(contentRepositoryProvider).banis(),
);

final baniBySlugProvider = FutureProvider.family<Bani?, String>(
  (ref, slug) => ref.watch(contentRepositoryProvider).baniBySlug(slug),
);

final baniLinesProvider = FutureProvider.family<List<GurbaniLine>, String>(
  (ref, versionId) => ref.watch(contentRepositoryProvider).lines(versionId),
);

/// The 92 (01-accounts §5.2); a city beyond them is read by id.
final citiesProvider = FutureProvider<List<CityRow>>(
  (ref) => ref.watch(contentRepositoryProvider).cities(),
);

/// One city by id, for a name on a card, a board or a list.
final cityRowProvider = FutureProvider.family<CityRow?, String>(
  (ref, id) => ref.watch(contentRepositoryProvider).city(id),
);

/// The cities the globes have asked for, by id: the 92 at once, any other
/// read when a snapshot names it ([CityCache.want]), so 34,000 rows are
/// never held for the few that have somebody in them.
class CityCache extends Notifier<Map<String, CityRow>> {
  final _asked = <String>{};
  int _built = 0;

  @override
  Map<String, CityRow> build() {
    _asked.clear();
    _built++;
    final core = ref.watch(citiesProvider).value ?? const <CityRow>[];
    return {for (final c in core) c.id: c};
  }

  /// Reads the rows for [ids] not held yet; the state changes when they come.
  void want(Iterable<String> ids) {
    final missing = ids.where((id) => !state.containsKey(id) && _asked.add(id)).toList();
    if (missing.isEmpty) return;
    // Read now: a ref may not be used once the 92 have changed under it.
    final repo = ref.read(contentRepositoryProvider);
    final built = _built;
    Future(() async {
      final rows = await repo.citiesByIds(missing);
      // A rebuild since (the 92 arrived) asks again for what it needs.
      if (built != _built || rows.isEmpty) return;
      state = {...state, for (final r in rows) r.id: r};
    });
  }
}

final cityCacheProvider = NotifierProvider<CityCache, Map<String, CityRow>>(CityCache.new);

final nanakshahiCalendarProvider = FutureProvider<NanakshahiCalendar>(
  (ref) => ref.watch(contentRepositoryProvider).nanakshahiCalendar(),
);

final calendarEventsProvider = FutureProvider<List<CalendarEventRow>>(
  (ref) => ref.watch(contentRepositoryProvider).calendarEvents(),
);

final contentSourcesProvider = FutureProvider<List<SourceRow>>(
  (ref) => ref.watch(contentRepositoryProvider).sources(),
);

/// Which banis have a recitation in this build.
final audioTracksProvider = FutureProvider<Map<String, AudioTrackRow>>(
  (ref) => ref.watch(contentRepositoryProvider).audioTracksByBani(),
);

/// ੴ, for the share card's watermark. Read from the bani rather than written
/// into the app (§0.3).
final ikOnkarProvider = FutureProvider<String>(
  (ref) async => await ref.watch(contentRepositoryProvider).meta('ik_onkar') ?? '',
);

/// Today's line of Gurbani.
final todayVicharProvider = FutureProvider<Vichar?>((ref) {
  final today = ref.watch(clockProvider).today();
  return ref.watch(contentRepositoryProvider).vicharFor(today);
});

/// The Naam Simran recitation this build ships, if any.
final simranTrackProvider = FutureProvider<SimranTrack?>(
  (ref) => ref.watch(contentRepositoryProvider).simranTrack(),
);

final baniTimingsProvider = FutureProvider.family<BaniTimings?, String>(
  (ref, trackId) => ref.watch(contentRepositoryProvider).timings(trackId),
);

/// A search typed in the city picker, folded as the pipeline folds the names
/// it searches: lower case, Latin accents dropped (São -> sao), other
/// scripts as written (`city_search` in build_content_db.py).
String foldCityQuery(String s) {
  final lower = s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final b = StringBuffer();
  for (final r in lower.runes) {
    final ch = String.fromCharCode(r);
    b.write(_latinFold[ch] ?? ch);
  }
  return b.toString();
}

const _latinFold = {
  'á': 'a', 'à': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a', 'ā': 'a', 'ą': 'a',
  'ç': 'c', 'ć': 'c', 'č': 'c',
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'ē': 'e', 'ę': 'e', 'ě': 'e',
  'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i', 'ī': 'i',
  'ñ': 'n', 'ń': 'n', 'ň': 'n',
  'ó': 'o', 'ò': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o', 'ō': 'o', 'ő': 'o',
  'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ū': 'u', 'ů': 'u', 'ű': 'u',
  'ý': 'y', 'ÿ': 'y', 'ś': 's', 'š': 's', 'ş': 's', 'ș': 's', 'ź': 'z', 'ż': 'z', 'ž': 'z',
  'ř': 'r', 'ť': 't', 'ț': 't', 'ď': 'd', 'ğ': 'g',
};

