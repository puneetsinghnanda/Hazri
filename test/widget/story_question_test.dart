import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/features/library/data/library_repository.dart';
import 'package:hazri/features/library/domain/library_entry.dart';
import 'package:hazri/features/library/ui/library_entry_screen.dart';
import 'package:hazri/features/library/ui/story_question.dart';

import '../app_harness.dart';

class _FakeLibrary implements LibraryRepository {
  _FakeLibrary(this.all);
  final List<LibraryEntry> all;

  @override
  Future<List<LibraryEntry>> entries() async => all;

  @override
  Future<LibraryEntry?> entry(String id) async => all.where((e) => e.id == id).firstOrNull;
}

const _questions = [
  StoryQuestion(question: 'Where was he born?', options: ['Goindwal Sahib', 'Amritsar', 'Kartarpur', 'Tarn Taran'], answer: 0, why: 'Born at Goindwal Sahib.'),
  StoryQuestion(
      question: 'Why a door on every side?',
      options: ['More light', 'Open to everyone', 'The four Takhts', 'To leave quickly'],
      answer: 1,
      why: 'As a sign that it was open to everyone.'),
  StoryQuestion(question: 'Who was the scribe?', options: ['Baba Budha Ji', 'Bhai Mani Singh Ji', 'Bhai Gurdas Ji', 'Bhai Mardana Ji'], answer: 2, why: 'Bhai Gurdas Ji.'),
];

const _arjan = LibraryEntry(
  id: 'prakash-purab-guru-arjan-dev-ji',
  kind: EntryKind.guru,
  layout: EntryLayout.calendar,
  label: 'Prakash Purab',
  title: 'Prakash Purab of Sri Guru Arjan Dev Ji',
  summary: 'The fifth Guru.',
  body: 'He was born at Goindwal Sahib.',
  dates: ['2027-05-08'],
  quiz: _questions,
  quizTopic: 'guru-arjan-dev-ji',
);

const _noQuiz = LibraryEntry(
  id: 'beant',
  kind: EntryKind.day,
  layout: EntryLayout.calendar,
  title: 'Shaheedi of Bhai Beant Singh',
  body: 'A story.',
  dates: ['2026-11-01'],
);

/// docs/vichar-content.md Questions and option B3 (owner, 2026-12-02).
void main() {
  // 2026-12-02 is day 20,789 since 1970: 20,789 % 3 = 2, the third question.
  final day = DateTime(2026, 12, 2, 9);

  Future<L> pump(WidgetTester tester, String id) async {
    final app = await TestApp.create(
      prefs: {'onboarding_done': true},
      now: day,
      extra: [libraryRepositoryProvider.overrideWithValue(_FakeLibrary(const [_arjan, _noQuiz]))],
    );
    addTearDown(app.dispose);
    usePhoneFrame(tester);
    await tester.pumpWidget(app.wrapRouted(LibraryEntryScreen(id: id)));
    await settle(tester);
    return L.delegate.load(const Locale('en'));
  }

  test('a question that is not whole is left out', () {
    final e = LibraryEntry.fromJson({
      'id': 'x',
      'title': 'X',
      'quiz': [
        {'question': 'Q', 'options': ['a', 'b', 'c', 'd'], 'answer': 3, 'why': 'w'},
        {'question': 'Q', 'options': ['a', 'b', 'c'], 'answer': 0, 'why': 'w'},
        {'question': 'Q', 'options': ['a', 'b', 'c', 'd'], 'answer': 4, 'why': 'w'},
      ],
      'quizTopic': 'sikh-history',
    })!;
    expect(e.quiz, hasLength(1));
    expect(e.quizTopic, 'sikh-history');
  });

  testWidgets('B3: the story\'s own picture tops the card, the date tile on its edge', (tester) async {
    await pump(tester, _arjan.id);
    final picture = tester.widget<Image>(find.byKey(LibraryEntryScreen.pictureKey));
    expect((picture.image as AssetImage).assetName, 'assets/vichar/stories/guru-arjun-dev-ji.jpg');
    expect(find.byKey(LibraryEntryScreen.dateTileKey), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(LibraryEntryScreen.dateTileKey)).dy,
        lessThan(tester.getBottomLeft(find.byKey(LibraryEntryScreen.pictureKey)).dy),
        reason: 'the tile sits on the picture\'s lower edge');
  });

  testWidgets('three questions, one at a time: marked, why, Next; then the score, Play and Try again', (tester) async {
    final l = await pump(tester, _arjan.id);
    Future<void> tapText(String t) async {
      final f = find.text(t);
      await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(f);
      await settle(tester);
      await tester.tap(f);
      await settle(tester);
    }

    Future<void> next() async {
      final f = find.byKey(StoryQuestionCard.nextKey);
      await tester.ensureVisible(f);
      await settle(tester);
      await tester.tap(f);
      await settle(tester);
    }

    // 1: a wrong pick.
    await tester.scrollUntilVisible(find.text('Where was he born?'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text(l.storyQuizCount(1, 3)), findsOneWidget);
    expect(find.text(l.storyQuizTap), findsOneWidget);
    expect(find.byKey(StoryQuestionCard.nextKey), findsNothing);
    await tapText('Amritsar');
    expect(find.textContaining(l.storyQuizWrong), findsOneWidget);
    expect(find.textContaining('Born at Goindwal Sahib.'), findsOneWidget);
    expect(find.text('✓'), findsOneWidget);
    expect(find.text('✕'), findsOneWidget);
    // Answered once: another tap changes nothing.
    await tapText('Kartarpur');
    expect(find.text('✕'), findsOneWidget);
    await next();

    // 2: the right one.
    expect(find.text(l.storyQuizCount(2, 3)), findsOneWidget);
    await tapText('Open to everyone');
    expect(find.textContaining(l.storyQuizRight), findsOneWidget);
    await next();

    // 3: wrong again; the last Next says See your score.
    expect(find.text(l.storyQuizCount(3, 3)), findsOneWidget);
    await tapText('Baba Budha Ji');
    expect(find.text(l.storyQuizSeeScore), findsOneWidget);
    await next();

    expect(find.text(l.storyQuizScore(1, 3)), findsOneWidget);
    expect(find.byKey(StoryQuestionCard.playKey), findsOneWidget);
    final again = find.byKey(StoryQuestionCard.againKey);
    await tester.ensureVisible(again);
    await settle(tester);
    await tester.tap(again);
    await settle(tester);
    expect(find.text('Where was he born?'), findsOneWidget);
    expect(find.text(l.storyQuizCount(1, 3)), findsOneWidget);
  });

  testWidgets('a story with no questions shows no box', (tester) async {
    await pump(tester, _noQuiz.id);
    expect(find.byType(StoryQuestionCard), findsOneWidget);
    expect(find.text(L.of(tester.element(find.byType(StoryQuestionCard))).storyQuizEyebrow.toUpperCase()), findsNothing);
  });

  test('Share sends the story\'s page on hazri.me, not the web.app host (owner, 2026-12-02)', () {
    final text = libraryShareText(_arjan);
    expect(text, endsWith('https://hazri.me/gurpurab/prakash-purab-guru-arjan-dev-ji'));
    expect(text, isNot(contains('web.app')));
  });
}
