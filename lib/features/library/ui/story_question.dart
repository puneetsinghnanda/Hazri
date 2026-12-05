import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/widgets/surfaces.dart';
import '../domain/library_entry.dart';

/// The three questions at the end of a Vichar article (owner, 2026-12-02:
/// one at first, then "keep 3 question in the app also", as the website
/// asks them; docs/vichar-content.md Questions). One at a time, with the
/// progress as three dots; a tap marks the right answer green and a wrong
/// pick red with the line of why, then Next question; at the end the score,
/// Play the quiz on the story's Gurmat Quiz topic, and Try again. Nothing is
/// sent or counted.
class StoryQuestionCard extends StatefulWidget {
  const StoryQuestionCard({super.key, required this.entry});

  final LibraryEntry entry;

  static const playKey = Key('story-question-play');
  static const nextKey = Key('story-question-next');
  static const againKey = Key('story-question-again');

  @override
  State<StoryQuestionCard> createState() => _StoryQuestionCardState();
}

class _StoryQuestionCardState extends State<StoryQuestionCard> {
  /// What was picked for each question answered so far, in order.
  final _picks = <int>[];

  /// Whether the answered question is still showing (before Next).
  bool _showingAnswer = false;

  List<StoryQuestion> get _questions => widget.entry.quiz;

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    if (questions.isEmpty) return const SizedBox.shrink();
    final c = context.colors;
    final l = L.of(context);
    final done = _picks.length == questions.length && !_showingAnswer;
    final index = _showingAnswer ? _picks.length - 1 : _picks.length;
    final right = [for (var i = 0; i < _picks.length; i++) if (_picks[i] == questions[i].answer) i].length;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: HazriCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.storyQuizEyebrow.toUpperCase(), style: HazriText.eyebrow.copyWith(color: c.kesriInk)),
            const SizedBox(height: 8),
            if (done) ..._score(context, l, right, questions.length) else ..._question(context, l, questions, index),
          ],
        ),
      ),
    );
  }

  Widget _dots(BuildContext context, int current) {
    final c = context.colors;
    final questions = _questions;
    return Row(
      children: [
        for (var i = 0; i < questions.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Container(
            width: 26,
            height: 6,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              color: i < _picks.length
                  ? (_picks[i] == questions[i].answer ? const Color(0xFF2E7A57) : const Color(0xFFC2463D))
                  : i == current
                      ? c.kesri
                      : c.rule,
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _question(BuildContext context, L l, List<StoryQuestion> questions, int index) {
    final c = context.colors;
    final q = questions[index];
    final picked = _showingAnswer ? _picks[index] : null;
    final last = index == questions.length - 1;

    Widget option(int i) {
      final isRight = picked != null && i == q.answer;
      final isWrong = picked != null && i == picked && i != q.answer;
      final (bg, border, markBg, markFg, mark) = isRight
          ? (const Color(0xFFDCEFE5), const Color(0xFF2E7A57), const Color(0xFF2E7A57), Colors.white, '✓')
          : isWrong
              ? (const Color(0xFFFBE3E1), const Color(0xFFC2463D), const Color(0xFFC2463D), Colors.white, '✕')
              : (c.card, c.rule, c.card2, c.ink2, 'ABCD'[i]);
      final text = isRight || isWrong ? const Color(0xFF1B1D3A) : (picked != null ? c.muted : c.ink);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          button: picked == null,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: picked != null
                ? null
                : () => setState(() {
                      _picks.add(i);
                      _showingAnswer = true;
                    }),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border, width: isRight || isWrong ? 1.5 : 1),
              ),
              child: Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: markBg, shape: BoxShape.circle),
                    child: Text(mark, style: HazriText.captionStrong.copyWith(color: markFg, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(q.options[i], style: HazriText.body.copyWith(color: text, fontSize: 15, height: 1.3))),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return [
      Row(
        children: [
          _dots(context, index),
          const SizedBox(width: 10),
          Text(l.storyQuizCount(index + 1, questions.length), style: HazriText.caption.copyWith(color: c.muted)),
        ],
      ),
      const SizedBox(height: 10),
      Text(q.question, style: HazriText.display22.copyWith(color: c.ink, fontSize: 18, height: 1.3)),
      const SizedBox(height: 4),
      for (var i = 0; i < q.options.length; i++) option(i),
      const SizedBox(height: 10),
      if (picked == null)
        Text(l.storyQuizTap, style: HazriText.caption.copyWith(color: c.muted))
      else ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
          child: Text.rich(
            TextSpan(children: [
              TextSpan(
                text: '${picked == q.answer ? l.storyQuizRight : l.storyQuizWrong} ',
                style: TextStyle(color: c.ink, fontWeight: FontWeight.w700),
              ),
              TextSpan(text: q.why),
            ]),
            style: HazriText.bodySmall.copyWith(color: c.ink2, height: 1.5),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerRight,
          child: HazriChip(
            key: StoryQuestionCard.nextKey,
            label: last ? l.storyQuizSeeScore : l.storyQuizNext,
            background: c.primary,
            foreground: c.onPrimary,
            minHeight: 44,
            onTap: () => setState(() => _showingAnswer = false),
          ),
        ),
      ],
    ];
  }

  List<Widget> _score(BuildContext context, L l, int right, int total) {
    final c = context.colors;
    final topic = widget.entry.quizTopic;
    return [
      Text(l.storyQuizScore(right, total), style: HazriText.display22.copyWith(color: c.ink, fontSize: 20)),
      const SizedBox(height: 10),
      _dots(context, total),
      if (topic.isNotEmpty) ...[
        const SizedBox(height: 12),
        Text(l.storyQuizMore, style: HazriText.caption.copyWith(color: c.muted)),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 10,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (topic.isNotEmpty)
            HazriChip(
              key: StoryQuestionCard.playKey,
              label: l.storyQuizPlay,
              background: c.kesri,
              foreground: Colors.white,
              minHeight: 44,
              onTap: () => context.push(Routes.quizPlay(topic)),
            ),
          HazriChip(
            key: StoryQuestionCard.againKey,
            label: l.storyQuizAgain,
            background: c.card2,
            foreground: c.ink2,
            minHeight: 44,
            onTap: () => setState(() {
              _picks.clear();
              _showingAnswer = false;
            }),
          ),
        ],
      ),
    ];
  }
}
