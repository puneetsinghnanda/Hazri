import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/hazri_text.dart';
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
({LiveCaptions captions, int index})? liveCaptionAt({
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
  if (sounding) {
    // LC14: the old recording's words go on while a new one waits its turn.
    if (soundingVersion != captionsVersion || soundingPosition == null) return null;
    final len = soundingLength;
    position = len == null || len <= Duration.zero
        ? soundingPosition
        : Duration(microseconds: soundingPosition.inMicroseconds % len.inMicroseconds);
  } else {
    if (pageVersion != captionsVersion || pageLength == null) return null;
    position = liveOffset(now, pageLength);
  }
  return (captions: captions, index: captions.indexAt(position));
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
    const shadow = [Shadow(color: Color(0x99000000), blurRadius: 6, offset: Offset(0, 1))];

    Widget words = Column(
      key: ValueKey(at.index),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (now.isNotEmpty)
          Text(
            now,
            textAlign: TextAlign.center,
            style: HazriText.gurmukhi(style.fontSize).copyWith(color: colour, height: 1.45, shadows: shadow),
          ),
        if (next.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            next,
            textAlign: TextAlign.center,
            style: HazriText.gurmukhi(style.fontSize * 0.72)
                .copyWith(color: Colors.white.withValues(alpha: 0.5), height: 1.45),
          ),
        ],
      ],
    );
    if (style.shade && (now.isNotEmpty || next.isNotEmpty)) {
      words = DecoratedBox(
        key: ValueKey(at.index),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(14)),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10), child: words),
      );
    }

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
                    duration: const Duration(milliseconds: 250),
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
