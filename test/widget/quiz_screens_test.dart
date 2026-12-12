import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/quiz/data/quiz_repository.dart';
import 'package:hazri/features/quiz/ui/quiz_board_screen.dart';
import 'package:hazri/features/quiz/ui/quiz_home_screen.dart';
import 'package:hazri/features/quiz/ui/quiz_screen.dart';
import 'package:hazri/features/quiz/ui/quiz_today_card.dart';
import 'package:hazri/features/today/ui/today_screen.dart';

import '../app_harness.dart';

/// 14-quiz.md's screens: the Today card (QZ9-QZ12), a quiz without a profile
/// (QZ14, QZ15, QZ17, QZ23, QZ26, QZ31), the board without one (QZ29) and the
/// quiz page (QZ33).
void main() {
  late TestApp app;

  Future<L> pumpAt(
    WidgetTester tester,
    String location, {
    bool elder = false,
    DateTime? now,
    List<Override> more = const [],
  }) async {
    app = await TestApp.create(
      prefs: {'onboarding_done': true, if (elder) 'elder_mode': true},
      now: now ?? DateTime(2026, 10, 27, 9),
      extra: [
        // No profile: the quiz never reaches for the server (QZ14).
        quizOnlineProvider.overrideWithValue(false),
        quizApiProvider.overrideWith((ref) => throw StateError('the quiz called the server without a profile')),
        ...more,
      ],
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
        GoRoute(
          path: '/quiz',
          builder: (_, s) => QuizHomeScreen(category: s.uri.queryParameters['category']),
        ),
        GoRoute(
          path: '/library/:id',
          builder: (_, s) => Scaffold(body: Text('vichar ${s.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/quiz/play/:t',
          builder: (_, s) => QuizScreen(topicId: s.pathParameters['t']!),
        ),
        GoRoute(
          path: '/quiz/board',
          builder: (_, s) => QuizBoardScreen(scope: s.uri.queryParameters['scope']),
        ),
        GoRoute(
          path: '/profile-setup',
          builder: (_, _) => const Scaffold(body: Text('setup')),
        ),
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
    return L.delegate.load(const Locale('en'));
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

  // QZ11 (owner, 2026-11-18, option B): Know more and Take the quiz.
  testWidgets('on a Gurpurab the leaf\'s Know more opens the day\'s Vichar page', (tester) async {
    final l = await pumpAt(tester, '/today');
    final card = find.byType(QuizTodayCard);
    await scrollTo(tester, find.descendant(of: card, matching: find.text('PRAKASH PURAB')));
    expect(find.descendant(of: card, matching: find.text('Guru Ram Das Ji')), findsOneWidget);
    final more = find.descendant(of: card, matching: find.text(l.quizKnowMore));
    await tester.ensureVisible(more);
    await settle(tester);
    await tester.tap(more);
    await settle(tester);
    expect(find.textContaining('vichar '), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the leaf\'s Take the quiz starts the day\'s topic, Guru Ram Das Ji', (tester) async {
    final l = await pumpAt(tester, '/today');
    final card = find.byType(QuizTodayCard);
    final take = find.descendant(of: card, matching: find.text(l.quizTakeQuiz));
    await scrollTo(tester, take);
    await tester.ensureVisible(take);
    await settle(tester);
    await tester.tap(take);
    await settle(tester);
    expect(find.byType(QuizScreen), findsOneWidget);
    // The quiz is the day's topic: its name heads the question, in capitals.
    // (It looked for the name in a question's own text, and the first
    // question is drawn at random, so it failed about one run in three,
    // 2026-11-27.) The screen reads content.db for real, so wait for it.
    await settleUntil(tester, find.text('GURU RAM DAS JI'));
    expect(find.text('GURU RAM DAS JI'), findsOneWidget);
  });

  testWidgets('a tap on the leaf itself does nothing; only its buttons act', (tester) async {
    final l = await pumpAt(tester, '/today', now: DateTime(2026, 10, 28, 9));
    final card = find.byType(QuizTodayCard);
    await scrollTo(tester, find.descendant(of: card, matching: find.text(l.quizDidYouKnow.toUpperCase())));
    await tester.tap(find.descendant(of: card, matching: find.text(l.quizDidYouKnow.toUpperCase())));
    await settle(tester);
    expect(find.textContaining('vichar '), findsNothing);
    expect(find.byType(QuizScreen), findsNothing);
    expect(find.descendant(of: card, matching: find.text(l.quizTakeQuiz)), findsOneWidget);
  });

  for (final width in [360.0, 390.0, 412.0]) {
    testWidgets('at ${width.toInt()} dp the quiz card (design D) lays out and Start opens today\'s quiz', (
      tester,
    ) async {
      final l = await pumpAt(tester, '/today');
      tester.view.physicalSize = Size(width * 3, 844 * 3);
      await settle(tester);
      final pick = find.byType(QuizPickCard);
      await scrollTo(tester, find.descendant(of: pick, matching: find.text(l.quizStart)));
      await settle(tester);
      expect(find.descendant(of: pick, matching: find.text('Guru Ram Das Ji')), findsOneWidget);
      expect(find.descendant(of: pick, matching: find.text(l.quizCardLineNoProfile)), findsOneWidget);
      // No profile: no points on the card (QZ14).
      expect(find.descendant(of: pick, matching: find.textContaining(RegExp(r'pts|today$'))), findsNothing);
      final start = tester.renderObject<RenderParagraph>(find.descendant(of: pick, matching: find.text(l.quizStart)));
      expect(start.size.width, greaterThanOrEqualTo(min(start.getMaxIntrinsicWidth(double.infinity), 60) - 0.5));
      expect(tester.takeException(), isNull);
      await tester.tap(find.descendant(of: pick, matching: find.text(l.quizStart)));
      await settle(tester);
      expect(find.byType(QuizScreen), findsOneWidget);
    });
  }

  testWidgets('the quiz card offers the other categories, and a tile opens the quiz page on it', (tester) async {
    final l = await pumpAt(tester, '/today');
    final pick = find.byType(QuizPickCard);
    // Today's topic is a Guru, so Gurus is not offered again.
    await scrollTo(tester, find.descendant(of: pick, matching: find.text(l.quizPickAnother.toUpperCase())));
    await settle(tester);
    expect(find.descendant(of: pick, matching: find.text(l.quizCatGurus)), findsNothing);
    await tester.tap(find.descendant(of: pick, matching: find.text(l.quizCatGurdwaras)));
    await settle(tester);
    expect(find.byType(QuizHomeScreen), findsOneWidget);
    await settle(tester);
    // Below the leaderboard card (Q1), so scroll to it.
    await scrollTo(tester, find.text('Five Takhts').first);
    expect(find.text('Five Takhts'), findsWidgets);
    expect(find.text('Guru Nanak Dev Ji'), findsNothing);
  });

  testWidgets('both quiz cards stay on Today in elder mode (QZ9)', (tester) async {
    await pumpAt(tester, '/today', elder: true);
    expect(find.byType(QuizTodayCard, skipOffstage: false), findsOneWidget);
    expect(find.byType(QuizPickCard, skipOffstage: false), findsOneWidget);
  });

  testWidgets('the board opens on All time and Everyone (owner, 2026-12-12)', (tester) async {
    final asked = <(QuizPeriod, String)>[];
    final l = await pumpAt(
      tester,
      '/quiz/board',
      more: [
        quizBoardProvider.overrideWith((ref, key) async {
          asked.add(key);
          return const QuizBoardView(QuizBoard(played: 1, rows: [QuizBoardRow(place: 1, name: 'Puneet S.', score: 30)]));
        }),
      ],
    );
    expect(asked.first, (QuizPeriod.all, 'all'));
    expect(find.text(l.quizPlayedAllTime(1)), findsOneWidget);
    // Today, Month and All time; no Week.
    expect(find.text(l.quizPeriodToday), findsOneWidget);
    expect(find.text(l.quizPeriodMonth), findsOneWidget);
    expect(find.text('Week'), findsNothing);
    await tester.tap(find.text(l.quizPeriodMonth));
    await settle(tester);
    expect(asked.last, (QuizPeriod.month, 'all'));
  });

  testWidgets('the quiz page shows the leaderboard on a card, with no count of players (Q1, owner 2026-12-12)', (tester) async {
    final l = await pumpAt(
      tester,
      '/quiz',
      more: [
        quizBoardProvider.overrideWith((ref, key) async => const QuizBoardView(
              QuizBoard(played: 412, rows: [QuizBoardRow(place: 1, name: 'Puneet S.', score: 330)]),
            )),
      ],
    );
    expect(find.byKey(const ValueKey('quiz-board-card')), findsOneWidget);
    expect(find.text(l.quizProfileCardTitle), findsOneWidget);
    expect(find.textContaining('412'), findsNothing);
    expect(find.byIcon(Icons.leaderboard_outlined), findsNothing);
    await tester.tap(find.text('${l.quizSeeLeaderboard} ›'));
    await settle(tester);
    expect(find.text(l.quizPlayedAllTime(412)), findsOneWidget);
  });

  testWidgets('an empty Month board points to All time, where earlier quizzes are (QZ28a)', (tester) async {
    final asked = <QuizPeriod>[];
    final l = await pumpAt(
      tester,
      '/quiz/board?scope=guru-ram-das-ji',
      now: DateTime(2026, 11, 1, 11),
      more: [
        quizBoardProvider.overrideWith((ref, key) async {
          asked.add(key.$1);
          return QuizBoardView(
            key.$1 == QuizPeriod.month
                ? const QuizBoard(played: 0, rows: [])
                : const QuizBoard(played: 1, rows: [QuizBoardRow(place: 1, name: 'Puneet S.', score: 30)]),
          );
        }),
      ],
    );
    await tester.tap(find.text(l.quizPeriodMonth));
    await settle(tester);
    expect(find.text(l.quizBoardEmptyMonth), findsOneWidget);
    expect(find.text('Puneet S.'), findsNothing);
    await tester.tap(find.text(l.quizSeeAllTime));
    await settle(tester);
    expect(asked.last, QuizPeriod.all);
    expect(find.text('Puneet S.'), findsOneWidget);
  });

  testWidgets('without a profile a quiz plays on the phone, marks each answer, and earns no points', (tester) async {
    final l = await pumpAt(tester, '/quiz/play/guru-ram-das-ji');
    expect(find.text(l.quizQuestionOf(1, 5)), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      // Next waits for an answer.
      final next = find.text(i == 4 ? l.quizSeeResult : l.quizNextQuestion);
      expect(next, findsNothing);
      await tester.ensureVisible(find.text('A'));
      await tester.pump();
      await tester.tap(find.text('A'));
      await tester.pump();
      expect(find.text('A'), findsNothing); // marked: the letters give way to ticks and crosses
      // Marked at once: Right, or the answer named (design A, 2026-10-28).
      expect(
        find.textContaining(RegExp('^(${l.quizRight}|${RegExp.escape(l.quizTheAnswerIs('')).trim()})')),
        findsOneWidget,
      );
      // Next question appears only once an answer is in (no greyed-out button).
      expect(find.text(i == 4 ? l.quizSeeResult : l.quizNextQuestion), findsOneWidget);
      await tester.tap(next);
      await settle(tester);
    }
    expect(find.text(l.quizResultTitle), findsOneWidget);
    expect(find.textContaining('+'), findsNothing);
    expect(find.text(l.quizPointsNeedConnection), findsNothing);
    expect(find.text(l.quizMakeProfileToEarn), findsOneWidget);
    expect(find.text(l.quizShareButton), findsOneWidget);
    expect(find.text(l.quizSeeLeaderboard), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving part-way asks first (QZ17)', (tester) async {
    final l = await pumpAt(tester, '/quiz/play/five-takhts');
    await tester.ensureVisible(find.text('B'));
    await tester.pump();
    await tester.tap(find.text('B'));
    await tester.pump();
    await tester.tap(find.byTooltip(l.actionClose));
    await settle(tester);
    expect(find.text(l.quizLeaveTitle), findsOneWidget);
    await tester.tap(find.text(l.quizKeepGoing));
    await settle(tester);
    expect(find.text(l.quizNextQuestion), findsOneWidget);
  });

  testWidgets('the board without a profile asks for one and says it needs a connection (QZ29, QZ30)', (tester) async {
    final l = await pumpAt(tester, '/quiz/board?scope=guru-ram-das-ji');
    expect(find.text(l.quizProfileCardTitle), findsOneWidget);
    expect(find.text(l.quizBoardOffline), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the quiz page: coming up, the six categories, today\'s category open (6A)', (tester) async {
    final l = await pumpAt(tester, '/quiz');
    await scrollTo(tester, find.text(l.quizComingUp.toUpperCase()));
    expect(find.text(l.quizComingUp.toUpperCase()), findsOneWidget);
    for (final label in [l.quizCatAll, l.quizCatGurus, l.quizCatGurdwaras, l.quizCatBanis]) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    // The row of tiles scrolls sideways, as the design's does.
    await tester.drag(find.text(l.quizCatBanis).first, const Offset(-300, 0));
    await settle(tester);
    expect(find.text(l.quizCatCulture), findsWidgets);
    await tester.drag(find.text(l.quizCatCulture).first, const Offset(300, 0));
    await settle(tester);
    expect(find.text(l.quizCount(11)), findsOneWidget);
    await tester.tap(find.text(l.quizCatGurdwaras).first);
    await settle(tester);
    expect(find.text(l.quizCount(2)), findsOneWidget);
    expect(find.text('Five Takhts'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
