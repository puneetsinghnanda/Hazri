import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/widgets/surfaces.dart';
import 'package:hazri/features/feedback/data/feedback_api.dart';
import 'package:hazri/features/feedback/ui/feedback_screen.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:http/http.dart' as http;

import '../app_harness.dart';
import 'profile/profile_fakes.dart';

/// docs/features/20-feedback.md at the screen seam, against a fake server.
void main() {
  late FakeServer server;
  late L l;
  final sent = <Map<String, Object?>>[];

  setUpAll(() async => l = await L.delegate.load(const Locale('en')));

  http.Response json(int status, Object body) =>
      http.Response(jsonEncode(body), status, headers: {'content-type': 'application/json; charset=utf-8'});

  setUp(() {
    sent.clear();
    server = FakeServer();
    server.on('GET', '/profile', 200, {'profile': profileJson(name: 'Akshnoor Kaur', email: 'ak@example.com', cityId: 'ludhiana')});
    server.routes['POST /feedback'] = (body) {
      sent.add(body);
      return json(201, {'result': 'FEEDBACK_SENT', 'id': 'f1'});
    };
  });

  Future<TestApp> open(WidgetTester tester, {bool withProfile = true}) async {
    if (!withProfile) server.on('GET', '/profile', 404, errorJson('NO_PROFILE'));
    final app = await TestApp.create(prefs: {'onboarding_done': true}, extra: server.overrides());
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    app.container.read(profileControllerProvider);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pumpWidget(app.wrapRouted(const FeedbackScreen()));
    await settle(tester);
    return app;
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(FeedbackScreen.submitKey));
    await tester.tap(find.byKey(FeedbackScreen.submitKey));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await settle(tester);
  }

  Finder message() => find.widgetWithText(TextField, l.feedbackHint);

  testWidgets('FB1-FB4: sends the kind, the message and the contact, never a name or city', (tester) async {
    await open(tester);
    // FB3: the contact comes from the profile.
    expect(find.text('ak@example.com'), findsOneWidget);
    await tester.tap(find.text(l.feedbackKindProblem));
    await tester.enterText(message(), '  The reminder did not come  ');
    await settle(tester);
    await submit(tester);
    expect(sent.single['kind'], 'problem');
    expect(sent.single['message'], 'The reminder did not come');
    expect(sent.single['contact'], 'ak@example.com');
    expect(sent.single.keys, isNot(contains('name')));
    expect(sent.single.keys, isNot(contains('cityId')));
    expect(sent.single['language'], 'en');
    // Thank you, then Send another empties the message.
    expect(find.text(l.feedbackSent), findsOneWidget);
    await tester.tap(find.text(l.feedbackAnother));
    await settle(tester);
    expect(tester.widget<TextField>(message()).controller!.text, isEmpty);
  });

  testWidgets('FB1: without a profile, an empty contact, and nothing to send until there is a message', (tester) async {
    await open(tester, withProfile: false);
    expect(tester.widget<PrimaryButton>(find.byKey(FeedbackScreen.submitKey)).onPressed, isNull);
    await tester.enterText(message(), 'Thank you for Hazri');
    await settle(tester);
    await submit(tester);
    expect(sent.single['kind'], 'idea');
    expect(sent.single.keys, isNot(contains('contact')));
  });

  testWidgets('FB2: 255 characters as the server counts them, Gurmukhi vowel signs included', (tester) async {
    await open(tester);
    await tester.enterText(message(), 'ਕਿ' * 200); // 400 code points
    await settle(tester);
    final typed = tester.widget<TextField>(message()).controller!.text;
    expect(typed.runes.length, lessThanOrEqualTo(kFeedbackMaxChars));
    await tester.enterText(message(), 'ਵ' * kFeedbackMaxChars);
    await settle(tester);
    expect(find.text('255 / 255'), findsOneWidget);
  });

  testWidgets('FB6: the sixth message of a day is refused with a reason the reader can act on', (tester) async {
    server.routes['POST /feedback'] = (_) => json(429, errorJson('RATE_LIMITED', {'retryAfterSeconds': 3600}));
    await open(tester);
    await tester.enterText(message(), 'one more');
    await settle(tester);
    await submit(tester);
    expect(find.text(l.feedbackLimit), findsOneWidget);
    expect(find.text(l.feedbackSent), findsNothing);
  });

  testWidgets('FB3: a contact that is neither an email nor a phone is shown under the field', (tester) async {
    server.routes['POST /feedback'] =
        (_) => json(400, errorJson('VALIDATION_ERROR', {'fields': {'contact': 'Not an email or phone number'}}));
    await open(tester);
    await tester.enterText(message(), 'hello');
    await settle(tester);
    await submit(tester);
    expect(find.text(l.feedbackContactInvalid), findsOneWidget);
  });
}
