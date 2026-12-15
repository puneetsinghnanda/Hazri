import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/core/widgets/surfaces.dart';
import 'package:hazri/core/backend/api_exception.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/competition/data/competition_repository.dart';
import 'package:hazri/features/competition/domain/competition.dart';
import 'package:hazri/features/competition/ui/comp_board_screen.dart';
import 'package:hazri/features/competition/ui/comp_certificate_screen.dart';
import 'package:hazri/features/competition/ui/comp_invite.dart';
import 'package:hazri/features/competition/ui/comp_play_screen.dart';
import 'package:hazri/features/competition/ui/competition_screen.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:hazri/features/profile/domain/profile.dart';
import 'package:hazri/features/quiz/data/quiz_repository.dart';
import 'package:hazri/features/quiz/ui/quiz_home_screen.dart';
import 'package:hazri/features/today/ui/today_screen.dart';

import '../app_harness.dart';

Map<String, Object?> _schedule({Map<String, Object?>? me}) => {
  'today': '2026-12-23',
  'competition': {
    'id': 'sahibzade-2026',
    'status': 'PUBLISHED',
    'title': {'en': 'Sahibzade Shaheedi Quiz'},
    'subtitle': {'en': 'A round each day of the Saka.'},
    'prizes': {'en': 'A Sikh history book set'},
    'promoFromDay': '2026-12-15',
    'resultsUntilDay': '2026-12-31',
    'reminderMorning': '07:00',
    'reminderLastCall': '21:00',
    'seconds': 30,
    'questions': 5,
    'players': 1840,
    'rounds': [
      for (var n = 1; n <= 8; n++)
        {
          'n': n,
          'day': '2026-12-${(20 + n).toString().padLeft(2, '0')}',
          'title': {'en': n == 3 ? 'Saka Chamkaur Sahib' : 'Round title $n'},
        },
    ],
  },
  'me': me,
};

class _FakeApi implements CompetitionApi {
  _FakeApi(this.json, {this.ranked = true});

  final Map<String, Object?> json;
  final bool ranked;
  Object? startError;
  final sent = <String?>[];

  @override
  Map<String, Object?>? saved() => json;

  @override
  Future<Map<String, Object?>> fetch() async => json;

  @override
  Future<CompStep> start(String id, int n) async => startError != null ? throw startError! : const CompStep(
    question: CompQuestion(index: 0, total: 5, q: 'At Chamkaur, how many Singhs?', options: ['Two', 'Five', 'Eleven', 'Forty'], secondsLeft: 30),
  );

  @override
  Future<CompStep> answer(String id, int n, int index, String? choice) async {
    sent.add(choice);
    return CompStep(
      result: CompRoundResult(points: 40, timeMs: 112000, answered: 5, place: 58, overallPoints: 130, overallPlace: 26, ranked: ranked),
    );
  }

  @override
  Future<CompBoard> board(String id, String round) async => CompBoard.fromJson({
    'played': 1840,
    'rows': [
      {'place': 1, 'name': 'Manpreet S.', 'cityName': 'Amritsar', 'points': 150, 'timeMs': 281000},
      {'place': 2, 'name': 'Gurleen K.', 'cityName': 'Brampton', 'points': 150, 'timeMs': 302000},
      {'place': 3, 'name': 'Jasleen K.', 'cityName': 'Delhi', 'points': 140, 'timeMs': 295000},
    ],
    'above': {'place': 25, 'name': 'Ravinder S.', 'points': 130, 'timeMs': 341000},
    'me': {'place': 26, 'name': 'Harleen K.', 'points': 130, 'timeMs': 352000, 'you': true},
    'below': {'place': 27, 'name': 'Amrit K.', 'points': 130, 'timeMs': 363000},
  });

  @override
  Future<List<CompAnswerRound>> answers(String id) async => const [];
}

const _profile = Profile(profileId: 'p1', name: 'Harleen Kaur', email: null, cityId: 'ludhiana', emailVerified: false);

