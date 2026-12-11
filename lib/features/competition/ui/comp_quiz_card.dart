import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/surfaces.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';

/// QC16, design D2 (owner, 2026-12-09): the competition as the Gurmat Quiz
/// page's hero, in maroon and gold, LIVE NOW and Prizes for top 3 above the
/// name, the certificate as a footer. From its promotion to its last results
/// day; then a "Past competitions" row (QC2).
class CompQuizCard extends ConsumerWidget {
  const CompQuizCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    if (comp == null || view.phase == CompPhase.upcoming) return const SizedBox.shrink();
    final c = context.colors;
    final l = L.of(context);
    if (view.phase == CompPhase.past) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: HazriCard(
          onTap: () => context.push(Routes.competition),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_outlined, size: 20, color: CompColors.goldDeep),
              const SizedBox(width: 10),
              Expanded(child: Text(l.compPast, style: HazriText.bodyStrong.copyWith(color: c.ink))),
              Text('›', style: HazriText.bodyStrong.copyWith(color: c.muted)),
            ],
          ),
        ),
      );
    }

    final language = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider).now();
    final live = view.phase == CompPhase.live;
    final round = view.todaysRound;
    final played = round != null && view.playedToday(round);
    final me = view.me;
    final String line;
    if (view.phase == CompPhase.promo) {
      line = l.compStartsOn(HazriDates.of(context).shortDate(dateOfDay(comp.firstDay)));
    } else if (view.phase == CompPhase.results) {
      line = me?.place != null && me!.ranked && me.played > 0 ? l.compYourResult(me.points, me.place!, comp.players) : l.compResultsOut;
    } else {
      line = [
        if (round != null) l.compRoundOf(round.n, comp.rounds.length),
        if (me?.place != null && me!.ranked) l.compYourPlace(me.place!),
        if (round != null && !played) l.compClosesIn(compCountdown(l, compLeftToday(now))),
        if (played) l.compDoneToday(round.n),
      ].join(' · ');
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HazriRadius.card),
          onTap: () => context.push(Routes.competition),
          child: Ink(
            decoration: BoxDecoration(
              gradient: CompColors.maroonGradient,
              borderRadius: BorderRadius.circular(HazriRadius.card),
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (live) CompChip(label: l.compLiveNow, live: true),
                    CompChip(label: l.compPrizesTop3),
                    if (comp.test) CompChip(label: l.compTest.toUpperCase()),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        comp.title.of(language),
                        style: HazriText.display22.copyWith(color: Colors.white, fontSize: 21),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Padding(padding: EdgeInsets.only(top: 6), child: CompFlames(size: 17)),
                  ],
                ),
                const SizedBox(height: 4),
                Text(line, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.82), fontSize: 12.5)),
                const SizedBox(height: 12),
                CompRoundSteps(view: view, height: 24),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: live && round != null && !played
                          ? CompGoldButton(
                              label: l.compPlayRound(round.n),
                              height: 44,
                              onPressed: () => context.push(Routes.compPlay(round.n)),
                            )
                          : CompGoldButton(
                              label: view.phase == CompPhase.promo ? l.compHowItWorks : l.compLeaderboard,
                              height: 44,
                              onPressed: () => context.push(
                                view.phase == CompPhase.promo ? Routes.competition : Routes.compBoard(),
                              ),
                            ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: live && round != null && !played
                          ? CompGhostButton(label: l.compLeaderboard, height: 44, onPressed: () => context.push(Routes.compBoard()))
                          : CompGhostButton(label: l.compRounds, height: 44, onPressed: () => context.push(Routes.competition)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: CompColors.gold.withValues(alpha: 0.25)),
                InkWell(
                  onTap: () => context.push(Routes.compCertificate),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.workspace_premium_outlined, size: 16, color: CompColors.gold),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l.compCertForAll,
                            style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.9), fontSize: 12),
                          ),
                        ),
                        Text('${l.compSee} ›', style: HazriText.captionStrong.copyWith(color: CompColors.gold, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
