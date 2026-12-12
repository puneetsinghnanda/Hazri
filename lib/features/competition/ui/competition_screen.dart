import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../profile/data/profile_controller.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';
import 'comp_invite.dart' show shareCompInvite;

/// The competition's page (QC14, design P1, owner 2026-12-11): a maroon hero
/// with three figures (before the rounds: starts in, rounds, prizes; from the
/// first round: my points, my place, how many play), the prizes as a podium
/// with the certificate for all said once under it, the rounds as a dated
/// timeline, How it works as six tiles, and Invite family at the foot.
class CompetitionScreen extends ConsumerStatefulWidget {
  const CompetitionScreen({super.key});

  @override
  ConsumerState<CompetitionScreen> createState() => _CompetitionScreenState();
}

class _CompetitionScreenState extends ConsumerState<CompetitionScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(competitionProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    final c = context.colors;
    final l = L.of(context);
    if (comp == null) {
      return Scaffold(
        backgroundColor: c.bg,
        appBar: AppBar(backgroundColor: c.bg, elevation: 0),
        body: Center(child: CircularProgressIndicator(color: c.kesri)),
      );
    }
    final language = Localizations.localeOf(context).languageCode;
    final dates = HazriDates.of(context);
    final me = view.me;
    final hasProfile = ref.watch(profileProvider) != null;
    final max = comp.rounds.length * comp.questions * 10;
    final phase = view.phase;
    final before = phase == CompPhase.upcoming || phase == CompPhase.promo;
    final top = MediaQuery.paddingOf(context).top;
    final now = ref.watch(clockProvider).now();
    final range = l.compDateRange(dates.dayMonth(dateOfDay(comp.firstDay)), dates.dayMonth(dateOfDay(comp.lastDay)));

    Widget stat(String label, String value, {String? small}) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.75), fontSize: 11)),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(
                text: value,
                style: HazriText.display22.copyWith(color: CompColors.gold, fontSize: 19),
                children: [
                  if (small != null)
                    TextSpan(text: small, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7))),
                ],
              ),
              maxLines: 1,
            ),
          ],
        ),
      ),
    );

    // QC18b: a round already gone and none played yet: say how many are left.
    final todays = view.todaysRound;
    final playedAny = (me?.rounds.values ?? const <CompMyRound>[]).any((r) => r.done);
    final lateLeft = phase == CompPhase.live && todays != null && todays.n > 1 && !playedAny
        ? comp.rounds.where((r) => r.n >= todays.n).length
        : null;

    final startsIn = istDayStart(comp.firstDay).difference(now.toUtc());
    final daysLeft = startsIn.isNegative ? 0 : (startsIn.inHours / 24).ceil();

    final header = Container(
      decoration: const BoxDecoration(
        gradient: CompColors.maroonGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(HazriSize.gutter, top + 8, HazriSize.gutter, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              const Spacer(),
              TextButton.icon(
                onPressed: () => shareCompInvite(context, ref, comp),
                icon: const Icon(Icons.share, size: 16),
                label: Text(l.compInviteFamily),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const CompFlames(size: 20),
          const SizedBox(height: 8),
          Text(
            [l.compEyebrow, range, if (comp.test) l.compTest].join(' · ').toUpperCase(),
            style: HazriText.eyebrow.copyWith(color: CompColors.gold, fontSize: 11),
          ),
          const SizedBox(height: 3),
          Text(comp.title.of(language), style: HazriText.display26.copyWith(color: Colors.white, height: 1.1)),
          if (!comp.subtitle.isEmpty) ...[
            const SizedBox(height: 4),
            Text(comp.subtitle.of(language), style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
          ],
          const SizedBox(height: 12),
          Row(
            children: before
                ? [
                    stat(l.compStartsInLabel, l.compInDays(daysLeft)),
                    const SizedBox(width: 7),
                    stat(l.compRounds, '${comp.rounds.length}'),
                    const SizedBox(width: 7),
                    stat(l.compPrizes, l.compTop3),
                  ]
                : [
                    stat(l.compPointsLabel, '${me?.points ?? 0}', small: ' / $max'),
                    const SizedBox(width: 7),
                    stat(l.compPlaceLabel, me?.place == null || !me!.ranked ? '–' : '#${me.place}'),
                    const SizedBox(width: 7),
                    stat(l.compPlayingLabel, '${comp.players}'),
                  ],
          ),
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.bg,
        body: PhoneWidth(
          child: RefreshIndicator(
            onRefresh: () => ref.read(competitionProvider.notifier).refresh(),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 14, HazriSize.gutter, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!hasProfile) ...[
                        HazriCard(
                          colour: c.kesriSoft,
                          onTap: () => context.push(Routes.profileSetup),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.compMakeCard, style: HazriText.bodyStrong.copyWith(color: c.kesriInk)),
                              const SizedBox(height: 4),
                              Text(l.compNoCardNote, style: HazriText.bodySmall.copyWith(color: c.ink2)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (phase == CompPhase.results || phase == CompPhase.past) ...[
                        Row(
                          children: [
                            Expanded(
                              child: PrimaryButton(label: l.compAnswers, onPressed: () => context.push(Routes.compAnswers)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: PrimaryButton(
                                label: l.compLeaderboard,
                                secondary: true,
                                onPressed: () => context.push(Routes.compBoard()),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],
                      _PrizesCard(comp: comp, language: language),
                      const SizedBox(height: 8),
                      Material(
                        color: c.sageSoft,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => context.push(Routes.compCertificate),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                Icon(Icons.workspace_premium, size: 18, color: c.sage),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    lateLeft != null ? l.compLateJoin(lateLeft) : l.compCertForAll,
                                    key: lateLeft != null ? const ValueKey('comp-late-join') : null,
                                    style: HazriText.captionStrong.copyWith(color: c.sage, fontSize: 13),
                                  ),
                                ),
                                Text('${l.compSee} ›', style: HazriText.captionStrong.copyWith(color: c.sage, fontSize: 13)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      HazriCard(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(l.compRounds, style: HazriText.sectionTitle.copyWith(color: c.ink))),
                                if (phase == CompPhase.live)
                                  TextButton(
                                    onPressed: () => context.push(Routes.compBoard()),
                                    child: Text('${l.compLeaderboard} ›', style: HazriText.captionStrong.copyWith(color: c.kesriInk)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final r in comp.rounds)
                              _RoundStep(round: r, view: view, language: language, last: r == comp.rounds.last, now: now),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(l.compHowItWorks, style: HazriText.sectionTitle.copyWith(color: c.ink)),
                      const SizedBox(height: 8),
                      _HowTiles(
                        tiles: [
                          (Icons.calendar_today, l.compHowRoundTitle, l.compHowRoundSub),
                          (Icons.help_outline, l.compHowQTitle(comp.questions), l.compHowQSub),
                          (Icons.timer_outlined, l.compHowSecTitle(comp.seconds), l.compHowSecSub),
                          (Icons.looks_one_outlined, l.compHowTryTitle, l.compHowTrySub(dates.dayMonth(dateOfDay(comp.answersDay)))),
                          (Icons.bolt, l.compHowTieTitle, l.compHowTieSub),
                          (Icons.badge_outlined, l.compHowCardTitle, l.compHowCardSub),
                        ],
                      ),
                      const SizedBox(height: 16),
                      CompGoldButton(label: l.compInviteToPlay, onPressed: () => shareCompInvite(context, ref, comp)),
                      const SizedBox(height: 6),
                      Text(
                        l.compInviteToPlaySub,
                        textAlign: TextAlign.center,
                        style: HazriText.caption.copyWith(color: c.muted),
                      ),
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
}

/// The prizes as a podium, 2-1-3. The admin's prize text gives each place a
/// line ("1st line" for first, and so on); with fewer than three lines the
/// podium carries no words and the text stands under it.
class _PrizesCard extends StatelessWidget {
  const _PrizesCard({required this.comp, required this.language});

  final Competition comp;
  final String language;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final text = comp.prizes.of(language).trim();
    final lines = [
      for (final s in text.split('\n'))
        if (s.trim().isNotEmpty) s.trim(),
    ];
    final perPlace = lines.length >= 3;

    Widget col(int place, double h, List<Color> bg, Color ink) => Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (perPlace)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                lines[place - 1],
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: HazriText.caption.copyWith(color: c.ink2, fontSize: 12, height: 1.25),
              ),
            ),
          const SizedBox(height: 6),
          Container(
            height: h,
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bg),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            ),
            child: Text('$place', style: HazriText.display22.copyWith(color: ink, fontSize: 20)),
          ),
        ],
      ),
    );

    return HazriCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.emoji_events, color: CompColors.goldDeep, size: 20),
              const SizedBox(width: 6),
              Text(l.compPrizes, style: HazriText.sectionTitle.copyWith(color: c.ink)),
            ],
          ),
          if (!perPlace && text.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(text, style: HazriText.bodySmall.copyWith(color: c.ink2)),
          ],
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              col(2, 48, const [Color(0xFFE4E7EE), Color(0xFFC9CDD8)], const Color(0xFF4D5070)),
              const SizedBox(width: 8),
              col(1, 70, const [Color(0xFFF8D58A), CompColors.goldDeep], CompColors.goldInk),
              const SizedBox(width: 8),
              col(3, 36, const [Color(0xFFEBC29B), CompColors.bronze], const Color(0xFF5A3214)),
            ],
          ),
        ],
      ),
    );
  }
}

