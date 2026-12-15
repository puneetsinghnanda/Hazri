import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/hazri_text.dart';

const _goldLight = Color(0xFFFFE7A8);
const _gold = Color(0xFFF4C26B);
const _goldDeep = Color(0xFFD99A2B);
const _ring = Color(0xFFE9A93A);
const _mark = Color(0xFF5A0F18);

/// NR3, NR13 (owner, 2026-12-15): the gold "?" that plays Noor's tour, on
/// the Sangat header and the competition page's top bar. A soft ring spreads
/// from it every 4.5 s and it gives a small wiggle every 9 s; once the tour
/// has been seen ([seen]) the wiggle stops and the ring comes every 8 s.
class NoorAskButton extends StatefulWidget {
  const NoorAskButton({super.key, required this.label, required this.onTap, this.size = 30, this.seen = false});

  final String label;
  final VoidCallback onTap;

  /// The gold circle's side; the tap target is at least 40.
  final double size;
  final bool seen;

  @override
  State<NoorAskButton> createState() => _NoorAskButtonState();
}

class _NoorAskButtonState extends State<NoorAskButton> with SingleTickerProviderStateMixin {
  /// One controller over 72 s (a common multiple of 4.5, 8 and 9).
  late final _t = AnimationController(vsync: this, duration: const Duration(seconds: 72))..repeat();

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.size;
    final target = math.max(40.0, d + 6);
    return Tooltip(
      message: widget.label,
      child: Semantics(
        button: true,
        label: widget.label,
        excludeSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: SizedBox.square(
            dimension: target,
            child: AnimatedBuilder(
              animation: _t,
              builder: (context, child) {
                final s = _t.value * 72;
                final ring = noorAskRing(s, seen: widget.seen);
                final turn = widget.seen ? 0.0 : noorAskWiggle(s);
                return Stack(
                  alignment: Alignment.center,
                  clipBehavior: Clip.none,
                  children: [
                    if (ring.opacity > 0)
                      Transform.scale(
                        scale: ring.scale,
                        child: Container(
                          width: d,
                          height: d,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: _ring.withValues(alpha: ring.opacity), width: 2),
                          ),
                        ),
                      ),
                    Transform.rotate(angle: turn * math.pi / 180, child: child),
                  ],
                );
              },
              child: Container(
                width: d,
                height: d,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    center: Alignment(-0.3, -0.4),
                    colors: [_goldLight, _gold, _goldDeep],
                    stops: [0, 0.55, 1],
                  ),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 3))],
                ),
                child: Text(
                  '?',
                  style: HazriText.bodyStrong.copyWith(color: _mark, fontSize: d * 0.55, fontWeight: FontWeight.w800, height: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The spreading ring at [seconds]: from the button's size to 1.55 times it,
/// fading from 0.6 to nothing over the first 60% of each period (4.5 s, or
/// 8 s once seen), then nothing until the next.
({double scale, double opacity}) noorAskRing(double seconds, {required bool seen}) {
  final period = seen ? 8.0 : 4.5;
  final f = (seconds % period) / period / 0.6;
  if (f >= 1) return (scale: 1.55, opacity: 0);
  final e = 1 - math.pow(1 - f, 2).toDouble();
  return (scale: 1 + 0.55 * e, opacity: 0.6 * (1 - e));
}

/// The wiggle at [seconds], in degrees: still for 86% of each 9 s, then -7,
/// 5, -2 and back to 0.
double noorAskWiggle(double seconds) {
  final f = (seconds % 9) / 9;
  const keys = [(0.86, 0.0), (0.90, -7.0), (0.94, 5.0), (0.97, -2.0), (1.0, 0.0)];
  if (f <= keys.first.$1) return 0;
  for (var i = 1; i < keys.length; i++) {
    final (b, vb) = keys[i];
    final (a, va) = keys[i - 1];
    if (f <= b) {
      final t = (f - a) / (b - a);
      final ease = 0.5 - math.cos(math.pi * t) / 2;
      return va + (vb - va) * ease;
    }
  }
  return 0;
}
