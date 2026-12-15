import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/features/noor/data/noor_player.dart';
import 'features/noor/noor_test.dart' show FakeNoorPlayer;
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/competition/data/competition_repository.dart';
import 'package:hazri/features/competition/domain/competition.dart';
import 'package:hazri/features/competition/ui/comp_board_screen.dart';
import 'package:hazri/features/competition/ui/comp_certificate_screen.dart';
import 'package:hazri/features/competition/ui/comp_invite.dart';
import 'package:hazri/features/competition/ui/competition_screen.dart';
import 'package:hazri/features/profile/data/profile_controller.dart';
import 'package:hazri/features/profile/domain/profile.dart';
import 'package:hazri/features/quiz/data/quiz_repository.dart';
import 'package:hazri/features/quiz/ui/quiz_board_screen.dart';
import 'package:hazri/features/quiz/ui/quiz_home_screen.dart';
import 'package:hazri/features/today/ui/today_screen.dart';

import 'app_harness.dart';

/// Renders the quiz competition's round-7 screens (24-quiz-competition QC13,
/// QC14, QC16, QC17; 05-today T12) to /tmp/comp-*.png with the real fonts.
/// Not a `*_test.dart`: run it by name when they need checking by eye.
///
///     flutter test test/comp_render_check.dart
Map<String, Object?> _schedule(String today, {Map<String, Object?>? me}) => {
  'today': today,
  'competition': {
    'id': 'sahibzade-2026',
    'status': 'PUBLISHED',
    'title': {'en': 'Sahibzade Shaheedi Quiz', 'pa': 'ਸਾਹਿਬਜ਼ਾਦੇ ਸ਼ਹੀਦੀ ਕੁਇਜ਼', 'hi': 'साहिबज़ादे शहीदी क्विज़'},
    'subtitle': {'en': 'A round each day of the Saka, from leaving Sri Anandpur Sahib to the shaheedi at Sirhind'},
    'prizes': {'en': 'Books + langar seva in your name\nSikh history books\nSikh history books'},
    'promoFromDay': '2026-12-10',
    'resultsUntilDay': '2026-12-31',
    'reminderMorning': '07:00',
    'seconds': 30,
    'questions': 5,
    'players': 1840,
    'rounds': [
      for (final (i, t) in const [
        'Leaving Sri Anandpur Sahib', 'Separation at the Sirsa', 'Saka Chamkaur Sahib', 'Bhai Sangat Singh Ji',
        'Mata Gujri Ji and the Thanda Burj', 'The court at Sirhind', 'The steadfastness of the Sahibzade', 'Shaheedi of the younger Sahibzade',
      ].indexed)
        {'n': i + 1, 'day': '2026-12-${21 + i}', 'title': {'en': t}},
    ],
  },
  'me': me,
};

