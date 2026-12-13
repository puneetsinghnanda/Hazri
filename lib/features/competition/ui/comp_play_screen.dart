import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/api_exception.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../profile/data/profile_controller.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';
import 'comp_invite.dart' show shareCompInvite;

enum _Stage { ready, starting, asking, sending, result, problem }

/// One round from Start to the result (QC5-QC8, designs a05-a10): the
/// question and four options on navy, 30 seconds on a ring, a tap locks the
/// answer in and the next question follows. Right and wrong are never shown
/// here (QC12).
class CompPlayScreen extends ConsumerStatefulWidget {
  const CompPlayScreen({super.key, required this.n});

  final int n;

  @override
  ConsumerState<CompPlayScreen> createState() => _CompPlayScreenState();
}

class _CompPlayScreenState extends ConsumerState<CompPlayScreen> {
  _Stage _stage = _Stage.ready;
  CompQuestion? _q;
  CompRoundResult? _result;
  String? _chosen;
  bool _timeUp = false;
  String? _problem;
  bool _retryable = false;

  Timer? _ticker;
  DateTime _deadline = DateTime.now();
  int _left = 30;

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Competition? get _comp => ref.read(competitionProvider).competition;

  /// COMP_ALREADY_PLAYED: the round is done, so it is shown as done ("Round
  /// N done", the points and the time from GET /competition), not as a
  /// problem (owner, 2026-12-12).
  Future<void> _showPlayed() async {
    await ref.read(competitionProvider.notifier).refresh();
    if (!mounted) return;
    final me = ref.read(competitionProvider).me;
    final mine = me?.rounds[widget.n];
    if (me == null || mine == null || !mine.done) {
      setState(() {
        _stage = _Stage.problem;
        _problem = L.of(context).compAlreadyPlayed;
        _retryable = false;
      });
      return;
    }
    setState(() {
      _result = CompRoundResult(
        points: mine.points,
        timeMs: mine.timeMs,
        answered: 0,
        place: null,
        overallPoints: me.points,
        overallPlace: me.place,
        ranked: me.ranked,
      );
      _stage = _Stage.result;
    });
  }

  void _fail(Object e) {
    final l = L.of(context);
    var retry = true;
    var text = l.compOffline;
    if (e is ApiException) {
      switch (e.code) {
        case 'COMP_ALREADY_PLAYED':
          unawaited(_showPlayed());
          return;
        case 'COMP_ROUND_CLOSED' || 'COMP_NOT_FOUND':
          text = l.compRoundClosed;
          retry = false;
      }
    }
    setState(() {
      _stage = _Stage.problem;
      _problem = text;
      _retryable = retry;
    });
  }

  Future<void> _start() async {
    final comp = _comp;
    if (comp == null) return;
    setState(() => _stage = _Stage.starting);
    try {
      final step = await ref.read(competitionApiProvider).start(comp.id, widget.n);
      if (!mounted) return;
      _take(step);
    } on Object catch (e) {
      if (mounted) _fail(e);
    }
  }

