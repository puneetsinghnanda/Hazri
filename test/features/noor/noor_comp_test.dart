import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/competition/data/competition_repository.dart';
import 'package:hazri/features/competition/domain/competition.dart';
import 'package:hazri/features/competition/ui/competition_screen.dart';
import 'package:hazri/features/noor/data/noor_controller.dart';
import 'package:hazri/features/noor/data/noor_player.dart';
import 'package:hazri/features/noor/domain/noor_tour.dart';
import 'package:hazri/features/noor/ui/noor_ask.dart';
import 'package:hazri/features/noor/ui/noor_spot.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:hazri/features/profile/domain/profile.dart';
import 'package:hazri/features/quiz/data/quiz_repository.dart';

import '../../app_harness.dart';
import 'noor_test.dart' show FakeNoorPlayer;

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
  _FakeApi(this.json);

  final Map<String, Object?> json;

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
      result: CompRoundResult(points: 40, timeMs: 112000, answered: 5, place: 58, overallPoints: 130, overallPlace: 26, ranked: true),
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

/// 22-noor §7 at the screen seam: the real competition page, a fake player.
void main() {
  late TestApp app;
  late FakeNoorPlayer player;
  late L l;

  setUpAll(() async => l = await L.delegate.load(const Locale('en')));

  Future<void> boot(WidgetTester tester, {bool seen = false}) async {
    player = FakeNoorPlayer();
    app = await TestApp.create(
      prefs: {'onboarding_done': true, 'noor_comp_seen_v1': seen},
      now: DateTime(2026, 12, 23, 9),
      extra: [
        competitionApiProvider.overrideWithValue(_FakeApi(_schedule())),
        quizOnlineProvider.overrideWithValue(false),
        profileProvider.overrideWithValue(_profile),
        noorPlayerFactoryProvider.overrideWithValue(() => player),
      ],
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    final router = GoRouter(
      initialLocation: '/competition',
      routes: [GoRoute(path: '/competition', builder: (_, _) => const CompetitionScreen())],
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
    // NR1's short wait on this page.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
  }

  NoorTourState tour() => app.container.read(noorTourProvider);
  NoorTourController noor() => app.container.read(noorTourProvider.notifier);

  testWidgets('§7 NR-1: the first open plays the competition tour and marks it seen', (tester) async {
    await boot(tester);
    expect(tour().tour, NoorTour.competition);
    expect(tour().index, 0);
    expect(player.opened, [noorCompetitionTour.first.asset]);
    expect(noor().seenOf(NoorTour.competition), isTrue);
    expect(find.text(l.noorPartOf(1, 6)), findsOneWidget);
    expect(find.text(l.noorCompTopic1), findsOneWidget);
    // NR7: the "?" is hidden while Noor plays.
    expect(find.byType(NoorAskButton), findsNothing);
    await noor().close();
  });

  testWidgets('§7 NR-3: once seen it does not start; the gold "?" plays it from part 1', (tester) async {
    await boot(tester, seen: true);
    expect(tour().running, isFalse);
    expect(find.byType(NoorAskButton), findsOneWidget);
    await tester.tap(find.byTooltip(l.noorCompAsk));
    await tester.pump();
    await tester.pump();
    expect(tour().tour, NoorTour.competition);
    expect(tour().index, 0);
    await noor().close();
  });

  testWidgets('§7: the cue follows the clip and the page brings the lit part into view', (tester) async {
    await boot(tester);
    for (var i = 0; i < 4; i++) {
      player.finish();
      await tester.pump();
      await tester.pump();
    }
    expect(tour().index, 4);
    player.at = const Duration(seconds: 1);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tour().cue, 'c-prizes');
    player.at = const Duration(seconds: 6);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(tour().cue, 'c-cert');
    // The lit part is on screen.
    final cert = tester.getRect(find.byWidgetPredicate((w) => w is NoorSpot && w.ids.contains('c-cert')));
    expect(cert.top, greaterThanOrEqualTo(0));
    expect(cert.bottom, lessThanOrEqualTo(844));
    for (var i = 0; i < 2; i++) {
      player.finish();
      await tester.pump();
      await tester.pump();
    }
    expect(tour().running, isFalse);
    expect(player.opened.length, 6);
    expect(find.byType(NoorAskButton), findsOneWidget);
  });

  testWidgets('§7 NR-5: while Noor plays, Invite does nothing', (tester) async {
    await boot(tester);
    await tester.tap(find.text(l.compInviteFamily), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(tour().running, isTrue);
    await noor().close();
  });

  test('§7: six clips, every cue a part of the page, every clip bundled', () {
    expect(noorCompetitionTour.map((s) => s.asset), [for (var i = 1; i <= 6; i++) 'assets/noor/comp-s0$i.mp4']);
    for (final s in noorCompetitionTour) {
      expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
      expect(s.cues, isNotEmpty);
    }
  });

  test('NR13: the ring and the wiggle', () {
    expect(noorAskRing(0, seen: false).opacity, closeTo(0.6, 1e-9));
    expect(noorAskRing(3, seen: false).opacity, 0);
    expect(noorAskRing(4.5, seen: false).opacity, closeTo(0.6, 1e-9));
    expect(noorAskRing(4.5, seen: true).opacity, greaterThan(0));
    expect(noorAskWiggle(4), 0);
    expect(noorAskWiggle(9 * 0.90), closeTo(-7, 1e-9));
  });
}
