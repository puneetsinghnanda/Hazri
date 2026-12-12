import 'package:flutter/foundation.dart';

import '../../../core/platform/host_platform.dart';
import 'live_captions.dart';

/// What kind of sitting a live group is (15-live-sangat LS1).
enum LiveKind { meditation, jaap }

/// The scene a live group draws (LS1, LS12).
enum LiveScene { globe, ikonkar, jot }

/// One of the three live groups, as the app ships it (LS1). The recording is
/// bundled under `assets/live/` and built by `tools/live/build_loops.py`,
/// with its seam crossfaded into the file so it loops without a gap.
@immutable
class LiveGroupDef {
  const LiveGroupDef({
    required this.id,
    required this.kind,
    required this.scene,
    required this.length,
    required this.latin,
    required this.gurmukhi,
    required this.devanagari,
  });

  final String id;
  final LiveKind kind;
  final LiveScene scene;

  /// The loop's length, as `tools/live/build_loops.py` prints it (samples at
  /// 48 kHz); a rebuild that changes it must change it here.
  final Duration length;

  /// The name is a proper noun by script, as a badge's is.
  final String latin;
  final String gurmukhi;
  final String devanagari;

  String get assetPath => 'assets/live/$id.ogg';

  /// The media session's id, so it never collides with a bani's slug.
  String get slug => 'live-$id';

  String nameFor(String languageCode) => switch (languageCode) {
        'pa' => gurmukhi,
        'hi' => devanagari,
        _ => latin,
      };
}

const liveGroups = <LiveGroupDef>[
  LiveGroupDef(
    id: 'naam-simran',
    kind: LiveKind.meditation,
    scene: LiveScene.globe,
    length: Duration(microseconds: 56000000),
    latin: 'Naam Simran',
    gurmukhi: 'ਨਾਮ ਸਿਮਰਨ',
    devanagari: 'नाम सिमरन',
  ),
  LiveGroupDef(
    id: 'mool-mantar',
    kind: LiveKind.meditation,
    scene: LiveScene.ikonkar,
    length: Duration(microseconds: 128649813),
    latin: 'Mool Mantar',
    gurmukhi: 'ਮੂਲ ਮੰਤਰ',
    devanagari: 'मूल मंत्र',
  ),
  LiveGroupDef(
    id: 'chaupai-sahib',
    kind: LiveKind.jaap,
    scene: LiveScene.jot,
    length: Duration(microseconds: 208050000),
    latin: 'Chaupai Sahib',
    gurmukhi: 'ਚੌਪਈ ਸਾਹਿਬ',
    devanagari: 'चौपई साहिब',
  ),
];

LiveGroupDef? liveGroupById(String id) {
  for (final g in liveGroups) {
    if (g.id == id) return g;
  }
  return null;
}

/// Where in the loop every phone is at [now] (LS6): the time since 00:00 IST
/// modulo the loop's length, so two phones with the right time play the same
/// second.
Duration liveOffset(DateTime now, Duration length) {
  const ist = Duration(hours: 5, minutes: 30);
  const day = Duration.millisecondsPerDay;
  final sinceMidnight = (now.toUtc().add(ist).millisecondsSinceEpoch % day + day) % day;
  return Duration(milliseconds: sinceMidnight % length.inMilliseconds);
}

/// Somebody who joined, as the feed shows them (LS8).
@immutable
class LiveJoin {
  const LiveJoin({required this.name, this.cityId, this.cityName, this.at});

  final String name;
  final String? cityId;

  /// A city typed by hand comes with its name (01-accounts §5.2).
  final String? cityName;
  final DateTime? at;

  factory LiveJoin.fromJson(Map<String, Object?> j) => LiveJoin(
        name: '${j['name'] ?? ''}',
        cityId: j['cityId'] as String?,
        cityName: j['cityName'] as String?,
        at: DateTime.tryParse('${j['at']}'),
      );
}

/// A member row of the group sheet (LS9).
@immutable
class LiveMember {
  const LiveMember({required this.name, this.cityId, this.cityName, this.minutesMonth = 0});

  final String name;
  final String? cityId;
  final String? cityName;
  final int minutesMonth;

  factory LiveMember.fromJson(Map<String, Object?> j) => LiveMember(
        name: '${j['name'] ?? ''}',
        cityId: j['cityId'] as String?,
        cityName: j['cityName'] as String?,
        minutesMonth: (j['minutesMonth'] as num?)?.toInt() ?? 0,
      );
}

/// The recording uploaded for a live group, as GET /live names it
/// (21-live-audio LA10): what to fetch and how to check it.
@immutable
class LiveAudioInfo {
  const LiveAudioInfo({
    required this.version,
    required this.url,
    required this.size,
    required this.sha256,
    required this.length,
    this.captions,
    this.apple,
  });

  final int version;
  final String url;
  final int size;
  final String sha256;
  final Duration length;

  /// Its caption file, or null when it has none (23-live-captions LC11).
  final LiveCaptionsInfo? captions;

  /// The same recording as AAC for the iPhone, which cannot play Ogg
  /// (21-live-audio LA17), or null when the server made none.
  final ({String url, int size, String sha256})? apple;