class _HowTiles extends StatelessWidget {
  const _HowTiles({required this.tiles});

  final List<(IconData, String, String)> tiles;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget tile((IconData, String, String) t) => Expanded(
      child: HazriCard(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(t.$1, size: 20, color: c.kesri),
            const SizedBox(height: 4),
            Text(t.$2, style: HazriText.bodyStrong.copyWith(color: c.ink, fontSize: 15)),
            const SizedBox(height: 2),
            Text(t.$3, style: HazriText.caption.copyWith(color: c.ink2, fontSize: 12, height: 1.3)),
          ],
        ),
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                tile(tiles[i]),
                const SizedBox(width: 8),
                if (i + 1 < tiles.length) tile(tiles[i + 1]) else const Spacer(),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One round on the timeline: done in green with its points and time,
/// today's open round in saffron with Play now and the hours left, the
/// rest by date.
class _RoundStep extends StatelessWidget {
  const _RoundStep({required this.round, required this.view, required this.language, required this.last, required this.now});

  final CompRound round;
  final CompView view;
  final String language;
  final bool last;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final dates = HazriDates.of(context);
    final mine = view.me?.rounds[round.n];
    final played = mine?.done == true;
    final today = round.day == view.today;
    final past = round.day.compareTo(view.today) < 0;
    final open = today && !played && view.phase == CompPhase.live;
    final left = istDayStart(addIstDays(round.day, 1)).difference(now.toUtc());
    final hoursLeft = left.isNegative ? 0 : (left.inMinutes / 60).ceil();