/// 24-quiz-competition's screens: Today's card (QC15), the quiz page (QC16),
/// the promotion (QC17), a round (QC5-QC8), the board (QC9, QC10).
void main() {
  late TestApp app;
  late _FakeApi api;

  Future<void> pumpAt(
    WidgetTester tester,
    String location, {
    required DateTime now,
    Map<String, Object?>? me,
    bool profile = true,
    Map<String, Object> prefs = const {},
    String? realJson,
  }) async {
    api = _FakeApi(realJson != null ? Map<String, Object?>.from(jsonDecode(realJson) as Map) : _schedule(me: me), ranked: profile);
    app = await TestApp.create(
      prefs: {'onboarding_done': true, ...prefs},
      now: now,
      extra: [
        competitionApiProvider.overrideWithValue(api),
        quizOnlineProvider.overrideWithValue(false),
        if (profile) profileProvider.overrideWithValue(_profile),
      ],
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
        GoRoute(path: '/quiz', builder: (_, _) => const QuizHomeScreen()),
        GoRoute(path: '/competition', builder: (_, _) => const CompetitionScreen()),
        GoRoute(path: '/competition/play/:n', builder: (_, s) => CompPlayScreen(n: int.parse(s.pathParameters['n']!))),
        GoRoute(path: '/competition/board', builder: (_, s) => CompBoardScreen(round: s.uri.queryParameters['round'])),
        GoRoute(path: '/competition/certificate', builder: (_, _) => const CompCertificateScreen()),
        GoRoute(path: '/profile-setup', builder: (_, _) => const Scaffold(body: Text('setup'))),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: app.container,
        child: MaterialApp.router(
          locale: const Locale('en'),
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          theme: HazriTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
  }

  testWidgets('QC15: on a round day Today leads with the card and Play opens the round', (tester) async {
    await pumpAt(tester, '/today', now: DateTime(2026, 12, 23, 9), me: {'points': 90, 'timeMs': 200000, 'place': 31, 'rounds': {'1': {'points': 50, 'timeMs': 94000, 'done': true}, '2': {'points': 40, 'timeMs': 118000, 'done': true}}});
    expect(find.text('Sahibzade Shaheedi Quiz'), findsOneWidget);
    expect(find.text('Round 3 · Saka Chamkaur Sahib'), findsOneWidget);
    expect(find.textContaining("You're #31"), findsOneWidget);
    await tester.tap(find.text('Play'));
    await settle(tester);
    expect(find.text('Saka Chamkaur Sahib'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await settle(tester);
    expect(find.text('At Chamkaur, how many Singhs?'), findsOneWidget);
    // QC12: nothing says right or wrong.
    await tester.tap(find.text('Five'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Answer saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(api.sent, ['B']);
    expect(find.text('Round 3 done'), findsOneWidget);
    expect(find.text('#58'), findsOneWidget);
    expect(find.text('#26'), findsOneWidget);
  });

  testWidgets('QC15: once today\'s round is played the card says so', (tester) async {
    await pumpAt(tester, '/today', now: DateTime(2026, 12, 23, 9), me: {'points': 130, 'timeMs': 300000, 'place': 26, 'rounds': {'3': {'points': 40, 'timeMs': 125000, 'done': true}}});
    expect(find.text('Round 3 done today'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('QC17, design 1A: before it starts, the header turns maroon with the countdown, and How it works opens the page', (tester) async {
    await pumpAt(tester, '/today', now: DateTime(2026, 12, 16, 9));
    expect(find.text('Sahibzade Shaheedi Quiz'), findsOneWidget);
    expect(find.text('hours'), findsOneWidget);
    expect(find.text('Invite'), findsOneWidget);
    // No sheet any more: nothing to close.
    expect(find.textContaining('Close'), findsNothing);
    await tester.tap(find.text('How it works'));
    await settle(tester);
    expect(find.text('Starts in'), findsOneWidget);
    expect(find.text('Top 3'), findsOneWidget);
    expect(find.text('One round a day'), findsOneWidget);
  });

  testWidgets('QC17: during the rounds the header is navy again', (tester) async {
    await pumpAt(tester, '/today', now: DateTime(2026, 12, 23, 9));
    expect(find.text('hours'), findsNothing);
  });

  testWidgets('QC17: the server answer itself, in the promotion, for a tester', (tester) async {
    await pumpAt(tester, '/today', now: DateTime(2026, 12, 11, 17), realJson: r'''{"today":"2026-12-11","competition":{"id":"mRS9hp4cEbEAEeD5ScAG","status":"TEST","title":{"en":"Sahibzade Shaheedi Quiz","pa":"","hi":""},"subtitle":{"en":"s","pa":"","hi":""},"prizes":{"en":"p","pa":"","hi":""},"phase":"promo","promoFromDay":"2026-12-10","firstDay":"2026-12-21","lastDay":"2026-12-22","answersDay":"2026-12-23","resultsUntilDay":"2026-12-31","reminderMorning":"07:00","reminderLastCall":"21:00","seconds":30,"questions":5,"rounds":[{"n":1,"day":"2026-12-21","title":{"en":"Round 1","pa":"","hi":""},"reminder":null},{"n":2,"day":"2026-12-22","title":{"en":"Round 2","pa":"","hi":""},"reminder":null}],"players":0},"me":{"ranked":true,"points":0,"timeMs":0,"place":null,"rounds":{}}}''');
    expect(find.text('How it works'), findsOneWidget);
  });

  testWidgets('QC16: the quiz page leads with the competition, live and with prizes', (tester) async {
    await pumpAt(tester, '/quiz', now: DateTime(2026, 12, 23, 9));
    expect(find.text('LIVE NOW'), findsOneWidget);
    expect(find.text('Prizes for top 3'), findsOneWidget);
    expect(find.text('Everyone who plays gets a certificate'), findsOneWidget);
    expect(find.text('Play round 3'), findsOneWidget);
  });

  testWidgets('QC14, design P1: the rounds as a timeline, the podium, how it works as tiles', (tester) async {
    await pumpAt(tester, '/competition', now: DateTime(2026, 12, 23, 9), me: {'points': 90, 'timeMs': 200000, 'place': 31, 'rounds': {'1': {'points': 50, 'timeMs': 94000, 'done': true}}});
    expect(find.text('Saka Chamkaur Sahib'), findsOneWidget);
    expect(find.textContaining('Play now'), findsOneWidget);
    expect(find.text('50 points · 1m 34s'), findsOneWidget);
    expect(find.text('1840'), findsOneWidget);
    expect(find.text('#31'), findsOneWidget);
    expect(find.text('Everyone who plays gets a certificate'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Invite family to play'), 200);
    expect(find.text('Ties: faster wins'), findsOneWidget);
    await tester.tap(find.textContaining('Play now'));
    await settle(tester);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('QC18b: a late joiner with no round played is told how many rounds are left', (tester) async {
    await pumpAt(tester, '/competition', now: DateTime(2026, 12, 23, 9));
    expect(find.byKey(const ValueKey('comp-late-join')), findsOneWidget);
    expect(find.text('6 rounds left. Play one to earn your certificate.'), findsOneWidget);
    expect(find.text('Everyone who plays gets a certificate'), findsNothing);
  });

  testWidgets('QC14: three prize lines go one on each place of the podium', (tester) async {
    final json = _schedule();
    (json['competition']! as Map)['prizes'] = {'en': 'Books and langar seva\nSikh history books\nA book'};
    await pumpAt(tester, '/competition', now: DateTime(2026, 12, 16, 9), realJson: jsonEncode(json));
    expect(find.text('Books and langar seva'), findsOneWidget);
    expect(find.text('A book'), findsOneWidget);
  });

  testWidgets('QC16, design I1: the invite picture sells the quiz and the app', (tester) async {
    final comp = CompView.parse(jsonDecode(jsonEncode(_schedule())) as Map<String, Object?>, '2026-12-16').competition!;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        theme: HazriTheme.light(),
        home: Center(child: CompInviteCard(comp: comp, language: 'en')),
      ),
    );
    expect(find.text('How well do you know the Saka?'), findsOneWidget);
    expect(find.text('Win Sikh history books'), findsOneWidget);
    expect(find.text('Free · no ads · no sign-up'), findsOneWidget);
    expect(find.text('hazri.me'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QC16: the invite message names the dates and the link, not the rounds', (tester) async {
    late L l;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: Builder(builder: (c) {
          l = L.of(c);
          return const SizedBox();
        }),
      ),
    );
    final text = l.compInviteMessage('Sahibzade Shaheedi Quiz', '21 Dec', '28 Dec', kCompetitionLink);
    expect(text, contains('From 21 Dec to 28 Dec'));
    expect(text, contains('https://hazri.me/c'));
    expect(text, isNot(contains('/competition')));
    expect(text, isNot(contains('8 rounds')));
  });

  testWidgets('QC9, QC10: the board shows the podium, me between my neighbours, and the seconds to pass', (tester) async {
    await pumpAt(tester, '/competition/board', now: DateTime(2026, 12, 23, 9));
    expect(find.text('Manpreet S.'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
    expect(find.text('Ravinder S.'), findsOneWidget);
    expect(find.textContaining('11 seconds faster'), findsOneWidget);
  });

  testWidgets('QC13: without a profile the certificate asks for one', (tester) async {
    await pumpAt(tester, '/competition/certificate', now: DateTime(2026, 12, 23, 9), profile: false);
    expect(find.text('Make your Hazri card'), findsOneWidget);
  });

  testWidgets('QC4a: without a profile the round is played, with the would-be place and a way to make the card', (tester) async {
    await pumpAt(tester, '/competition/play/3', now: DateTime(2026, 12, 23, 9), profile: false);
    expect(find.text('Make your Hazri card'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await settle(tester);
    await tester.tap(find.text('Five'));
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.text('Round 3 done'), findsOneWidget);
    expect(find.text('Your points would put you at #26'), findsOneWidget);
    expect(find.textContaining('Make your Hazri card'), findsOneWidget);
  });

  testWidgets('QC5: a round already played opens as done, with its points, not as a problem', (tester) async {
    await pumpAt(tester, '/competition/play/3', now: DateTime(2026, 12, 23, 9), me: {'points': 130, 'timeMs': 300000, 'place': 26, 'rounds': {'3': {'points': 40, 'timeMs': 112000, 'done': true}}});
    api.startError = const ApiException(statusCode: 409, code: 'COMP_ALREADY_PLAYED');
    await tester.tap(find.text('Start'));
    await settle(tester);
    expect(find.text('Round 3 done'), findsOneWidget);
    expect(find.textContaining('1m 52s'), findsOneWidget);
    expect(find.text('#26'), findsOneWidget);
    expect(find.text('You have played this round.'), findsNothing);
  });

  testWidgets('QC8: a result whose place the server could not count still shows the points', (tester) async {
    final r = CompRoundResult.fromJson({'points': 40, 'timeMs': 112000, 'place': null, 'overallPoints': 40, 'overallPlace': null});
    expect(r.place, isNull);
    expect(r.points, 40);
  });

  testWidgets('QC4a: without a profile no place is claimed on Today', (tester) async {
    await pumpAt(tester, '/today', now: DateTime(2026, 12, 23, 9), profile: false, me: {'ranked': false, 'points': 90, 'timeMs': 200000, 'place': 31, 'rounds': {'1': {'points': 50, 'timeMs': 94000, 'done': true}}});
    expect(find.text('Round 3 · Saka Chamkaur Sahib'), findsOneWidget);
    expect(find.textContaining("You're #31"), findsNothing);
  });

  testWidgets('QC13: with a round played, the certificate of participation', (tester) async {
    await pumpAt(tester, '/competition/certificate', now: DateTime(2026, 12, 29, 9), me: {'points': 320, 'timeMs': 900000, 'place': 41, 'rounds': {'1': {'points': 40, 'timeMs': 100000, 'done': true}}});
    expect(find.text('CERTIFICATE'), findsOneWidget);
    expect(find.text('OF PARTICIPATION'), findsOneWidget);
    expect(find.text('Harleen Kaur'), findsOneWidget);
    expect(find.text('FOR HAZRI'), findsOneWidget);
    expect(find.textContaining('HZ-SSQ26-'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('QC13, design R2: the top three get a certificate of merit with their place', (tester) async {
    await pumpAt(tester, '/competition/certificate', now: DateTime(2026, 12, 29, 9), me: {'points': 400, 'timeMs': 900000, 'place': 2, 'rounds': {'1': {'points': 50, 'timeMs': 100000, 'done': true}}});
    expect(find.text('OF MERIT'), findsOneWidget);
    expect(find.textContaining('for securing 2nd place'), findsOneWidget);
  });

  testWidgets('QC13a, design L2: while the rounds run the certificate is locked and Share waits', (tester) async {
    await pumpAt(tester, '/competition/certificate', now: DateTime(2026, 12, 23, 9), me: {'points': 90, 'timeMs': 200000, 'place': 26, 'rounds': {'1': {'points': 50, 'timeMs': 100000, 'done': true}, '2': {'points': 40, 'timeMs': 100000, 'done': true}}});
    expect(find.byKey(const ValueKey('cert-locked')), findsOneWidget);
    expect(find.text('Locked until 29 Dec'), findsOneWidget);
    expect(find.text('2 of 8 rounds played'), findsOneWidget);
    final share = tester.widget<PrimaryButton>(find.widgetWithText(PrimaryButton, 'Share opens on 29 Dec'));
    expect(share.onPressed, isNull);
    expect(find.text('Share'), findsNothing);
  });

  testWidgets('QC13a: one round of eight still earns the certificate once it is over, saying 1 of 8', (tester) async {
    await pumpAt(tester, '/competition/certificate', now: DateTime(2026, 12, 29, 9), me: {'points': 50, 'timeMs': 100000, 'place': 300, 'rounds': {'4': {'points': 50, 'timeMs': 100000, 'done': true}}});
    expect(find.byKey(const ValueKey('cert-locked')), findsNothing);
    expect(find.text('1 of 8'), findsOneWidget);
    expect(find.text('#300'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('QC20, design W1: after the rounds the header shows the winners and a winner gets the prize card', (tester) async {
    await pumpAt(tester, '/competition', now: DateTime(2026, 12, 29, 9), me: {'points': 150, 'timeMs': 302000, 'place': 2, 'rounds': {'1': {'points': 50, 'timeMs': 100000, 'done': true}}});
    expect(find.byKey(const ValueKey('comp-winners')), findsOneWidget);
    expect(find.text('Manpreet S.'), findsOneWidget);
    expect(find.textContaining('WINNERS ANNOUNCED'), findsOneWidget);
    expect(find.byKey(const ValueKey('comp-winner-card')), findsOneWidget);
    expect(find.text('YOU WON 2ND PLACE'), findsOneWidget);
    expect(find.text('A Sikh history book set'), findsWidgets);
    // The test profile has no email or phone: it asks for one.
    expect(find.text('Add contact'), findsOneWidget);
  });

  testWidgets('QC20: no prize card below the top three', (tester) async {
    await pumpAt(tester, '/competition', now: DateTime(2026, 12, 29, 9), me: {'points': 50, 'timeMs': 100000, 'place': 300, 'rounds': {'4': {'points': 50, 'timeMs': 100000, 'done': true}}});
    expect(find.byKey(const ValueKey('comp-winners')), findsOneWidget);
    expect(find.byKey(const ValueKey('comp-winner-card')), findsNothing);
  });

  test('QC20: the contact is masked', () {
    expect(maskEmail('harleen@gmail.com'), 'h•••@gmail.com');
    expect(maskPhone('+91 98123 44521'), '+9198•••• 4521');
  });

  testWidgets('QC13a: no round played, no certificate', (tester) async {
    await pumpAt(tester, '/competition/certificate', now: DateTime(2026, 12, 29, 9), me: {'points': 0, 'timeMs': 0, 'rounds': {}});
    expect(find.text('CERTIFICATE'), findsNothing);
    expect(find.textContaining("so there's no certificate"), findsOneWidget);
  });

  test('QC13: a certificate number is the same each time for the same person', () {
    final comp = CompView.parse(jsonDecode(jsonEncode(_schedule())) as Map<String, Object?>, '2026-12-23').competition!;
    final a = compCertificateNumber(comp, 'p1');
    expect(a, matches(RegExp(r'^HZ-SSQ26-\d{5}$')));
    expect(compCertificateNumber(comp, 'p1'), a);
    expect(compCertificateNumber(comp, 'p2'), isNot(a));
  });

  test('the kept schedule parses', () {
    final v = CompView.parse(jsonDecode(jsonEncode(_schedule())) as Map<String, Object?>, '2026-12-23');
    expect(v.phase, CompPhase.live);
    expect(v.todaysRound?.n, 3);
  });
}
