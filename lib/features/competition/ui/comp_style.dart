import 'package:flutter/material.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/widgets/app_icon.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';

/// The competition's own colours (owner, 2026-12-09, design locked): Shaheedi
/// maroon with gold for the cards, navy for its pages, as the quiz's stage.
abstract final class CompColors {
  static const maroon = [Color(0xFF4A0E17), Color(0xFF7A1A24), Color(0xFF8E3A12)];
  static const gold = Color(0xFFF4C26B);
  static const goldDeep = Color(0xFFE2A23B);
  static const goldInk = Color(0xFF3A1A06);
  static const navy = [Color(0xFF2E3577), Color(0xFF1A1E48)];
  static const done = Color(0xFF6CCB9C);
  static const silver = Color(0xFFC9CDD8);
  static const bronze = Color(0xFFD99A62);

  static const maroonGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: maroon,
  );
  static const navyGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: navy,
  );
}

/// The four flames, for the four Sahibzade (drawn, not an emoji).
class CompFlames extends StatelessWidget {
  const CompFlames({super.key, this.size = 18});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final s in const [1.0, 1.0, 0.8, 0.8]) ...[
          CustomPaint(size: Size(size * 0.62 * s, size * s), painter: _FlamePainter()),
          SizedBox(width: size * 0.32),
        ],
      ],
    ),
  );
}

class _FlamePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width;
    final h = s.height;
    final outer = Path()
      ..moveTo(w / 2, 0)
      ..cubicTo(w * 0.95, h * 0.38, w, h * 0.62, w * 0.92, h * 0.76)
      ..cubicTo(w * 0.8, h, w * 0.2, h, w * 0.08, h * 0.76)
      ..cubicTo(0, h * 0.62, w * 0.05, h * 0.38, w / 2, 0)
      ..close();
    canvas.drawShadow(outer, const Color(0xFFFFB347), 3, true);
    canvas.drawPath(
      outer,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE8A3), Color(0xFFF6A93B)],
        ).createShader(Offset.zero & s),
    );
    final inner = Path()
      ..moveTo(w / 2, h * 0.42)
      ..cubicTo(w * 0.75, h * 0.6, w * 0.72, h * 0.9, w / 2, h * 0.9)
      ..cubicTo(w * 0.28, h * 0.9, w * 0.25, h * 0.6, w / 2, h * 0.42)
      ..close();
    canvas.drawPath(inner, Paint()..color = const Color(0xFFFFF8E6));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The eight rounds as steps: done green with a tick, today gold, the rest
/// faint (design A1).
class CompRoundSteps extends StatelessWidget {
  const CompRoundSteps({super.key, required this.view, this.height = 26});

  final CompView view;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = view.competition!;
    return Row(
      children: [
        for (final r in c.rounds) ...[
          if (r.n > 1) const SizedBox(width: 5),
          Expanded(child: _step(r)),
        ],
      ],
    );
  }

  Widget _step(CompRound r) {
    final played = view.me?.rounds[r.n]?.done == true;
    final today = r.day == view.today;
    final (bg, fg) = played
        ? (CompColors.done, const Color(0xFF0E3B25))
        : today
        ? (CompColors.gold, CompColors.goldInk)
        : (Colors.white.withValues(alpha: 0.13), Colors.white.withValues(alpha: 0.75));
    return Container(
      height: height,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
      alignment: Alignment.center,
      child: played
          ? AppIcon(HazriIconData.check, size: 14, color: fg)
          : Text('${r.n}', style: HazriText.captionStrong.copyWith(color: fg, fontSize: 12)),
    );
  }
}

/// "16h 18m", or the minutes alone under an hour.
String compCountdown(L l, Duration d) {
  final m = d.inMinutes.clamp(0, 1 << 30);
  return l.compHoursMinutes(m ~/ 60, m % 60);
}

/// The time left in an IST day.
Duration compLeftToday(DateTime now) => istDayStart(addIstDays(istDayOf(now), 1)).difference(now.toUtc());

/// A gold pill button on maroon or navy.
class CompGoldButton extends StatelessWidget {
  const CompGoldButton({super.key, required this.label, required this.onPressed, this.expanded = true, this.height = 48});

  final String label;
  final VoidCallback? onPressed;
  final bool expanded;
  final double height;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: CompColors.gold,
      foregroundColor: CompColors.goldInk,
      disabledBackgroundColor: CompColors.gold.withValues(alpha: 0.5),
      minimumSize: Size(expanded ? double.infinity : 0, height),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: HazriText.bodyStrong.copyWith(fontSize: 15),
    ),
    child: Text(label),
  );
}

/// A see-through pill button on maroon or navy.
class CompGhostButton extends StatelessWidget {
  const CompGhostButton({super.key, required this.label, required this.onPressed, this.height = 48});

  final String label;
  final VoidCallback? onPressed;
  final double height;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: Colors.white.withValues(alpha: 0.14),
      foregroundColor: Colors.white,
      minimumSize: Size(double.infinity, height),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: HazriText.bodyStrong.copyWith(fontSize: 15),
    ),
    child: Text(label),
  );
}

/// A small chip on maroon: LIVE NOW with a red dot, or Prizes for top 3.
class CompChip extends StatelessWidget {
  const CompChip({super.key, required this.label, this.live = false});

  final String label;
  final bool live;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: live ? Colors.white : Colors.white.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(999),
      border: live ? null : Border.all(color: CompColors.gold.withValues(alpha: 0.55)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (live) ...[
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(color: Color(0xFFE0322E), shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
        ] else ...[
          const Icon(Icons.emoji_events, size: 13, color: CompColors.gold),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: HazriText.captionStrong.copyWith(
            fontSize: 11,
            color: live ? const Color(0xFF7A1A24) : CompColors.gold,
            letterSpacing: live ? 0.5 : 0,
          ),
        ),
      ],
    ),
  );
}

/// Initials for a board row: "Gurleen K." -> "GK".
String compInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  final first = parts.first.characters.first;
  final last = parts.length > 1 ? parts.last.characters.first : '';
  return (first + last).toUpperCase();
}

/// The navy stage with the answers drawn [overlap] px up over its foot
/// (`24-quiz-competition.md`, owner's fix of 2026-12-13). Stage and answers
/// are one child of the list on purpose: a ListView gives a tap to the child
/// whose *layout* holds it, so answers moved up with a Transform as a child
/// of their own lost every tap on the part drawn over the stage. Inside one
/// Column the answers are tested first, at the place they are drawn.
class StageOverlap extends StatelessWidget {
  const StageOverlap({super.key, required this.stage, required this.child, this.overlap = 30});

  final Widget stage;
  final Widget child;
  final double overlap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        stage,
        Transform.translate(offset: Offset(0, -overlap), child: child),
      ],
    );
  }
}
