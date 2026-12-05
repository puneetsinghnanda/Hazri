import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/surfaces.dart';
import '../../sangat/domain/sangat_models.dart';
import '../../sangat/ui/group_screen.dart';
import '../../sangat/ui/invite_sheet.dart';
import '../../sangat/ui/sangat_widgets.dart';
import 'noor_spot.dart';

/// NR5: the group the tour explains with, made on the phone, never sent and
/// never kept: a family reading Japji Sahib forty times in a month.
SangatGroup noorExampleGroup(L l, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  return SangatGroup(
    groupId: noorExampleId,
    kind: 'CUSTOM',
    name: l.noorExampleGroup,
    status: 'ACTIVE',
    memberCount: 6,
    isMember: true,
    role: 'CREATOR',
    goal: SangatGoal(
      goalId: noorExampleId,
      type: 'BANI',
      baniId: 'JAPJ',
      target: 40,
      startDay: localDateKey(day.subtract(const Duration(days: 12))),
      endDay: localDateKey(day.add(const Duration(days: 18))),
      status: 'ACTIVE',
      total: 18,
      pct: 45,
      todayTotal: 3,
      daysLeft: 18,
    ),
    invite: const SangatInvite(code: 'ABC123', link: '$kSiteBase/j/example'),
  );
}

const noorExampleId = 'noor-example';

/// NR5: the group the tour uses: your first running group that is not a
/// built-in one, else the example.
SangatGroup noorTourGroup(L l, DateTime today, List<SangatGroup> mine) =>
    mine.where((g) => !g.isBuiltIn && !groupEnded(g)).firstOrNull ?? noorExampleGroup(l, today);

/// The example group's tile on My groups, marked Example (NR5).
class NoorExampleTile extends StatelessWidget {
  const NoorExampleTile({super.key, required this.group});

  final SangatGroup group;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Stack(
      children: [
        GroupGridTile(group: group),
        Positioned(
          top: 10,
          right: 10,
          child: HazriChip(
            label: L.of(context).noorExample,
            minHeight: 0,
            background: c.kesriSoft,
            foreground: c.kesriInk,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          ),
        ),
      ],
    );
  }
}

/// Part 6: the invite sheet for [group], as it opens, with no code asked of
/// the server (NR5).
class NoorInviteStage extends StatelessWidget {
  const NoorInviteStage({super.key, required this.group});

  final SangatGroup group;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // A group of your own that has no code on the phone shows a dotted one.
    final invite = group.invite ?? const SangatInvite(code: '······', link: '$kSiteBase/j/······');
    return ColoredBox(
      color: c.scrim,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: c.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(child: InviteSheet(group: group, preview: invite)),
        ),
      ),
    );
  }
}

/// Part 7: [group]'s page, its band with the ring and the globe from what
/// the phone has, and the three figures (NR5, NR9).
class NoorGroupStage extends ConsumerWidget {
  const NoorGroupStage({super.key, required this.group});

  final SangatGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final goal = group.goal;
    return ColoredBox(
      color: c.bg,
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          GroupBand(group: group, menu: const SizedBox(width: 44), onBack: () {}),
          if (goal != null)
            Transform.translate(
              offset: const Offset(0, -28),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: NoorSpot(ids: const {'figs'}, child: GroupFigures(group: group, goal: goal)),
              ),
            ),
        ],
      ),
    );
  }
}
