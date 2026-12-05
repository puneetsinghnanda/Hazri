import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_text.dart';
import '../domain/badges.dart';
import 'badge_widgets.dart';

/// 12-badges AN1 and AN4, design 148 (option F, owner 2026-12-03): a medal on
/// a kesri ribbon drops in and swings, "New badge earned!" unfolds under it,
/// petals fall once over the dimmed screen, and design 95's sheet rises
/// underneath. No sound; one light haptic as the medal lands. A tap outside
/// the sheet while it moves skips to the last frame, and a second closes it;
/// a phone set to reduce motion sees the last frame at once.
class BadgeAward extends StatefulWidget {
  const BadgeAward({super.key, required this.badge, required this.details});

  final BadgeId badge;

  /// Design 95's sheet: the badge, its name and rule, the ten, the buttons.
  final Widget details;

  /// How long the whole moment takes; the petals are the last to go.
  static const total = Duration(milliseconds: 3400);

  /// When the medal lands, and the haptic plays.
  static const landsAt = Duration(milliseconds: 850);

  @override
  State<BadgeAward> createState() => _BadgeAwardState();
}

class _BadgeAwardState extends State<BadgeAward> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: BadgeAward.total);
  late final List<_Petal> _petals = _Petal.fall(40, math.Random(7));
  bool _started = false;
  bool _landed = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_maybeLand);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _landed = true;
      _c.value = 1;
    } else {
      _c.forward();
    }
  }

  void _maybeLand() {
    if (_landed || _c.value * BadgeAward.total.inMilliseconds < BadgeAward.landsAt.inMilliseconds) return;
    _landed = true;
    HapticFeedback.lightImpact();
  }

  void _tapOutside() {
    if (_c.isAnimating) {
      _landed = true;
      _c.value = 1;
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// [a] to [b] seconds of the moment as 0..1, through [curve].
  double _span(double a, double b, [Curve curve = Curves.linear]) {
    final s = _c.value * BadgeAward.total.inMilliseconds / 1000;
    return curve.transform(((s - a) / (b - a)).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final seconds = _c.value * BadgeAward.total.inMilliseconds / 1000;
          final swingT = _span(0.9, 2.5);
          final swing = swingT <= 0 || swingT >= 1 ? 0.0 : 0.122 * math.sin(swingT * 3 * math.pi) * (1 - swingT);
          final banner = _span(1.05, 1.5, Curves.easeOutBack);
          return Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  key: const Key('badgeAwardScrim'),
                  behavior: HitTestBehavior.opaque,
                  onTap: _tapOutside,
                  child: Opacity(
                    opacity: _span(0, 0.35),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0, -0.4),
                          radius: 1.1,
                          colors: [Color(0xB8262C63), Color(0xE6080A1A)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _PetalPainter(_petals, _c.value >= 1 ? 99 : seconds))),
              ),
              Column(
                children: [
                  Expanded(
                    child: IgnorePointer(
                      child: LayoutBuilder(
                        builder: (context, box) => Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 0,
                              right: 0,
                              top: -20,
                              bottom: 70,
                              child: Transform.translate(
                                offset: Offset(0, -460 * (1 - _span(0.25, 1.05, Curves.easeOutBack))),
                                child: Transform.rotate(
                                  angle: swing,
                                  alignment: Alignment.topCenter,
                                  child: _Medal(badge: widget.badge),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 44,
                              child: Center(
                                child: Opacity(
                                  opacity: banner.clamp(0.0, 1.0),
                                  child: Transform(
                                    alignment: Alignment.center,
                                    transform: Matrix4.diagonal3Values(math.max(0, banner), 1, 1),
                                    child: _Banner(l.badgeAwardBanner),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  FractionalTranslation(
                    translation: Offset(0, 1 - _span(0, 0.45, Curves.easeOutCubic)),
                    child: widget.details,
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The ribbon and the medal on it, hanging from the top of the screen.
class _Medal extends StatelessWidget {
  const _Medal({required this.badge});

  final BadgeId badge;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [
      const Expanded(
        child: SizedBox(width: 110, child: CustomPaint(painter: _RibbonPainter())),
      ),
      Transform.translate(
        offset: const Offset(0, -26),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(color: Color(0x40FFFFFF), spreadRadius: 9),
              BoxShadow(color: Color(0xFFF7B76A), spreadRadius: 6),
              BoxShadow(color: Color(0x59000000), blurRadius: 40, offset: Offset(0, 14)),
            ],
          ),
          child: BadgeEmblem(badge: badge, earned: true, size: 118),
        ),
      ),
    ],
  );
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width / 110, h = size.height;
    canvas.drawPath(
      Path()
        ..moveTo(8 * w, 0)
        ..lineTo(38 * w, 0)
        ..lineTo(70 * w, h)
        ..lineTo(40 * w, h)
        ..close(),
      Paint()..color = const Color(0xFFD9730D),
    );
    canvas.drawPath(
      Path()
        ..moveTo(72 * w, 0)
        ..lineTo(102 * w, 0)
        ..lineTo(70 * w, h)
        ..lineTo(40 * w, h)
        ..close(),
      Paint()..color = const Color(0xFFB8560A),
    );
  }

  @override
  bool shouldRepaint(_RibbonPainter old) => false;
}

class _Banner extends StatelessWidget {
  const _Banner(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(26, 8, 26, 6),
    decoration: BoxDecoration(
      color: const Color(0xFFD9730D),
      borderRadius: BorderRadius.circular(4),
      boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 20, offset: Offset(0, 8))],
    ),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: HazriText.display22.copyWith(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1),
    ),
  );
}

/// One petal or spark, falling and swaying.
class _Petal {
  _Petal(math.Random r)
    : x0 = r.nextDouble(),
      y0 = -20 - r.nextDouble() * 320,
      speed = 140 + r.nextDouble() * 120,
      sway = 10 + r.nextDouble() * 20,
      phase = r.nextDouble() * 2 * math.pi,
      turn = r.nextDouble() * 2 * math.pi,
      spin = (r.nextDouble() - 0.5) * 6,
      w = 4 + r.nextDouble() * 4,
      h = 8 + r.nextDouble() * 6,
      color = _colors[r.nextInt(_colors.length)],
      spark = r.nextDouble() < 0.18;

  static List<_Petal> fall(int n, math.Random r) => [for (var i = 0; i < n; i++) _Petal(r)];

  static const _colors = [
    Color(0xFFD9730D),
    Color(0xFFF2A24E),
    Color(0xFFF7B76A),
    Color(0xFFFBE8D2),
    Color(0xFFE8A33A),
    Color(0xFFFFC27E),
  ];

  final double x0, y0, speed, sway, phase, turn, spin, w, h;
  final Color color;
  final bool spark;
}

class _PetalPainter extends CustomPainter {
  _PetalPainter(this.petals, this.seconds);

  final List<_Petal> petals;
  final double seconds;

  @override
  void paint(Canvas canvas, Size size) {
    final total = BadgeAward.total.inMilliseconds / 1000;
    final fade = ((total - seconds) / 0.7).clamp(0.0, 1.0);
    if (fade <= 0 || seconds <= 0) return;
    for (final p in petals) {
      final y = p.y0 + p.speed * seconds;
      if (y > size.height + 20) continue;
      final x = p.x0 * size.width + math.sin(p.phase + seconds * 2.2) * p.sway;
      final paint = Paint()..color = p.color.withValues(alpha: 0.92 * fade);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.turn + p.spin * seconds);
      if (p.spark) {
        final path = Path();
        for (var i = 0; i < 8; i++) {
          final r = i.isOdd ? p.w * 0.32 : p.w * 0.9;
          final a = i * math.pi / 4;
          i == 0 ? path.moveTo(r * math.cos(a), r * math.sin(a)) : path.lineTo(r * math.cos(a), r * math.sin(a));
        }
        canvas.drawPath(path..close(), paint);
      } else {
        final flutter = p.h * (math.cos(seconds * 3 + p.phase)).abs() + 2;
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: p.w * 2, height: flutter * 2), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PetalPainter old) => old.seconds != seconds;
}
