import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/hazri_text.dart';
import '../../../core/widgets/app_mark.dart';
import '../domain/card_options.dart';

/// One look's palette (16-sharing.md VC3, VC4): its own colours, the same in
/// either theme, so the sender's theme does not decide what the recipient
/// sees (VC13).
@immutable
class CardPalette {
  const CardPalette({required this.ink, required this.accent, required this.soft, required this.pill});

  final Color ink;
  final Color accent;
  final Color soft;
  final Color pill;

  static CardPalette of(CardLook look) => switch (look) {
    CardLook.folio => const CardPalette(
      ink: Color(0xFF2A2418),
      accent: Color(0xFF9A4F00),
      soft: Color(0xFF6B6152),
      pill: Color(0x2E9A4F00),
    ),
    CardLook.dawn => const CardPalette(
      ink: Color(0xFFFFF7EC),
      accent: Color(0xFFFFC27E),
      soft: Color(0xD1FFF7EC),
      pill: Color(0x2EF2A24E),
    ),
    CardLook.night => const CardPalette(
      ink: Color(0xFFEDECF6),
      accent: Color(0xFFF2A24E),
      soft: Color(0xFFB9BAD3),
      pill: Color(0x2EF2A24E),
    ),
    CardLook.phulkari => const CardPalette(
      ink: Color(0xFF3A1020),
      accent: Color(0xFFB3245A),
      soft: Color(0xFF6E4A3A),
      pill: Color(0x24B3245A),
    ),
    CardLook.bold => const CardPalette(
      ink: Color(0xFF111426),
      accent: Color(0xFFD9730D),
      soft: Color(0xFF4D5070),
      pill: Color(0x24D9730D),
    ),
    CardLook.photo => const CardPalette(
      ink: Color(0xFFFFFFFF),
      accent: Color(0xFFFFC27E),
      soft: Color(0xD9FFFFFF),
      pill: Color(0x33FFC27E),
    ),
    CardLook.remembrance => const CardPalette(
      ink: Color(0xFFF5E9E4),
      accent: Color(0xFFF2A24E),
      soft: Color(0xFFD9C6BF),
      pill: Color(0x2EF2A24E),
    ),
    CardLook.prakash => const CardPalette(
      ink: Color(0xFF3A1E00),
      accent: Color(0xFF7A2E00),
      soft: Color(0xFF5A3510),
      pill: Color(0x2E7A2E00),
    ),
  };
}

/// The ground and frame a look sits on, under the words.
class CardGround extends StatelessWidget {
  const CardGround({super.key, required this.look, this.ikOnkar = ''});

  final CardLook look;
  final String ikOnkar;

  static const photoAsset = 'assets/vichar/dawn.jpg';

  @override
  Widget build(BuildContext context) {
    return switch (look) {
      CardLook.folio => Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Color(0xFFF7F1E4)),
          if (ikOnkar.isNotEmpty)
            Positioned(
              right: -22,
              bottom: -38,
              child: Text(ikOnkar, style: HazriText.gurmukhi(150).copyWith(color: const Color(0x129A4F00), height: 1)),
            ),
          _frame(11, const Color(0x4D9A4F00), 6),
          _frame(15, const Color(0x299A4F00), 3),
        ],
      ),
      CardLook.dawn => Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF151838), Color(0xFF3A2D5C), Color(0xFFB85C4A), Color(0xFFF2A24E)],
                stops: [0, .38, .74, 1],
              ),
            ),
          ),
          // A low sun.
          Align(
            alignment: const Alignment(0, 1.55),
            child: FractionallySizedBox(
              widthFactor: .9,
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [Color(0xBFFFD696), Color(0x00FFD696)], stops: [0, .65]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      CardLook.night => const CustomPaint(painter: _NightPainter()),
      CardLook.phulkari => Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: _PhulkariPainter()),
          Padding(
            padding: const EdgeInsets.all(15),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFFFF6E8),
                borderRadius: BorderRadius.circular(4),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFFFF6E8), spreadRadius: 3),
                  BoxShadow(color: Color(0xFFB3245A), spreadRadius: 5),
                ],
              ),
            ),
          ),
        ],
      ),
      CardLook.bold => const ColoredBox(color: Colors.white),
      CardLook.photo => Stack(
        fit: StackFit.expand,
        children: const [
          Image(image: AssetImage(photoAsset), fit: BoxFit.cover),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x260A0C1E), Color(0x8C0A0C1E), Color(0xD90A0C1E)],
                stops: [0, .4, 1],
              ),
            ),
          ),
        ],
      ),
      CardLook.remembrance => Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF120A0E), Color(0xFF2A1218)],
              ),
            ),
          ),
          _frame(11, const Color(0x59F2A24E), 0),
        ],
      ),
      CardLook.prakash => Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.topCenter,
                radius: 1.5,
                colors: [Color(0xFFFFE3A6), Color(0xFFF5B04A), Color(0xFFD9730D)],
                stops: [0, .45, 1],
              ),
            ),
          ),
          _frame(11, const Color(0xB3FFFFFF), 8, width: 1.5),
        ],
      ),
    };
  }

  static Widget _frame(double inset, Color colour, double radius, {double width = 1}) => Padding(
    padding: EdgeInsets.all(inset),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colour, width: width),
        borderRadius: BorderRadius.circular(radius),
      ),
    ),
  );
}

