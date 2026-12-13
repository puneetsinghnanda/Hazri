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
import '../../profile/data/profile_controller.dart';
import '../../quiz/ui/quiz_widgets.dart' show cityName;
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';

/// The competition's leaderboard (QC9, QC10; design B2, in maroon and gold
/// since round 8, C1): Overall and each round so far, the top three on a podium,
/// the people either side of me, how many seconds would pass the one above,
/// and the top 20.
class CompBoardScreen extends ConsumerStatefulWidget {
  const CompBoardScreen({super.key, this.round});

  /// `all` or a round's number.
  final String? round;

  @override
  ConsumerState<CompBoardScreen> createState() => _CompBoardScreenState();
}

class _CompBoardScreenState extends ConsumerState<CompBoardScreen> {
  late String _round = widget.round ?? 'all';
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    final c = context.colors;
    final l = L.of(context);
    if (comp == null) {
      return Scaffold(backgroundColor: c.bg, body: Center(child: CircularProgressIndicator(color: c.kesri)));
    }
    final language = Localizations.localeOf(context).languageCode;
    final opened = [for (final r in comp.rounds.reversed) if (r.day.compareTo(view.today) <= 0) r];
    final playedRounds = opened.length;
    final board = ref.watch(compBoardProvider((comp.id, _round)));
    final top = MediaQuery.paddingOf(context).top;
    final selected = comp.rounds.where((r) => '${r.n}' == _round).firstOrNull;

    Widget chip(String key, String label) => LeaderBandChip(
      label: label,
      on: key == _round,
      onColour: CompColors.gold,
      onInk: CompColors.goldInk,
      offBorder: CompColors.gold.withValues(alpha: 0.35),
      onTap: () => setState(() {
        _round = key;
        _all = false;
      }),
    );

    final header = Container(
      decoration: const BoxDecoration(
        gradient: CompColors.maroonGradient,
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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.compLeaderboard, style: HazriText.bodyStrong.copyWith(color: Colors.white, fontSize: 17)),
                      Text(
                        selected == null
                            ? '${comp.title.of(language)} · ${l.compAfterRounds(playedRounds, comp.rounds.length)}'
                            : l.compRoundTitle(selected.n, selected.title.of(language)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.75)),
                      ),
                    ],
                  ),
                ),
                const CompFlames(size: 14),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                chip('all', l.compOverall),
                for (final r in opened) chip('${r.n}', l.compRoundShort(r.n)),
                const SizedBox(width: HazriSize.gutter),
              ],
            ),
          ),
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: compPage(context),
        body: PhoneWidth(
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(compBoardProvider((comp.id, _round)).future),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                header,
                Padding(
                  padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 14, HazriSize.gutter, 28),
                  child: board.when(
                    loading: () => Padding(
                      padding: const EdgeInsets.only(top: 60),
                      child: Center(child: CircularProgressIndicator(color: c.kesri)),
                    ),
                    error: (_, _) => Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Column(
                        children: [
                          Text(l.compOffline, textAlign: TextAlign.center, style: HazriText.body.copyWith(color: c.muted)),
                          const SizedBox(height: 12),
                          PrimaryButton(
                            label: l.compRetry,
                            expanded: false,
                            onPressed: () => ref.invalidate(compBoardProvider((comp.id, _round))),
                          ),
                        ],
                      ),
                    ),
                    data: (b) => _BoardBody(board: b, showAll: _all, onShowAll: () => setState(() => _all = true)),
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

class _BoardBody extends ConsumerWidget {
  const _BoardBody({required this.board, required this.showAll, required this.onShowAll});

  final CompBoard board;
  final bool showAll;
  final VoidCallback onShowAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    if (board.rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Text(l.compBoardEmpty, textAlign: TextAlign.center, style: HazriText.body.copyWith(color: c.muted)),
      );
    }
    String city(CompBoardRow r) => cityName(ref, r.cityId, language, typed: r.cityName);
    final around = [?board.above, ?board.me, ?board.below];
    final faster = board.secondsToPass;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CompPodium(rows: board.rows.take(3).toList(), city: city),
        const SizedBox(height: 16),
        if (board.me == null && ref.watch(profileProvider) == null)
          HazriCard(
            colour: c.kesriSoft,
            onTap: () => context.push(Routes.profileSetup),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.compNoCardNote, style: HazriText.bodySmall.copyWith(color: c.ink2)),
                const SizedBox(height: 6),
                Text('${l.compMakeCard} ›', style: HazriText.bodyStrong.copyWith(color: c.kesriInk)),
              ],
            ),
          )
        else if (board.me == null)
          HazriCard(child: Text(l.compPlayToSee, style: HazriText.bodySmall.copyWith(color: c.ink2)))
        else ...[
          Text(l.compAroundYou.toUpperCase(), style: HazriText.eyebrow.copyWith(color: compRowStyle(context).rank)),
          const SizedBox(height: 4),
          for (final r in around) _Row(row: r, city: city(r)),
          if (faster != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(color: c.sageSoft, borderRadius: BorderRadius.circular(14)),
              child: Text(
                l.compFaster(faster, board.above!.place),
                style: HazriText.caption.copyWith(color: c.sage, fontSize: 12.5),
              ),
            ),
          ],
        ],
        const SizedBox(height: 14),
        if (showAll)
          Column(children: [for (final r in board.rows) _Row(row: r, city: city(r))])
        else if (board.rows.length > 3)
          Center(
            child: TextButton(
              onPressed: onShowAll,
              child: Text('${l.compSeeTop} ›', style: HazriText.captionStrong.copyWith(color: compRowStyle(context).rank)),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          '${l.compPlayed(board.played)} · ${l.compRuleTie}',
          textAlign: TextAlign.center,
          style: HazriText.caption.copyWith(color: c.muted),
        ),
      ],
    );
  }
}

