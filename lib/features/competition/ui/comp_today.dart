import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_invite.dart';
import 'comp_style.dart';

/// QC15, design A1 in Shaheedi maroon (owner, 2026-12-09): Today's hero
/// card while the rounds run and while the results stand. Nothing before the
/// first round (the notice in the header says it, QC17) and nothing after.
class CompTodayCard extends ConsumerWidget {
  const CompTodayCard({super.key, this.inHeader = false});

  /// H3 (owner, 2026-12-12): drawn inside Today's maroon header, under a
  /// thin gold rule, rather than as a card of its own.
  final bool inHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(competitionProvider);
    final c = view.competition;
    if (c == null) return const SizedBox.shrink();
    final phase = view.phase;
    if (phase != CompPhase.live && phase != CompPhase.results) return const SizedBox.shrink();
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider).now();
    final round = view.todaysRound;
    final played = round != null && view.playedToday(round);
    final me = view.me;

    final String eyebrow;
    final String line;
    final Widget footer;
    if (phase == CompPhase.results) {
      eyebrow = l.compResultsOut.toUpperCase();
      line = me != null && me.ranked && me.place != null && me.played > 0
          ? l.compYourResult(me.points, me.place!, c.players)
          : l.compPlayed(c.players);
      footer = Row(
        children: [
          Expanded(child: CompGoldButton(label: l.compLeaderboard, onPressed: () => context.push(Routes.compBoard()))),
          const SizedBox(width: 10),
          Expanded(child: CompGhostButton(label: l.compAnswers, onPressed: () => context.push(Routes.compAnswers))),
        ],
      );
    } else {
      eyebrow = [
        l.compEyebrow.toUpperCase(),
        if (c.test) l.compTest.toUpperCase(),
      ].join(' · ');
      line = round == null ? l.compStartsOn(HazriDates.of(context).shortDate(dateOfDay(c.firstDay))) : l.compRoundTitle(round.n, round.title.of(language));
      final place = me != null && me.ranked ? me.place : null;
      final status = played
          ? l.compDoneToday(round.n)
          : [
              if (place != null) l.compYourPlace(place),
              l.compClosesIn(compCountdown(l, compLeftToday(now))),
            ].join(' · ');
      footer = Row(
        children: [
          Expanded(
            child: Text(status, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5)),
          ),
          const SizedBox(width: 10),
          if (round != null && !played)
            CompGoldButton(
              label: l.compPlay,
              expanded: false,
              height: 42,
              onPressed: () => context.push(Routes.compPlay(round.n)),
            )
          else
            CompGoldButton(
              label: l.compLeaderboard,
              expanded: false,
              height: 42,
              onPressed: () => context.push(Routes.compBoard()),
            ),
        ],
      );
    }

    return Padding(
      padding: inHeader ? const EdgeInsets.only(top: 16) : const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HazriRadius.card),
          onTap: () => context.push(Routes.competition),
          child: Ink(
            decoration: inHeader
                ? BoxDecoration(border: Border(top: BorderSide(color: CompColors.gold.withValues(alpha: 0.3))))
                : BoxDecoration(
                    gradient: CompColors.maroonGradient,
                    borderRadius: BorderRadius.circular(HazriRadius.card),
                    boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
                  ),
            padding: inHeader ? const EdgeInsets.only(top: 14) : const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(eyebrow, style: HazriText.eyebrow.copyWith(color: CompColors.gold, fontSize: 11)),
                    ),
                    const CompFlames(size: 16),
                  ],
                ),
                const SizedBox(height: 4),
                Text(c.title.of(language), style: HazriText.display22.copyWith(color: Colors.white, fontSize: 20)),
                const SizedBox(height: 2),
                Text(line, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.8), fontSize: 12.5)),
                const SizedBox(height: 12),
                CompRoundSteps(view: view),
                const SizedBox(height: 12),
                footer,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// QC17, design 1A (owner, 2026-12-11): before the first round, Today's
/// header itself turns Shaheedi maroon and carries the competition, under
/// "Welcome, {name}": the dates, the title, a countdown, How it works and
/// Invite. It replaced the daily bottom sheet and the boxed notice.
bool compPromoShowing(CompView view) => view.competition != null && view.phase == CompPhase.promo;

/// H3 (owner, 2026-12-12): while the rounds run and the results are out,
/// Today's header is maroon too and carries the hero card's contents.
bool compRoundsShowing(CompView view) =>
    view.competition != null && (view.phase == CompPhase.live || view.phase == CompPhase.results);

class CompHeaderBanner extends ConsumerWidget {
  const CompHeaderBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    if (comp == null || view.phase != CompPhase.promo) return const SizedBox.shrink();
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final dates = HazriDates.of(context);
    final now = ref.watch(clockProvider).now();
    final left = istDayStart(comp.firstDay).difference(now.toUtc());
    final days = left.isNegative ? 0 : left.inDays;
    final hours = left.isNegative ? 0 : left.inHours % 24;
    final range = l.compDateRange(dates.dayMonth(dateOfDay(comp.firstDay)), dates.dayMonth(dateOfDay(comp.lastDay)));

    Widget tile(int v, String label) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CompColors.gold.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Text('$v', style: HazriText.display22.copyWith(color: CompColors.gold, fontSize: 21, height: 1.15)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.8), fontSize: 11)),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.only(top: 12),
        decoration: BoxDecoration(border: Border(top: BorderSide(color: CompColors.gold.withValues(alpha: 0.35)))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [l.compEyebrow, range, if (comp.test) l.compTest].join(' · ').toUpperCase(),
                        style: HazriText.eyebrow.copyWith(color: CompColors.gold, fontSize: 11),
                      ),
                      const SizedBox(height: 2),
                      Text(comp.title.of(language), style: HazriText.display22.copyWith(color: Colors.white, fontSize: 22, height: 1.15)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Padding(padding: EdgeInsets.only(top: 4), child: CompFlames(size: 20)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                tile(days, l.compDays),
                const SizedBox(width: 7),
                tile(hours, l.compHours),
                const SizedBox(width: 7),
                tile(comp.rounds.length, l.compStatRounds),
                const SizedBox(width: 7),
                tile(3, l.compPrizesShort),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: CompGoldButton(label: l.compHowItWorks, height: 42, onPressed: () => context.push(Routes.competition))),
                const SizedBox(width: 8),
                SizedBox(
                  width: 110,
                  child: CompGhostButton(label: l.compInvite, height: 42, onPressed: () => shareCompInvite(context, ref, comp)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
