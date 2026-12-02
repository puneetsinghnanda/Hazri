import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/surfaces.dart';
import '../domain/library_entry.dart';

/// The one question at the end of a Vichar article (owner, 2026-12-02,
/// `design/review/vichar-article-question.png`; docs/vichar-content.md
/// Questions): the day's question of the story's three, four answers, and on
/// a tap the right one green, a wrong pick red, the line of why, and Play the
/// quiz on the story's Gurmat Quiz topic. Nothing is sent or counted.
class StoryQuestionCard extends ConsumerStatefulWidget {
  const StoryQuestionCard({super.key, required this.entry});

  final LibraryEntry entry;

  static const playKey = Key('story-question-play');

  @override
  ConsumerState<StoryQuestionCard> createState() => _StoryQuestionCardState();
}

class _StoryQuestionCardState extends ConsumerState<StoryQuestionCard> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final q = widget.entry.questionOn(ref.watch(clockProvider).today());
    if (q == null) return const SizedBox.shrink();
    final c = context.colors;
    final l = L.of(context);
    final answered = _picked != null;
    final topic = widget.entry.quizTopic;

    Widget option(int i) {
      final right = answered && i == q.answer;
      final wrong = answered && i == _picked && i != q.answer;
      final (bg, border, markBg, markFg, mark) = right
          ? (const Color(0xFFDCEFE5), const Color(0xFF2E7A57), const Color(0xFF2E7A57), Colors.white, '✓')
          : wrong
              ? (const Color(0xFFFBE3E1), const Color(0xFFC2463D), const Color(0xFFC2463D), Colors.white, '✕')
              : (c.card, c.rule, c.card2, c.ink2, 'ABCD'[i]);
      final text = right || wrong ? const Color(0xFF1B1D3A) : (answered ? c.muted : c.ink);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          button: !answered,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: answered ? null : () => setState(() => _picked = i),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: border, width: right || wrong ? 1.5 : 1),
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

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: HazriCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.storyQuizEyebrow.toUpperCase(), style: HazriText.eyebrow.copyWith(color: c.kesriInk)),
            const SizedBox(height: 6),
            Text(q.question, style: HazriText.display22.copyWith(color: c.ink, fontSize: 18, height: 1.3)),
            const SizedBox(height: 4),
            for (var i = 0; i < q.options.length; i++) option(i),
            const SizedBox(height: 10),
            if (!answered)
              Text(l.storyQuizTap, style: HazriText.caption.copyWith(color: c.muted))
            else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(12)),
                child: Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: '${_picked == q.answer ? l.storyQuizRight : l.storyQuizWrong} ',
                      style: TextStyle(color: c.ink, fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: q.why),
                  ]),
                  style: HazriText.bodySmall.copyWith(color: c.ink2, height: 1.5),
                ),
              ),
              if (topic.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text(l.storyQuizMore, style: HazriText.caption.copyWith(color: c.muted))),
                    const SizedBox(width: 10),
                    HazriChip(
                      key: StoryQuestionCard.playKey,
                      label: l.storyQuizPlay,
                      background: c.kesri,
                      foreground: Colors.white,
                      minHeight: 44,
                      onTap: () => context.push(Routes.quizPlay(topic)),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
