import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../../core/db/content_db.dart';
import '../../../core/db/content_repository.dart';

/// Where a city typed by hand is placed (01-accounts §5.2, option B): the
/// point content.db keeps for the phone's time zone (`tz:<zone>`). A zone
/// the list does not hold (a phone set to `UTC`, say) falls back to a listed
/// zone with the same offset today, then to Asia/Kolkata.
Future<CityRow?> placeForTypedCity(ContentRepository repo, String phoneZone, {DateTime? now}) async {
  final exact = await repo.cityForTimeZone(phoneZone);
  if (exact != null) return exact;
  final at = now ?? DateTime.now();
  final offset = at.timeZoneOffset.inMinutes;
  try {
    tzdata.initializeTimeZones();
    final same = [
      for (final l in tz.timeZoneDatabase.locations.values)
        if (l.timeZone(at.millisecondsSinceEpoch).offset ~/ 60000 == offset) 'tz:${l.name}',
    ];
    final rows = await repo.citiesByIds(same);
    if (rows.isNotEmpty) {
      rows.sort((a, b) => a.id.compareTo(b.id));
      return rows.first;
    }
  } on Object {
    // The zone table is bundled with the timezone package; if it cannot be
    // read, the last fallback below still places the city.
  }
  return repo.cityForTimeZone('Asia/Kolkata');
}

/// The phone's place for a typed city, read once per sheet.
final typedCityPlaceProvider = FutureProvider.autoDispose<CityRow?>((ref) async {
  final repo = ref.watch(contentRepositoryProvider);
  String zone;
  try {
    zone = await FlutterTimezone.getLocalTimezone();
  } on Object {
    zone = 'UTC';
  }
  return placeForTypedCity(repo, zone);
});
