import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/router.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_mark.dart';
import '../../../core/widgets/surfaces.dart';
import '../../play/data/rate_controller.dart' show kPlayListing;
import '../../profile/data/profile_controller.dart';
import '../../quiz/ui/quiz_widgets.dart' show cityName;
import '../../settings/ui/screen_scaffold.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_style.dart';

/// QC13: a certificate for everyone who plays a round, of merit for the top
/// three once the rounds are over; 1080 x 1350, shared as a picture.
class CompCertificateScreen extends ConsumerStatefulWidget {
  const CompCertificateScreen({super.key});

  @override
  ConsumerState<CompCertificateScreen> createState() => _CompCertificateScreenState();
}

class _CompCertificateScreenState extends ConsumerState<CompCertificateScreen> {
  final _boundary = GlobalKey();
  bool _busy = false;

  Future<void> _share(String text) async {
    setState(() => _busy = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final object = _boundary.currentContext?.findRenderObject();
      if (object is! RenderRepaintBoundary) return;
      // Laid out 360 x 450, so 3x is 1080 x 1350.
      final image = await object.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) return;
      final dir = await getTemporaryDirectory();
      final file = await File(
        '${dir.path}/hazri-certificate-${DateTime.now().millisecondsSinceEpoch}.png',
      ).writeAsBytes(bytes.buffer.asUint8List(), flush: true);
      await Share.shareXFiles([XFile(file.path)], text: text);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = ref.watch(competitionProvider);
    final comp = view.competition;
    final profile = ref.watch(profileProvider);
    final c = context.colors;
    final l = L.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final me = view.me;

    if (comp == null) return HazriScreen(title: l.compCertificate, children: const []);
    if (profile == null || me == null || me.played == 0) {
      return HazriScreen(
        title: l.compCertificate,
        children: [
          const SizedBox(height: 12),
          _Certificate(comp: comp, language: language, name: '—', city: '', me: null, merit: false, sample: true),
          const SizedBox(height: 16),
          Text(
            profile == null ? l.compRuleProfile : l.compCertNeedPlay,
            textAlign: TextAlign.center,
            style: HazriText.body.copyWith(color: c.ink2),
          ),
          const SizedBox(height: 12),
          if (profile == null) PrimaryButton(label: l.compMakeProfile, onPressed: () => context.push(Routes.profileSetup)),
        ],
      );
    }

    final over = view.phase == CompPhase.results || view.phase == CompPhase.past;
    final merit = over && me.place != null && me.place! <= 3;
    final city = cityName(ref, profile.cityId, language, typed: profile.cityName);
    final cert = _Certificate(comp: comp, language: language, name: profile.name, city: city, me: me, merit: merit);

    return HazriScreen(
      title: l.compCertificate,
      children: [
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 4 / 5,
          child: FittedBox(fit: BoxFit.contain, child: RepaintBoundary(key: _boundary, child: cert)),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: l.compCertShare,
          onPressed: _busy ? null : () => _share(l.compCertShareText(comp.title.of(language), kPlayListing)),
        ),
      ],
    );
  }
}

class _Certificate extends StatelessWidget {
  const _Certificate({
    required this.comp,
    required this.language,
    required this.name,
    required this.city,
    required this.me,
    required this.merit,
    this.sample = false,
  });

  final Competition comp;
  final String language;
  final String name;
  final String city;
  final CompMe? me;
  final bool merit;
  final bool sample;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final dates = HazriDates.of(context);
    const ink = Color(0xFF3A1A06);
    const maroon = Color(0xFF7A1A24);
    final title = comp.title.of(language);

    Widget tile(String big, String small) => Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: CompColors.gold.withValues(alpha: 0.7)),
        ),
        child: Column(
          children: [
            Text(big, style: HazriText.bodyStrong.copyWith(color: ink, fontSize: 13)),
            Text(small, textAlign: TextAlign.center, style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.7), fontSize: 8)),
          ],
        ),
      ),
    );

    final m = me;
    return SizedBox(
      width: 360,
      height: 450,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: CompColors.maroonGradient),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7E8),
              border: Border.all(color: CompColors.gold, width: 3),
            ),
            child: Opacity(
              opacity: sample ? 0.55 : 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                child: Column(
                  children: [
                    const CompFlames(size: 16),
                    const SizedBox(height: 6),
                    Text(
                      title.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: HazriText.eyebrow.copyWith(color: maroon, fontSize: 9),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      merit ? l.compCertMerit : l.compCertParticipation,
                      textAlign: TextAlign.center,
                      style: HazriText.display22.copyWith(color: ink, fontSize: 21),
                    ),
                    const SizedBox(height: 10),
                    Text(l.compCertPresented, style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.7), fontSize: 10)),
                    const SizedBox(height: 2),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HazriText.display26.copyWith(color: maroon, fontSize: 25),
                    ),
                    if (city.isNotEmpty) Text(city, style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.7), fontSize: 10.5)),
                    const SizedBox(height: 10),
                    Text(
                      merit && m?.place != null ? l.compCertForMerit(m!.place!, title) : l.compCertFor(title),
                      textAlign: TextAlign.center,
                      style: HazriText.bodySmall.copyWith(color: ink, fontSize: 11.5, height: 1.4),
                    ),
                    if (!comp.subtitle.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          comp.subtitle.of(language),
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.75), fontSize: 9.5, height: 1.35),
                        ),
                      ),
                    const Spacer(),
                    Row(
                      children: [
                        tile('${m?.played ?? 0} / ${comp.rounds.length}', l.compStatRounds),
                        tile('${m?.points ?? 0}', l.compPointsLabel),
                        tile(m?.place == null ? '–' : '#${m!.place}', l.compPlaceLabel),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${dates.dayMonth(dateOfDay(comp.firstDay))} – ${dates.dayMonth(dateOfDay(comp.lastDay))} ${dateOfDay(comp.lastDay).year}',
                      style: HazriText.caption.copyWith(color: ink.withValues(alpha: 0.7), fontSize: 9.5),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const AppMark(size: 18, arcColor: maroon, sunColor: Color(0xFFF2A24E)),
                        const SizedBox(width: 6),
                        Text(l.appBarTitle, style: HazriText.brand.copyWith(color: maroon, fontSize: 14)),
                      ],
                    ),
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
