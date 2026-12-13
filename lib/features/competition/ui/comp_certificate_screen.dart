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
import '../../../core/time/clock.dart';
import '../../profile/data/profile_controller.dart';
import '../../quiz/ui/quiz_widgets.dart' show cityName;
import '../../settings/ui/screen_scaffold.dart';
import '../data/competition_repository.dart';
import '../domain/competition.dart';
import 'comp_invite.dart' show kCompetitionLink, kCompetitionSite;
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
    final over = view.phase == CompPhase.results || view.phase == CompPhase.past;
    // QC13a (owner, 2026-12-12): no round played, no certificate.
    if (profile != null && over && (me == null || me.played == 0)) {
      return HazriScreen(
        title: l.compCertificate,
        children: [
          const SizedBox(height: 40),
          Text(l.compCertNonePlayed, textAlign: TextAlign.center, style: HazriText.body.copyWith(color: c.ink2)),
        ],
      );
    }
    if (profile == null || me == null || me.played == 0) {
      return HazriScreen(
        title: l.compCertificate,
        children: [
          const SizedBox(height: 12),
          _Certificate(
            comp: comp,
            language: language,
            name: '—',
            city: '',
            me: null,
            merit: false,
            number: '',
            issued: DateTime.now(),
            sample: true,
          ),
          const SizedBox(height: 16),
          Text(
            profile == null ? l.compRuleProfile : l.compCertNeedPlay,
            textAlign: TextAlign.center,
            style: HazriText.body.copyWith(color: c.ink2),
          ),
          const SizedBox(height: 12),
          if (profile == null) PrimaryButton(label: l.compMakeCard, onPressed: () => context.push(Routes.profileSetup)),
        ],
      );
    }

    final merit = over && me.place != null && me.place! <= 3;
    final city = cityName(ref, profile.cityId, language, typed: profile.cityName);
    final issued = over ? dateOfDay(comp.answersDay) : ref.watch(clockProvider).today();
    final cert = _Certificate(
      comp: comp,
      language: language,
      name: profile.name,
      city: city,
      me: me,
      merit: merit,
      number: compCertificateNumber(comp, profile.profileId),
      issued: issued,
    );
    final opens = HazriDates.of(context).dayMonth(dateOfDay(comp.answersDay));

    // QC13a, design L2 (owner, 2026-12-12): until the competition is over
    // the certificate is blurred behind a padlock, and Share waits, so every
    // certificate shared carries the final points and place.
    if (!over) {
      return HazriScreen(
        title: l.compCertificate,
        children: [
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 4 / 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRect(
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
                    child: FittedBox(fit: BoxFit.contain, child: cert),
                  ),
                ),
                Center(
                  child: _LockCard(
                    key: const ValueKey('cert-locked'),
                    title: l.compCertLocked(opens),
                    sub: l.compCertLockedSub,
                    played: {for (final e in me.rounds.entries) if (e.value.done) e.key},
                    total: comp.rounds.length,
                    rounds: l.compCertRoundsPlayed(me.played, comp.rounds.length),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          HazriCard(
            child: Row(
              children: [
                Icon(Icons.lock, color: CompColors.maroon[1], size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.compCertOnItsWay, style: HazriText.bodyStrong.copyWith(color: c.ink)),
                      const SizedBox(height: 2),
                      Text(
                        l.compCertOnItsWayBody(me.played, comp.rounds.length),
                        style: HazriText.bodySmall.copyWith(color: c.ink2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PrimaryButton(label: l.compCertShareOpens(opens), onPressed: null),
        ],
      );
    }

    return HazriScreen(
      title: l.compCertificate,
      children: [
        const SizedBox(height: 8),
        AspectRatio(
          aspectRatio: 4 / 5,
          child: FittedBox(
            fit: BoxFit.contain,
            child: RepaintBoundary(key: _boundary, child: cert),
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton(
          label: l.compCertShare,
          onPressed: _busy ? null : () => _share(l.compCertShareText(comp.title.of(language), kCompetitionLink)),
        ),
      ],
    );
  }
}

/// L2's padlock card: the date it opens and the eight rounds, the played
/// ones green.
class _LockCard extends StatelessWidget {
  const _LockCard({super.key, required this.title, required this.sub, required this.played, required this.total, required this.rounds});

  final String title;
  final String sub;
  final Set<int> played;
  final int total;
  final String rounds;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(horizontal: 40),
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
    decoration: BoxDecoration(
      color: const Color(0xEB4A0E17),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: CompColors.gold, width: 1.5),
      boxShadow: const [BoxShadow(color: Color(0x4D000000), blurRadius: 30, offset: Offset(0, 10))],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 52,
          decoration: const BoxDecoration(color: CompColors.gold, shape: BoxShape.circle),
          child: const Icon(Icons.lock, color: CompColors.goldInk, size: 26),
        ),
        const SizedBox(height: 8),
        Text(title, textAlign: TextAlign.center, style: HazriText.display22.copyWith(color: Colors.white, fontSize: 19)),
        const SizedBox(height: 2),
        Text(sub, textAlign: TextAlign.center, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.85))),
        const SizedBox(height: 10),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var n = 1; n <= total; n++)
              Container(
                width: 18,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: played.contains(n) ? CompColors.done : Colors.white.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(rounds, style: HazriText.caption.copyWith(color: Colors.white.withValues(alpha: 0.75), fontSize: 11.5)),
      ],
    ),
  );
}