class _Api implements CompetitionApi {
  _Api(this.json);
  final Map<String, Object?> json;
  @override
  Map<String, Object?>? saved() => json;
  @override
  Future<Map<String, Object?>> fetch() async => json;
  @override
  Future<CompBoard> board(String id, String round) async {
    Map<String, Object?> r(int place, String name, String city, int points, int ms, {bool you = false}) =>
        {'place': place, 'name': name, 'cityId': city, 'points': points, 'timeMs': ms, 'you': you};
    final rows = [
      r(1, 'Simran K.', 'ludhiana', 150, 212000), r(2, 'Gurpreet S.', 'amritsar', 150, 231000), r(3, 'Harjot K.', 'amritsar', 140, 198000),
      r(4, 'Manveer S.', 'patiala', 140, 220000), r(5, 'Jasleen K.', 'mohali', 130, 244000), r(6, 'Harleen K.', 'ludhiana', 130, 297000, you: true),
      r(7, 'Arjun S.', 'patiala', 120, 301000),
    ];
    return CompBoard.fromJson({'played': 1284, 'rows': rows, 'above': rows[4], 'me': rows[5], 'below': rows[6]});
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

const _profile = Profile(profileId: 'p1', name: 'Harleen Kaur', email: null, cityId: 'ludhiana', emailVerified: false);
const _me = {'points': 340, 'timeMs': 900000, 'place': 26, 'rounds': {'1': {'points': 50, 'timeMs': 94000, 'done': true}, '2': {'points': 40, 'timeMs': 112000, 'done': true}}};

class _Me extends QuizMeController {
  @override
  QuizMe? build() => const QuizMe(points: 330, places: {'all': 1, 'day': 3});
}

void main() {
  setUpAll(() async {
    Future<void> font(String family, List<String> files) async {
      final loader = FontLoader(family);
      for (final f in files) {
        loader.addFont(Future.value(File(f).readAsBytesSync().buffer.asByteData()));
      }
      await loader.load();
    }

    await font('Mukta', ['assets/fonts/Mukta-Regular.ttf', 'assets/fonts/Mukta-Medium.ttf', 'assets/fonts/Mukta-SemiBold.ttf', 'assets/fonts/Mukta-Bold.ttf']);
    await font('BalooPaaji2', ['assets/fonts/BalooPaaji2-Medium.ttf', 'assets/fonts/BalooPaaji2-SemiBold.ttf', 'assets/fonts/BalooPaaji2-Bold.ttf']);
    await font('NotoSerifGurmukhi', ['assets/fonts/NotoSerifGurmukhi-Regular.ttf', 'assets/fonts/NotoSerifGurmukhi-Medium.ttf', 'assets/fonts/NotoSerifGurmukhi-SemiBold.ttf']);
    await font('NotoSerifDevanagari', ['assets/fonts/NotoSerifDevanagari-Regular.ttf', 'assets/fonts/NotoSerifDevanagari-Medium.ttf']);
    await font('MaterialIcons', ['/opt/flutter-sdk/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
  });

  Future<void> shoot(WidgetTester tester, String name) async {
    final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('/tmp/comp-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  Future<void> screen(WidgetTester tester, String name, String location, String today, DateTime now, {Locale locale = const Locale('en'), double height = 844, Map<String, Object?>? me, bool online = false, bool noorSeen = true, NoorPlayer Function()? noor, Future<void> Function(WidgetTester t, ProviderContainer c)? then}) async {
    final app = await TestApp.create(
      prefs: {'onboarding_done': true, 'noor_comp_seen_v1': noorSeen},
      now: now,
      extra: [
        competitionApiProvider.overrideWithValue(_Api(jsonDecode(jsonEncode(_schedule(today, me: me))) as Map<String, Object?>)),
        quizOnlineProvider.overrideWithValue(online),
        if (online) quizMeProvider.overrideWith(_Me.new),
        profileProvider.overrideWithValue(_profile),
        if (noor != null) noorPlayerFactoryProvider.overrideWithValue(noor),
        quizBoardProvider.overrideWith((ref, key) async => const QuizBoardView(QuizBoard(played: 412, rows: [
              QuizBoardRow(place: 1, name: 'Puneet S.', cityId: 'delhi', score: 330, you: true),
              QuizBoardRow(place: 2, name: 'Melvinder K.', cityId: 'amritsar', score: 270),
              QuizBoardRow(place: 3, name: 'Gagandeep S.', cityId: 'patiala', score: 90),
              QuizBoardRow(place: 4, name: 'Kanwaljit S.', cityId: 'ludhiana', score: 70),
              QuizBoardRow(place: 4, name: 'Shamsher S.', cityId: 'amritsar', score: 70),
              QuizBoardRow(place: 6, name: 'Jagjeet S.', cityId: 'patiala', score: 50),
              QuizBoardRow(place: 6, name: 'Sandeep K.', cityId: 'moga', score: 50),
            ]))),
      ],
    );
    addTearDown(app.dispose);
    tester.view.physicalSize = Size(390 * 3, height * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router = GoRouter(initialLocation: location, routes: [
      GoRoute(path: '/today', builder: (_, _) => const TodayScreen()),
      GoRoute(path: '/competition', builder: (_, _) => const CompetitionScreen()),
      GoRoute(path: '/competition/board', builder: (_, _) => const CompBoardScreen()),
      GoRoute(path: '/quiz', builder: (_, _) => const QuizHomeScreen()),
      GoRoute(path: '/quiz/board', builder: (_, _) => const QuizBoardScreen()),
      GoRoute(path: '/competition/certificate', builder: (_, _) => const CompCertificateScreen()),
    ]);
    await tester.pumpWidget(RepaintBoundary(
      key: const ValueKey('shot'),
      child: UncontrolledProviderScope(
        container: app.container,
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          locale: locale,
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          theme: HazriTheme.light(),
          routerConfig: router,
        ),
      ),
    ));
    await settle(tester);
    if (then != null) await then(tester, app.container);
    await shoot(tester, name);
  }

  for (final lang in const ['en', 'pa']) {
    testWidgets('today promo $lang', (t) => screen(t, 'today-promo-$lang', '/today', '2026-12-11', DateTime(2026, 12, 11, 7, 42), locale: Locale(lang)));
    testWidgets('page promo $lang', (t) => screen(t, 'page-promo-$lang', '/competition', '2026-12-11', DateTime(2026, 12, 11, 7, 42), locale: Locale(lang), height: 1900));
    testWidgets('certificate $lang', (t) => screen(t, 'cert-$lang', '/competition/certificate', '2026-12-29', DateTime(2026, 12, 29, 9), locale: Locale(lang), me: _me));
  }
  testWidgets('board', (t) => screen(t, 'board', '/competition/board', '2026-12-23', DateTime(2026, 12, 23, 8), me: _me));
  testWidgets('today live', (t) => screen(t, 'today-live', '/today', '2026-12-23', DateTime(2026, 12, 23, 8), me: _me));
  testWidgets('today results', (t) => screen(t, 'today-results', '/today', '2026-12-29', DateTime(2026, 12, 29, 9), me: {..._me, 'place': 1}));
  testWidgets('quiz home', (t) => screen(t, 'quiz-home', '/quiz', '2026-12-23', DateTime(2026, 12, 23, 8), online: true, height: 1100));
  testWidgets('quiz home no profile', (t) => screen(t, 'quiz-home-np', '/quiz', '2026-12-23', DateTime(2026, 12, 23, 8), height: 1100));
  testWidgets('certificate live', (t) => screen(t, 'cert-live', '/competition/certificate', '2026-12-23', DateTime(2026, 12, 23, 8), me: _me));
  testWidgets('page winners', (t) => screen(t, 'page-winners', '/competition', '2026-12-29', DateTime(2026, 12, 29, 9), height: 1200, me: {..._me, 'place': 2}));
  testWidgets('quiz board', (t) => screen(t, 'quiz-board', '/quiz/board', '2026-12-23', DateTime(2026, 12, 23, 8)));
  // 22-noor §7: the gold "?" in the top bar, and Noor on part 5.
  testWidgets('page ask', (t) => screen(t, 'page-ask', '/competition', '2026-12-23', DateTime(2026, 12, 23, 8), me: _me));
  testWidgets('page noor', (t) {
    final player = FakeNoorPlayer();
    return screen(t, 'page-noor', '/competition', '2026-12-23', DateTime(2026, 12, 23, 8), me: _me, noorSeen: false, noor: () => player, then: (t, c) async {
      await t.pump(const Duration(seconds: 2));
      for (var i = 0; i < 4; i++) {
        player.finish();
        await t.pump();
        await t.pump();
      }
      player.at = const Duration(seconds: 2);
      await t.pump();
      await t.pump(const Duration(milliseconds: 800));
      await t.pump(const Duration(milliseconds: 300));
    });
  });
  testWidgets('page live', (t) => screen(t, 'page-live', '/competition', '2026-12-23', DateTime(2026, 12, 23, 8), height: 1900, me: _me));
  testWidgets('certificate merit', (t) => screen(t, 'cert-merit', '/competition/certificate', '2026-12-29', DateTime(2026, 12, 29, 9), me: {..._me, 'place': 1}));

  for (final lang in const ['en', 'pa', 'hi']) {
    testWidgets('invite $lang', (tester) async {
      tester.view.physicalSize = const Size(400 * 3, 500 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      final comp = Competition.fromJson((_schedule('2026-12-11')['competition'])! as Map<String, Object?>);
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(lang),
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        theme: HazriTheme.light(),
        home: Center(child: RepaintBoundary(key: const ValueKey('shot'), child: CompInviteCard(comp: comp, language: lang))),
      ));
      await tester.pump();
      await shoot(tester, 'invite-$lang');
    });
  }
}
