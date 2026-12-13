import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/menu_sheet.dart';
import '../../../app/router.dart';
import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../goals/data/goals_controller.dart';
import '../data/presence_repository.dart';

import '../../today/data/today_controller.dart';
import '../data/simran_controller.dart';
import '../domain/simran_track.dart';
import 'simran_globe.dart';
import 'simran_naam.dart';
import 'naam_count_sheet.dart';
import '../../goals/domain/goal_constants.dart';
import '../../profile/data/profile_controller.dart';

/// Daily Simran.
///
/// The session itself lives in [simranSessionProvider], not here: the screen
/// can be built more than once over one sitting (the mini player opens it, a
/// tab switch rebuilds it) and the timer has to be the same timer each time.
class SimranScreen extends ConsumerStatefulWidget {
  const SimranScreen({super.key});

  @override
  ConsumerState<SimranScreen> createState() => _SimranScreenState();
}

class _SimranScreenState extends ConsumerState<SimranScreen>
    with WidgetsBindingObserver {
  /// GB1: every `GLOBE_REFRESH_SECONDS` while the tab is visible, at once
  /// when it becomes visible, and on return to the foreground; never while
  /// the tab is behind another (G-12). The server answers one shared
  /// snapshot, so the cost is the same for one viewer or a million.
  static const _refresh = Duration(seconds: 120);

  Timer? _poll;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps other tabs built but with tickers off.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    _poll?.cancel();
    if (visible) {
      _readGlobe();
      _poll = Timer.periodic(_refresh, (_) => _readGlobe());
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _readGlobe() {
    if (mounted) unawaited(ref.read(globeProvider.notifier).refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Recompute from the start instant rather than trusting the ticker.
      ref.read(simranSessionProvider.notifier).tick();
      if (_visible) _readGlobe();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final session = ref.watch(simranSessionProvider);
    final controller = ref.read(simranSessionProvider.notifier);
    final doneToday = ref.watch(simranDoneTodayProvider).value ?? false;
    final drawing = ref.watch(globeDrawingProvider);
    final globe = ref.watch(globeProvider);
    // The recitation's own onsets, so ਵਾਹਿਗੁਰੂ appears when it is said.
    final track = ref.watch(simranTrackProvider).value;

    // A simran goal's length wins over the Settings default, so "11 min" on
    // the goal is what the button offers and what the timer counts.
    final minutes =
        ref.watch(simranGoalMinutesProvider) ?? GoalConstants.simranDefaultMinutes;

    // A session that ran its full length may well have finished while this
    // screen was not on top, so the toast follows the state, not the tap.
    ref.listen(simranSessionProvider, (prev, next) {
      if (next.justCompleted && !(prev?.justCompleted ?? false)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l.simranCompleteToast)),
        );
      }
    });

    return _SimranSky(
      drawing: drawing,
      globe: globe,
      minutes: minutes,
      doneToday: doneToday,
      session: session,
      track: track,
      onBegin: () => controller.start(
        title: l.simranTitle,
        length: Duration(minutes: minutes),
      ),
      onPause: controller.pause,
      onResume: controller.resume,
      onEnd: () => controller.finish(completed: false),
    );
  }
}

/// The Simran tab, to the reader's mock-up of 2026-09-20.
///
/// It supersedes design 29 for this screen: the globe and the legend are
/// design 29's, the serif headline, the ੴ rule and the verse are the
/// mock-up's, and the presence line moved under the globe so that the
/// countdown and "who is here" can share one place without the screen having
/// two headlines.
///
/// One screen whether or not a sitting is running. It has been wrong twice
/// the other way: first behind an account, so everybody who had not joined
/// got a different screen, then as a resting state only, so the design
/// vanished at the exact moment somebody began.
class _SimranSky extends ConsumerWidget {
  const _SimranSky({
    required this.drawing,
    required this.globe,
    required this.minutes,
    required this.doneToday,
    required this.session,
    required this.track,
    required this.onBegin,
    required this.onPause,
    required this.onResume,
    required this.onEnd,
  });

  final GlobeDrawing drawing;
  final GlobeState globe;
  final int minutes;
  final bool doneToday;
  final SimranSession session;
  final SimranTrack? track;
  final VoidCallback onBegin;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onEnd;