    final Widget dot = Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: played ? c.sage : (open ? c.kesri : c.card2),
        boxShadow: open ? [BoxShadow(color: c.kesriSoft, spreadRadius: 4)] : null,
      ),
      child: played
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : Text('${round.n}', style: HazriText.captionStrong.copyWith(color: open ? Colors.white : c.muted)),
    );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                dot,
                if (!last) Expanded(child: Container(width: 2, color: c.rule)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(dates.shortDate(dateOfDay(round.day)), style: HazriText.caption.copyWith(color: c.muted, fontSize: 11.5)),
                  Text(
                    round.title.of(language),
                    style: HazriText.bodyStrong.copyWith(color: past || played || open ? c.ink : c.ink2, fontSize: 14.5),
                  ),
                  if (played)
                    Text(
                      l.compRoundScore(mine!.points, formatCompTime(mine.timeMs)),
                      style: HazriText.captionStrong.copyWith(color: c.sage, fontSize: 12),
                    )
                  else if (open)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: FilledButton(
                        onPressed: () => context.push(Routes.compPlay(round.n)),
                        style: FilledButton.styleFrom(
                          backgroundColor: c.kesri,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 34),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(l.compPlayNowLeft(hoursLeft)),
                      ),
                    )
                  else if (past)
                    Text(l.compRoundMissed, style: HazriText.caption.copyWith(color: c.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