class _NightPainter extends CustomPainter {
  const _NightPainter();

  // A few fixed stars, as fractions of the card.
  static const _stars = [
    (.18, .14, 1.5),
    (.72, .09, 1.0),
    (.85, .27, 1.5),
    (.30, .33, 1.0),
    (.10, .70, 1.0),
    (.62, .20, .8),
    (.44, .06, 1.2),
    (.90, .55, .9),
    (.22, .52, .7),
    (.78, .80, .8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A0D22), Color(0xFF161A37)],
        ).createShader(rect),
    );
    final star = Paint()..color = const Color(0x99FFFFFF);
    for (final (x, y, r) in _stars) {
      canvas.drawCircle(Offset(x * size.width, y * size.height), r, star);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PhulkariPainter extends CustomPainter {
  const _PhulkariPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF2A24E));
    final diamond = Paint()..color = const Color(0xFFB3245A);
    const step = 16.0;
    for (var y = 0.0; y < size.height + step; y += step) {
      for (var x = 0.0; x < size.width + step; x += step) {
        canvas.drawPath(
          Path()
            ..moveTo(x, y - step / 2)
            ..lineTo(x + step / 2, y)
            ..lineTo(x, y + step / 2)
            ..lineTo(x - step / 2, y)
            ..close(),
          diamond,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The ਅੱਜ ਦਾ ਵਿਚਾਰ picture of 16-sharing.md VC2-VC11, laid out at 360 points
/// wide and as tall as its [size]; rendered at 3x it is the file sent (VC13).
///
/// Every string on it comes in: the line and its meaning from content.db
/// (VC2), the rest from the ARB files. Nothing is typed here.
class VicharPicture extends StatelessWidget {
  const VicharPicture({
    super.key,
    required this.look,
    required this.size,
    required this.kicker,
    required this.line,
    required this.meaningPa,
    required this.meaningEn,
    required this.meaning,
    required this.source,
    required this.footer,
    this.greeting = '',
    this.greetingGurmukhi = false,
    this.from = '',
    this.dateLine,
    this.eventName,
    this.qrData,
    this.ikOnkar = '',
  });

  final CardLook look;
  final CardSize size;

  /// ਅੱਜ ਦਾ ਵਿਚਾਰ.
  final String kicker;
  final String line;
  final String meaningPa;
  final String meaningEn;
  final CardMeaning meaning;

  /// "Sri Guru Granth Sahib Ji".
  final String source;

  /// "Read daily on Hazri".
  final String footer;
  final String greeting;

  /// The greeting is in Gurmukhi (a Punjabi app), so set in the Gurmukhi face.
  final bool greetingGurmukhi;

  /// "From {name}", already worded; empty leaves it off (VC8).
  final String from;

  /// VC6: the Nanakshahi date, or null when the line is off or unknown.
  final String? dateLine;
  final String? eventName;

  /// VC11: the QR's link, on the Status size only.
  final String? qrData;
  final String ikOnkar;

  static const width = 360.0;

  @override
  Widget build(BuildContext context) {
    final p = CardPalette.of(look);
    final left = look == CardLook.bold;
    final phulkari = look == CardLook.phulkari;
    final align = left ? CrossAxisAlignment.start : CrossAxisAlignment.center;
    final textAlign = left ? TextAlign.left : TextAlign.center;
    final pad = phulkari
        ? const EdgeInsets.fromLTRB(46, 50, 46, 36)
        : left
        ? const EdgeInsets.fromLTRB(36, 40, 36, 24)
        : const EdgeInsets.fromLTRB(32, 32, 32, 22);
    final square = size == CardSize.square;
    final lineSize = (left ? 30.0 : 24.0) * (square ? .9 : 1);
    final meanings = <Widget>[
      if (meaning == CardMeaning.pa || meaning == CardMeaning.both)
        if (meaningPa.isNotEmpty)
          Text(
            meaningPa,
            textAlign: textAlign,
            style: HazriText.gurmukhi(14.5, weight: FontWeight.w400).copyWith(color: p.soft, height: 1.55),
          ),
      if (meaning == CardMeaning.en || meaning == CardMeaning.both)
        if (meaningEn.isNotEmpty)
          Text(
            meaningEn,
            textAlign: textAlign,
            style: HazriText.body.copyWith(fontSize: 14, color: p.soft, height: 1.45),
          ),
    ];
    final qr = size == CardSize.status ? qrData : null;

    return SizedBox(
      width: width,
      height: size.height,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CardGround(look: look, ikOnkar: look == CardLook.folio ? ikOnkar : ''),
            Padding(
              padding: pad,
              child: Column(
                crossAxisAlignment: align,
                children: [
                  Text(kicker, style: HazriText.gurmukhi(12).copyWith(color: p.accent, letterSpacing: 1.6)),
                  if (dateLine != null) ...[
                    const SizedBox(height: 7),
                    Text(
                      dateLine!,
                      style: HazriText.gurmukhi(11.5, weight: FontWeight.w400).copyWith(color: p.soft),
                    ),
                    if (eventName != null && eventName!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 280),
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                        decoration: BoxDecoration(color: p.pill, borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          eventName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: HazriText.captionStrong.copyWith(fontSize: 11, color: p.accent),
                        ),
                      ),
                    ],
                  ],
                  // VC2: the type fits the line to the card; nothing is cut.
                  Expanded(
                    child: Align(
                      alignment: left ? Alignment.centerLeft : Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: left ? Alignment.centerLeft : Alignment.center,
                        child: SizedBox(
                          width: width - pad.horizontal,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: align,
                            children: [
                              if (greeting.isNotEmpty) ...[
                                Text(
                                  greeting,
                                  textAlign: textAlign,
                                  style:
                                      (greetingGurmukhi
                                              ? HazriText.gurmukhi(18, weight: FontWeight.w600)
                                              : HazriText.display22.copyWith(fontSize: 18))
                                          .copyWith(color: p.accent, height: 1.3),
                                ),
                                const SizedBox(height: 14),
                              ],
                              Text(
                                line,
                                textAlign: textAlign,
                                style: HazriText.gurmukhi(
                                  lineSize,
                                  weight: left ? FontWeight.w600 : FontWeight.w500,
                                ).copyWith(color: p.ink, height: 1.7),
                              ),
                              if (meanings.isNotEmpty) ...[
                                const SizedBox(height: 15),
                                Container(width: left ? 44 : 60, height: left ? 3 : 1, color: p.accent),
                                const SizedBox(height: 15),
                                for (var i = 0; i < meanings.length; i++) ...[
                                  if (i > 0) const SizedBox(height: 7),
                                  meanings[i],
                                ],
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    source,
                    style: HazriText.gurmukhi(12, weight: FontWeight.w400).copyWith(color: p.soft),
                  ),
                  if (from.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Text(
                      from,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: HazriText.gurmukhi(15, weight: FontWeight.w600).copyWith(color: p.accent),
                    ),
                  ],
                  const SizedBox(height: 11),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (qr != null)
                        Container(
                          width: 46,
                          height: 46,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(4)),
                          child: QrImageView(data: qr, padding: EdgeInsets.zero, size: 40),
                        )
                      else
                        AppMark(size: 26, arcColor: p.accent, sunColor: p.accent),
                      const SizedBox(width: 9),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              footer,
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