  void _take(CompStep step) {
    _ticker?.cancel();
    if (step.result != null) {
      setState(() {
        _result = step.result;
        _stage = _Stage.result;
      });
      unawaited(ref.read(competitionProvider.notifier).refresh());
      return;
    }
    final q = step.question!;
    setState(() {
      _q = q;
      _chosen = null;
      _timeUp = false;
      _stage = _Stage.asking;
      _left = q.secondsLeft;
      _deadline = DateTime.now().add(Duration(seconds: q.secondsLeft));
    });
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      final left = (_deadline.difference(DateTime.now()).inMilliseconds / 1000).ceil().clamp(0, 99);
      if (left != _left && mounted) setState(() => _left = left);
      if (left <= 0) {
        _ticker?.cancel();
        if (_stage == _Stage.asking) unawaited(_send(null));
      }
    });
  }

  Future<void> _send(String? choice) async {
    final comp = _comp;
    final q = _q;
    if (comp == null || q == null || _stage != _Stage.asking) return;
    _ticker?.cancel();
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _chosen = choice;
      _timeUp = choice == null;
      _stage = _Stage.sending;
    });
    // A moment to see the answer locked in before the next one.
    final pause = Future<void>.delayed(const Duration(milliseconds: 900));
    try {
      final step = await ref.read(competitionApiProvider).answer(comp.id, widget.n, q.index, choice);
      await pause;
      if (mounted) _take(step);
    } on Object catch (e) {
      if (mounted) _fail(e);
    }
  }

  Future<void> _confirmLeave() async {
    final l = L.of(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.compLeaveTitle),
        content: Text(l.compLeaveBody(widget.n)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(l.compLeave)),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l.compKeepGoing)),
        ],
      ),
    );
    if (leave == true && mounted) _close();
  }

  void _close() => context.canPop() ? context.pop() : context.go(Routes.today);

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    final round = comp?.rounds.where((r) => r.n == widget.n).firstOrNull;
    final inRound = _stage == _Stage.asking || _stage == _Stage.sending;
    return PopScope(
      canPop: !inRound,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _stage == _Stage.result ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: _stage == _Stage.result ? context.colors.bg : CompColors.navy.last,
          body: comp == null || round == null
              ? const Center(child: CircularProgressIndicator(color: CompColors.gold))
              : switch (_stage) {
                  _Stage.ready || _Stage.starting => _Ready(comp: comp, round: round, starting: _stage == _Stage.starting, onStart: _start, onClose: _close),
                  _Stage.asking || _Stage.sending => CompAsking(
                    comp: comp,
                    round: round,
                    question: _q!,
                    left: _left,
                    chosen: _chosen,
                    timeUp: _timeUp,
                    locked: _stage == _Stage.sending,
                    onChoose: _send,
                    onClose: _confirmLeave,
                  ),
                  _Stage.result => _Result(comp: comp, round: round, result: _result!, onClose: _close),
                  _Stage.problem => _Problem(
                    text: _problem ?? '',
                    retry: _retryable ? _start : null,
                    onClose: _close,
                  ),
                },
        ),
      ),
    );
  }
}

String _letter(int i) => const ['A', 'B', 'C', 'D'][i];

class _Ready extends ConsumerWidget {
  const _Ready({required this.comp, required this.round, required this.starting, required this.onStart, required this.onClose});

  final Competition comp;
  final CompRound round;
  final bool starting;
  final VoidCallback onStart;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final hasProfile = ref.watch(profileProvider) != null;
    final dates = HazriDates.of(context);

