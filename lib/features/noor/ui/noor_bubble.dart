import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_text.dart';
import '../data/noor_controller.dart';
import '../domain/noor_tour.dart';

const _navy = Color(0xFF262C63);
const _kesri = Color(0xFFD9730D);
const _ink = Color(0xFF1B1D3A);

/// The caption beside Noor: the part's topic in the app's language (NR4).
String noorTopic(L l, int index, [NoorTour tour = NoorTour.sangat]) => tour == NoorTour.competition
    ? switch (index) {
        0 => l.noorCompTopic1,
        1 => l.noorCompTopic2,
        2 => l.noorCompTopic3,
        3 => l.noorCompTopic4,
        4 => l.noorCompTopic5,
        _ => l.noorCompTopic6,
      }
    : switch (index) {
  0 => l.noorTopic1,
  1 => l.noorTopic2,
  2 => l.noorTopic3,
  3 => l.noorTopic4,
  4 => l.noorTopic5,
  5 => l.noorTopic6,
  _ => l.noorTopic7,
    };

/// Design 149 (option B6): Noor's face in a circle with the tour's ring, the
/// name tag, Pause and Skip, × on the ring; the caption to its left. Laid
/// over the Sangat tab while a tour plays; [lift] raises it over a sheet.
class NoorOverlay extends ConsumerWidget {
  const NoorOverlay({super.key, this.lift = 0, this.tour = NoorTour.sangat});

  final double lift;

  /// The tour this screen owns; nothing shows while another plays.
  final NoorTour tour;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final state = ref.watch(noorTourProvider).only(tour);
    final i = state.index;
    final steps = tour.steps;
    if (i == null) return const SizedBox.shrink();
    final ctl = ref.read(noorTourProvider.notifier);
    final player = ctl.player;
    return Stack(
      children: [
        AnimatedPositioned(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          left: 12,
          right: 136,
          bottom: 40 + lift,
          child: Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  topRight: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                  bottomRight: Radius.circular(4),
                ),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.22), blurRadius: 20, offset: const Offset(0, 8))],
              ),
              child: Text(noorTopic(l, i, tour), style: HazriText.bodySmall.copyWith(color: _ink, height: 1.35)),
            ),
          ),
        ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          right: 10,
          bottom: 12 + lift,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox.square(
                dimension: 112,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    if (player != null)
                      ValueListenableBuilder<Duration>(
                        valueListenable: player.position,
                        builder: (context, position, _) => CustomPaint(
                          size: const Size.square(112),
                          painter: _RingPainter(ctl.progress()),
                        ),
                      ),
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Semantics(
                        image: true,
                        label: l.noorName,
                        child: ClipOval(
                          child: SizedBox.square(
                            dimension: 96,
                            child: ColoredBox(
                              color: const Color(0xFFD9C7A7),
                              child: player == null
                                  ? null
                                  : ValueListenableBuilder<Duration>(
                                      valueListenable: player.position,
                                      builder: (context, position, _) =>
                                          _Face(step: steps[i], seconds: position.inMilliseconds / 1000, view: player.view()),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: _RoundButton(
                        label: l.noorClose,
                        onTap: () => ctl.close(),
                        child: const Text('×', style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700, height: 1)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: Text(
                  l.noorPartOf(i + 1, steps.length),
                  style: HazriText.captionStrong.copyWith(color: _ink, fontSize: 13),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _Pill(
                    label: state.paused ? l.noorPlay : l.noorPause,
                    colour: _navy,
                    onTap: () => state.paused ? ctl.resume() : ctl.pause(),
                  ),
                  const SizedBox(width: 6),
                  _Pill(label: '${l.noorSkip} ›', colour: _kesri, onTap: () => ctl.next()),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Noor's face, cropped from the 540 x 960 clip (NR12).
class _Face extends StatelessWidget {
  const _Face({required this.step, required this.seconds, required this.view});

  final NoorStep step;
  final double seconds;
  final Widget view;

  @override
  Widget build(BuildContext context) {
    const d = 96.0;
    final f = step.faceAt(seconds);
    final scale = d / f.side;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned(
          left: d / 2 - f.x * scale,
          top: d / 2 - f.y * scale,
          width: noorClipWidth * scale,
          height: noorClipHeight * scale,
          child: view,
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2 * 56 / 60;
    final centre = size.center(Offset.zero);
    final stroke = size.width * 6 / 120;
    canvas.drawCircle(
      centre,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white.withValues(alpha: 0.9),
    );
    if (progress <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: centre, radius: r),
      -math.pi / 2,
      2 * math.pi * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = _kesri,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.label, required this.onTap, required this.child});

  final String label;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      // A 24 dp mark in a larger target, inside the ring's box so the tap
      // lands.
      child: SizedBox.square(
        dimension: 36,
        child: Align(
          alignment: Alignment.topRight,
          child: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _navy,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 6, offset: const Offset(0, 2))],
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _Pill extends StatelessWidget {
  const _Pill({required this.label, required this.colour, required this.onTap});

  final String label;
  final Color colour;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 32),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(color: colour, borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: HazriText.captionStrong.copyWith(color: Colors.white, fontSize: 12.5)),
      ),
    ),
  );
}
