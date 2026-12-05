import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_text.dart';
import '../../audio/data/audio_controller.dart';
import '../../simran/data/simran_controller.dart';
import '../data/app_update_controller.dart';

/// 17-app-updates AU3 option B (design 145, 146): a quiet dark bar above the
/// tabs while the update downloads, then Update downloaded with Restart.
/// Hidden while a recitation plays or a sitting runs (AU6).
class UpdateBar extends ConsumerWidget {
  const UpdateBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appUpdateControllerProvider);
    if (s is NoUpdate) return const SizedBox.shrink();
    final playing = ref.watch(playbackStateProvider).value?.playing ?? false;
    if (playing || ref.watch(simranSessionProvider).active) return const SizedBox.shrink();
    final l = L.of(context);
    const ink = Color(0xFF1B1D3A);
    const sun = Color(0xFFF2A24E);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        color: ink,
        elevation: 6,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        s is UpdateReady ? l.updateDownloaded : l.updateDownloading,
                        style: HazriText.bodySmall.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                  if (s is UpdateReady)
                    TextButton(
                      onPressed: () => ref.read(appUpdateControllerProvider.notifier).restart(),
                      child: Text(l.updateRestart, style: HazriText.bodyStrong.copyWith(color: sun)),
                    ),
                ],
              ),
            ),
            if (s is UpdateDownloading)
              LinearProgressIndicator(
                value: s.fraction,
                minHeight: 3,
                color: sun,
                backgroundColor: Colors.white.withValues(alpha: 0.12),
              ),
          ],
        ),
      ),
    );
  }
}