/// 1st, 2nd, 3rd in the reader's language; #n below that.
String compOrdinal(L l, int place) => switch (place) {
  1 => l.compPlace1st,
  2 => l.compPlace2nd,
  3 => l.compPlace3rd,
  _ => '#$place',
};

/// The certificate's number, `HZ-SSQ26-04821`: the competition's initials
/// and year, then five digits from the profile, the same each time it is
/// drawn. It names the certificate; nothing is looked up by it.
String compCertificateNumber(Competition comp, String profileId) {
  final initials = comp.title.en
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && RegExp(r'[A-Za-z]').hasMatch(w[0]))
      .map((w) => w[0].toUpperCase())
      .take(4)
      .join();
  final year = comp.lastDay.length >= 4 ? comp.lastDay.substring(2, 4) : '';
  var h = 0;
  for (final u in '${comp.id}/$profileId'.codeUnits) {
    h = (h * 31 + u) & 0x7fffffff;
  }
  return 'HZ-${initials.isEmpty ? 'Q' : initials}$year-${(h % 100000).toString().padLeft(5, '0')}';
}

/// QC13, design R2 (owner, 2026-12-11): an upright certificate that looks
/// printed: parchment, a rope border like a banknote's, corner ornaments, the
/// Hazri mark and hazri.me, the name on a gold line, what it was for, a date
/// of issue, a gold seal (1st, 2nd or 3rd for merit), "For Hazri" under a
/// signature, and a number. 360 x 450, saved at 3x.
class _Certificate extends StatelessWidget {
  const _Certificate({
    required this.comp,
    required this.language,
    required this.name,
    required this.city,
    required this.me,
    required this.merit,
    required this.number,
    required this.issued,
    this.sample = false,
  });

  final Competition comp;
  final String language;
  final String name;
  final String city;
  final CompMe? me;
  final bool merit;
  final String number;
  final DateTime issued;
  final bool sample;

  static const _gold = Color(0xFFB9822B);
  static const _maroon = Color(0xFF7A1A24);
  static const _navy = Color(0xFF262C63);
  static const _ink = Color(0xFF3A2410);
  static const _soft = Color(0xFF6B5030);

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final dates = HazriDates.of(context);
    final title = comp.title.of(language);
    final year = dateOfDay(comp.lastDay).year;
    final from = dates.dayMonth(dateOfDay(comp.firstDay));
    final to = '${dates.dayMonth(dateOfDay(comp.lastDay))} $year';
    final m = me;
    final place = m?.place;
    final body = merit && place != null
        ? l.compCertForMeritLong(compOrdinal(l, place), '$title $year', from, to)
        : l.compCertForLong('$title $year', from, to);

    // The competition's name in maroon and bold, wherever the language puts it.
    final named = '$title $year';
    final at = body.indexOf(named);
    final base = HazriText.caption.copyWith(color: _ink, fontSize: 10.5, height: 1.45);
    final bodyText = at < 0
        ? Text(body, textAlign: TextAlign.center, style: base)
        : Text.rich(
            TextSpan(
              style: base,
              children: [
                TextSpan(text: body.substring(0, at)),
                TextSpan(
                  text: named,
                  style: base.copyWith(color: _maroon, fontWeight: FontWeight.w700),
                ),
                TextSpan(text: body.substring(at + named.length)),
              ],
            ),
            textAlign: TextAlign.center,
          );

