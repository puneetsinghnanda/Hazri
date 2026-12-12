import 'package:flutter/material.dart';

import '../theme/hazri_colors.dart';
import '../theme/hazri_text.dart';

/// What the two leaderboards share (owner, 2026-12-12, round 8): the top
/// three on a podium in a dark card, gold, silver and bronze medals, and the
/// rest as rows that are each their own card. The Gurmat Quiz's board draws
/// it in navy and kesri (G1), the competition's in maroon and gold (C1).

/// Gold, silver and bronze: the light and dark ends of each, and the ink on
/// them.
const _medals = <int, (Color, Color, Color)>{
  1: (Color(0xFFF8D58A), Color(0xFFD99A2B), Color(0xFF3A1A06)),
  2: (Color(0xFFE9ECF2), Color(0xFFA9B0BE), Color(0xFF2A2F3E)),
  3: (Color(0xFFF1C7A0), Color(0xFFB8763F), Color(0xFF3A1A06)),
};

/// The dark end of a place's medal: gold, silver or bronze.
Color leaderMedalColour(int place) => _medals[place]!.$2;

/// A medal with its place in it.
class LeaderMedal extends StatelessWidget {
  const LeaderMedal(this.place, {super.key, this.size = 22});

  final int place;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (light, dark, ink) = _medals[place]!;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(center: const Alignment(-0.3, -0.4), colors: [light, dark]),
        boxShadow: const [BoxShadow(color: Color(0x40000000), blurRadius: 3, offset: Offset(0, 1))],
      ),
      child: Text('$place', style: HazriText.captionStrong.copyWith(color: ink, fontSize: size * 0.48, height: 1)),
    );
  }
}

class PodiumEntry {
  const PodiumEntry({required this.initials, required this.name, required this.city, required this.points, this.sub});

  final String initials;
  final String name;
  final String city;
  final String points;

  /// The total time, on the competition's board.
  final String? sub;
}

/// Second, first and third, on steps in their medal's colours, in a dark
/// card of [gradient].
class LeaderPodium extends StatelessWidget {
  const LeaderPodium({super.key, required this.entries, required this.gradient, this.crown, this.shadow});

  /// The top three, first first; fewer leave their step empty.
  final List<PodiumEntry> entries;
  final Gradient gradient;

  /// Drawn over the first.
  final Widget? crown;
  final Color? shadow;

  @override
  Widget build(BuildContext context) {
    Widget column(int place, double step) {
      final i = place - 1;
      if (i >= entries.length) return const Expanded(child: SizedBox());
      final e = entries[i];
      final (light, dark, ink) = _medals[place]!;
      final avatar = place == 1 ? 64.0 : 52.0;
      return Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (place == 1) ...[?crown, const SizedBox(height: 2)],
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: avatar,
                  height: avatar,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFFF7E8),
                    border: Border.all(color: dark, width: 3),
                  ),
                  child: Text(
                    e.initials,
                    style: HazriText.bodyStrong.copyWith(color: dark, fontSize: avatar * 0.3),
                  ),
                ),
                Positioned(right: -4, bottom: -4, child: LeaderMedal(place, size: 22)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              e.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HazriText.captionStrong.copyWith(color: Colors.white, fontSize: 13),
            ),
            Text(
              e.city,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
            ),
            const SizedBox(height: 6),
            Container(
              height: step,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.topCenter,
              padding: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [light, dark]),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Column(
                children: [
                  Text(e.points, style: HazriText.bodyStrong.copyWith(color: ink, fontSize: 19, height: 1.1)),
                  if (e.sub != null)
                    Text(e.sub!, style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.75), fontSize: 10.5)),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(6, 14, 6, 0),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [if (shadow != null) BoxShadow(color: shadow!, blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [column(2, 70), column(1, 96), column(3, 56)],
      ),
    );
  }
}

/// The colours of a board's rows.
class LeaderRowStyle {
  const LeaderRowStyle({
    required this.rank,
    required this.avatar,
    required this.avatarInk,
    required this.points,
    required this.you,
    required this.youBorder,
    required this.youAvatar,
  });

  final Color rank;
  final Color avatar;
  final Color avatarInk;
  final Color points;
  final Color you;
  final Color youBorder;
  final Color youAvatar;
}

/// One person below the podium, as a card of its own; yours tinted and
/// edged.
class LeaderRow extends StatelessWidget {
  const LeaderRow({
    super.key,
    required this.place,
    required this.initials,
    required this.name,
    required this.city,
    required this.points,
    required this.style,
    this.sub,
    this.you = false,
  });

  final int place;
  final String initials;
  final String name;
  final String city;
  final String points;
  final String? sub;
  final bool you;
  final LeaderRowStyle style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: you ? style.you : c.card,
        borderRadius: BorderRadius.circular(16),
        border: you ? Border.all(color: style.youBorder, width: 1.5) : null,
        boxShadow: you ? null : const [BoxShadow(color: Color(0x0F1B1D3A), blurRadius: 10, offset: Offset(0, 3))],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: place <= 3
                ? Align(alignment: Alignment.centerLeft, child: LeaderMedal(place, size: 24))
                : Text('$place', style: HazriText.bodyStrong.copyWith(color: style.rank)),
          ),
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, color: you ? style.youAvatar : style.avatar),
            child: Text(
              initials,
              style: HazriText.captionStrong.copyWith(color: you ? Colors.white : style.avatarInk, fontSize: 12.5),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HazriText.bodyStrong.copyWith(color: c.ink, fontSize: 14.5),
                ),
                if (city.isNotEmpty)
                  Text(city, maxLines: 1, overflow: TextOverflow.ellipsis, style: HazriText.caption.copyWith(color: c.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(points, style: HazriText.bodyStrong.copyWith(color: style.points, fontSize: 17)),
              if (sub != null) Text(sub!, style: HazriText.caption.copyWith(color: c.muted, fontSize: 11)),
            ],
          ),
        ],
      ),
    );
  }
}

/// A chip in a board's dark band.
class LeaderBandChip extends StatelessWidget {
  const LeaderBandChip({
    super.key,
    required this.label,
    required this.on,
    required this.onTap,
    required this.onColour,
    required this.onInk,
    this.offBorder,
  });

  final String label;
  final bool on;
  final VoidCallback onTap;
  final Color onColour;
  final Color onInk;
  final Color? offBorder;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    // A plain pill: Material 3's ChoiceChip painted the unselected state
    // near-white under white text whatever colour it was given (2026-12-12).
    child: Material(
      color: on ? onColour : Colors.white.withValues(alpha: 0.13),
      shape: StadiumBorder(
        side: on || offBorder == null ? BorderSide.none : BorderSide(color: offBorder!),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Text(label, style: HazriText.captionStrong.copyWith(color: on ? onInk : Colors.white)),
        ),
      ),
    ),
  );
}
