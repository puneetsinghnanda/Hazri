import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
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
import 'comp_today.dart' show shareCompInvite;

/// The competition's page (QC14, design board 1): the navy head with my
/// points, place and how many play, the prizes, the rounds, how it works.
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
    final top = MediaQuery.paddingOf(context).top;

    Widget stat(String label, String value, {String? small}) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(14)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7), fontSize: 11)),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(
                text: value,
                style: HazriText.display22.copyWith(color: Colors.white, fontSize: 19),
                children: [
                  if (small != null)
                    TextSpan(text: small, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7))),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final header = Container(
      decoration: const BoxDecoration(
        gradient: CompColors.navyGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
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
              TextButton(
                onPressed: () => shareCompInvite(context, comp, language),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(l.compInviteFamily),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const CompFlames(size: 20),
          const SizedBox(height: 8),
          Text(comp.title.of(language), style: HazriText.display26.copyWith(color: Colors.white)),
          const SizedBox(height: 2),
          Text(
            '${dates.dayMonth(dateOfDay(comp.firstDay))} – ${dates.dayMonth(dateOfDay(comp.lastDay))}',
            style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.78)),
          ),
          if (comp.test) ...[
            const SizedBox(height: 6),
            CompChip(label: l.compTest.toUpperCase()),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              stat(l.compPointsLabel, '${me?.points ?? 0}', small: ' / $max'),
              const SizedBox(width: 8),
              stat(l.compPlaceLabel, me?.place == null || !me!.ranked ? '–' : '#${me.place}'),
              const SizedBox(width: 8),
              stat(l.compPlayingLabel, '${comp.players}'),
            ],
          ),
        ],
      ),
    );

    final roundsCard = HazriCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final r in comp.rounds) ...[
            if (r.n > 1) Divider(height: 1, color: c.rule),
            _RoundRow(round: r, view: view, language: language),
          ],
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
                      HazriCard(
                        onTap: () => context.push(Routes.compCertificate),
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events, color: CompColors.goldDeep, size: 26),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(l.compPrizes, style: HazriText.bodyStrong.copyWith(color: c.ink)),
                                  if (!comp.prizes.isEmpty)
                                    Text(comp.prizes.of(language), style: HazriText.bodySmall.copyWith(color: c.ink2)),
                                  Text(l.compCertForAll, style: HazriText.caption.copyWith(color: c.muted)),
                                ],
                              ),
                            ),
                            Text('${l.compSee} ›', style: HazriText.captionStrong.copyWith(color: c.kesriInk)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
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
                      const SizedBox(height: 6),
                      roundsCard,
                      const SizedBox(height: 18),
                      Text(l.compHowItWorks, style: HazriText.sectionTitle.copyWith(color: c.ink)),
                      const SizedBox(height: 8),
                      HazriCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final (i, rule) in [
                              l.compRuleRounds(comp.rounds.length),
                              l.compRuleQuestions(comp.questions, comp.seconds),
                              l.compRuleOneTry(dates.dayMonth(dateOfDay(comp.answersDay))),
                              l.compRuleTie,
                              l.compRuleProfile,
                            ].indexed) ...[
                              if (i > 0) const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  SizedBox(
                                    width: 22,
                                    child: Text('${i + 1}', style: HazriText.bodyStrong.copyWith(color: c.kesri)),
                                  ),
                                  Expanded(child: Text(rule, style: HazriText.bodySmall.copyWith(color: c.ink2, height: 1.4))),
                                ],
                              ),
                            ],
                          ],
                        ),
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

class _RoundRow extends StatelessWidget {
  const _RoundRow({required this.round, required this.view, required this.language});

  final CompRound round;
  final CompView view;
  final String language;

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

    final String sub;
    if (played) {
      sub = '${dates.shortDate(dateOfDay(round.day))} · ${l.compRoundScore(mine!.points, formatCompTime(mine.timeMs))}';
    } else if (open) {
      sub = l.compRoundOpenToday;
    } else if (past) {
      sub = '${dates.shortDate(dateOfDay(round.day))} · ${l.compRoundMissed}';
    } else {
      sub = l.compRoundOpens(dates.shortDate(dateOfDay(round.day)));
    }

    final Widget lead = played
        ? const CircleAvatar(radius: 14, backgroundColor: Color(0xFFDDF3E7), child: Icon(Icons.check, size: 16, color: Color(0xFF2E8B57)))
        : CircleAvatar(
            radius: 14,
            backgroundColor: open ? c.kesri : c.card2,
            child: Text('${round.n}', style: HazriText.captionStrong.copyWith(color: open ? Colors.white : c.muted)),
          );

    final Widget trail = played
        ? Text('${mine!.points}', style: HazriText.bodyStrong.copyWith(color: c.ink))
        : open
        ? FilledButton(
            onPressed: () => context.push(Routes.compPlay(round.n)),
            style: FilledButton.styleFrom(backgroundColor: c.primary, minimumSize: const Size(64, 36)),
            child: Text(l.compPlay),
          )
        : (!past ? AppIcon(HazriIconData.lock, size: 16, color: c.muted) : const SizedBox.shrink());

    return Container(
      color: open ? c.kesriSoft : null,
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          lead,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  round.title.of(language),
                  style: HazriText.bodyStrong.copyWith(color: past || played || open ? c.ink : c.muted, fontSize: 14),
                ),
                Text(sub, style: HazriText.caption.copyWith(color: open ? c.kesriInk : c.muted)),
              ],
            ),
          ),
          trail,
        ],
      ),
    );
  }
}
