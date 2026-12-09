import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../audio/data/audio_controller.dart';
import '../data/live_audio.dart';
import '../data/live_controller.dart';
import '../domain/live_captions.dart';
import '../domain/live_group.dart';

/// Which caption line the live page shows, and from which file
/// (23-live-captions LC14, LC15). Pure, so a test can hold the rules.
///
/// [soundingVersion] and [soundingPosition] are the recording the player
/// has loaded for this group and its playhead, when it plays; otherwise
/// [pageVersion] and [pageLength] are what the page would play, and the
/// line is the shared clock's at [now].
({LiveCaptions captions, int index, double progress})? liveCaptionAt({
  required LiveCaptions? captions,
  required int? captionsVersion,
  required bool sounding,
  int? soundingVersion,
  Duration? soundingPosition,
  Duration? soundingLength,
  int? pageVersion,
  Duration? pageLength,
  required DateTime now,
}) {
  if (captions == null || captionsVersion == null) return null;
  final Duration position;
  final Duration length;
  if (sounding) {
    // LC14: the old recording's words go on while a new one waits its turn.
    if (soundingVersion != captionsVersion || soundingPosition == null) return null;
    final len = soundingLength;
    length = len ?? soundingPosition;
    position = len == null || len <= Duration.zero
        ? soundingPosition
        : Duration(microseconds: soundingPosition.inMicroseconds % len.inMicroseconds);
  } else {
    if (pageVersion != captionsVersion || pageLength == null) return null;
    position = liveOffset(now, pageLength);
    length = pageLength;
  }
  final index = captions.indexAt(position);
  return (captions: captions, index: index, progress: captions.progressAt(index, position, length));
}

/// The words over the live page, in step with the voice (23-live-captions):
/// the current line in the admin's chosen size, colour and place, the next
/// one faded under it, looked at ten times a second (LC15).
class LiveCaptionsView extends ConsumerStatefulWidget {
  const LiveCaptionsView({super.key, required this.def});

  final LiveGroupDef def;

  @override
  ConsumerState<LiveCaptionsView> createState() => _LiveCaptionsViewState();
}

class _LiveCaptionsViewState extends ConsumerState<LiveCaptionsView> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final def = widget.def;
    final kept = ref.watch(liveAudioProvider)[def.id];
    final path = kept?.captionsPath;
    if (kept == null || path == null) return const SizedBox.shrink();
    final listener = ref.read(liveListenerProvider.notifier);
    final sounding = listener.isPlaying(def.id);
    final loaded = listener.loaded;
    final page = ref.read(liveAudioProvider.notifier).playable(def);
    final at = liveCaptionAt(
      captions: ref.watch(liveCaptionsFileProvider(path)),
      captionsVersion: kept.version,
      sounding: sounding,
      soundingVersion: loaded?.version,
      soundingPosition: ref.read(paathPlayerProvider)?.position,
      soundingLength: loaded?.length,
      pageVersion: page.version,
      pageLength: page.length,
      now: DateTime.now(),
    );
    if (at == null) return const SizedBox.shrink();
    final style = at.captions.style;
    final lines = at.captions.lines;
    final now = at.index >= 0 ? lines[at.index].text : '';
    final next = style.next && at.index + 1 < lines.length ? lines[at.index + 1].text : '';
    final colour = Color(style.argb);
    TextStyle text(double size) => TextStyle(
          fontFamily: style.fontFamily,
          fontSize: size,
          fontWeight: FontWeight.values[(style.fontWeight ~/ 100) - 1],
          height: 1.45,
        );
    final shadows = [
      const Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 1)),
      if (style.glow) Shadow(color: colour.withValues(alpha: 0.85), blurRadius: style.fontSize * 0.6),
    ];

    Widget current = Text(
      now,
      textAlign: TextAlign.center,
      style: text(style.fontSize).copyWith(color: colour, shadows: shadows),
    );
    if (style.effect == LiveCaptionEffect.sweep && now.isNotEmpty) {
      // LC7: a light passes along the line as it is said; the words already
      // said stay in full colour, the rest a little dimmer.
      final m = at.progress;
      current = ShaderMask(
        blendMode: BlendMode.modulate,
        shaderCallback: (r) => LinearGradient(
          colors: const [Colors.white, Colors.white, Color(0xFFFFFFFF), Color(0x99FFFFFF), Color(0x99FFFFFF)],
          stops: [0, (m - 0.08).clamp(0.0, 1.0), m.clamp(0.0, 1.0), (m + 0.08).clamp(0.0, 1.0), 1],
        ).createShader(r),
        child: current,
      );
    }

    Widget words = Column(
      key: ValueKey(at.index),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (now.isNotEmpty) current,
        if (next.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            next,
            textAlign: TextAlign.center,
            style: text(style.fontSize * 0.72).copyWith(color: Colors.white.withValues(alpha: 0.5)),
          ),
        ],
      ],
    );
    if (style.band != LiveCaptionBand.none && (now.isNotEmpty || next.isNotEmpty)) {
      words = DecoratedBox(
        key: ValueKey(at.index),
        decoration: BoxDecoration(
          color: style.band == LiveCaptionBand.dark
              ? Colors.black.withValues(alpha: 0.45)
              : Colors.white.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: words),
      );
    }
    final duration = switch (style.effect) {
      LiveCaptionEffect.none => Duration.zero,
      LiveCaptionEffect.rise => const Duration(milliseconds: 350),
      _ => const Duration(milliseconds: 250),
    };

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          children: [
            Positioned(
              left: 20,
              right: 20,
              top: box.maxHeight * style.centreAt,
              child: FractionalTranslation(
                translation: const Offset(0, -0.5),
                child: Center(
                  child: AnimatedSwitcher(
                    duration: duration,
                    transitionBuilder: (child, a) => style.effect == LiveCaptionEffect.rise
                        ? FadeTransition(
                            opacity: a,
                            child: SlideTransition(
                              position: Tween(begin: const Offset(0, 0.35), end: Offset.zero)
                                  .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)),
                              child: child,
                            ),
                          )
                        : FadeTransition(opacity: a, child: child),
                    child: words,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
