import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../noor/ui/noor_spot.dart';

import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/share_targets.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/surfaces.dart';
import '../../nitnem/domain/bani.dart';
import '../../profile/ui/messages.dart';
import '../data/sangat_api.dart';
import '../domain/sangat_models.dart';

const _whatsAppGreen = Color(0xFF1F8F4E);

/// 08-sangat IV4a-IV4c (design 135, option G-A): the invite as it will be
/// sent, in a language of the sender's choosing, then Send on WhatsApp,
/// Other apps and Copy code.
Future<void> showInviteSheet(BuildContext context, SangatGroup group) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => InviteSheet(group: group),
);

/// IV4a: `sangatInviteOpening` on its own line, then `sangatInviteMessage`,
/// with the group, the bani and the date, all in [language].
String inviteMessage({
  required String language,
  required SangatGroup group,
  required List<Bani> banis,
  required SangatInvite invite,
}) {
  final l = lookupL(Locale(language));
  final g = group.goal;
  final goal = g == null
      ? ''
      : g.isSimran
      ? l.sangatSimranMinutesUnit
      : banis.where((b) => b.id == g.baniId).firstOrNull?.name(language) ?? '';
  return '${l.sangatInviteOpening}\n${l.sangatInviteMessage(group.displayName(language), g?.target ?? 0, goal, g == null ? '' : HazriDates(language, false).shortDate(parseLocalDateKey(g.endDay)), invite.link, invite.code)}';
}

class InviteSheet extends ConsumerStatefulWidget {
  const InviteSheet({super.key, required this.group, this.preview});

  final SangatGroup group;

  /// Noor's tour (22-noor NR5, NR8): the sheet with this invite, and no
  /// code asked of the server.
  final SangatInvite? preview;

  @override
  ConsumerState<InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends ConsumerState<InviteSheet> {
  String? _language;
  SangatInvite? _invite;
  Object? _error;

  @override
  void initState() {
    super.initState();
    if (widget.preview != null) {
      _invite = widget.preview;
      return;
    }
    _load();
  }

  /// IV2: the current code, or a new one when it has expired.
  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final invite = await ref.read(sangatApiProvider).invite(widget.group.groupId);
      if (mounted) setState(() => _invite = invite);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final app = l.localeName;
    final language = _language ?? app;
    // The app language first, then the other two (IV4a).
    final languages = [
      app,
      ...['pa', 'hi', 'en'].where((x) => x != app),
    ];
    final names = {'pa': 'ਪੰਜਾਬੀ', 'hi': 'हिन्दी', 'en': 'English'};
    final invite = _invite;
    final banis = ref.watch(banisProvider).value ?? const <Bani>[];
    final message = invite == null
        ? null
        : inviteMessage(language: language, group: widget.group, banis: banis, invite: invite);
    final whatsApp = ref.watch(whatsAppPackageProvider).value;
    final targets = ref.read(shareTargetsProvider);

    return Padding(
      padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 18, HazriSize.gutter, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.sangatInviteTitle,
            textAlign: TextAlign.center,
            style: HazriText.display22.copyWith(color: c.ink),
          ),
          const SizedBox(height: 12),
          NoorSpot(
            ids: const {'lang'},
            child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            children: [
              for (final x in languages)
                ChoiceChip(
                  label: Text(names[x]!),
                  selected: x == language,
                  onSelected: (_) => setState(() => _language = x),
                  showCheckmark: false,
                  selectedColor: c.primary,
                  backgroundColor: c.card,
                  labelStyle: HazriText.chip.copyWith(color: x == language ? c.onPrimary : c.ink2),
                  side: BorderSide(color: x == language ? c.primary : c.rule),
                ),
            ],
          ),
          ),
          const SizedBox(height: 6),
          Text(
            l.sangatInviteAsSent,
            textAlign: TextAlign.center,
            style: HazriText.caption.copyWith(color: c.muted),
          ),
          const SizedBox(height: 10),
          // The message exactly as it will be sent, in a chat bubble.
          NoorSpot(
            ids: const {'msg'},
            child: Container(
            constraints: const BoxConstraints(minHeight: 96),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            decoration: const BoxDecoration(
              color: Color(0xFFDCF8C6),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(14),
                bottomLeft: Radius.circular(14),
                bottomRight: Radius.circular(4),
              ),
            ),
            child: message != null
                ? SelectableText(
                    message,
                    style: HazriText.body.copyWith(fontSize: 14.5, color: const Color(0xFF111B21), height: 1.5),
                  )
                : _error != null
                ? Text(ProfileMessages.of(l, _error!), style: HazriText.body.copyWith(color: const Color(0xFF111B21)))
                : const Center(child: CircularProgressIndicator()),
          ),
          ),
          if (_error != null) TextButton(onPressed: _load, child: Text(l.actionRetry)),
          const SizedBox(height: 16),
          if (whatsApp != null) ...[
            NoorSpot(
              ids: const {'wa'},
              child: PrimaryButton(
              label: l.sangatInviteWhatsApp,
              background: _whatsAppGreen,
              foreground: Colors.white,
              onPressed: message == null
                  ? null
                  : () async {
                      final sent = await targets.sendTo(whatsApp, text: message);
                      if (!sent) await targets.shareSheet(text: message);
                      if (context.mounted) Navigator.of(context).pop();
                    },
            ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: l.sangatInviteOtherApps,
                  icon: HazriIconData.share,
                  secondary: true,
                  onPressed: message == null
                      ? null
                      : () async {
                          await targets.shareSheet(text: message);
                          if (context.mounted) Navigator.of(context).pop();
                        },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: NoorSpot(
                  ids: const {'code'},
                  child: PrimaryButton(
                  label: l.sangatInviteCopyCode,
                  icon: HazriIconData.copy,
                  secondary: true,
                  onPressed: invite == null
                      ? null
                      : () async {
                          await Clipboard.setData(ClipboardData(text: invite.code));
                          if (context.mounted) ProfileMessages.snack(context, l.groupInviteCopied);
                        },
                ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
