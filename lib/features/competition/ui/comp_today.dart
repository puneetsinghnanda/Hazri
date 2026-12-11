import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../play/data/rate_controller.dart' show kPlayListing;
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';

/// QC15, design A1 in Shaheedi maroon (owner, 2026-12-09): Today's hero
/// card while the rounds run and while the results stand. Nothing before the
/// first round (the notice in the header says it, QC17) and nothing after.
class CompTodayCard extends ConsumerWidget {
  const CompTodayCard({super.key});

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
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(HazriRadius.card),
          onTap: () => context.push(Routes.competition),
          child: Ink(
            decoration: BoxDecoration(
              gradient: CompColors.maroonGradient,
              borderRadius: BorderRadius.circular(HazriRadius.card),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6))],
            ),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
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

/// QC17, P2: the boxed notice under "Welcome, {name}" in Today's navy band
/// while the competition is announced; See opens the sheet again.
class CompHeaderNotice extends ConsumerWidget {
  const CompHeaderNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(competitionProvider);
    final c = view.competition;
    if (c == null || view.phase != CompPhase.promo) return const SizedBox.shrink();
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final days = dateOfDay(c.firstDay).difference(dateOfDay(view.today)).inDays;
    final when = HazriDates.of(context).shortDate(dateOfDay(c.firstDay));
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: Colors.white.withValues(alpha: 0.1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => showCompPromoSheet(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                const CompFlames(size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.title.of(language),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HazriText.captionStrong.copyWith(color: Colors.white, fontSize: 13),
                      ),
                      Text(
                        '${l.compStartsOn(when)} · ${l.compStartsIn(days)}',
                        style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Text('${l.compSee} ›', style: HazriText.captionStrong.copyWith(color: CompColors.gold)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// QC17, P1: the sheet at the first open of each day while the competition
/// is announced. Put on Today; it asks once the page is showing.
class CompPromoGate extends ConsumerStatefulWidget {
  const CompPromoGate({super.key});

  @override
  ConsumerState<CompPromoGate> createState() => _CompPromoGateState();
}

class _CompPromoGateState extends ConsumerState<CompPromoGate> {
  bool _asked = false;

  void _maybeShow(CompView view) {
    if (_asked || view.competition == null || view.phase != CompPhase.promo) return;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getString(compPromoShownKey) == view.today) return;
    _asked = true;
    // A calm moment: after Today has settled, and only if it is on top.
    Timer(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      final route = ModalRoute.of(context);
      if (route != null && !route.isCurrent) {
        _asked = false;
        return;
      }
      unawaited(prefs.setString(compPromoShownKey, view.today));
      unawaited(showCompPromoSheet(context));
    });
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(competitionProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeShow(view);
    });
    return const SizedBox.shrink();
  }
}

Future<void> showCompPromoSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: context.colors.bg,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(HazriRadius.sheet))),
  builder: (_) => const _PromoSheet(),
);

class _PromoSheet extends ConsumerWidget {
  const _PromoSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    if (comp == null) return const SizedBox(height: 80);
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final now = ref.watch(clockProvider).now();
    final left = istDayStart(comp.firstDay).difference(now.toUtc());
    final days = left.isNegative ? 0 : left.inDays;
    final hours = left.isNegative ? 0 : left.inHours % 24;
    final mins = left.isNegative ? 0 : left.inMinutes % 60;
    final dates = HazriDates.of(context);
    final tomorrow = addIstDays(view.today, 1) == comp.firstDay;
    final eyebrow = tomorrow ? l.compStartsIn(1) : l.compStartsOn(dates.longDate(dateOfDay(comp.firstDay)));

    Widget count(int v, String label) => Container(
      width: 64,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Text(v.toString().padLeft(2, '0'), style: HazriText.display22.copyWith(color: Colors.white, fontSize: 20)),
          Text(label, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7), fontSize: 11)),
        ],
      ),
    );

    Widget stat(String big, String small, {IconData? icon}) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(14)),
        child: Column(
          children: [
            if (icon != null)
              Icon(icon, size: 20, color: CompColors.goldDeep)
            else
              Text(big, style: HazriText.bodyStrong.copyWith(color: c.ink)),
            Text(small, style: HazriText.caption.copyWith(color: c.muted, fontSize: 11)),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 10, HazriSize.gutter, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(color: c.rule, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(gradient: CompColors.maroonGradient, borderRadius: BorderRadius.circular(HazriRadius.card)),
            child: Column(
              children: [
                const CompFlames(size: 20),
                const SizedBox(height: 8),
                Text(eyebrow.toUpperCase(), style: HazriText.eyebrow.copyWith(color: CompColors.gold, fontSize: 11)),
                const SizedBox(height: 4),
                Text(
                  comp.title.of(language),
                  textAlign: TextAlign.center,
                  style: HazriText.display22.copyWith(color: Colors.white, fontSize: 21),
                ),
                if (!comp.subtitle.isEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    comp.subtitle.of(language),
                    textAlign: TextAlign.center,
                    style: HazriText.bodySmall.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    count(days, l.compDays),
                    const SizedBox(width: 8),
                    count(hours, l.compHrs),
                    const SizedBox(width: 8),
                    count(mins, l.compMins),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              stat('${comp.rounds.length}', l.compStatRounds),
              const SizedBox(width: 8),
              stat(l.compStatSeconds(comp.seconds), l.compStatAQuestion),
              const SizedBox(width: 8),
              stat('', l.compStatPrizes, icon: Icons.emoji_events),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(context.push(Routes.competition));
            },
            style: FilledButton.styleFrom(
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: Text(l.compHowItWorks),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              TextButton(
                onPressed: () => shareCompInvite(context, comp, language),
                child: Text(l.compInviteFamily, style: HazriText.captionStrong.copyWith(color: c.kesriInk)),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('${l.actionClose} ×', style: HazriText.caption.copyWith(color: c.muted)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> shareCompInvite(BuildContext context, Competition comp, String language) {
  final l = L.of(context);
  final when = HazriDates.of(context).shortDate(dateOfDay(comp.firstDay));
  return Share.share(l.compInviteText(comp.title.of(language), when, kPlayListing));
}
