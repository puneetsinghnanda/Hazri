import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/db/content_db.dart';
import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/share_targets.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_mark.dart';
import '../../../core/widgets/surfaces.dart';
import '../../library/data/library_repository.dart';
import '../../vichar/domain/card_options.dart';
import '../../vichar/ui/vichar_picture.dart';
import '../../vichar/ui/vichar_share.dart';
import '../domain/calendar_display.dart';

const _whatsAppGreen = Color(0xFF1F8F4E);

/// CE8: Remembrance for shaheedi and joti-jot, Prakash for prakash and
/// gurgaddi, Amrit Vela for every other kind (16-sharing.md VC4).
CardLook eventLook(String kind) => lookOfDay(kind);

String eventKicker(L l, String kind) => switch (kind) {
  'shaheedi' => l.eventCardKickerShaheedi,
  'joti-jot' => l.eventCardKickerJotiJot,
  'prakash' => l.eventCardKickerPrakash,
  'gurgaddi' => l.eventCardKickerGurgaddi,
  _ => l.eventCardKickerDay,
};

/// The first sentence of a story, as the library on the phone has it.
String firstSentence(String text) {
  final t = text.trim();
  final m = RegExp(r'^.+?[.।!?](?=\s|$)', dotAll: true).firstMatch(t);
  return (m?.group(0) ?? t).trim();
}

/// The event's card of 02-notifications CE8 (design 137): 1080 x 1920, made on
/// the phone. No picture of a Guru and no Gurbani on it.
class EventPicture extends StatelessWidget {
  const EventPicture({
    super.key,
    required this.kind,
    required this.kicker,
    required this.dates,
    required this.name,
    required this.story,
    required this.greeting,
    required this.greetingGurmukhi,
    required this.foot,
  });

  final String kind;
  final String kicker;
  final String dates;
  final String name;

  /// The first sentence of its Vichar story, or empty when the library is not
  /// on the phone; never written in Dart.
  final String story;
  final String greeting;
  final bool greetingGurmukhi;
  final String foot;

  @override
  Widget build(BuildContext context) {
    final look = eventLook(kind);
    final p = CardPalette.of(look);
    return SizedBox(
      width: VicharPicture.width,
      height: CardSize.status.height,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CardGround(look: look),
            Padding(
              padding: const EdgeInsets.fromLTRB(34, 46, 34, 24),
              child: Column(
                children: [
                  Text(kicker, style: HazriText.gurmukhi(14).copyWith(color: p.accent, letterSpacing: 1.6)),
                  const SizedBox(height: 8),
                  Text(
                    dates,
                    textAlign: TextAlign.center,
                    style: HazriText.gurmukhi(13, weight: FontWeight.w400).copyWith(color: p.soft),
                  ),
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: VicharPicture.width - 68,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                name,
                                textAlign: TextAlign.center,
                                style: HazriText.display26.copyWith(fontSize: 30, color: p.ink, height: 1.2),
                              ),
                              const SizedBox(height: 18),
                              Container(width: 60, height: 1, color: p.accent),
                              if (story.isNotEmpty) ...[
                                const SizedBox(height: 18),
                                Text(
                                  story,
                                  textAlign: TextAlign.center,
                                  style: HazriText.body.copyWith(fontSize: 15.5, color: p.soft, height: 1.5),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (greeting.isNotEmpty) ...[
                    Text(
                      greeting,
                      textAlign: TextAlign.center,
                      style:
                          (greetingGurmukhi
                                  ? HazriText.gurmukhi(18, weight: FontWeight.w600)
                                  : HazriText.display22.copyWith(fontSize: 18))
                              .copyWith(color: p.accent),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppMark(size: 26, arcColor: p.accent, sunColor: p.accent),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              foot,
                              style: HazriText.gurmukhi(
                                12,
                                weight: FontWeight.w600,
                              ).copyWith(color: p.accent, height: 1.3),
                            ),
                            Text(
                              'hazri.me',
                              style: HazriText.captionStrong.copyWith(fontSize: 12, color: p.accent, height: 1.3),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// CE7: Share with family opens this over the calendar, the picture made;
/// one tap sends it. Nothing is sent by the app itself.
Future<void> showEventShare(BuildContext context, CalendarEventRow event) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => EventShareSheet(event: event),
);

class EventShareSheet extends ConsumerStatefulWidget {
  const EventShareSheet({super.key, required this.event});

  final CalendarEventRow event;

  @override
  ConsumerState<EventShareSheet> createState() => _EventShareSheetState();
}

class _EventShareSheetState extends ConsumerState<EventShareSheet> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _send({String? package}) async {
    final l = L.of(context);
    final name = widget.event.nameFor(l.localeName);
    setState(() => _busy = true);
    try {
      final object = _boundary.currentContext?.findRenderObject();
      if (object is! RenderRepaintBoundary) return;
      final image = await object.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final file = await writeShareImage(await getTemporaryDirectory(), bytes.buffer.asUint8List(), DateTime.now());
      final caption = l.eventCardCaption(name, playShareLink('event_card'));
      final targets = ref.read(shareTargetsProvider);
      final sent = package != null && await targets.sendTo(package, text: caption, imagePath: file.path);
      if (!sent) await targets.shareSheet(text: caption, imagePath: file.path);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final lang = l.localeName;
    final e = widget.event;
    final day = DateTime.parse(e.date);
    final ns = ref.watch(nanakshahiCalendarProvider).value?.dateFor(day);
    final slug = e.vicharSlug;
    final entry = slug == null ? null : ref.watch(libraryEntryProvider(slug)).value;
    final story = entry == null ? '' : firstSentence(entry.summary.isNotEmpty ? entry.summary : entry.body);
    final greeting = greetingText(l, greetingsFor(e.kind).first);
    final whatsApp = ref.watch(whatsAppPackageProvider).value;
    final dates = [if (ns != null) nanakshahiLine(ns, lang), HazriDates.of(context).dayMonth(day)].join(' · ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 18, HazriSize.gutter, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.notifActionShareFamily,
            textAlign: TextAlign.center,
            style: HazriText.display22.copyWith(color: c.ink),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 380,
            child: FittedBox(
              child: RepaintBoundary(
                key: _boundary,
                child: EventPicture(
                  kind: e.kind,
                  kicker: eventKicker(l, e.kind),
                  dates: dates,
                  name: e.nameFor(lang),
                  story: story,
                  greeting: greeting,
                  greetingGurmukhi: lang == 'pa',
                  foot: l.eventCardFoot,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (whatsApp != null) ...[
                Expanded(
                  flex: 13,
                  child: PrimaryButton(
                    label: l.sangatInviteWhatsApp,
                    background: _whatsAppGreen,
                    foreground: Colors.white,
                    onPressed: _busy ? null : () => _send(package: whatsApp),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 10,
                child: PrimaryButton(
                  label: l.vicharCardShare,
                  icon: HazriIconData.share,
                  onPressed: _busy ? null : _send,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
