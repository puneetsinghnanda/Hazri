import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/screen_awake.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/clock.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../data/naam_counter.dart';
import 'simran_globe.dart';

// The sheet sits on the Simran sky, which is night in both themes, so its
// palette is fixed like the screen's (design 150, 151).
const _kesri = GlobePainter.you;
const _sheet = Color(0xFF161A37);
const _pad = Color(0xFF1F2A60);
const _padEdge = Color(0xFF121637);
const _onKesri = Color(0xFF1C1206);
const _kesriInk = Color(0xFFFFC27E);

/// NC1: the slim bar under Begin. A tap, or a swipe up, opens the sheet.
class NaamCountBar extends ConsumerWidget {
  const NaamCountBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final count = ref.watch(naamCounterProvider);
    // NC3: after midnight the bar says 0 even before anything is tapped.
    final today = localDateKey(ref.watch(clockProvider).now());
    final shown = count.day == today ? count : NaamCount(day: today, count: 0);
    final white = Colors.white;

    return Semantics(
      button: true,
      label: '${l.naamCountBar}. ${l.naamCountSpoken(shown.count)}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showNaamCountSheet(context),
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -100) showNaamCountSheet(context);
        },
        child: Container(
          key: const ValueKey('naam-count-bar'),
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: white.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: white.withValues(alpha: 0.10)),
          ),
          child: Row(
            children: [
              const AppIcon(HazriIconData.simranDots, size: 18, color: _kesri),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l.naamCountBar,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HazriText.bodyStrong.copyWith(color: white, fontSize: 14),
                ),
              ),
              Text(
                shown.malas > 0
                    ? '${l.naamCountToday(shown.count)} · ${l.naamCountMalas(shown.malas)}'
                    : l.naamCountToday(shown.count),
                style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.6)),
              ),
              const SizedBox(width: 8),
              Transform.rotate(
                angle: math.pi,
                child: AppIcon(HazriIconData.chevronDown, size: 18, color: white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// NC1: the counter sheet, over the globe.
Future<void> showNaamCountSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: _sheet,
      barrierColor: const Color(0x73040819),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => const NaamCountSheet(),
    );

class NaamCountSheet extends ConsumerStatefulWidget {
  const NaamCountSheet({super.key});

  /// The name the sheet holds the screen on under (NC9).
  static const awakeHolder = 'naamCount';

  @override
  ConsumerState<NaamCountSheet> createState() => _NaamCountSheetState();
}

class _NaamCountSheetState extends ConsumerState<NaamCountSheet> {
  @override
  void initState() {
    super.initState();
    // NC9: the screen stays on while the sheet is open, and only then.
    ScreenAwake.instance.hold(NaamCountSheet.awakeHolder);
    // NC3: a sheet opened after midnight starts from 0.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(naamCounterProvider.notifier).refresh();
    });
  }

  @override
  void dispose() {
    ScreenAwake.instance.release(NaamCountSheet.awakeHolder);
    super.dispose();
  }

  void _count() {
    final result = ref.read(naamCounterProvider.notifier).add();
    if (!ref.read(naamHapticsProvider)) return;
    switch (result) {
      case NaamTap.counted:
        HapticFeedback.lightImpact();
      case NaamTap.mala:
        // NC6: a mala ends with two firm pulses rather than one light one.
        HapticFeedback.heavyImpact();
        Future.delayed(const Duration(milliseconds: 160), HapticFeedback.heavyImpact);
      case NaamTap.ignored:
        break;
    }
  }

  void _takeBack() {
    ref.read(naamCounterProvider.notifier).takeBack();
    if (ref.read(naamHapticsProvider)) HapticFeedback.selectionClick();
  }

  Future<void> _reset() async {
    final l = L.of(context);
    final count = ref.read(naamCounterProvider).count;
    if (count == 0) return;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.naamCountResetTitle),
        content: Text(l.naamCountResetBody(count)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.actionCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l.naamCountReset),
          ),
        ],
      ),
    );
    if (yes == true) ref.read(naamCounterProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final count = ref.watch(naamCounterProvider);
    final haptics = ref.watch(naamHapticsProvider);
    final number = NumberFormat.decimalPattern(l.localeName);
    final white = Colors.white;
    final white60 = white.withValues(alpha: 0.6);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: white.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l.naamCountBar,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SimranText.brand.copyWith(color: white, fontSize: 20),
                  ),
                ),
                if (count.malas > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _kesri.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIcon(HazriIconData.simranDots, size: 14, color: _kesriInk),
                        const SizedBox(width: 6),
                        Text(
                          l.naamCountMalas(count.malas),
                          style: HazriText.caption
                              .copyWith(color: _kesriInk, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(width: 4),
                // NC6: the vibration switch, lit while on.
                IconButton(
                  key: const ValueKey('naam-haptics'),
                  tooltip: l.naamCountVibrate,
                  isSelected: haptics,
                  onPressed: () => ref.read(naamHapticsProvider.notifier).toggle(),
                  icon: AppIcon(
                    HazriIconData.mobile,
                    size: 20,
                    color: haptics ? _kesri : white.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _TapPad(
              count: count.count,
              word: l.simranWaheguru,
              hint: l.naamCountHint,
              holdHint: l.naamCountHoldHint,
              spoken: l.naamCountSpoken(count.count),
              number: number,
              onCount: _count,
              onTakeBack: _takeBack,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(l.naamCountMala(count.mala),
                    style: HazriText.caption.copyWith(color: white60)),
                const Spacer(),
                Text(l.naamCountBead(count.bead),
                    style: HazriText.caption.copyWith(color: white60)),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: count.bead / NaamCount.malaSize,
                minHeight: 6,
                color: _kesri,
                backgroundColor: white.withValues(alpha: 0.10),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PrimaryButton(
                    key: const ValueKey('naam-take-back'),
                    label: l.naamCountTakeBack,
                    background: white.withValues(alpha: 0.08),
                    foreground: white,
                    onPressed: count.count == 0 ? null : _takeBack,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PrimaryButton(
                    key: const ValueKey('naam-done'),
                    label: l.actionDone,
                    background: _kesri,
                    foreground: _onKesri,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
            if (count.count > 0)
              TextButton(
                key: const ValueKey('naam-reset'),
                onPressed: _reset,
                child: Text(
                  l.naamCountReset,
                  style: HazriText.caption.copyWith(color: white60),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The pad (NC1). A tap counts when the finger lifts; a hold of
/// [_holdFor] takes one back instead (NC7); a touch with a second finger
/// counts nothing (NC5).
class _TapPad extends StatefulWidget {
  const _TapPad({
    required this.count,
    required this.word,
    required this.hint,
    required this.holdHint,
    required this.spoken,
    required this.number,
    required this.onCount,
    required this.onTakeBack,
  });

  final int count;
  final String word;
  final String hint;
  final String holdHint;
  final String spoken;
  final NumberFormat number;
  final VoidCallback onCount;
  final VoidCallback onTakeBack;

  @override
  State<_TapPad> createState() => _TapPadState();
}

class _TapPadState extends State<_TapPad> {
  static const _holdFor = Duration(milliseconds: 600);

  final Set<int> _down = {};
  int? _first;
  bool _spoilt = false;
  Timer? _hold;
  Offset? _ripple;
  int _rippleId = 0;

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _onDown(PointerDownEvent e) {
    _down.add(e.pointer);
    if (_down.length == 1) {
      _first = e.pointer;
      _spoilt = false;
      _hold?.cancel();
      _hold = Timer(_holdFor, () {
        _spoilt = true;
        widget.onTakeBack();
      });
    } else {
      // A second finger, a palm: nothing counts until every finger is up.
      _spoilt = true;
      _hold?.cancel();
    }
  }

  void _onUp(PointerUpEvent e) {
    _down.remove(e.pointer);
    if (e.pointer == _first) {
      _hold?.cancel();
      if (!_spoilt) {
        widget.onCount();
        setState(() {
          _ripple = e.localPosition;
          _rippleId++;
        });
      }
      _first = null;
    }
  }

  void _onCancel(PointerCancelEvent e) {
    _down.remove(e.pointer);
    if (e.pointer == _first) {
      _hold?.cancel();
      _first = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final white = Colors.white;
    return Semantics(
      button: true,
      label: widget.spoken,
      hint: widget.hint,
      excludeSemantics: true,
      onTap: widget.onCount,
      child: Listener(
        key: const ValueKey('naam-pad'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: _onDown,
        onPointerUp: _onUp,
        onPointerCancel: _onCancel,
        child: Container(
          height: 260,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const RadialGradient(
              center: Alignment(0, -0.1),
              radius: 0.9,
              colors: [_pad, _padEdge],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: _kesri.withValues(alpha: 0.25)),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.word,
                      style: SimranText.naam.copyWith(
                        color: _kesriInk,
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      widget.number.format(widget.count),
                      style: SimranText.brand.copyWith(
                        color: white,
                        fontSize: 68,
                        height: 1.05,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(widget.hint,
                        style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55))),
                    Text(widget.holdHint,
                        style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.38))),
                  ],
                ),
              ),
              if (_ripple != null)
                Positioned(
                  left: _ripple!.dx - 30,
                  top: _ripple!.dy - 30,
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(_rippleId),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 450),
                      builder: (context, t, _) => Opacity(
                        opacity: 1 - t,
                        child: Transform.scale(
                          scale: 0.4 + 0.8 * t,
                          child: Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _kesri.withValues(alpha: 0.18),
                              border: Border.all(color: _kesri.withValues(alpha: 0.6), width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