    Widget stat(String v, String label) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9),
      child: Column(
        children: [
          Text(v, style: HazriText.display22.copyWith(color: _navy, fontSize: 15, height: 1.1)),
          Text(label, style: HazriText.caption.copyWith(color: _soft, fontSize: 7.5, letterSpacing: 0.6)),
        ],
      ),
    );

    Widget foot(Widget top, String label) => SizedBox(
      width: 86,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          top,
          Container(height: 0.8, color: _soft, margin: const EdgeInsets.symmetric(vertical: 2)),
          Text(
            label,
            textAlign: TextAlign.center,
            style: HazriText.caption.copyWith(color: _soft, fontSize: 7, letterSpacing: 0.5, height: 1.1),
          ),
        ],
      ),
    );

    return SizedBox(
      width: 360,
      height: 450,
      child: Opacity(
        opacity: sample ? 0.6 : 1,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(center: Alignment(0, -0.2), radius: 0.9, colors: [Color(0xFFFFFDF6), Color(0xFFF6EBD3)]),
          ),
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _RopePainter())),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: _gold, width: 1.1)),
                  ),
                ),
              ),
              const Positioned.fill(child: CustomPaint(painter: _CornerPainter(_gold))),
              const Positioned.fill(
                child: Center(
                  child: Opacity(
                    opacity: 0.05,
                    child: AppMark(size: 230, arcColor: _maroon, sunColor: _maroon),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(34, 40, 34, 118),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const AppMark(size: 28, arcColor: _navy, sunColor: Color(0xFFD9730D)),
                          const SizedBox(width: 5),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l.appBarTitle, style: HazriText.brand.copyWith(color: _navy, fontSize: 17, height: 1)),
                              Text(
                                kCompetitionSite.toUpperCase(),
                                style: HazriText.caption.copyWith(
                                  color: _navy.withValues(alpha: 0.7),
                                  fontSize: 7,
                                  letterSpacing: 0.8,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            l.compCertWord,
                            style: HazriText.display22.copyWith(color: _maroon, fontSize: 22, letterSpacing: 3, height: 1.1),
                          ),
                          Text(
                            merit ? l.compCertOfMerit : l.compCertOfParticipation,
                            style: HazriText.captionStrong.copyWith(color: _gold, fontSize: 9, letterSpacing: 2.6, height: 1.2),
                          ),
                        ],
                      ),
                      Column(
                        children: [
                          Text(
                            l.compCertProudly,
                            style: HazriText.caption.copyWith(color: _soft, fontSize: 10, fontStyle: FontStyle.italic),
                          ),
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: HazriText.display26.copyWith(color: _navy, fontSize: 25, height: 1.15),
                          ),
                          Container(width: 220, height: 1, color: _gold),
                          if (city.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(city, style: HazriText.caption.copyWith(color: _soft, fontSize: 10)),
                            ),
                        ],
                      ),
                      bodyText,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          stat(l.compCertRoundsOf(m?.played ?? 0, comp.rounds.length), l.compCertRoundsLabel),
                          stat('${m?.points ?? 0}', l.compCertPointsLabel),
                          stat(place == null || m?.ranked == false ? '–' : '#$place', l.compCertPlaceLabel),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 34,
                bottom: 36,
                child: foot(
                  Text(
                    '${dates.dayMonth(issued)} ${issued.year}',
                    maxLines: 1,
                    style: HazriText.caption.copyWith(color: _soft, fontSize: 8.5),
                  ),
                  l.compCertDateOfIssue,
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: Center(
                  child: SizedBox.square(
                    dimension: 76,
                    child: CustomPaint(
                      painter: _SealPainter(
                        ring: '${comp.title.en.toUpperCase()} · $year · HAZRI · ',
                        place: merit && place != null ? compOrdinal(l, place) : null,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 34,
                bottom: 36,
                child: foot(const SizedBox(width: 86, height: 22, child: CustomPaint(painter: _SignaturePainter())), l.compCertSignedFor),
              ),
              if (number.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 7,
                  child: Text(
                    '${l.compCertNumber(number)} · $kCompetitionSite',
                    textAlign: TextAlign.center,
                    style: HazriText.caption.copyWith(color: const Color(0xFF8A6A40), fontSize: 7.5, letterSpacing: 0.4),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Two rope borders of small tilted ellipses, gold outside, maroon inside.
class _RopePainter extends CustomPainter {
  const _RopePainter();

  @override
  void paint(Canvas canvas, Size size) {
    void rope(double inset, Color colour) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7
        ..color = colour;
      final w = size.width - 2 * inset;
      final h = size.height - 2 * inset;
      final per = 2 * (w + h);
      for (var d = 0.0; d < per; d += 9) {
        late double x, y, a;
        if (d < w) {
          x = inset + d;
          y = inset;
          a = 0;
        } else if (d < w + h) {
          x = size.width - inset;
          y = inset + d - w;
          a = 90;
        } else if (d < 2 * w + h) {
          x = size.width - inset - (d - w - h);
          y = size.height - inset;
          a = 0;
        } else {
          x = inset;
          y = size.height - inset - (d - 2 * w - h);
          a = 90;
        }
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate((a + 35) * 3.14159265 / 180);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 18, height: 8), paint);
        canvas.restore();
      }
    }

    rope(10, const Color(0xFFB9822B).withValues(alpha: 0.6));
    rope(17, const Color(0xFF7A1A24).withValues(alpha: 0.32));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.colour);

  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = colour;
    final p = Path()
      ..moveTo(0, 30)
      ..quadraticBezierTo(0, 0, 30, 0)
      ..moveTo(6, 30)
      ..quadraticBezierTo(6, 6, 30, 6)
      ..moveTo(0, 14)
      ..quadraticBezierTo(14, 14, 14, 0);
    for (final (dx, dy, sx, sy) in [
      (22.0, 22.0, 1.0, 1.0),
      (size.width - 22, 22.0, -1.0, 1.0),
      (22.0, size.height - 22, 1.0, -1.0),
      (size.width - 22, size.height - 22, -1.0, -1.0),
    ]) {
      canvas.save();
      canvas.translate(dx, dy);
      canvas.scale(sx, sy);
      canvas.drawPath(p, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) => oldDelegate.colour != colour;
}

/// A gold seal: a serrated edge, two rules, the competition's name around the
/// ring, and the Hazri mark in the middle, or the place for merit.
class _SealPainter extends CustomPainter {
  const _SealPainter({required this.ring, this.place});

  final String ring;
  final String? place;

  static const _ink = Color(0xFF3A1A06);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final teeth = Paint()..color = const Color(0xFFC8923A);
    for (var i = 0; i < 24; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * 2 * 3.14159265 / 24);
      canvas.drawPath(
        Path()
          ..moveTo(0, -r)
          ..lineTo(r * 0.08, -r * 0.84)
          ..lineTo(-r * 0.08, -r * 0.84)
          ..close(),
        teeth,
      );
      canvas.restore();
    }
    canvas.drawCircle(
      c,
      r * 0.88,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.2, -0.3),
          colors: [Color(0xFFFCE7AE), Color(0xFFE7B04F), Color(0xFFB9822B)],
          stops: [0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.88)),
    );
    final rule = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = _ink.withValues(alpha: 0.6);
    canvas.drawCircle(c, r * 0.8, rule);
    canvas.drawCircle(c, r * 0.56, rule);

    // The name around the ring, one letter at a time.
    final radius = r * 0.68;
    final style = TextStyle(fontFamily: HazriText.body.fontFamily, color: _ink, fontSize: r * 0.12, fontWeight: FontWeight.w600);
    final letters = ring.characters.toList();
    final step = 2 * 3.14159265 / letters.length;
    for (var i = 0; i < letters.length; i++) {
      final tp = TextPainter(
        text: TextSpan(text: letters[i], style: style),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * step);
      canvas.translate(0, -radius);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }

    final p = place;
    if (p != null) {
      final tp = TextPainter(
        text: TextSpan(
          text: p,
          style: TextStyle(fontFamily: HazriText.display22.fontFamily, color: _ink, fontSize: r * 0.36, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r * 1.1);
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    } else {
      // The Hazri mark: an arc, a half sun and a bar.
      final s = r * 0.8;
      final o = c - Offset(s / 2, s / 2);
      final arc = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.08
        ..color = _ink;
      canvas.drawArc(Rect.fromCircle(center: o + Offset(s * 0.5, s * 0.62), radius: s * 0.32), 3.14159265, 3.14159265, false, arc);
      canvas.drawArc(
        Rect.fromCircle(center: o + Offset(s * 0.5, s * 0.62), radius: s * 0.14),
        3.14159265,
        3.14159265,
        true,
        Paint()..color = const Color(0xFF8E3A12),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + s * 0.2, o.dy + s * 0.7, s * 0.6, s * 0.06), Radius.circular(s * 0.03)),
        Paint()..color = _ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SealPainter oldDelegate) => oldDelegate.ring != ring || oldDelegate.place != place;
}

/// A drawn flourish above "For Hazri"; not anybody's signature.
class _SignaturePainter extends CustomPainter {
  const _SignaturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 120;
    final sy = size.height / 34;
    final p = Path()
      ..moveTo(4 * sx, 24 * sy)
      ..cubicTo(14 * sx, 4 * sy, 22 * sx, 4 * sy, 20 * sx, 22 * sy)
      ..cubicTo(24 * sx, 30 * sy, 32 * sx, 24 * sy, 38 * sx, 14 * sy)
      ..cubicTo(44 * sx, 6 * sy, 50 * sx, 8 * sy, 52 * sx, 20 * sy)
      ..cubicTo(56 * sx, 28 * sy, 64 * sx, 22 * sy, 70 * sx, 12 * sy)
      ..cubicTo(74 * sx, 6 * sy, 80 * sx, 8 * sy, 78 * sx, 18 * sy)
      ..cubicTo(84 * sx, 26 * sy, 100 * sx, 18 * sy, 116 * sx, 10 * sy);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF1B1D3A),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
