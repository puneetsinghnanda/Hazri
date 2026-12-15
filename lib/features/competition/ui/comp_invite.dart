import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/share_targets.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_mark.dart';
import '../domain/competition.dart';
import 'comp_style.dart';

/// Where an invite and the certificate point: Play, through the short
/// hazri.me/c (owner, 2026-12-15, `16-sharing.md` VC15; it was the
/// website's `public/competition/` page).
final kCompetitionLink = playShareLink('competition');

/// The site's name as the invite and the certificate print it.
const kCompetitionSite = 'hazri.me';

/// QC16, design I1 (owner, 2026-12-11): Invite family shares a picture, the
/// challenge card, with a message that sells the app as much as the quiz. The
/// picture is drawn off screen at 360 x 450 and saved at 3x (1080 x 1350);
/// if it cannot be drawn, the message goes alone.
Future<void> shareCompInvite(BuildContext context, WidgetRef ref, Competition comp) async {
  final l = L.of(context);
  final language = Localizations.localeOf(context).languageCode;
  final dates = HazriDates.of(context);
  final from = dates.dayMonth(dateOfDay(comp.firstDay));
  final to = dates.dayMonth(dateOfDay(comp.lastDay));
  final text = l.compInviteMessage(comp.title.of(language), from, to, kCompetitionLink);
  XFile? file;
  try {
    file = await _renderInvite(context, CompInviteCard(comp: comp, language: language));
  } on Object catch (e) {
    debugPrint('competition: invite picture not drawn: $e');
  }
  if (file == null) {
    await Share.share(text);
  } else {
    await Share.shareXFiles([file], text: text);
  }
}

Future<XFile?> _renderInvite(BuildContext context, Widget card) async {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return null;
  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (_) => Positioned(
      left: -2000,
      top: 0,
      child: IgnorePointer(
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
          child: RepaintBoundary(key: key, child: card),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    final object = key.currentContext?.findRenderObject();
    if (object is! RenderRepaintBoundary) return null;
    final image = await object.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return null;
    final dir = await getTemporaryDirectory();
    final file = await File(
      '${dir.path}/hazri-competition-${DateTime.now().millisecondsSinceEpoch}.png',
    ).writeAsBytes(bytes.buffer.asUint8List(), flush: true);
    return XFile(file.path);
  } finally {
    entry.remove();
  }
}

/// The I1 picture: the Hazri mark, "How well do you know the Saka?", the
/// app on a phone, three reasons to play, and "Free · no ads · no sign-up"
/// over a Google Play badge.
class CompInviteCard extends StatelessWidget {
  const CompInviteCard({super.key, required this.comp, required this.language});

  final Competition comp;
  final String language;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final dates = HazriDates.of(context);
    final range = l.compDateRange(dates.dayMonth(dateOfDay(comp.firstDay)), dates.dayMonth(dateOfDay(comp.lastDay)));
    final title = comp.title.of(language);

    Widget reason(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: const BoxDecoration(color: CompColors.gold, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Icon(icon, size: 12, color: CompColors.goldInk),
          ),
          const SizedBox(width: 7),
          Expanded(child: Text(text, maxLines: 2, overflow: TextOverflow.ellipsis, style: HazriText.caption.copyWith(color: Colors.white, fontSize: 12, height: 1.2))),
        ],
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Container(
        width: 360,
        height: 450,
        decoration: BoxDecoration(gradient: CompColors.maroonGradient, borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0.6, -0.4),
                    radius: 0.8,
                    colors: [CompColors.gold.withValues(alpha: 0.22), Colors.transparent],
                  ),
                ),
              ),
            ),
            Positioned(
              right: 12,
              top: 86,
              child: Transform.rotate(angle: 0.07, child: _MiniPhone(comp: comp, title: title)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const AppMark(size: 30, arcColor: Colors.white, sunColor: Color(0xFFF2A24E)),
                      const SizedBox(width: 6),
                      Text(l.appBarTitle, style: HazriText.brand.copyWith(color: Colors.white, fontSize: 19)),
                      const Spacer(),
                      const CompFlames(size: 18),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 190,
                    child: Text(
                      l.compInviteHook,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: HazriText.display26.copyWith(color: Colors.white, fontSize: 27, height: 1.1),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 180,
                    child: Text(
                      l.compInviteJoin(title, range),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.9), fontSize: 12, height: 1.35),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 168,
                    child: Column(
                      children: [
                        reason(Icons.emoji_events, l.compInviteWhyPrizes),
                        reason(Icons.workspace_premium, l.compInviteWhyCert),
                        reason(Icons.groups, l.compInviteWhyFamily),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: Colors.black.withValues(alpha: 0.28),
                padding: const EdgeInsets.fromLTRB(18, 11, 18, 11),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.compInviteFree, style: HazriText.captionStrong.copyWith(color: Colors.white, fontSize: 11.5)),
                          Text(kCompetitionSite, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.8), fontSize: 11.5)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    CompPlayBadge(freeOn: l.compFreeOn, store: l.compGooglePlay),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A black "Free on Google Play" badge, drawn (no Google artwork is bundled).
class CompPlayBadge extends StatelessWidget {
  const CompPlayBadge({super.key, required this.freeOn, required this.store});

  final String freeOn;
  final String store;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(12, 6, 14, 6),
    decoration: BoxDecoration(color: const Color(0xFF111111), borderRadius: BorderRadius.circular(10)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.play_arrow_rounded, color: Color(0xFF34A853), size: 22),
        const SizedBox(width: 4),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(freeOn, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.8), fontSize: 8.5, height: 1.1)),
            Text(store, style: HazriText.captionStrong.copyWith(color: Colors.white, fontSize: 14, height: 1.1)),
          ],
        ),
      ],
    ),
  );
}

