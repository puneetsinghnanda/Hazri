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
import '../../../core/widgets/surfaces.dart';
import '../../profile/data/profile_controller.dart';
import '../../quiz/ui/quiz_widgets.dart' show cityName;
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';

/// The competition's leaderboard (QC9, QC10; design B2 with the podium on
/// navy, T1): Overall and each round so far, the top three on a podium,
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

    Widget chip(String key, String label) {
      final on = key == _round;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        // A plain pill: Material 3's ChoiceChip painted the unselected
        // state near-white under white text whatever colour it was given
        // (2026-12-12).
        child: Material(
          color: on ? c.kesri : Colors.white.withValues(alpha: 0.14),
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => setState(() {
              _round = key;
              _all = false;
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              child: Text(label, style: HazriText.captionStrong.copyWith(color: Colors.white)),
            ),
          ),
        ),
      );
    }

    final header = Container(
      decoration: const BoxDecoration(
        gradient: CompColors.navyGradient,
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
        backgroundColor: c.bg,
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
        _Podium(rows: board.rows.take(3).toList(), city: city),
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
          Text(l.compAroundYou.toUpperCase(), style: HazriText.eyebrow.copyWith(color: c.muted)),
          const SizedBox(height: 8),
          HazriCard(
            padding: EdgeInsets.zero,
            child: Column(children: [for (final r in around) _Row(row: r, city: city(r))]),
          ),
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
          HazriCard(
            padding: EdgeInsets.zero,
            child: Column(children: [for (final r in board.rows) _Row(row: r, city: city(r))]),
          )
        else if (board.rows.length > 3)
          Center(
            child: TextButton(
              onPressed: onShowAll,
              child: Text('${l.compSeeTop} ›', style: HazriText.captionStrong.copyWith(color: c.kesriInk)),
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

/// T1: a real podium, 2 · 1 · 3, on navy, with a crown over the first.
class _Podium extends StatelessWidget {
  const _Podium({required this.rows, required this.city});

  final List<CompBoardRow> rows;
  final String Function(CompBoardRow) city;

  @override
  Widget build(BuildContext context) {
    CompBoardRow? at(int i) => i < rows.length ? rows[i] : null;
    Widget column(CompBoardRow? r, int place, double height, Color step, Color ink) {
      if (r == null) return const Expanded(child: SizedBox());
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (place == 1) const Icon(Icons.workspace_premium, color: CompColors.gold, size: 22),
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
                  radius: place == 1 ? 24 : 20,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: place == 1 ? 22 : 18,
                    backgroundColor: step.withValues(alpha: 0.25),
                    child: Text(
                      compInitials(r.name),
                      style: HazriText.captionStrong.copyWith(color: Colors.white, fontSize: place == 1 ? 14 : 12),
                    ),
                  ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: CircleAvatar(
                    radius: 8,
                    backgroundColor: step,
                    child: Text('$place', style: HazriText.captionStrong.copyWith(color: ink, fontSize: 10)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              r.you ? L.of(context).compYou : r.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HazriText.captionStrong.copyWith(color: Colors.white),
            ),
            Text(
              city(r),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
            ),
            const SizedBox(height: 6),
            Container(
              height: height,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [step, Color.lerp(step, Colors.black, 0.18)!],
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
              ),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                children: [
                  Text('${r.points}', style: HazriText.bodyStrong.copyWith(color: ink, fontSize: 16)),
                  Text(formatCompTime(r.timeMs), style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.75), fontSize: 10.5)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      decoration: BoxDecoration(gradient: CompColors.navyGradient, borderRadius: BorderRadius.circular(HazriRadius.card)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          column(at(1), 2, 62, CompColors.silver, const Color(0xFF2A2E3A)),
          column(at(0), 1, 84, CompColors.gold, CompColors.goldInk),
          column(at(2), 3, 48, CompColors.bronze, const Color(0xFF3A1E08)),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.row, required this.city});

  final CompBoardRow row;
  final String city;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    return Container(
      decoration: BoxDecoration(
        color: row.you ? c.kesriSoft : null,
        borderRadius: row.you ? BorderRadius.circular(14) : null,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text('${row.place}', style: HazriText.bodyStrong.copyWith(color: row.you ? c.kesriInk : c.muted)),
          ),
          CircleAvatar(
            radius: 16,
            backgroundColor: row.you ? c.kesri : c.card2,
            child: Text(
              compInitials(row.name),
              style: HazriText.captionStrong.copyWith(color: row.you ? Colors.white : c.ink2, fontSize: 11),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.you ? l.compYou : row.name, style: HazriText.bodyStrong.copyWith(color: c.ink, fontSize: 14)),
                if (city.isNotEmpty) Text(city, style: HazriText.caption.copyWith(color: c.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${row.points}', style: HazriText.bodyStrong.copyWith(color: c.ink)),
              Text(formatCompTime(row.timeMs), style: HazriText.caption.copyWith(color: c.muted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}
