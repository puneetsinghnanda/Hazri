import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/leaderboard.dart';
import '../../../core/widgets/surfaces.dart';
import '../data/quiz_repository.dart';
import '../domain/quiz.dart';
import 'quiz_widgets.dart';

/// Designs 5A and 5B (14-quiz.md QZ27-QZ30), drawn as G1 since 2026-12-12: the top twenty for a quiz or
/// for everyone, today, this week or this month; the player's own row marked
/// and, when outside the twenty, shown below it. Without a profile the board
/// is the same with the Make a profile card above it.
class QuizBoardScreen extends ConsumerStatefulWidget {
  const QuizBoardScreen({super.key, this.scope});

  /// A topic id, or null for Everyone.
  final String? scope;

  @override
  ConsumerState<QuizBoardScreen> createState() => _QuizBoardScreenState();
}

class _QuizBoardScreenState extends ConsumerState<QuizBoardScreen> {
  // All time and Everyone first (owner, 2026-12-12; QZ28).
  QuizPeriod _period = QuizPeriod.all;
  late String _scope = widget.scope ?? 'all';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final online = ref.watch(quizOnlineProvider);
    final topics = ref.watch(quizTopicsProvider).value ?? const <QuizTopic>[];
    final today = ref.watch(todayQuizProvider).value?.topic.id;
    // Everyone, then today's topic, then the chosen one, then the rest (QZ28).
    final order = <String>{'all', ?today, _scope, for (final t in topics) t.id}.toList();
    final view = ref.watch(quizBoardProvider((_period, _scope)));

    Widget chip(String label, bool on, VoidCallback onTap, {bool scope = false}) => LeaderBandChip(
      label: label,
      on: on,
      onTap: onTap,
      onColour: scope ? Colors.white : c.kesri,
      onInk: scope ? const Color(0xFF262C63) : Colors.white,
      offBorder: scope ? Colors.white.withValues(alpha: 0.3) : null,
    );

    final top = MediaQuery.paddingOf(context).top;
    // G1 (owner, 2026-12-12): the chips in a navy band, like the
    // competition's board in Hazri's own colours.
    final header = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E3577), Color(0xFF1A1E48)],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(HazriSize.gutter, top + 8, 0, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: HazriSize.gutter),
            child: Row(
              children: [
                Material(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                  child: IconButton(
                    tooltip: l.actionBack,
                    onPressed: () => context.canPop() ? context.pop() : context.go(Routes.today),
                    icon: const AppIcon(HazriIconData.chevronLeft, size: 20, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(l.quizLeaderboardTitle, style: HazriText.bodyStrong.copyWith(color: Colors.white, fontSize: 19)),
                ),
                const Icon(Icons.emoji_events, color: Color(0xFFF4C26B), size: 24),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (p, label) in [
                  (QuizPeriod.day, l.quizPeriodToday),
                  (QuizPeriod.month, l.quizPeriodMonth),
                  (QuizPeriod.all, l.quizPeriodAllTime),
                ])
                  chip(label, _period == p, () => setState(() => _period = p)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final id in order)
                  chip(
                    id == 'all' ? l.quizEveryone : (topics.where((t) => t.id == id).firstOrNull?.name(language) ?? id),
                    _scope == id,
                    () => setState(() => _scope = id),
                    scope: true,
                  ),
                const SizedBox(width: HazriSize.gutter),
              ],
            ),
          ),
        ],
      ),
    );

    return PopScope(
      canPop: context.canPop(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.today);
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: c.bg,
          body: PhoneWidth(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 14, HazriSize.gutter, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!online) ...[const QuizProfileCard(), const SizedBox(height: 12)],
                      ...switch (view) {
                        AsyncData(value: final v) => _rows(context, v),
                        AsyncError() => [_note(context, l.quizBoardOffline)],
                        _ => [
                          const Padding(
                            padding: EdgeInsets.all(32),
                            child: Center(child: CircularProgressIndicator()),
                          ),
                        ],
                      },
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _note(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: HazriText.body.copyWith(color: context.colors.muted),
    ),
  );

  List<Widget> _rows(BuildContext context, QuizBoardView view) {
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final board = view.board;
    if (board == null) return [_note(context, l.quizBoardOffline)];
    if (board.rows.isEmpty) {
      // Today's board starts empty at midnight IST, so an earlier quiz is
      // only on the week's and the month's (QZ28a, owner 2026-10-28).
      final next = switch (_period) {
        QuizPeriod.day => (l.quizBoardEmptyToday, l.quizSeeMonth, QuizPeriod.month),
        QuizPeriod.month => (l.quizBoardEmptyMonth, l.quizSeeAllTime, QuizPeriod.all),
        QuizPeriod.all => null,
      };
      if (next == null) return [_note(context, l.quizBoardEmpty)];
      return [
        _note(context, next.$1),
        PrimaryButton(label: next.$2, secondary: true, onPressed: () => setState(() => _period = next.$3)),
      ];
    }
    final mine = board.rows.any((r) => r.you);
    final style = LeaderRowStyle(
      rank: c.ink2,
      avatar: const Color(0xFFE7E8F4),
      avatarInk: const Color(0xFF262C63),
      points: c.primary,
      you: c.kesriSoft,
      youBorder: c.kesri,
      youAvatar: c.kesri,
    );
    String city(QuizBoardRow r) => cityName(ref, r.cityId, language, typed: r.cityName);
    Widget row(QuizBoardRow r) => LeaderRow(
      place: r.place,
      name: r.you ? l.quizYou : r.name,
      initials: initialsOf(r.name),
      city: city(r),
      points: '${r.score}',
      you: r.you,
      style: style,
    );
    return [
      if (view.stale)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(l.quizBoardStale, style: HazriText.caption.copyWith(color: c.muted)),
        ),
      LeaderPodium(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2E3577), Color(0xFF1A1E48)],
        ),
        shadow: const Color(0x381B1D3A),
        crown: const Icon(Icons.workspace_premium, color: Color(0xFFF4C26B), size: 22),
        entries: [
          for (final r in board.rows.take(3))
            PodiumEntry(
              initials: initialsOf(r.name),
              name: r.you ? l.quizYou : r.name,
              city: city(r),
              points: '${r.score}',
            ),
        ],
      ),
      const SizedBox(height: 8),
      for (final r in board.rows.skip(3)) row(r),
      if (!mine && board.myPlace != null)
        LeaderRow(
          place: board.myPlace!,
          name: l.quizYou,
          initials: initialsOf(l.quizYou),
          city: '',
          points: '${board.myScore ?? 0}',
          you: true,
          style: style,
        ),
      const SizedBox(height: 10),
      Text(
        switch (_period) {
          QuizPeriod.day => l.quizPlayedToday(board.played),
          QuizPeriod.month => l.quizPlayedMonth(board.played),
          QuizPeriod.all => l.quizPlayedAllTime(board.played),
        },
        textAlign: TextAlign.center,
        style: HazriText.caption.copyWith(color: c.muted),
      ),
    ];
  }
}