/// C1 (owner, 2026-12-12): the top three on a maroon card, gold, silver
/// and bronze.
/// The top three on C1's maroon podium; on the competition page's header
/// (QC20, W1) it sits on the header's own maroon with [inHeader].
class CompPodium extends StatelessWidget {
  const CompPodium({super.key, required this.rows, required this.city, this.inHeader = false});

  final List<CompBoardRow> rows;
  final String Function(CompBoardRow) city;
  final bool inHeader;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return LeaderPodium(
      gradient: inHeader
          ? const LinearGradient(colors: [Colors.transparent, Colors.transparent])
          : const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF5A1220), Color(0xFF7A1A24), Color(0xFF8E3A12)],
              stops: [0, 0.6, 1],
            ),
      shadow: inHeader ? null : const Color(0x404A0E17),
      crown: const Icon(Icons.workspace_premium, color: CompColors.gold, size: 22),
      entries: [
        for (final r in rows)
          PodiumEntry(
            initials: compInitials(r.name),
            name: r.you ? l.compYou : r.name,
            city: city(r),
            points: '${r.points}',
            sub: formatCompTime(r.timeMs),
          ),
      ],
    );
  }
}

/// C1's warm cream page; the theme's own in dark mode.
Color compPage(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light ? const Color(0xFFFBF6EF) : context.colors.bg;

LeaderRowStyle compRowStyle(BuildContext context) {
  final light = Theme.of(context).brightness == Brightness.light;
  return LeaderRowStyle(
    rank: light ? CompColors.maroon[1] : CompColors.gold,
    avatar: light ? const Color(0xFFF6E9DA) : Colors.white.withValues(alpha: 0.1),
    avatarInk: light ? CompColors.maroon[1] : Colors.white,
    points: light ? CompColors.maroon[0] : CompColors.gold,
    you: light ? const Color(0xFFFBEFD9) : CompColors.gold.withValues(alpha: 0.16),
    youBorder: CompColors.goldDeep,
    youAvatar: CompColors.maroon[1],
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.city});

  final CompBoardRow row;
  final String city;

  @override
  Widget build(BuildContext context) => LeaderRow(
    place: row.place,
    initials: compInitials(row.name),
    name: row.you ? L.of(context).compYou : row.name,
    city: city,
    points: '${row.points}',
    sub: formatCompTime(row.timeMs),
    you: row.you,
    style: compRowStyle(context),
  );
}
