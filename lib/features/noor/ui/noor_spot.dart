import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/noor_controller.dart';

/// The highlight's gold (design 149).
const noorGold = Color(0xFFF5C518);

/// A widget Noor can light while speaking of it (22-noor §1): a kesri
/// outline while one of [ids] is the cue. Outside a tour it is its child.
class NoorSpot extends ConsumerWidget {
  const NoorSpot({super.key, required this.ids, required this.child, this.circle = false, this.radius = 18});

  final Set<String> ids;
  final Widget child;
  final bool circle;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lit = ref.watch(noorTourProvider.select((t) => t.cue != null && ids.contains(t.cue)));
    // Design 149: a gold outline with a soft halo, as the owner's B6 demo.
    final shape = circle ? BoxShape.circle : BoxShape.rectangle;
    final corners = circle ? null : BorderRadius.circular(radius);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        shape: shape,
        borderRadius: corners,
        boxShadow: [BoxShadow(color: noorGold.withValues(alpha: lit ? 0.3 : 0), spreadRadius: 8)],
      ),
      foregroundDecoration: BoxDecoration(
        shape: shape,
        borderRadius: corners,
        border: Border.all(color: noorGold.withValues(alpha: lit ? 1 : 0), width: 3),
      ),
      child: child,
    );
  }
}