    Widget stat(String big, String small) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            Text(big, style: HazriText.display22.copyWith(color: Colors.white, fontSize: 19)),
            Text(small, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7))),
          ],
        ),
      ),
    );

    return Container(
      decoration: const BoxDecoration(gradient: CompColors.navyGradient),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: HazriSize.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                  child: IconButton(
                    tooltip: l.actionClose,
                    onPressed: onClose,
                    icon: const AppIcon(HazriIconData.close, size: 20, color: Colors.white),
                  ),
                ),
              ),
              const Spacer(),
              const Center(child: CompFlames(size: 22)),
              const SizedBox(height: 12),
              Text(
                l.compRoundOf(round.n, comp.rounds.length).toUpperCase(),
                textAlign: TextAlign.center,
                style: HazriText.eyebrow.copyWith(color: CompColors.gold),
              ),
              const SizedBox(height: 6),
              Text(
                round.title.of(language),
                textAlign: TextAlign.center,
                style: HazriText.display26.copyWith(color: Colors.white),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  stat('${comp.questions}', l.compQuestionsLabel),
                  const SizedBox(width: 8),
                  stat(l.compStatSeconds(comp.seconds), l.compEachLabel),
                  const SizedBox(width: 8),
                  stat('1', l.compTryLabel),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l.compReadyBody(comp.questions, comp.seconds, dates.dayMonth(dateOfDay(comp.answersDay))),
                textAlign: TextAlign.center,
                style: HazriText.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.82), height: 1.45),
              ),
              const Spacer(),
              if (!hasProfile) ...[
                Text(
                  l.compNoCardNote,
                  textAlign: TextAlign.center,
                  style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
                TextButton(
                  onPressed: () => context.push(Routes.profileSetup),
                  child: Text(l.compMakeCard, style: HazriText.bodyStrong.copyWith(color: CompColors.gold)),
                ),
                const SizedBox(height: 4),
              ],
              CompGoldButton(label: starting ? '…' : l.compStart, onPressed: starting ? null : onStart, height: 52),
              const SizedBox(height: 10),
              Text(
                l.compReadyLeave,
                textAlign: TextAlign.center,
                style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

/// One question of a round. Public only so a test can tap its answers.
@visibleForTesting
class CompAsking extends StatelessWidget {
  const CompAsking({
    super.key,
    required this.comp,
    required this.round,
    required this.question,
    required this.left,
    required this.chosen,
    required this.timeUp,
    required this.locked,
    required this.onChoose,
    required this.onClose,
  });

  final Competition comp;
  final CompRound round;
  final CompQuestion question;
  final int left;
  final String? chosen;
  final bool timeUp;
  final bool locked;
  final ValueChanged<String?> onChoose;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final top = MediaQuery.paddingOf(context).top;
    final total = question.total;

    // QC4b, option C (owner, 2026-12-13): the navy ends under the question
    // and the answers start below it; nothing overlaps.
    final stage = Container(
      key: const ValueKey('comp-stage'),
      padding: EdgeInsets.fromLTRB(HazriSize.gutter, top + 6, HazriSize.gutter, 22),
      decoration: const BoxDecoration(
        gradient: CompColors.navyGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
                child: IconButton(
                  tooltip: l.actionClose,
                  onPressed: onClose,
                  icon: const AppIcon(HazriIconData.close, size: 20, color: Colors.white),
                ),
              ),
              const SizedBox(width: 12),
              for (var i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: i < question.index
                          ? Colors.white.withValues(alpha: 0.85)
                          : i == question.index
                          ? CompColors.gold
                          : Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.compRoundTitle(round.n, round.title.of(language)).toUpperCase(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: HazriText.eyebrow.copyWith(color: CompColors.gold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l.compQuestionOf(question.index + 1, total)} · ${l.compPoints(10)}',
                      style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.78)),
                    ),
                  ],
                ),
              ),
              _Ring(left: left, of: comp.seconds),
            ],
          ),
          const SizedBox(height: 14),
          if (language != 'en' && question.index == 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l.quizEnglishOnly, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7))),
            ),
          Text(question.q, style: HazriText.display22.copyWith(color: Colors.white, fontSize: 21, height: 1.3)),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ColoredBox(
            color: c.bg,
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                stage,
                const SizedBox(height: 18),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: HazriSize.gutter),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < question.options.length; i++) ...[
                        _Option(
                          key: ValueKey('comp-option-${_letter(i)}'),
                          letter: _letter(i),
                          text: question.options[i],
                          selected: chosen == _letter(i),
                          faded: locked && chosen != _letter(i),
                          onTap: locked ? null : () => onChoose(_letter(i)),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ColoredBox(
          color: c.bg,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 0, HazriSize.gutter, 14),
              child: locked
                  ? Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        decoration: BoxDecoration(
                          color: timeUp ? const Color(0xFFFBE3E1) : CompColors.navy.first,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          timeUp ? l.compTimeUpNext : '✓ ${l.compLockedNext}',
                          textAlign: TextAlign.center,
                          style: HazriText.bodyStrong.copyWith(color: timeUp ? const Color(0xFFB3261E) : Colors.white),
                        ),
                      ),
                    )
                  : Text(
                      l.compTapToLock(HazriDates.of(context).dayMonth(dateOfDay(comp.answersDay))),
                      textAlign: TextAlign.center,
                      style: HazriText.caption.copyWith(color: c.muted),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.left, required this.of});

  final int left;
  final int of;

  @override
  Widget build(BuildContext context) {
    final low = left <= 5;
    return Semantics(
      label: '$left',
      child: SizedBox.square(
        dimension: 52,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.square(
              dimension: 52,
              child: CircularProgressIndicator(
                value: of == 0 ? 0 : left / of,
                strokeWidth: 4,
                backgroundColor: Colors.white.withValues(alpha: 0.15),
                color: low ? const Color(0xFFF08A80) : CompColors.gold,
              ),
            ),
            Text('$left', style: HazriText.display22.copyWith(color: Colors.white, fontSize: 19)),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({super.key, required this.letter, required this.text, required this.selected, required this.faded, required this.onTap});

  final String letter;
  final String text;
  final bool selected;
  final bool faded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final navy = CompColors.navy.first;
    return Opacity(
      opacity: faded ? 0.45 : 1,
      child: Material(
        color: selected ? navy.withValues(alpha: 0.08) : c.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? navy : c.rule, width: selected ? 2 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 58),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: selected ? navy : c.kesriSoft,
                    child: Text(letter, style: HazriText.captionStrong.copyWith(color: selected ? Colors.white : c.kesriInk)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(text, style: HazriText.bodyStrong.copyWith(color: c.ink))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Result extends ConsumerWidget {
  const _Result({required this.comp, required this.round, required this.result, required this.onClose});

  final Competition comp;
  final CompRound round;
  final CompRoundResult result;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final dates = HazriDates.of(context);
    final next = comp.rounds.where((r) => r.n == round.n + 1).firstOrNull;

    Widget tile(String label, String value, String sub) => Expanded(
      child: HazriCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: HazriText.caption.copyWith(color: c.muted)),
            const SizedBox(height: 4),
            Text(value, style: HazriText.display22.copyWith(color: c.ink)),
            Text(sub, style: HazriText.caption.copyWith(color: c.muted)),
          ],
        ),
      ),
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 8, HazriSize.gutter, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.compRoundTitle(round.n, round.title.of(language)).toUpperCase(),
                  style: HazriText.eyebrow.copyWith(color: c.kesriInk),
                ),
              ),
              IconButton(
                tooltip: l.actionClose,
                onPressed: onClose,
                icon: AppIcon(HazriIconData.close, size: 20, color: c.ink2),
              ),
            ],
          ),
          Text(l.compResultTitle(round.n), style: HazriText.display26.copyWith(color: c.ink)),
          const SizedBox(height: 4),
          Text(
            '${l.compPoints(result.points)} · ${l.compInTime(formatCompTime(result.timeMs))}',
            style: HazriText.bodyStrong.copyWith(color: c.sage),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              tile(l.compThisRound, result.place == null ? '–' : '#${result.place}', l.compPoints(result.points)),
              const SizedBox(width: 10),
              tile(l.compOverall, result.overallPlace == null ? '–' : '#${result.overallPlace}', l.compPoints(result.overallPoints)),
            ],
          ),
          if (!result.ranked) ...[
            const SizedBox(height: 10),
            HazriCard(
              colour: c.kesriSoft,
              onTap: () => context.push(Routes.profileSetup),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (result.overallPlace != null) ...[
                    Text(l.compWouldPlace(result.overallPlace!), style: HazriText.bodyStrong.copyWith(color: c.kesriInk)),
                    const SizedBox(height: 2),
                  ],
                  Text(l.compNoCardNote, style: HazriText.caption.copyWith(color: c.ink2)),
                  const SizedBox(height: 8),
                  Text('${l.compMakeCard} ›', style: HazriText.bodyStrong.copyWith(color: c.kesriInk)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          HazriCard(
            child: Row(
              children: [
                AppIcon(HazriIconData.lock, size: 20, color: c.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l.compAnswersOnDate(dates.dayMonth(dateOfDay(comp.answersDay))),
                    style: HazriText.bodySmall.copyWith(color: c.ink2),
                  ),
                ),
              ],
            ),
          ),
          if (next != null) ...[
            const SizedBox(height: 10),
            HazriCard(
              colour: c.kesriSoft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.compNextOpens(next.n), style: HazriText.bodyStrong.copyWith(color: c.kesriInk)),
                  Text(next.title.of(language), style: HazriText.caption.copyWith(color: c.ink2)),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          PrimaryButton(
            label: l.compLeaderboard,
            onPressed: () => context.pushReplacement(Routes.compBoard(round: '${round.n}')),
          ),
          const SizedBox(height: 10),
          PrimaryButton(label: l.compInviteFamily, secondary: true, onPressed: () => shareCompInvite(context, ref, comp)),
          const SizedBox(height: 6),
          TextButton(onPressed: onClose, child: Text(l.compBackToToday)),
        ],
      ),
    );
  }
}

class _Problem extends StatelessWidget {
  const _Problem({required this.text, required this.retry, required this.onClose});

  final String text;
  final VoidCallback? retry;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Container(
      decoration: const BoxDecoration(gradient: CompColors.navyGradient),
      padding: const EdgeInsets.all(28),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(text, textAlign: TextAlign.center, style: HazriText.body.copyWith(color: Colors.white, height: 1.45)),
            const SizedBox(height: 20),
            if (retry != null) ...[CompGoldButton(label: l.compRetry, onPressed: retry), const SizedBox(height: 10)],
            CompGhostButton(label: l.actionClose, onPressed: onClose),
          ],
        ),
      ),
    );
  }
}