  /// The screen's own palette, which is a night sky on both themes.
  static const _sky = Color(0xFF040819);
  static const _skyLow = Color(0xFF071130);
  static const _you = GlobePainter.you;
  static const _live = GlobePainter.live;
  static const _here = GlobePainter.here;

  /// The side margin every block but the globe keeps.
  static Widget _gutter(Widget child) =>
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final white = Colors.white;
    final white70 = white.withValues(alpha: 0.70);
    final white55 = white.withValues(alpha: 0.55);
    final active = session.active;
    // ੴ comes from content.db, never typed into Dart (CLAUDE.md rule 3).
    final ikOnkar = ref.watch(ikOnkarProvider).value ?? '';

    return Scaffold(
      backgroundColor: _sky,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, 0.15),
            radius: 1.1,
            colors: [_skyLow, _sky],
          ),
        ),
        child: CustomPaint(
          painter: _Starfield(),
          child: SafeArea(
            bottom: false,
            child: PhoneWidth(
              child: Padding(
                // No side padding on the column: the globe takes the whole
                // width and each text block gutters itself, so the earth is
                // as wide as the phone rather than as wide as a paragraph.
                padding: const EdgeInsets.fromLTRB(0, 10, 0, 14),
                child: Column(
                  children: [
                    _gutter(_Header(
                      onMenu: () => showMenuDrawer(context),
                      onBell: () => context.push(Routes.notifications),
                    )),
                    // No headline. ੴ and the verse come straight up under
                    // the header, which is where "One Name. / A Brighter
                    // World." used to sit.
                    const SizedBox(height: 12),
                    _gutter(_OnkarRule(glyph: ikOnkar, colour: _you)),
                    // Tight to the rule above it: ੴ and the verse are one
                    // thought, and the gap read as a break between two. The
                    // remaining space is the leading inside the two line
                    // boxes, so it stays a little closer below than above.
                    const SizedBox(height: 0),
                    _gutter(Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '${l.simranVerseOne}\n${l.simranVerseTwoLead}',
                            style: SimranText.verse.copyWith(color: white70),
                          ),
                          TextSpan(
                            text: l.simranVerseTwoWord,
                            style: SimranText.verse.copyWith(
                              color: _you,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    )),
                    Expanded(
                      child: Center(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            // A little taller than the space it is given, so
                            // the width is what decides the size on a phone
                            // and the glow bleeds into the gaps above and
                            // below rather than the earth being shrunk to
                            // clear them.
                            final size = math.min(
                              box.maxWidth,
                              box.maxHeight * 1.14,
                            );
                            return OverflowBox(
                              maxWidth: size,
                              maxHeight: size,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  // Its own layer. Without this the globe
                                  // was repainted by every tick of the
                                  // countdown beside it -- five and a half
                                  // thousand projected points to redraw a
                                  // digit -- and its own spin dragged the
                                  // whole screen along with it.
                                  RepaintBoundary(
                                    child: SimranGlobe(
                                      dots: drawing.dots,
                                      threads: drawing.threads,
                                      arcs: drawing.arcs,
                                      youLive: drawing.youLive,
                                      cityNames: ref.watch(cityNamesProvider(
                                          Localizations.localeOf(context).languageCode)),
                                      size: size,
                                    ),
                                  ),
                                  if (session.active)
                                    RepaintBoundary(
                                      child: SimranNaam(
                                        size: size,
                                        word: l.simranWaheguru,
                                        track: track,
                                        elapsed: session.elapsed,
                                        running: session.running,
                                      ),
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    _gutter(Column(
                      children: [
                    if (active) ...[
                      // The countdown takes the middle while a sitting is
                      // open: it is the one number that matters then, and it
                      // stays on screen while paused so the time already sat
                      // is never in doubt. The two counts sit either side of
                      // it, smaller (design 124, CT3).
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (globe.snapshot != null)
                            Expanded(
                              child: _Count(
                                count: drawing.liveTotal,
                                colour: _liveText,
                                label: l.globeLiveLabel,
                                spoken: l.globeLiveCount(drawing.liveTotal),
                                size: 22,
                              ),
                            ),
                          Column(
                            children: [
                              Text(
                                HazriDates.duration(session.remaining),
                                style: SimranText.countdown
                                    .copyWith(color: session.paused ? white70 : white),
                              ),
                              Text(
                                session.paused
                                    ? l.simranPaused
                                    : l.simranLeftOf(HazriDates.duration(session.total)),
                                style: HazriText.caption.copyWith(color: white55),
                              ),
                            ],
                          ),
                          if (globe.snapshot != null)
                            Expanded(
                              child: _Count(
                                count: drawing.hereTotal,
                                colour: _hereText,
                                label: l.globeHereLabel,
                                spoken: l.globeHereCount(drawing.hereTotal),
                                size: 22,
                              ),
                            ),
                        ],
                      ),
                    ] else ...[
                      _Presence(globe: globe, live: drawing.liveTotal, here: drawing.hereTotal),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 13,
                      runSpacing: 6,
                      children: [
                        _LegendDot(colour: _you, label: l.simranLegendYou),
                        _LegendDot(colour: _live, label: l.simranLegendLive),
                        _LegendDot(colour: _here, label: l.simranLegendHere),
                      ],
                    ),
                    // GB3: a snapshot over 10 minutes old says when it is from.
                    if (globe.snapshot != null &&
                        globe.failing &&
                        globe.fetchedAt != null &&
                        DateTime.now().difference(globe.fetchedAt!) > const Duration(minutes: 10))
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(l.globeStale(HazriDates.of(context).time(globe.fetchedAt!)),
                            style: HazriText.caption.copyWith(color: white55)),
                      ),
                    // NP3: without a profile, the way onto the globe.
                    if (ref.watch(profileControllerProvider) is! ProfileLoaded)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: InkWell(
                          onTap: () => context.push(Routes.profileSetup),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: _you.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: _you.withValues(alpha: 0.4)),
                            ),
                            child: Text(l.globeProfileBanner,
                                textAlign: TextAlign.center,
                                style: HazriText.caption.copyWith(color: white)),
                          ),
                        ),
                      ),
                    const SizedBox(height: 10),
                    // Two controls while a sitting is open, not one. Ending
                    // was the only way out, so a knock at the door cost
                    // somebody the whole sitting; pausing holds the clock and
                    // the recitation together and what was already sat is
                    // still logged if they end from there.
                    if (active)
                      Row(
                        children: [
                          Expanded(
                            child: PrimaryButton(
                              label: session.paused
                                  ? l.actionResume
                                  : l.actionPause,
                              icon: session.paused
                                  ? HazriIconData.play
                                  : HazriIconData.pause,
                              background: _you,
                              foreground: const Color(0xFF1C1206),
                              onPressed: session.paused ? onResume : onPause,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: PrimaryButton(
                              label: l.simranEnd,
                              background: Colors.white.withValues(alpha: 0.10),
                              foreground: Colors.white,
                              onPressed: onEnd,
                            ),
                          ),
                        ],
                      )
                    else if (doneToday)
                      // S1a (owner, 2026-12-13, option A): done is a chip, not
                      // the button, so the way to sit again stays in sight.
                      Row(
                        children: [
                          Expanded(
                            flex: 9,
                            child: Container(
                              key: const ValueKey('simran-done-chip'),
                              constraints: const BoxConstraints(minHeight: HazriSize.buttonMinHeight),
                              alignment: Alignment.center,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: _live.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(HazriRadius.button),
                                border: Border.all(color: _live.withValues(alpha: 0.45)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AppIcon(HazriIconData.check, size: 18, color: _live),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      l.simranDoneChip,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: HazriText.bodyStrong.copyWith(color: _live),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 11,
                            child: PrimaryButton(
                              key: const ValueKey('simran-sit-again'),
                              label: l.simranSitAgain(minutes),
                              background: _you,
                              foreground: const Color(0xFF1C1206),
                              onPressed: onBegin,
                            ),
                          ),
                        ],
                      )
                    else
                      PrimaryButton(
                        label: l.simranBeginMinutes(minutes),
                        // Kesri, not the theme's primary. On a night sky the
                        // light theme's indigo read as a different app.
                        background: _you,
                        foreground: const Color(0xFF1C1206),
                        onPressed: onBegin,
                      ),
                    // NC1 (owner, 2026-12-13, option C): the Waheguru counter,
                    // a slim bar under the controls that pulls up into a sheet.
                    const SizedBox(height: 10),
                    const NaamCountBar(),
                      ],
                    )),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onMenu, required this.onBell});

  final VoidCallback onMenu;
  final VoidCallback onBell;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Row(
      // The buttons hold the place Today's menu has; the wordmark, which is
      // taller than they are, hangs from the same line.
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _DarkButton(
          icon: HazriIconData.menu,
          tooltip: l.menuTooltip,
          onTap: onMenu,
        ),
        Expanded(
          child: Column(
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: l.simranBrandDaily,
                      style: SimranText.brand.copyWith(color: Colors.white),
                    ),
                    TextSpan(
                      text: l.simranBrandName,
                      style: SimranText.brand
                          .copyWith(color: const Color(0xFFF2A24E)),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                l.simranKicker,
                textAlign: TextAlign.center,
                style: SimranText.kicker
                    .copyWith(color: Colors.white.withValues(alpha: 0.62)),
              ),
            ],
          ),
        ),
        _DarkButton(
          icon: HazriIconData.bell,
          tooltip: l.notifTitle,
          onTap: onBell,
        ),
      ],
    );
  }
}

