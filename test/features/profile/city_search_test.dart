import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/content_db.dart';
import 'package:hazri/core/db/content_repository.dart';
import 'package:hazri/features/profile/data/typed_city.dart';
import 'package:hazri/features/profile/domain/city_choice.dart';
import 'package:hazri/features/profile/domain/validators.dart';

/// `01-accounts.md` §5.2 (owner, 2026-12-03): every city of 15,000 people or
/// more, searched on the phone, and a city typed by hand placed at the
/// phone's time zone.
void main() {
  late ContentDb db;
  late ContentRepository repo;

  setUpAll(() {
    db = ContentDb(NativeDatabase(File('assets/content/content.db')));
    repo = ContentRepository(db);
  });
  tearDownAll(() => db.close());

  test('CT1: the picker opens on the 92; the world is there to search', () async {
    expect((await repo.cities()).length, 92);
    expect((await repo.city('g3448439'))?.nameEn, 'São Paulo');
    // A city that is one of the 92 keeps its id and is not listed twice.
    final amritsar = await repo.searchCities('amritsar');
    expect(amritsar.first.id, 'amritsar');
    expect(amritsar.where((c) => c.nameEn == 'Amritsar').length, 1);
  });

  test('CT2: a search finds a name with or without its accent, in any script, most people first', () async {
    expect((await repo.searchCities('sao paulo')).first.id, 'g3448439');
    expect((await repo.searchCities('São Paulo')).first.id, 'g3448439');
    expect((await repo.searchCities('ਅੰਮ੍ਰਿਤਸਰ')).first.id, 'amritsar');
    // South America, the owner's map: a capital of every country is there.
    for (final name in ['Buenos Aires', 'Lima', 'Bogotá', 'Santiago', 'Caracas', 'Quito', 'La Paz', 'Asunción', 'Montevideo', 'Georgetown', 'Paramaribo']) {
      expect(await repo.searchCities(name), isNotEmpty, reason: name);
    }
    // Lima the capital before Lima, Ohio.
    expect((await repo.searchCities('lima')).first.countryCode, 'PE');
  });

  test('CT2: a time zone point is never offered in the list', () async {
    final all = await repo.searchCities('kolkata', limit: 200);
    expect(all.where((c) => c.id.startsWith('tz:')), isEmpty);
    expect(all.first.id, isNot(startsWith('tz:')));
  });

  test('CT3: a typed city is placed at the phone\'s zone, a link name included', () async {
    expect((await placeForTypedCity(repo, 'America/Sao_Paulo'))?.id, 'tz:America/Sao_Paulo');
    expect((await placeForTypedCity(repo, 'Asia/Calcutta'))?.id, 'tz:Asia/Calcutta');
    // A zone the list does not hold falls back to one with the same offset.
    final utc = await placeForTypedCity(repo, 'Etc/Unknown', now: DateTime.utc(2026, 12, 3, 12));
    expect(utc?.id, startsWith('tz:'));
  });

  test('CT3: a typed city needs its name', () {
    expect(validateCityChoice(null), FieldError.cityEmpty);
    expect(validateCityChoice(const CityChoice('g3448439')), isNull);
    expect(validateCityChoice(const CityChoice('tz:America/Sao_Paulo')), FieldError.cityNameInvalid);
    expect(validateCityChoice(const CityChoice('tz:America/Sao_Paulo', 'C')), FieldError.cityNameInvalid);
    expect(validateCityChoice(const CityChoice('tz:America/Sao_Paulo', ' Campinas  do Sul ')), isNull);
    expect(validateCityChoice(const CityChoice('tz:Asia/Kolkata', 'ਪਿੰਡ ਦਾਦਨ')), isNull);
  });
}