/// The app on a phone: the maroon header with the quiz, then a question card
/// with its four options drawn as bars (no words to misread at this size).
class _MiniPhone extends StatelessWidget {
  const _MiniPhone({required this.comp, required this.title});

  final Competition comp;
  final String title;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    Widget stat(String v, String label) => Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        padding: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(5)),
        child: Column(
          children: [
            Text(v, style: HazriText.display22.copyWith(color: CompColors.gold, fontSize: 10, height: 1.1)),
            Text(label, maxLines: 1, overflow: TextOverflow.clip, style: HazriText.caption.copyWith(color: Colors.white, fontSize: 5.5, height: 1.1)),
          ],
        ),
      ),
    );
    Widget bar(double w, {bool picked = false}) => Container(
      margin: const EdgeInsets.only(top: 4),
      height: 13,
      decoration: BoxDecoration(
        color: picked ? const Color(0xFFFCE3CC) : const Color(0xFFEDEBF3),
        borderRadius: BorderRadius.circular(5),
        border: picked ? Border.all(color: const Color(0xFFD9730D), width: 0.8) : null,
      ),
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: FractionallySizedBox(
        widthFactor: w,
        child: Container(height: 3, decoration: BoxDecoration(color: const Color(0xFFB9B6C8), borderRadius: BorderRadius.circular(2))),
      ),
    );

    return Container(
      width: 150,
      height: 300,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFF14162E),
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 30, offset: Offset(0, 16))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: const Color(0xFFF4F3F8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                decoration: const BoxDecoration(gradient: CompColors.maroonGradient),
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CompFlames(size: 8),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      maxLines: 2,
                      style: HazriText.display22.copyWith(color: Colors.white, fontSize: 12, height: 1.1),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        stat('${comp.questions}', l.compMiniQuestions),
                        stat('${comp.seconds}s', l.compMiniEach),
                        stat('3', l.compPrizesShort),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 14,
                      decoration: BoxDecoration(color: CompColors.gold, borderRadius: BorderRadius.circular(6)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 6, offset: Offset(0, 2))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(height: 4, width: 40, color: const Color(0xFF262C63)),
                      const SizedBox(height: 4),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: 0.9,
                        child: Container(height: 4, color: const Color(0xFF9A98AE)),
                      ),
                      const SizedBox(height: 3),
                      FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: 0.6,
                        child: Container(height: 4, color: const Color(0xFF9A98AE)),
                      ),
                      bar(0.7),
                      bar(0.55, picked: true),
                      bar(0.65),
                      bar(0.5),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: const LinearProgressIndicator(
                          value: 0.6,
                          minHeight: 3,
                          color: Color(0xFFD9730D),
                          backgroundColor: Color(0xFFEDEBF3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
