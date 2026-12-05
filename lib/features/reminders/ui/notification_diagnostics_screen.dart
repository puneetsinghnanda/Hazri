import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/surfaces.dart';
import '../../audio/data/notification_access.dart';
import '../../profile/data/profile_trace.dart';
import '../../../core/platform/alarm_probe.dart';
import '../../settings/ui/screen_scaffold.dart';
import '../data/reminder_service.dart';
import '../data/reminders_controller.dart';
import '../domain/reminder_plan.dart';
import 'exact_alarm_card.dart';

/// What the phone says, so a report is "here is what Android says" rather
/// than "it does not work" (02-notifications DP4).
@immutable
class _Diagnosis {
  const _Diagnosis({
    required this.allowed,
    required this.exact,
    required this.batteryExempt,
    required this.pending,
    required this.next,
    required this.last,
    this.probe,
  });

  final bool allowed;
  final bool exact;
  final bool? batteryExempt;
  final int pending;
  final List<PlannedNotification> next;
  final String? last;

  /// DP6: the probe alarms set without the plugin.
  final AlarmProbeResults? probe;
}

final _diagnosisProvider = FutureProvider.autoDispose<_Diagnosis>((ref) async {
  final service = ref.read(reminderServiceProvider);
  final now = ref.read(clockProvider).now();
  return _Diagnosis(
    allowed: await service.notificationsAllowed(),
    exact: await service.canScheduleExact(),
    batteryExempt: await ref.read(systemSettingsProvider).ignoringBatteryOptimizations(),
    pending: await service.pendingCount(),
    next: [for (final n in service.lastPlan) if (n.at.isAfter(now)) n].take(3).toList(),
    last: await service.lastShownTitle(),
    probe: await ref.read(alarmProbeProvider).results(),
  );
});

class NotificationDiagnosticsScreen extends ConsumerWidget {
  const NotificationDiagnosticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final l = L.of(context);
    final d = ref.watch(_diagnosisProvider).value;
    final dates = HazriDates.of(context);
    String yesNo(bool? v) => v == null ? '—' : (v ? l.yes : l.no);
    String probeLine(DateTime? set, DateTime? fired) {
      if (set == null) return l.notifDiagProbeNever;
      final setAt = dates.timeSeconds(set);
      return fired == null || fired.isBefore(set.subtract(const Duration(seconds: 5)))
          ? l.notifDiagProbeWaiting(setAt)
          : l.notifDiagProbeArrived(setAt, dates.timeSeconds(fired));
    }

    Future<void> send({Duration? after}) async {
      final scheduler = ref.read(reminderSchedulerProvider);
      final names = ReminderScheduler.channelNames(l);
      await ref.read(reminderServiceProvider).sendTest(
            PlannedNotification(
              reminderId: 'diagnostic',
              kind: NotificationKind.amritVela,
              at: ref.read(clockProvider).now().add(after ?? Duration.zero),
              title: l.notifDiagTestTitle,
              body: l.notifDiagTestBody,
              route: '/notifications',
            ),
            names[NotificationKind.amritVela]!,
            after: after,
          );
      scheduler.requestReschedule();
      ref.invalidate(_diagnosisProvider);
    }

    return HazriScreen(
      title: l.notifDiagnostics,
      children: [
        // Without exact alarms the two-minute test may come ten or more
        // minutes late, which reads as "nothing arrives" (2026-10-10).
        const ExactAlarmCard(padding: EdgeInsets.only(bottom: 12)),
        SettingsSection(
          title: l.notifDiagnosticsSub,
          children: [
            SettingsRow(title: l.notifDiagAllowed, value: yesNo(d?.allowed)),
            SettingsRow(title: l.notifDiagExact, value: yesNo(d?.exact)),
            SettingsRow(title: l.notifDiagBattery, value: yesNo(d?.batteryExempt)),
            SettingsRow(title: l.notifDiagPending, value: '${d?.pending ?? '—'}'),
            SettingsRow(title: l.notifDiagLast, value: d?.last ?? '—'),
          ],
        ),
        SettingsSection(
          title: l.notifDiagNext,
          children: [
            if (d == null || d.next.isEmpty)
              SettingsRow(title: l.notifDiagNone)
            else
              for (final n in d.next)
                SettingsRow(
                  title: n.title,
                  subtitle: '${dates.shortDate(n.at)} · ${dates.time(n.at)}',
                ),
          ],
        ),
        const SizedBox(height: 12),
        PrimaryButton(label: l.notifDiagSendNow, onPressed: () => send()),
        const SizedBox(height: 10),
        PrimaryButton(
          label: l.notifDiagSendSoon,
          onPressed: () => send(after: const Duration(minutes: 2)),
        ),
        // DP6: alarms set straight through Android, to tell a phone that
        // drops Hazri's alarms from a fault in the plugin's path.
        SettingsSection(
          title: l.notifDiagProbeHeading,
          children: [
            SettingsRow(title: l.notifDiagProbeExact, subtitle: probeLine(d?.probe?.plannedExact, d?.probe?.firedExact)),
            SettingsRow(title: l.notifDiagProbeClock, subtitle: probeLine(d?.probe?.plannedClock, d?.probe?.firedClock)),
          ],
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: l.notifDiagProbeButton,
          secondary: true,
          onPressed: () async {
            final probe = ref.read(alarmProbeProvider);
            await probe.schedule('exact', seconds: 60, title: l.notifDiagProbeTitle, body: l.notifDiagProbeExact);
            await probe.schedule('clock', seconds: 90, title: l.notifDiagProbeTitle, body: l.notifDiagProbeClock);
            ref.invalidate(_diagnosisProvider);
          },
        ),
        if (d?.batteryExempt == false) ...[
          const SizedBox(height: 10),
          PrimaryButton(
            label: l.notifDiagBatteryAllow,
            secondary: true,
            onPressed: () => ref.read(alarmProbeProvider).openBatterySettings(),
          ),
        ],
        // 01-accounts R14: the profile trace, to copy and send.
        const _ProfileTraceSection(),
        const SizedBox(height: 10),
        TextButton(onPressed: () => ref.invalidate(_diagnosisProvider), child: Text(l.notifDiagRefresh)),
        Text(l.notifNoAds, style: HazriText.caption.copyWith(color: c.muted)),
      ],
    );
  }
}

/// 01-accounts R14: what this phone did about its profile, with Copy.
class _ProfileTraceSection extends ConsumerStatefulWidget {
  const _ProfileTraceSection();

  @override
  ConsumerState<_ProfileTraceSection> createState() => _ProfileTraceSectionState();
}

class _ProfileTraceSectionState extends ConsumerState<_ProfileTraceSection> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final lines = ref.read(profileTraceProvider).lines;
    return SettingsSection(
      title: l.notifDiagProfile,
      children: [
        SettingsRow(title: l.notifDiagProfileSub),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: SelectableText(
            lines.isEmpty ? l.notifDiagProfileEmpty : lines.join('\n'),
            style: HazriText.caption.copyWith(color: c.ink2, fontFamily: 'monospace', fontSize: 11),
          ),
        ),
        if (lines.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: lines.join('\n')));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.notifDiagCopied)));
                setState(() {});
              },
              child: Text(l.notifDiagCopy),
            ),
          ),
      ],
    );
  }
}
