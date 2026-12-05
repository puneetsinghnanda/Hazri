import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/platform/share_targets.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_format.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../../gurpurab/domain/calendar_display.dart';
import '../domain/card_options.dart';
import '../domain/vichar.dart';
import 'vichar_picture.dart';
import 'vichar_share.dart';

/// VC1: Share opens Make a card, a full screen.
Future<void> openMakeCard(BuildContext context, Vichar vichar) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => MakeCardScreen(vichar: vichar)));

const _whatsAppGreen = Color(0xFF1F8F4E);

/// Make a card (16-sharing.md VC1-VC16, designs 132-134): the card as it will
/// be sent, then Style, Words and Size, then WhatsApp and Share.
class MakeCardScreen extends ConsumerStatefulWidget {
  const MakeCardScreen({super.key, required this.vichar});

  final Vichar vichar;

  @override
  ConsumerState<MakeCardScreen> createState() => _MakeCardScreenState();
}

class _MakeCardScreenState extends ConsumerState<MakeCardScreen> with SingleTickerProviderStateMixin {
  final _boundary = GlobalKey();
  late final TabController _tabs = TabController(length: 3, vsync: this);
  late final CardPrefs _prefs = CardPrefs(ref.read(sharedPreferencesProvider));
  late final TextEditingController _from = TextEditingController(text: _prefs.from);

  late CardStyle _style = _prefs.style;
  late CardSize _size = _prefs.size;
  CardMeaning? _meaning;
  late bool _dateLine = _prefs.dateLine;

