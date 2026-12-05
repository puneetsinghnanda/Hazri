import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/app/router.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:hazri/features/profile/data/profile_trace.dart';
import 'package:hazri/features/profile/ui/city_field.dart';
import 'package:hazri/features/profile/ui/profile_made_screen.dart';
import 'package:hazri/features/profile/ui/profile_screen.dart';
import 'package:http/http.dart' as http;

import '../app_harness.dart';
import 'profile/profile_fakes.dart';

/// The owner's path of 2026-12-01, end to end through the app's own router,
/// against a server that remembers what it was told: Today says Set up your
/// profile, the profile is made, Welcome, Today, the profile icon. It must
/// show the profile, never "No profile found".
///
/// Every earlier test answered GET /profile from a fixed table, so a profile
/// made in a test was never there to be read back, and none of them opened
/// the Profile screen after setup.
void main() {
  late TestApp app;
  late FakeServer server;
  Map<String, Object?>? stored;

  http.Response json(int status, Object body) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

  setUp(() {
    stored = null;
    server = FakeServer();
    // The server's own rule: GET answers the profile POST made, or NO_PROFILE.
    server.routes['GET /profile'] =
        (_) => stored == null ? json(404, errorJson('NO_PROFILE')) : json(200, {'profile': stored});
    server.routes['POST /profile'] = (body) {
      if (stored != null) return json(409, errorJson('PROFILE_ALREADY_EXISTS'));
      stored = {...profileJson(name: body['name']! as String, email: body['email'] as String?), 'cityId': body['cityId']};
      return json(201, {'profile': stored});
    };
  });

  tearDown(() => app.dispose());

  Future<void> net(WidgetTester tester) async {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 150)));
    await settle(tester);
  }

  testWidgets('Today -> Set up your profile -> Welcome -> Today -> the profile icon shows the profile', (tester) async {
    final l = await L.delegate.load(const Locale('en'));
    app = await TestApp.create(prefs: {'onboarding_done': true}, now: DateTime(2026, 12, 1, 22), extra: server.overrides());
    usePhoneFrame(tester);
    final GoRouter router = app.container.read(routerProvider);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: app.container,
      child: MaterialApp.router(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        theme: HazriTheme.light(),
        routerConfig: router,
      ),
    ));
    await net(tester);

    // Start-up asked the server, which had no profile: Today offers setup.
    expect(app.container.read(profileControllerProvider), isA<ProfileNone>());

    // The banner opens Profile Setup.
    router.push(Routes.profileSetup);
    await net(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Akshnoor Kaur');
    await tester.tap(find.byType(CityField));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, l.cityPickerSearch), 'Ludh');
    await settle(tester);
    await tester.tap(find.text('Ludhiana').last);
    await settle(tester);
    await tester.tap(find.text(l.profileSave));
    await net(tester);

    expect(find.byType(ProfileMadeScreen), findsOneWidget);
    expect(stored, isNotNull, reason: 'the server made the profile');
    await tester.tap(find.text(l.profileMadeToday));
    await net(tester);

    // The profile icon on Today.
    router.push(Routes.profile);
    await net(tester);
    await net(tester);

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(l.profileNone), findsNothing);
    expect(find.text('Akshnoor Kaur'), findsWidgets);
    expect(app.container.read(profileControllerProvider), isA<ProfileLoaded>());

    // R14: the trace tells the story, and holds no name.
    final trace = app.container.read(profileTraceProvider).lines.join('\n');
    expect(trace, contains('controller built (#'));
    expect(trace, contains(': 404 NO_PROFILE'));
    expect(trace, contains('profile set by the app'));
    expect(trace, contains('Profile screen opened on: ProfileLoaded'));
    expect(trace, isNot(contains('Akshnoor')));
    expect(trace, isNot(contains('ludhiana')));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('the same path when start-up\'s NO_PROFILE reaches the phone only after the profile was made', (tester) async {
    // Sent and answered by the server before setup (16:35:57 in the owner\'s
    // log), delivered late: a slow network or a cold start.
    final late = server.hold('GET', '/profile');
    final l = await L.delegate.load(const Locale('en'));
    app = await TestApp.create(prefs: {'onboarding_done': true}, now: DateTime(2026, 12, 1, 22), extra: server.overrides());
    usePhoneFrame(tester);
    final GoRouter router = app.container.read(routerProvider);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: app.container,
      child: MaterialApp.router(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        theme: HazriTheme.light(),
        routerConfig: router,
      ),
    ));
    await net(tester);


    // The banner opens Profile Setup.
    router.push(Routes.profileSetup);
    await net(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Akshnoor Kaur');
    await tester.tap(find.byType(CityField));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, l.cityPickerSearch), 'Ludh');
    await settle(tester);
    await tester.tap(find.text('Ludhiana').last);
    await settle(tester);
    await tester.tap(find.text(l.profileSave));
    await net(tester);

    expect(find.byType(ProfileMadeScreen), findsOneWidget);
    late.complete();
    await net(tester);
    expect(stored, isNotNull, reason: 'the server made the profile');
    await tester.tap(find.text(l.profileMadeToday));
    await net(tester);

    // The profile icon on Today.
    router.push(Routes.profile);
    await net(tester);
    await net(tester);

    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.text(l.profileNone), findsNothing);
    expect(find.text('Akshnoor Kaur'), findsWidgets);
    expect(app.container.read(profileControllerProvider), isA<ProfileLoaded>());

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  });

  testWidgets('a stale "no profile" never shows: the Profile screen waits for its own answer', (tester) async {
    final l = await L.delegate.load(const Locale('en'));
    app = await TestApp.create(prefs: {'onboarding_done': true}, now: DateTime(2026, 12, 1, 22), extra: server.overrides());
    usePhoneFrame(tester);
    final GoRouter router = app.container.read(routerProvider);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: app.container,
      child: MaterialApp.router(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        theme: HazriTheme.light(),
        routerConfig: router,
      ),
    ));
    await net(tester);
    // The phone believes there is none (start-up's answer); the server has
    // one by now (made 22 seconds later in the owner's log, 2026-12-01).
    expect(app.container.read(profileControllerProvider), isA<ProfileNone>());
    stored = {...profileJson(name: 'Akshnoor Kaur', email: null), 'cityId': 'ludhiana'};

    final answer = server.hold('GET', '/profile');
    router.push(Routes.profile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(l.profileNone), findsNothing, reason: 'the old verdict, before the screen\'s own question was answered');

    answer.complete();
    await net(tester);
    expect(find.text(l.profileNone), findsNothing);
    expect(find.text('Akshnoor Kaur'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 5));
  });
}
