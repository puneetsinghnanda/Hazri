import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/backend/api_exception.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/app_version.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../audio/data/notification_access.dart' show systemSettingsProvider;
import '../../profile/data/profile_controller.dart';
import '../../profile/ui/messages.dart';
import '../../settings/ui/screen_scaffold.dart';
import '../data/feedback_api.dart';

/// Send feedback (`docs/features/20-feedback.md`, design option C chosen by
/// the owner on 2026-12-02, `design/review/feedback-chosen.png`): three kinds
/// as tiles, the message, one optional Email or phone, Submit; then Thank
/// you. Name and city are never shown: the server takes them from the
/// profile (FB4).
class FeedbackScreen extends ConsumerStatefulWidget {
  const FeedbackScreen({super.key});

  static const submitKey = Key('feedback-submit');

  @override
  ConsumerState<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends ConsumerState<FeedbackScreen> {
  final _message = TextEditingController();
  final _contact = TextEditingController();
  FeedbackKind _kind = FeedbackKind.idea;
  bool _busy = false;
  bool _sent = false;
  String? _contactError;

  @override
  void initState() {
    super.initState();
    // FB3: filled from the profile, and the reader may change or clear it.
    final p = ref.read(profileProvider);
    _contact.text = p?.email ?? p?.phone ?? '';
    _message.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _message.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    setState(() {
      _busy = true;
      _contactError = null;
    });
    try {
      final device = await ref.read(systemSettingsProvider).deviceModel();
      await ref.read(feedbackApiProvider).send(
            kind: _kind,
            message: _message.text,
            contact: _contact.text,
            appVersion: ref.read(appVersionProvider).value,
            device: device,
            language: language,
          );
      if (mounted) setState(() => _sent = true);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'VALIDATION_ERROR' && e.fields.containsKey('contact')) {
        setState(() => _contactError = l.feedbackContactInvalid);
      } else {
        ProfileMessages.snack(context, e.code == 'RATE_LIMITED' ? l.feedbackLimit : l.feedbackFailed);
      }
    } on NetworkException {
      if (mounted) ProfileMessages.snack(context, l.msgNetwork);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _another() => setState(() {
        _sent = false;
        _message.clear();
        _kind = FeedbackKind.idea;
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return _sent ? _thanks(context, l) : _form(context, l);
  }

  Widget _form(BuildContext context, L l) {
    final c = context.colors;
    final length = feedbackLength(_message.text);
    return HazriScreen(
      title: l.feedbackTitle,
      footer: PrimaryButton(
        key: FeedbackScreen.submitKey,
        label: l.feedbackSubmit,
        onPressed: _busy || length == 0 ? null : _submit,
      ),
      children: [
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, (kind, label, sub, icon)) in [
              (FeedbackKind.idea, l.feedbackKindIdea, l.feedbackKindIdeaSub, HazriIconData.sparkle),
              (FeedbackKind.problem, l.feedbackKindProblem, l.feedbackKindProblemSub, HazriIconData.alert),
              (FeedbackKind.message, l.feedbackKindMessage, l.feedbackKindMessageSub, HazriIconData.mail),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: _KindTile(
                  label: label,
                  sub: sub,
                  icon: icon,
                  selected: _kind == kind,
                  onTap: _busy ? null : () => setState(() => _kind = kind),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _message,
          enabled: !_busy,
          minLines: 5,
          maxLines: 8,
          textCapitalization: TextCapitalization.sentences,
          keyboardType: TextInputType.multiline,
          inputFormatters: [_RuneLimit(kFeedbackMaxChars)],
          decoration: InputDecoration(hintText: l.feedbackHint),
        ),
        const SizedBox(height: 6),
        Align(
          alignment: Alignment.centerRight,
          child: Text('$length / $kFeedbackMaxChars', style: HazriText.caption.copyWith(color: c.muted)),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _contact,
          enabled: !_busy,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          onChanged: (_) => _contactError == null ? null : setState(() => _contactError = null),
          decoration: InputDecoration(
            labelText: '${l.feedbackContact} (${l.feedbackOptional})',
            helperText: l.feedbackContactHint,
            errorText: _contactError,
          ),
        ),
      ],
    );
  }

  Widget _thanks(BuildContext context, L l) {
    final c = context.colors;
    return HazriScreen(
      title: l.feedbackTitle,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(label: l.feedbackBackToday, onPressed: () => context.go(Routes.today)),
          const SizedBox(height: 10),
          PrimaryButton(label: l.feedbackAnother, secondary: true, onPressed: _another),
        ],
      ),
      children: [
        const SizedBox(height: 80),
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(color: c.sageSoft, shape: BoxShape.circle),
            child: Center(child: AppIcon(HazriIconData.check, size: 40, color: c.sage)),
          ),
        ),
        const SizedBox(height: 18),
        Text(l.feedbackSent, textAlign: TextAlign.center, style: HazriText.display26.copyWith(color: c.ink)),
        const SizedBox(height: 8),
        Text(l.feedbackSentBody, textAlign: TextAlign.center, style: HazriText.body.copyWith(color: c.ink2)),
      ],
    );
  }
}

class _KindTile extends StatelessWidget {
  const _KindTile({required this.label, required this.sub, required this.icon, required this.selected, this.onTap});

  final String label;
  final String sub;
  final String icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          decoration: BoxDecoration(
            color: selected ? c.kesriSoft : c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? c.kesri : c.rule, width: selected ? 2 : 1),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(icon, size: 22, color: c.kesriInk),
              const SizedBox(height: 6),
              Text(label, style: HazriText.bodySmall.copyWith(color: c.ink, fontWeight: FontWeight.w700)),
              Text(sub, style: HazriText.caption.copyWith(color: c.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

/// FB2: at most [max] characters counted as the server counts them (code
/// points), so a Gurmukhi letter and its vowel sign are two, as stored.
/// Flutter's own length limit counts them as one and would let a message
/// through that the server refuses.
class _RuneLimit extends TextInputFormatter {
  _RuneLimit(this.max);

  final int max;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.text.runes.length <= max ? newValue : oldValue;
}