  /// Null until the day's main event is known; then its default (VC7).
  CardGreeting? _greeting;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _tabs.dispose();
    _from.dispose();
    super.dispose();
  }

  Future<void> _remember() => _prefs.save(
    style: _style,
    size: _size,
    meaning: _meaning ?? _prefs.meaning(L.of(context).localeName),
    dateLine: _dateLine,
    from: _from.text,
  );

  /// VC13: the boundary is the card itself at 360 wide; 3x is the picture.
  Future<String?> _render() async {
    if (_style == CardStyle.photo) {
      await precacheImage(const AssetImage(CardGround.photoAsset), context);
      await WidgetsBinding.instance.endOfFrame;
    }
    final object = _boundary.currentContext?.findRenderObject();
    if (object is! RenderRepaintBoundary) return null;
    final image = await object.toImage(pixelRatio: 3);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) return null;
    final file = await writeShareImage(await getTemporaryDirectory(), bytes.buffer.asUint8List(), DateTime.now());
    return file.path;
  }

  /// VC14: straight to WhatsApp, or Android's share sheet. Sending closes
  /// Make a card.
  Future<void> _send({String? package}) async {
    final l = L.of(context);
    setState(() => _busy = true);
    try {
      await _remember();
      final path = await _render();
      if (path == null || !mounted) return;
      final caption = l.vicharShareCaption(playShareLink('vichar_card'));
      final targets = ref.read(shareTargetsProvider);
      final sent = package != null && await targets.sendTo(package, text: caption, imagePath: path);
      if (!sent) await targets.shareSheet(text: caption, imagePath: path, subject: l.shareCardTitle);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// VC1: As text sends the words exactly as before (PRD 4.15).
  Future<void> _asText() async {
    final l = L.of(context);
    await ref
        .read(shareTargetsProvider)
        .shareSheet(text: vicharAsText(l, widget.vichar, l.localeName), subject: l.shareCardTitle);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final language = l.localeName;
    final now = ref.watch(clockProvider).now();
    final today = DateTime(now.year, now.month, now.day);
    final events = ref.watch(calendarEventsProvider).value ?? const [];
    final event = mainEventOn(events, today);
    final ns = ref.watch(nanakshahiCalendarProvider).value?.dateFor(today);
    final greetings = greetingsFor(event?.kind);
    final greeting = _greeting != null && greetings.contains(_greeting) ? _greeting! : greetings.first;
    final meaning = _meaning ?? _prefs.meaning(language);
    final look = lookFor(_style, event?.kind);
    final dates = HazriDates.of(context);
    final ikOnkar = ref.watch(ikOnkarProvider).value ?? '';
    final whatsApp = ref.watch(whatsAppPackageProvider).value;

    VicharPicture picture(CardLook look, CardSize size, {bool small = false}) => VicharPicture(
      look: look,
      size: size,
      kicker: l.vicharNative,
      line: widget.vichar.gurmukhi,
      meaningPa: widget.vichar.meaningPa,
      meaningEn: widget.vichar.meaningEn,
      meaning: small ? CardMeaning.none : meaning,
      source: l.vicharSource,
      footer: l.shareCardFooter,
      greeting: small ? '' : greetingText(l, greeting),
      greetingGurmukhi: language == 'pa',
      from: small || _from.text.trim().isEmpty ? '' : l.vicharFrom(_from.text.trim()),
      dateLine: !small && _dateLine && ns != null ? nanakshahiLine(ns, language) : null,
      eventName: event?.nameFor(language),
      qrData: playShareLink('vichar_card'),
      ikOnkar: ikOnkar,
    );

    final subtitle = [dates.dayMonth(today), if (ns != null) ns.label(language)].join(' · ');

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        child: PhoneWidth(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 8, HazriSize.gutter, 8),
                child: Row(
                  children: [
                    CardIconButton(
                      icon: HazriIconData.chevronLeft,
                      tooltip: l.actionBack,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l.vicharCardTitle, style: HazriText.display22.copyWith(color: c.ink)),
                          Text(subtitle, style: HazriText.caption.copyWith(color: c.muted)),
                        ],
                      ),
                    ),
                    HazriChip(label: l.vicharCardAsText, onTap: _busy ? null : _asText),
                  ],
                ),
              ),
              // The card as it will be sent (VC1), scaled to the stage.
              Expanded(
                flex: 5,
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: HazriSize.gutter),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: c.card2, borderRadius: BorderRadius.circular(18)),
                  child: Center(
                    child: FittedBox(
                      child: RepaintBoundary(key: _boundary, child: picture(look, _size)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: HazriSize.gutter),
                child: TabBar(
                  controller: _tabs,
                  labelColor: c.primary,
                  unselectedLabelColor: c.muted,
                  indicatorColor: c.primary,
                  dividerColor: c.rule,
                  labelStyle: HazriText.bodyStrong.copyWith(fontSize: 14),
                  tabs: [
                    Tab(text: l.vicharCardTabStyle),
                    Tab(text: l.vicharCardTabWords),
                    Tab(text: l.vicharCardTabSize),
                  ],
                ),
              ),
              Expanded(
                flex: 4,
                child: TabBarView(
                  controller: _tabs,
                  children: [
                    _StyleTab(
                      selected: _style,
                      ofDay: look,
                      ofDayLook: lookOfDay(event?.kind),
                      tile: (s) => picture(lookFor(s, event?.kind), CardSize.status, small: true),
                      onPick: (s) => setState(() => _style = s),
                    ),
                    _WordsTab(
                      greetings: greetings,
                      greeting: greeting,
                      onGreeting: (g) => setState(() => _greeting = g),
                      meaning: meaning,
                      onMeaning: (m) => setState(() => _meaning = m),
                      from: _from,
                      onFrom: () => setState(() {}),
                      dateLine: _dateLine,
                      onDateLine: (v) => setState(() => _dateLine = v),
                    ),
                    _SizeTab(selected: _size, onPick: (s) => setState(() => _size = s)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 8, HazriSize.gutter, 14),
                child: Row(
                  children: [
                    if (whatsApp != null) ...[
                      Expanded(
                        flex: 13,
                        child: PrimaryButton(
                          label: l.vicharCardWhatsApp,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StyleTab extends StatelessWidget {
  const _StyleTab({
    required this.selected,
    required this.ofDay,
    required this.ofDayLook,
    required this.tile,
    required this.onPick,
  });

  final CardStyle selected;
  final CardLook ofDay;
  final CardLook ofDayLook;
  final Widget Function(CardStyle) tile;
  final ValueChanged<CardStyle> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 12, HazriSize.gutter, 8),
      children: [
        Text(
          '${l.vicharStyleOfDay} · ${l.vicharStyleResolves(lookLabel(l, ofDayLook))}',
          style: HazriText.caption.copyWith(color: c.muted),
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: .62,
          children: [
            for (final s in CardStyle.values)
              Semantics(
                selected: s == selected,
                button: true,
                child: GestureDetector(
                  onTap: () => onPick(s),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: s == selected ? c.kesri : c.rule, width: s == selected ? 2.5 : 1),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: FittedBox(fit: BoxFit.cover, child: tile(s)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        styleLabel(l, s),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: HazriText.caption.copyWith(
                          fontWeight: s == selected ? FontWeight.w700 : FontWeight.w600,
                          color: s == selected ? c.kesriInk : c.ink2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Chips<T> extends StatelessWidget {
  const _Chips({required this.items, required this.selected, required this.label, required this.onPick});

  final List<T> items;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final i in items)
          ChoiceChip(
            label: Text(label(i)),
            selected: i == selected,
            onSelected: (_) => onPick(i),
            showCheckmark: false,
            selectedColor: c.primary,
            backgroundColor: c.card,
            labelStyle: HazriText.chip.copyWith(color: i == selected ? c.onPrimary : c.ink2),
            side: BorderSide(color: i == selected ? c.primary : c.rule),
          ),
      ],
    );
  }
}

class _WordsTab extends StatelessWidget {
  const _WordsTab({
    required this.greetings,
    required this.greeting,
    required this.onGreeting,
    required this.meaning,
    required this.onMeaning,
    required this.from,
    required this.onFrom,
    required this.dateLine,
    required this.onDateLine,
  });

  final List<CardGreeting> greetings;
  final CardGreeting greeting;
  final ValueChanged<CardGreeting> onGreeting;
  final CardMeaning meaning;
  final ValueChanged<CardMeaning> onMeaning;
  final TextEditingController from;
  final VoidCallback onFrom;
  final bool dateLine;
  final ValueChanged<bool> onDateLine;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    String meaningLabel(CardMeaning m) => switch (m) {
      CardMeaning.pa => l.vicharMeaningPunjabi,
      CardMeaning.en => l.vicharMeaningEnglish,
      CardMeaning.both => l.vicharMeaningBoth,
      CardMeaning.none => l.vicharMeaningNone,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 12, HazriSize.gutter, 8),
      children: [
        Eyebrow(l.vicharWordsGreeting, colour: c.muted),
        const SizedBox(height: 6),
        _Chips(items: greetings, selected: greeting, label: (g) => greetingLabel(l, g), onPick: onGreeting),
        const SizedBox(height: 12),
        Eyebrow(l.vicharWordsMeaning, colour: c.muted),
        const SizedBox(height: 6),
        _Chips(items: CardMeaning.values, selected: meaning, label: meaningLabel, onPick: onMeaning),
        const SizedBox(height: 12),
        Eyebrow(l.vicharWordsFrom, colour: c.muted),
        const SizedBox(height: 6),
        TextField(
          controller: from,
          maxLength: CardPrefs.fromMax,
          onChanged: (_) => onFrom(),
          style: HazriText.body.copyWith(color: c.ink),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            filled: true,
            fillColor: c.card,
            helperText: l.vicharWordsFromHint,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l.vicharWordsDateLine, style: HazriText.bodyStrong.copyWith(color: c.ink)),
          value: dateLine,
          onChanged: onDateLine,
        ),
      ],
    );
  }
}

class _SizeTab extends StatelessWidget {
  const _SizeTab({required this.selected, required this.onPick});

  final CardSize selected;
  final ValueChanged<CardSize> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    final rows = [
      (CardSize.status, l.vicharSizeStatus, '9 : 16', l.vicharSizeStatusHint),
      (CardSize.post, l.vicharSizePost, '4 : 5', l.vicharSizePostHint),
      (CardSize.square, l.vicharSizeSquare, '1 : 1', l.vicharSizeSquareHint),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 12, HazriSize.gutter, 8),
      children: [
        for (final (size, name, ratio, hint) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HazriCard(
              onTap: () => onPick(size),
              border: size == selected ? Border.all(color: c.kesri, width: 2) : null,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    height: 34,
                    child: Center(
                      child: Container(
                        width: 30 * VicharPicture.width / size.height,
                        height: 30,
                        decoration: BoxDecoration(
                          border: Border.all(color: size == selected ? c.kesri : c.muted, width: 2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            text: '$name ',
                            style: HazriText.bodyStrong.copyWith(color: c.ink),
                            children: [
                              TextSpan(
                                text: ratio,
                                style: TextStyle(color: c.muted),
                              ),
                            ],
                          ),
                        ),
                        Text(hint, style: HazriText.caption.copyWith(color: c.muted)),
                      ],
                    ),
                  ),
                  if (size == selected) AppIcon(HazriIconData.check, size: 20, color: c.kesri),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
