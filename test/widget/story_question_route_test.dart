import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hazri/app/router.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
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

const _arjan = LibraryEntry(
  id: 'prakash-purab-guru-arjan-dev-ji',
  kind: EntryKind.guru,
  layout: EntryLayout.calendar,
  label: 'Prakash Purab',
  title: 'Prakash Purab of Sri Guru Arjan Dev Ji',
  body: 'He was born at Goindwal Sahib.',
  dates: ['2027-05-08'],
  quiz: [
    StoryQuestion(question: 'Where was he born?', options: ['Goindwal Sahib', 'Amritsar', 'Kartarpur', 'Tarn Taran'], answer: 0, why: 'Goindwal.'),
    StoryQuestion(question: 'Why a door on every side?', options: ['Light', 'Open to everyone', 'Takhts', 'Leave'], answer: 1, why: 'Open.'),
    StoryQuestion(question: 'Who was the scribe?', options: ['Baba Budha Ji', 'Bhai Mani Singh Ji', 'Bhai Gurdas Ji', 'Bhai Mardana Ji'], answer: 2, why: 'Gurdas.'),
  ],
  quizTopic: 'guru-arjan-dev-ji',
);

/// The owner's report of 2026-12-02 (build 354): in the app, from the
/// library, answering a question and tapping Next went back to the list.
void main() {
  testWidgets('from the library: Next shows the next question and stays on the article', (tester) async {
    final app = await TestApp.create(
      prefs: {'onboarding_done': true},
      now: DateTime(2026, 12, 2, 9),
      extra: [libraryRepositoryProvider.overrideWithValue(_FakeLibrary(const [_arjan]))],
    );
    addTearDown(app.dispose);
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
    await settle(tester);
    router.push(Routes.library);
    await settle(tester);
    router.push(Routes.libraryEntry(_arjan.id));
    await settle(tester);
    expect(find.byType(LibraryEntryScreen), findsOneWidget);

    final scroll = find.byType(Scrollable).first;
    final amritsar = find.text('Amritsar');
    await tester.scrollUntilVisible(amritsar, 300, scrollable: scroll);
    await tester.ensureVisible(amritsar);
    await settle(tester);
    await tester.tap(amritsar);
    await settle(tester);
    final next = find.byKey(StoryQuestionCard.nextKey);
    await tester.ensureVisible(next);
    await settle(tester);
    await tester.tap(next);
    await settle(tester);

    expect(find.byType(LibraryEntryScreen), findsOneWidget, reason: 'still on the article');
    expect(find.text('Why a door on every side?'), findsOneWidget);
  });

  // The cause (owner, 2026-12-02, confirmed on the phone): the gurdwara and
  // day-of-history articles scrolled under Android's navigation bar, so with
  // the article at the right place the Next button sat on Samsung's Back key,
  // and a tap on Next was a tap on Back. No article may scroll under it.
  for (final layout in [EntryLayout.timeline, EntryLayout.photo, EntryLayout.calendar]) {
    testWidgets('${layout.name}: nothing scrolls under a 3-button navigation bar, Next included', (tester) async {
      final entry = LibraryEntry(
        id: _arjan.id,
        kind: _arjan.kind,
        layout: layout,
        label: _arjan.label,
        title: _arjan.title,
        body: _arjan.body,
        dates: _arjan.dates,
        quiz: _arjan.quiz,
        quizTopic: _arjan.quizTopic,
      );
      final app = await TestApp.create(
        prefs: {'onboarding_done': true},
        now: DateTime(2026, 12, 2, 9),
        extra: [libraryRepositoryProvider.overrideWithValue(_FakeLibrary([entry]))],
      );
      addTearDown(app.dispose);
      usePhoneFrame(tester);
      const navBar = 48.0;
      tester.view.padding = FakeViewPadding(bottom: navBar * tester.view.devicePixelRatio);
      tester.view.viewPadding = FakeViewPadding(bottom: navBar * tester.view.devicePixelRatio);
      addTearDown(tester.view.resetPadding);
      addTearDown(tester.view.resetViewPadding);
      await tester.pumpWidget(app.wrapRouted(LibraryEntryScreen(id: entry.id)));
      await settle(tester);
      final scroll = find.byType(Scrollable).first;
      final amritsar = find.text('Amritsar');
      await tester.scrollUntilVisible(amritsar, 300, scrollable: scroll);
      await tester.ensureVisible(amritsar);
      await settle(tester);
      await tester.tap(amritsar);
      await settle(tester);
      final screen = tester.view.physicalSize.height / tester.view.devicePixelRatio;
      // The scrolling area ends above the bar, so no content, wherever it is
      // scrolled to, can sit under Back.
      expect(tester.getBottomLeft(scroll).dy, lessThanOrEqualTo(screen - navBar),
          reason: 'content under the navigation bar: a tap there is a tap on Back');
      // And where Next is now, it is above the bar too.
      expect(tester.getBottomRight(find.byKey(StoryQuestionCard.nextKey)).dy, lessThanOrEqualTo(screen - navBar));
    });
  }
}
