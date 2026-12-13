
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backend/backend.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../audio/data/notification_access.dart';
import '../../profile/data/profile_controller.dart';
import '../../settings/ui/screen_scaffold.dart';

/// Design 35, as PRD §8.3 words it: what stays on the phone, what a profile
/// sends, what a group sends. PRD §8.1 is the closed list this must agree
/// with, and Google Play's Data safety form with both; neither runs ahead of
/// the build.
class PrivacyScreen extends ConsumerWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final hasProfile = ref.watch(profileProvider) != null;

    return HazriScreen(
      title: l.privacyDataTitle,
      children: [
        const SizedBox(height: 6),
        Text(l.privacyBody, style: HazriText.body.copyWith(color: c.ink2)),
        const SizedBox(height: 16),
        HazriCard(
          colour: c.sageSoft,
          child: Text(l.privacyNothingUnless, style: HazriText.bodySmall.copyWith(color: c.sage)),
        ),
        const SizedBox(height: 6),
        _Section(title: l.privacyOnPhoneOnly, icon: HazriIconData.lock, items: [
          l.privacyPhoneDiary,
          l.privacyPhoneProgress,
          l.privacyPhoneContent,
          l.privacyPhoneSignIn,
          l.privacyPhoneOther,
          l.privacyPhonePlay,
          // 21-live-audio LA16: a live group's uploaded recording.
          l.privacyPhoneLiveAudio,
        ]),
        _Section(title: l.privacyWithProfile, icon: HazriIconData.mail, items: [
          l.privacyProfileDetails,
          l.privacyProfileMail,
          l.privacyProfileAttendance,
          l.privacyProfileBackup,
          // 14-quiz.md QZ14, QZ27: the quiz with a profile, and the boards.
          l.privacyProfileQuiz,
          l.privacyProfileLeaderboard,
          l.privacyProfileCompetition,
          // 15-live-sangat LS15, LS8: the listening mark, and joining.
          l.privacyProfileLive,
          l.privacyProfileLiveJoin,
          l.privacyProfileLiveAudio,
          // 02-notifications AN1, AN5: announcements and the open report.
          l.privacyProfileAnnouncements,
        ]),
        _Section(title: l.privacyWithGroup, icon: HazriIconData.sangat, items: [
          l.privacyGroupCounts,
          l.privacyGroupName,
          l.privacyGroupToken,
          // 08-sangat GG7: a group's globe, counts per city only.
          l.privacyGroupGlobe,
        ]),
        // 20-feedback FB8 (2026-12-02): only what the reader chose to send.
        _Section(title: l.privacyFeedbackTitle, icon: HazriIconData.mail, items: [l.privacyFeedbackWhat]),
        // 19-crash-reports.md CR6 (2026-12-02): what a crash report holds,
        // what it never holds, and the switch.
        _Section(title: l.privacyCrashTitle, icon: HazriIconData.alert, items: [
          l.privacyCrashWhat,
          l.privacyCrashNever,
          l.privacyCrashOff,
        ]),
        const SizedBox(height: 18),
        HazriCard(
          colour: c.card2,
          child: Text(l.privacyGlobe, style: HazriText.bodySmall.copyWith(color: c.ink2)),
        ),
        // 01-accounts §13.11 (2026-12-12): with a profile, it is deleted here,
        // in the app, as App Store guideline 5.1.1(v) and Google Play ask.
        // Without one there is nothing on the server to delete, and the row
        // still opens the website's request page (§12, 2026-10-30).
        SettingsSection(title: l.privacyAccountTitle, children: [
          if (hasProfile)
            SettingsRow(
              title: l.privacyDelete,
              subtitle: l.privacyDeleteSub,
              danger: true,
              trailing: AppIcon(HazriIconData.chevronRight, size: 18, color: c.muted),
              onTap: () => deleteMyProfile(context, ref),
            )
          else
            SettingsRow(
              title: l.privacyDelete,
              subtitle: l.privacyDeleteHow,
              danger: true,
              trailing: AppIcon(HazriIconData.chevronRight, size: 18, color: c.muted),
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final opened = await ref.read(systemSettingsProvider).openUrl(kDeleteAccountUrl);
                if (!opened) {
                  messenger.showSnackBar(SnackBar(content: Text(l.privacyDeleteNoBrowser)));
                }
              },
            ),
        ]),
      ],
    );
  }
}

/// One heading and the plain list under it.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.icon, required this.items});

  final String title;
  final String icon;
  final List<String> items;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
          child: Row(
            children: [
              AppIcon(icon, size: 16, color: c.muted),
              const SizedBox(width: 8),
              Flexible(child: Eyebrow(title)),
            ],
          ),
        ),
        HazriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(color: c.muted, shape: BoxShape.circle),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(items[i],
                          style: HazriText.bodySmall.copyWith(color: c.ink2)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// §13.11: asks once, then deletes the profile on the server and on the
/// phone. With no connection it says so and changes nothing (CLAUDE.md
/// rule 8 allows that: it is not the app's fault and Retry is the person's).
Future<void> deleteMyProfile(BuildContext context, WidgetRef ref) async {
  final l = L.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.privacyDelete),
      content: Text(l.privacyDeleteConfirm),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(l.actionCancel)),
        TextButton(
          key: const Key('privacy-delete-confirm'),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l.privacyDeleteDo),
        ),
      ],
    ),
  );
  if (yes != true) return;
  try {
    await ref.read(profileControllerProvider.notifier).deleteMine();
    messenger.showSnackBar(SnackBar(content: Text(l.privacyDeleted)));
  } on Object catch (e) {
    debugPrint('Hazri: profile not deleted ($e)');
    messenger.showSnackBar(SnackBar(content: Text(l.sangatOffline)));
  }
}
