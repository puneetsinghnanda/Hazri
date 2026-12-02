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

  test('the day\'s question turns by date, the same all day', () {
    expect(_arjan.questionOn(day)?.question, 'Who was the scribe?');
    expect(_arjan.questionOn(DateTime(2026, 12, 2, 23, 59))?.question, 'Who was the scribe?');
    expect(_arjan.questionOn(DateTime(2026, 12, 3))?.question, 'Where was he born?');
    expect(_noQuiz.questionOn(day), isNull);
  });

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

  testWidgets('one question at the end: a wrong pick says Not quite, why, and offers the quiz', (tester) async {
    final l = await pump(tester, _arjan.id);
    final wrong = find.text('Baba Budha Ji');
    await tester.scrollUntilVisible(wrong, 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Bhai Gurdas Ji'));
    await settle(tester);
    expect(find.text('Who was the scribe?'), findsOneWidget);
    expect(find.text(l.storyQuizTap), findsOneWidget);
    expect(find.byKey(StoryQuestionCard.playKey), findsNothing);
    await tester.tap(wrong);
    await settle(tester);
    expect(find.textContaining(l.storyQuizWrong), findsOneWidget);
    expect(find.textContaining('Bhai Gurdas Ji.'), findsOneWidget);
    expect(find.text('✓'), findsOneWidget);
    expect(find.text('✕'), findsOneWidget);
    expect(find.byKey(StoryQuestionCard.playKey), findsOneWidget);
    // Answered once: another tap changes nothing.
    await tester.tap(find.text('Bhai Mani Singh Ji'));
    await settle(tester);
    expect(find.text('✕'), findsOneWidget);
  });

  testWidgets('the right answer says Right', (tester) async {
    final l = await pump(tester, _arjan.id);
    final right = find.text('Bhai Gurdas Ji');
    await tester.scrollUntilVisible(right, 300, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(right);
    await settle(tester);
    await tester.tap(right);
    await settle(tester);
    expect(find.textContaining(l.storyQuizRight), findsOneWidget);
    expect(find.text('✕'), findsNothing);
  });

  testWidgets('a story with no questions shows no box', (tester) async {
    await pump(tester, _noQuiz.id);
    expect(find.byType(StoryQuestionCard), findsOneWidget);
    expect(find.text(L.of(tester.element(find.byType(StoryQuestionCard))).storyQuizEyebrow.toUpperCase()), findsNothing);
  });
}
