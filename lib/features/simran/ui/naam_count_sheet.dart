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
import '../data/naam_counter.dart';
import 'simran_globe.dart';

// The sheet sits on the Simran sky, which is night in both themes, so its
// palette is fixed like the screen's (designs 150-153).
const _kesri = GlobePainter.you;
const _sheet = Color(0xFF161A37);
const _padHigh = Color(0xFF22306A);
const _padLow = Color(0xFF121637);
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
    final shown = count.day == today ? count.count : 0;
    final malas = shown ~/ NaamCount.malaSize;
    final white = Colors.white;

    return Semantics(
      button: true,
      label: '${l.naamCountBar}. ${l.naamCountSpoken(shown)}',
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
                malas > 0
                    ? '${l.naamCountToday(shown)} · ${l.naamCountMalas(malas)}'
                    : l.naamCountToday(shown),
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
      barrierColor: const Color(0x2E040819),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => const NaamCountSheet(),
    );

class NaamCountSheet extends ConsumerStatefulWidget {
  const NaamCountSheet({super.key});

  /// The name the sheet holds the screen on under (NC9).
  static const awakeHolder = 'naamCount';

  /// The pad and the week share one height, so the toggle never moves the
  /// sheet (NC12, design 151).
  static const padHeight = 206.0;

  @override
  ConsumerState<NaamCountSheet> createState() => _NaamCountSheetState();
}

