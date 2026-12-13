import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hazri/core/l10n/gen/app_localizations.dart';
import 'package:hazri/core/theme/hazri_theme.dart';
import 'package:hazri/features/competition/domain/competition.dart';
import 'package:hazri/features/competition/ui/comp_play_screen.dart';

/// `24-quiz-competition.md` QC4b (owner, 2026-12-13). The first answer used
/// to sit half on the navy stage, and a tap on that half did nothing. Option
/// C: the stage ends under the question and every answer is below it, whole.
void main() {
  const round = CompRound(n: 3, day: '2026-12-23', title: CompTexts(en: 'Saka Chamkaur Sahib'));
  const comp = Competition(
    id: 'c',
    title: CompTexts(en: 'Sahibzade Shaheedi Quiz'),
    subtitle: CompTexts(),
    prizes: CompTexts(),
    promoFromDay: '2026-12-14',
    resultsUntilDay: '2026-12-31',
    rounds: [round],
    reminderMorning: '07:00',
  );
  const question = CompQuestion(
    index: 2,
    total: 5,
    q: 'The two elder Sahibzadas attained martyrdom in battle at which place?',
    options: ['Muktsar Sahib', 'Machhiwara', 'Chamkaur Sahib', 'Paonta Sahib'],
    secondsLeft: 11,
  );

  Future<List<String?>> pump(WidgetTester tester) async {
    final chosen = <String?>[];
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      theme: HazriTheme.light(),
      home: Scaffold(
        body: CompAsking(
          comp: comp,
          round: round,
          question: question,
          left: 11,
          chosen: null,
          timeUp: false,
          locked: false,
          onChoose: chosen.add,
          onClose: () {},
        ),
      ),
    ));
    await tester.pump();
    return chosen;
  }

  testWidgets('QC4b: no answer is drawn over the stage', (tester) async {
    await pump(tester);
    final stage = tester.getRect(find.byKey(const ValueKey('comp-stage')));
    final a = tester.getRect(find.byKey(const ValueKey('comp-option-A')));
    expect(a.top, greaterThanOrEqualTo(stage.bottom));
  });

  testWidgets('QC4b: a tap at the very top of the first answer chooses it', (tester) async {
    final chosen = await pump(tester);
    final a = tester.getRect(find.byKey(const ValueKey('comp-option-A')));
    await tester.tapAt(Offset(a.center.dx, a.top + 4));
    await tester.pump();
    expect(chosen, ['A']);
  });
}
