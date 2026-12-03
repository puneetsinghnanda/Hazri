import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/db/content_repository.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/features/profile/data/typed_city.dart';
import 'package:hazri/features/profile/ui/profile_setup_screen.dart';
import 'package:http/http.dart' as http;

import '../app_harness.dart';
import '../features/profile/profile_fakes.dart';

/// `01-accounts.md` §5.2 at the screen seam: a city from the world's list,
/// and one typed by hand when the list has none, reach the server as the
/// spec says.
void main() {
  late FakeServer server;
  late L l;
  Map<String, Object?>? sent;

  setUpAll(() async => l = await L.delegate.load(const Locale('en')));

  setUp(() {
    sent = null;
    server = FakeServer();
    server.on('GET', '/profile', 404, errorJson('NO_PROFILE'));
    server.routes['POST /profile'] = (body) {
      sent = body;
      return http.Response(
        jsonEncode({'profile': {...profileJson(cityId: body['cityId']! as String), 'cityName': body['cityName']}}),
        201,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    };
  });

  Future<void> boot(WidgetTester tester) async {
    final app = await TestApp.create(
      prefs: {'onboarding_done': true},
      extra: [
        ...server.overrides(),
        // The phone says São Paulo; the real lookup in content.db places it.
        typedCityPlaceProvider.overrideWith(
          (ref) => placeForTypedCity(ref.watch(contentRepositoryProvider), 'America/Sao_Paulo'),
        ),
      ],
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    await tester.pumpWidget(app.wrapRouted(const ProfileSetupScreen()));
    await wait(tester);
  }

  Future<void> openPicker(WidgetTester tester) async {
    await tester.enterText(find.widgetWithText(TextFormField, l.profileFieldName), 'Harjit Singh');
    await tester.tap(find.text(l.profileFieldCity));
    await wait(tester);
  }

  testWidgets('CT2: a city beyond the 92 is found by search and sent by its id', (tester) async {
    await boot(tester);
    await openPicker(tester);
    await tester.enterText(find.widgetWithText(TextField, l.cityPickerSearch), 'sao paulo');
    await wait(tester);
    await tester.tap(find.text('São Paulo').first);
    await wait(tester);
    expect(find.text('São Paulo'), findsWidgets, reason: 'the field shows the chosen city');
    await tester.tap(find.text(l.profileSave));
    await wait(tester);
    expect(sent, isNotNull);
    expect(sent!['cityId'], 'g3448439');
    expect(sent!.containsKey('cityName'), isFalse);
  });

  testWidgets('CT3: a city not on the list is typed, placed at the phone\'s zone and sent with its name', (tester) async {
    await boot(tester);
    await openPicker(tester);
    await tester.enterText(find.widgetWithText(TextField, l.cityPickerSearch), 'Pind Kalan Nowhere');
    await wait(tester);
    expect(find.text(l.cityPickerNoResults), findsOneWidget);
    await tester.tap(find.text(l.cityPickerTypeIt));
    await wait(tester);
    // What was searched is carried into the field; the line names the zone's point.
    expect(find.text('Pind Kalan Nowhere'), findsOneWidget);
    expect(find.text(l.cityTypedNote('Sao Paulo')), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('typed-city')), 'Campinas do Sul');
    await wait(tester);
    await tester.tap(find.text(l.cityTypedUse));
    await wait(tester);
    expect(find.text('Campinas do Sul'), findsWidgets, reason: 'the field shows the typed name');
    await tester.tap(find.text(l.profileSave));
    await wait(tester);
    expect(sent, {'name': 'Harjit Singh', 'cityId': 'tz:America/Sao_Paulo', 'cityName': 'Campinas do Sul'});
  });

  testWidgets('CT3: Use this city waits for a name', (tester) async {
    await boot(tester);
    await openPicker(tester);
    await tester.tap(find.text(l.cityPickerTypeIt));
    await wait(tester);
    final use = find.widgetWithText(FilledButton, l.cityTypedUse);
    expect(tester.widget<FilledButton>(use).onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('typed-city')), 'Ab');
    await wait(tester);
    expect(tester.widget<FilledButton>(use).onPressed, isNotNull);
  });
}

Future<void> wait(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
  await settle(tester);
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
  await settle(tester);
}