class _NaamCountSheetState extends ConsumerState<NaamCountSheet> {
  bool _week = false;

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
            key: const ValueKey('naam-reset-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l.actionCancel),
          ),
          TextButton(
            key: const ValueKey('naam-reset-yes'),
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
    final total = ref.watch(naamTotalProvider).value ?? count.count;
    final week = ref.watch(naamWeekProvider).value;
    final number = NumberFormat.decimalPattern(l.localeName);
    final white = Colors.white;
    final none = count.count == 0;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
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
            const SizedBox(height: 10),
            // NC1a (owner, 2026-12-13): no Done button. Take one back on the
            // left of the tabs, a down arrow on the right closes the sheet,
            // as do a swipe down and Back.
            Row(
              children: [
                _TakeBackButton(
                  enabled: !none && !_week,
                  label: l.naamCountTakeBack,
                  tip: l.naamCountUndoTip,
                  onTap: _takeBack,
                  onLongPress: _reset,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Toggle(
                    week: _week,
                    countLabel: l.naamCountTabCount,
                    weekLabel: l.naamCountTabWeek,
                    onChanged: (w) => setState(() => _week = w),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 44,
                  height: 40,
                  child: IconButton(
                    key: const ValueKey('naam-close'),
                    tooltip: l.actionClose,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: AppIcon(HazriIconData.chevronDown, size: 22, color: white.withValues(alpha: 0.85)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (_week)
              _WeekCard(week: week, today: count.day, number: number)
            else
              _TapPad(
                count: count,
                total: total,
                number: number,
                haptics: haptics,
                onHaptics: () => ref.read(naamHapticsProvider.notifier).toggle(),
                onCount: _count,
                onTakeBack: _takeBack,
              ),
          ],
        ),
      ),
    );
  }
}

/// Count | Week (NC12, design 151).
class _TakeBackButton extends StatelessWidget {
  const _TakeBackButton({
    required this.enabled,
    required this.label,
    required this.tip,
    required this.onTap,
    required this.onLongPress,
  });

  final bool enabled;
  final String label;
  final String tip;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final white = Colors.white;
    // NC7, NC8: a tap takes one back; a hold asks to start today again.
    return Tooltip(
      message: tip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: label,
        child: GestureDetector(
          key: const ValueKey('naam-take-back'),
          onTap: enabled ? onTap : null,
          onLongPress: enabled ? onLongPress : null,
          child: Container(
            width: 44,
            height: 40,
            decoration: BoxDecoration(
              color: white.withValues(alpha: enabled ? 0.08 : 0.04),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: CustomPaint(
                size: const Size(18, 18),
                painter: _UndoIcon(white.withValues(alpha: enabled ? 1 : 0.35)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.week,
    required this.countLabel,
    required this.weekLabel,
    required this.onChanged,
  });

  final bool week;
  final String countLabel;
  final String weekLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool on, bool value) => Expanded(
          child: Semantics(
            selected: on,
            button: true,
            child: GestureDetector(
              key: ValueKey(value ? 'naam-tab-week' : 'naam-tab-count'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 7),
                decoration: BoxDecoration(
                  color: on ? _kesri : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Text(
                  label,
                  style: HazriText.caption.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: on ? _onKesri : Colors.white.withValues(alpha: 0.7),
                  ),
                ),
              ),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [tab(countLabel, !week, false), tab(weekLabel, week, true)]),
    );
  }
}

BoxDecoration _padDecoration() => BoxDecoration(
      gradient: const RadialGradient(
        center: Alignment(0, 0.9),
        radius: 1.0,
        colors: [_padHigh, _padLow],
      ),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: _kesri.withValues(alpha: 0.22)),
    );

/// The pad (NC1, design 150): the 108 beads as an arch over today's count,
/// all time under it (NC13). A tap counts when the finger lifts; a hold of
/// [_holdFor] takes one back instead (NC7); a touch with a second finger
/// counts nothing (NC5).
class _TapPad extends StatefulWidget {
  const _TapPad({
    required this.count,
    required this.total,
    required this.number,
    required this.haptics,
    required this.onHaptics,
    required this.onCount,
    required this.onTakeBack,
  });

  final NaamCount count;
  final int total;
  final NumberFormat number;
  final bool haptics;
  final VoidCallback onHaptics;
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
    final l = L.of(context);
    final white = Colors.white;
    final c = widget.count;
    final empty = c.count == 0;
    final number = widget.number;

    return Semantics(
      button: true,
      label: l.naamCountSpoken(c.count),
      hint: l.naamCountHint,
      excludeSemantics: true,
      onTap: widget.onCount,
      child: Stack(
        children: [
          Listener(
            key: const ValueKey('naam-pad'),
            behavior: HitTestBehavior.opaque,
            onPointerDown: _onDown,
            onPointerUp: _onUp,
            onPointerCancel: _onCancel,
            child: Container(
              height: NaamCountSheet.padHeight,
              clipBehavior: Clip.antiAlias,
              decoration: _padDecoration(),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _Arch(lit: c.bead, any: !empty)),
                  ),
                  // Today's count and, clear of the figure as the owner asked
                  // (2026-12-13), the bead in the mala under it.
                  Align(
                    alignment: const Alignment(0, 0.05),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.simranWaheguru,
                          style: SimranText.naam.copyWith(
                            color: _kesriInk,
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          number.format(c.count),
                          key: const ValueKey('naam-today'),
                          style: SimranText.brand.copyWith(
                            color: empty ? white.withValues(alpha: 0.55) : white,
                            fontSize: 56,
                            height: 1.0,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (empty) ...[
                          Text(l.naamCountHint,
                              style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55))),
                          Text(l.naamCountHoldHint,
                              style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.38))),
                        ] else
                          Text(l.naamCountTodayOf(c.bead),
                              style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55))),
                      ],
                    ),
                  ),
                  // NC13: all time, as a second figure (design 150, L2).
                  if (widget.total > 0)
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 10,
                      child: Row(
                        children: [
                          Expanded(child: Container(height: 1, color: white.withValues(alpha: 0.12))),
                          const SizedBox(width: 10),
                          Text(
                            number.format(widget.total),
                            key: const ValueKey('naam-total'),
                            style: SimranText.brand.copyWith(
                              color: _kesriInk,
                              fontSize: 19,
                              height: 1,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            widget.total >= NaamCount.malaSize
                                ? '${l.naamCountAllTime} · ${l.naamCountMalas(widget.total ~/ NaamCount.malaSize)}'
                                : l.naamCountAllTime,
                            style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Container(height: 1, color: white.withValues(alpha: 0.12))),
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
          // The malas so far and the vibration switch sit above the pad, so
          // a tap on either is not a Waheguru.
          if (c.malas > 0)
            Positioned(
              left: 12,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _kesri.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const AppIcon(HazriIconData.simranDots, size: 13, color: _kesriInk),
                    const SizedBox(width: 6),
                    Text(
                      l.naamCountMalas(c.malas),
                      style: HazriText.caption.copyWith(color: _kesriInk, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ),
          Positioned(
            right: 8,
            top: 6,
            // NC6: the vibration switch, with its name under it (owner, 2026-12-13).
            child: Semantics(
              toggled: widget.haptics,
              label: l.naamCountVibrate,
              child: Tooltip(
                message: l.naamCountVibrate,
                child: Material(
                  color: widget.haptics ? _kesri.withValues(alpha: 0.14) : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  child: InkWell(
                    key: const ValueKey('naam-haptics'),
                    borderRadius: BorderRadius.circular(12),
                    onTap: widget.onHaptics,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 5, 8, 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppIcon(
                            HazriIconData.vibrate,
                            size: 18,
                            color: widget.haptics ? _kesri : white.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: 2),
                          ExcludeSemantics(
                            child: Text(
                              l.naamCountVibrateShort,
                              style: HazriText.caption.copyWith(
                                fontSize: 10,
                                height: 1.1,
                                color: widget.haptics ? _kesriInk : white.withValues(alpha: 0.45),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The 108 beads on the upper half of a circle, the lit ones kesri, the
/// newest one larger and glowing.
class _Arch extends CustomPainter {
  _Arch({required this.lit, required this.any});

  /// Beads into the mala now being counted.
  final int lit;

  /// Whether anything is counted today.
  final bool any;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width / 2 - 22, 140.0);
    final centre = Offset(size.width / 2, 16 + r);
    final bead = r / 54;
    final off = Paint()..color = Colors.white.withValues(alpha: 0.16);
    final on = Paint()..color = _kesri;
    for (var i = 0; i < NaamCount.malaSize; i++) {
      final a = math.pi + (i + 0.5) * math.pi / NaamCount.malaSize;
      final p = centre + Offset(r * math.cos(a), r * math.sin(a));
      final head = any && lit > 0 && i == lit - 1;
      if (head) {
        canvas.drawCircle(
          p,
          bead * 3.2,
          Paint()
            ..color = _kesri.withValues(alpha: 0.45)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawCircle(p, head ? bead * 1.7 : bead, i < lit ? on : off);
    }
  }

  @override
  bool shouldRepaint(_Arch old) => old.lit != lit || old.any != any;
}

/// Week (NC12, design 151): Monday to Sunday, today in kesri, the number on
/// each bar; with nothing counted this week, what to do instead (design 153).
class _WeekCard extends StatelessWidget {
  const _WeekCard({required this.week, required this.today, required this.number});

  final List<NaamDay>? week;
  final String today;
  final NumberFormat number;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final white = Colors.white;
    final days = week ?? const <NaamDay>[];
    final sum = days.fold<int>(0, (a, d) => a + d.count);

    if (sum == 0) {
      return Container(
        key: const ValueKey('naam-week-empty'),
        height: NaamCountSheet.padHeight,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 30),
        decoration: _padDecoration(),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _kesri.withValues(alpha: 0.55), width: 1.5),
              ),
              child: const Center(child: AppIcon(HazriIconData.simranDots, size: 24, color: _kesri)),
            ),
            const SizedBox(height: 10),
            Text(l.naamWeekEmptyTitle,
                textAlign: TextAlign.center,
                style: SimranText.brand.copyWith(color: white, fontSize: 17)),
            const SizedBox(height: 4),
            Text(l.naamWeekEmptyBody,
                textAlign: TextAlign.center,
                style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55))),
          ],
        ),
      );
    }

    final best = days.reduce((a, b) => b.count > a.count ? b : a);
    final dayName = DateFormat.E(l.localeName);
    final narrow = DateFormat('EEEEE', l.localeName);
    final max = best.count;

    return Container(
      key: const ValueKey('naam-week'),
      height: NaamCountSheet.padHeight,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      decoration: _padDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.naamWeekTitle,
                        style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55))),
                    Text(number.format(sum),
                        key: const ValueKey('naam-week-sum'),
                        style: SimranText.brand.copyWith(color: white, fontSize: 28, height: 1.1)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (sum >= NaamCount.malaSize)
                    Text(l.naamCountMalas(sum ~/ NaamCount.malaSize),
                        style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55))),
                  Text(
                    l.naamWeekBest(dayName.format(parseLocalDateKey(best.day)), number.format(best.count)),
                    style: HazriText.caption.copyWith(color: white.withValues(alpha: 0.55)),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final d in days)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: LayoutBuilder(
                        builder: (context, box) {
                          final isToday = d.day == today;
                          final h = math.max(0.0, box.maxHeight - 40);
                          return Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                d.count == 0 ? '' : number.format(d.count),
                                maxLines: 1,
                                style: HazriText.caption.copyWith(
                                  fontSize: 10,
                                  color: isToday ? _kesriInk : white.withValues(alpha: 0.55),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                height: d.count == 0 ? 3 : math.max(4.0, h * d.count / max),
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? _kesri
                                      : d.count == 0
                                          ? white.withValues(alpha: 0.12)
                                          : _kesri.withValues(alpha: 0.38),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                narrow.format(parseLocalDateKey(d.day)),
                                style: HazriText.caption.copyWith(
                                  fontSize: 10,
                                  fontWeight: isToday ? FontWeight.w700 : FontWeight.w400,
                                  color: isToday ? _kesriInk : white.withValues(alpha: 0.45),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The curved-back arrow of Take one back.
class _UndoIcon extends CustomPainter {
  _UndoIcon(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(9 * s, 14 * s)
        ..lineTo(4 * s, 9 * s)
        ..lineTo(9 * s, 4 * s),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(4 * s, 9 * s)
        ..lineTo(14.5 * s, 9 * s)
        ..arcToPoint(Offset(14.5 * s, 20 * s), radius: Radius.circular(5.5 * s))
        ..lineTo(11 * s, 20 * s),
      paint,
    );
  }

  @override
  bool shouldRepaint(_UndoIcon old) => old.colour != colour;
}
