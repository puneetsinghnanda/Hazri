import 'package:flutter/foundation.dart';

/// What the City field holds (01-accounts §5.2): a listed city by its id
/// (one of the 92, or `g<geonameid>` from the world's cities of 15,000 people
/// or more), or a city typed by hand, placed at the phone's time zone's point
/// (`tz:<zone>`) and carrying the name as typed.
@immutable
class CityChoice {
  const CityChoice(this.id, [this.typedName]);

  final String id;

  /// The name typed by hand; null for a listed city.
  final String? typedName;

  bool get typed => id.startsWith('tz:');

  @override
  bool operator ==(Object other) => other is CityChoice && other.id == id && other.typedName == typedName;

  @override
  int get hashCode => Object.hash(id, typedName);
}