/// A hairline either side of ੴ.
class _OnkarRule extends StatelessWidget {
  const _OnkarRule({required this.glyph, required this.colour});

  final String glyph;
  final Color colour;

  @override
  Widget build(BuildContext context) {
    final rule = Expanded(
      child: Container(
        height: 1,
        constraints: const BoxConstraints(maxWidth: 110),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [colour.withValues(alpha: 0), colour.withValues(alpha: 0.45)],
          ),
        ),
      ),
    );
    return Row(
      children: [
        rule,
        if (glyph.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(glyph, style: SimranText.onkar.copyWith(color: colour)),
          )
        else
          const SizedBox(width: 14),
        // Mirrored, so the fade runs outward from the middle on both sides.
        Expanded(
          child: Transform.flip(
            flipX: true,
            child: Container(
              height: 1,
              constraints: const BoxConstraints(maxWidth: 110),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colour.withValues(alpha: 0),
                    colour.withValues(alpha: 0.45),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// The counts' figures, a shade lighter than their dots to read on the sky.
const _liveText = Color(0xFF6FE3A6);
const _hereText = Color(0xFF8FB2FF);

/// DR5 as amended (CT2, CT3; design 123): the people live today and the
/// people here today, counted the way the dots show them, as two figures with
/// a rule between; GB3: offline with no snapshot at all.
class _Presence extends StatelessWidget {
  const _Presence({required this.globe, required this.live, required this.here});

  final GlobeState globe;
  final int live;
  final int here;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (globe.snapshot == null) {
      return Text(
        l.globeOffline,
        textAlign: TextAlign.center,
        style: SimranText.presence.copyWith(color: Colors.white),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _Count(
                count: live,
                colour: _liveText,
                label: l.globeLiveLabel,
                spoken: l.globeLiveCount(live),
              ),
            ),
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(vertical: 4),
              color: Colors.white.withValues(alpha: 0.18),
            ),
            Expanded(
              child: _Count(
                count: here,
                colour: _hereText,
                label: l.globeHereLabel,
                spoken: l.globeHereCount(here),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One figure and what it counts, read out as one sentence.
class _Count extends StatelessWidget {
  const _Count({
    required this.count,
    required this.colour,
    required this.label,
    required this.spoken,
    this.size = 28,
  });

  final int count;
  final Color colour;
  final String label;
  final String spoken;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
        label: spoken,
        excludeSemantics: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              NumberFormat.decimalPattern(L.of(context).localeName).format(count),
              style: SimranText.presence.copyWith(color: colour, fontSize: size, height: 1),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HazriText.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.7),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
}

/// A fixed field of stars.
///
/// Seeded, so they are the same stars on every rebuild: a field that
/// re-scattered whenever the countdown ticked would be the opposite of
/// still.
class _Starfield extends CustomPainter {
  static const _count = 90;

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(11);
    final paint = Paint();
    for (var i = 0; i < _count; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final r = 0.5 + random.nextDouble() * 1.1;
      paint.color =
          Colors.white.withValues(alpha: 0.12 + random.nextDouble() * 0.45);
      canvas.drawCircle(Offset(x, y), r, paint);
    }
  }

  @override
  bool shouldRepaint(_Starfield old) => false;
}

class _DarkButton extends StatelessWidget {
  const _DarkButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final String icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Center(child: AppIcon(icon, size: 20, color: Colors.white)),
          ),
        ),
      );
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.colour, required this.label});

  final Color colour;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: colour, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: HazriText.caption
                .copyWith(color: Colors.white.withValues(alpha: 0.72)),
          ),
        ],
      );
}