  /// What this phone downloads (LA17): on an iPhone the AAC copy, or
  /// nothing when there is none, so the bundled loop plays on; elsewhere
  /// this as it is.
  LiveAudioInfo? forHost(HostPlatform host) {
    if (!host.isApple) return this;
    final a = apple;
    if (a == null) return null;
    return LiveAudioInfo(version: version, url: a.url, size: a.size, sha256: a.sha256, length: length, captions: captions);
  }

  static LiveAudioInfo? fromJson(Object? j) {
    if (j is! Map) return null;
    final v = j['version'];
    final url = j['url'];
    final size = j['size'];
    final sha = j['sha256'];
    final secs = j['seconds'];
    if (v is! int || url is! String || size is! int || sha is! String || secs is! num || secs <= 0) return null;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return null;
    return LiveAudioInfo(
      version: v,
      url: url,
      size: size,
      sha256: sha.toLowerCase(),
      length: Duration(microseconds: (secs * 1000000).round()),
      captions: LiveCaptionsInfo.fromJson(j['captions']),
      apple: _appleFile(j['apple']),
    );
  }

  static ({String url, int size, String sha256})? _appleFile(Object? j) {
    if (j is! Map) return null;
    final url = j['url'];
    final size = j['size'];
    final sha = j['sha256'];
    if (url is! String || size is! int || size <= 0 || sha is! String) return null;
    if (Uri.tryParse(url)?.scheme != 'https') return null;
    return (url: url, size: size, sha256: sha.toLowerCase());
  }
}

/// One live group as GET /live answers it (ARCHITECTURE §6.8).
@immutable
class LiveGroupStatus {
  const LiveGroupStatus({
    required this.id,
    this.listening = 0,
    this.cities = 0,
    this.cityIds = const [],
    this.members = 0,
    this.minutesToday = 0,
    this.minutesMonth = 0,
    this.joins = const [],
    this.memberRows = const [],
    this.joined = false,
    this.youCounted = false,
    this.audio,
    this.audioKnown = false,
  });

  final String id;
  final int listening;
  final int cities;

  /// The cities with a listener now, for the globe (LS1).
  final List<String> cityIds;
  final int members;
  final int minutesToday;
  final int minutesMonth;
  final List<LiveJoin> joins;
  final List<LiveMember> memberRows;
  final bool joined;

  /// The server's count already includes the caller (LS7b).
  final bool youCounted;

  /// The uploaded recording to play, or null for the one in the APK
  /// (21-live-audio LA1).
  final LiveAudioInfo? audio;

  /// The answer said which recording, null included: an answer from before
  /// uploads existed says nothing, and must not drop a kept file (LA4).
  final bool audioKnown;

  LiveGroupStatus copyWith({bool? joined, int? members}) => LiveGroupStatus(
        id: id,
        listening: listening,
        cities: cities,
        cityIds: cityIds,
        members: members ?? this.members,
        minutesToday: minutesToday,
        minutesMonth: minutesMonth,
        joins: joins,
        memberRows: memberRows,
        joined: joined ?? this.joined,
        youCounted: youCounted,
        audio: audio,
        audioKnown: audioKnown,
      );

  factory LiveGroupStatus.fromJson(Map<String, Object?> j) {
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    List<Map<String, Object?>> list(String k) => (j[k] as List<Object?>? ?? const []).cast<Map<String, Object?>>();
    return LiveGroupStatus(
      id: '${j['id']}',
      listening: n('listening'),
      cities: n('cities'),
      cityIds: [for (final c in (j['cityIds'] as List<Object?>? ?? const [])) '$c'],
      members: n('members'),
      minutesToday: n('minutesToday'),
      minutesMonth: n('minutesMonth'),
      joins: [for (final e in list('joins')) LiveJoin.fromJson(e)],
      memberRows: [for (final e in list('memberRows')) LiveMember.fromJson(e)],
      joined: j['joined'] == true,
      youCounted: j['youCounted'] == true,
      audio: LiveAudioInfo.fromJson(j['audio']),
      audioKnown: j.containsKey('audio'),
    );
  }
}

/// How long a listener stays in a live group's count after they listened
/// (owner, 2026-11-19): a day, on the phone as on the server.
const liveCountedFor = Duration(hours: 24);

/// A live group's count and cities as shown on this phone (LS7b): the
/// server's, plus you when you listened in the last day and the server's
/// count does not hold you yet. Without a profile the server never counts
/// you, so you are added for as long as the day lasts; with one, only until
/// the server's next count has your listening mark in it.
({int listening, int cities, List<String> cityIds}) liveShown(
  LiveGroupStatus g, {
  required DateTime? heardAt,
  required DateTime now,
  String? yourCityId,
}) {
  final addMe = heardAt != null && now.difference(heardAt) < liveCountedFor && !g.youCounted;
  if (!addMe) return (listening: g.listening, cities: g.cities, cityIds: g.cityIds);
  final newCity = yourCityId != null && !g.cityIds.contains(yourCityId);
  return (
    listening: g.listening + 1,
    cities: g.cities + (newCity ? 1 : 0),
    cityIds: newCity ? [...g.cityIds, yourCityId] : g.cityIds,
  );
}
