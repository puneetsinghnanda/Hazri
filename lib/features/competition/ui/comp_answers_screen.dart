import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/api_exception.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/surfaces.dart';
import '../../settings/ui/screen_scaffold.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';

/// QC12, design a12: the answers, from the day after the last round. A
/// round at a time, each question with the right answer, mine, and the
/// explanation.
class CompAnswersScreen extends ConsumerStatefulWidget {
  const CompAnswersScreen({super.key});

  @override
  ConsumerState<CompAnswersScreen> createState() => _CompAnswersScreenState();
}

class _CompAnswersScreenState extends ConsumerState<CompAnswersScreen> {
  int _n = 1;

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    if (comp == null) return HazriScreen(title: l.compAnswers, children: const []);
    final answers = ref.watch(compAnswersProvider(comp.id));
    final when = HazriDates.of(context).dayMonth(dateOfDay(comp.answersDay));

    return HazriScreen(
      title: l.compAnswers,
      children: [
        answers.when(
          loading: () => Padding(
            padding: const EdgeInsets.only(top: 60),
            child: Center(child: CircularProgressIndicator(color: c.kesri)),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Column(
              children: [
                Text(
                  e is ApiException && e.code == 'COMP_ANSWERS_CLOSED' ? l.compAnswersClosed(when) : l.compOffline,
                  textAlign: TextAlign.center,
                  style: HazriText.body.copyWith(color: c.muted),
                ),
                if (!(e is ApiException && e.code == 'COMP_ANSWERS_CLOSED')) ...[
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: l.compRetry,
                    expanded: false,
                    onPressed: () => ref.invalidate(compAnswersProvider(comp.id)),
                  ),
                ],
              ],
            ),
          ),
          data: (rounds) {
            if (rounds.isEmpty) return const SizedBox.shrink();
            final round = rounds.where((r) => r.n == _n).firstOrNull ?? rounds.first;
            final right = round.questions.where((q) => q.mine == q.answer).length;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${l.compRoundTitle(round.n, round.title.of(language))} · ${l.compYouGot(right, round.questions.length)}',
                  style: HazriText.caption.copyWith(color: c.muted),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final r in rounds)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text('${r.n}'),
                            selected: r.n == round.n,
                            showCheckmark: false,
                            onSelected: (_) => setState(() => _n = r.n),
                            selectedColor: c.primary,
                            labelStyle: HazriText.captionStrong.copyWith(color: r.n == round.n ? c.onPrimary : c.ink),
                            shape: const CircleBorder(),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                for (final (i, q) in round.questions.indexed) ...[
                  _AnswerCard(index: i, q: q),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AnswerCard extends StatelessWidget {
  const _AnswerCard({required this.index, required this.q});

  final int index;
  final CompAnswer q;

  String _text(String? letter) {
    if (letter == null) return '';
    final i = const ['A', 'B', 'C', 'D'].indexOf(letter);
    return i < 0 || i >= q.options.length ? letter : q.options[i];
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final right = q.mine == q.answer;
    final mark = q.mine == null ? l.compNotAnswered : (right ? l.compRight : l.compWrong);
    final markColour = right ? c.sage : const Color(0xFFB3261E);
    return HazriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: right ? c.sageSoft : const Color(0xFFFBE3E1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(mark, style: HazriText.captionStrong.copyWith(color: markColour, fontSize: 11.5)),
              ),
              const SizedBox(width: 8),
              Text(l.compQuestionOf(index + 1, 5), style: HazriText.caption.copyWith(color: c.muted)),
            ],
          ),
          const SizedBox(height: 8),
          Text(q.q, style: HazriText.bodyStrong.copyWith(color: c.ink)),
          const SizedBox(height: 6),
          if (!right && q.mine != null)
            Text(l.compYourAnswer(_text(q.mine)), style: HazriText.bodySmall.copyWith(color: markColour)),
          Text(l.quizTheAnswerIs(_text(q.answer)), style: HazriText.bodySmall.copyWith(color: c.sage)),
          if (q.explanation.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(q.explanation, style: HazriText.bodySmall.copyWith(color: c.ink2, height: 1.45)),
          ],
        ],
      ),
    );
  }
}
