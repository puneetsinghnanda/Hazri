import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/content_db.dart';
import '../../../core/db/content_repository.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/theme/hazri_colors.dart';
import '../../../core/theme/hazri_text.dart';
import '../../../core/theme/icon_data.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/surfaces.dart';
import '../data/typed_city.dart';
import '../domain/city_choice.dart';
import '../domain/validators.dart';
import 'profile_icons.dart';

/// The offline city picker of Profile Setup and Edit profile
/// (`01-accounts.md` §5.2, `03-first-run.md` CY1). It opens on the 92 and
/// searches every city of 15,000 people or more; the list ships with the
/// app, so this works in airplane mode. A city it does not hold is typed by
/// hand and placed at the phone's time zone. Returns the choice, or null
/// when closed.
Future<CityChoice?> showCityPickerSheet(BuildContext context, {CityChoice? selected}) =>
    showModalBottomSheet<CityChoice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CityPickerSheet(selected: selected),
    );

/// A city's name in the reader's language.
String cityName(CityRow c, String lang) => switch (lang) {
      'pa' => c.namePa.isNotEmpty ? c.namePa : c.nameEn,
      'hi' => c.nameHi.isNotEmpty ? c.nameHi : c.nameEn,
      _ => c.nameEn,
    };

/// A chosen city in words: the name typed by hand, else the list's in the
/// reader's language; null while it is read or for no choice.
String? cityChoiceLabel(WidgetRef ref, CityChoice? c, String lang) {
  if (c == null) return null;
  final typed = c.typedName?.trim();
  if (c.typed && typed != null && typed.isNotEmpty) return typed;
  final row = ref.watch(cityRowProvider(c.id)).value;
  return row == null ? null : cityName(row, lang);
}

/// Somebody else's city on a board or a list: the typed name if it came
/// with one, else the list's; empty with none.
String cityLabel(WidgetRef ref, String? cityId, String lang, {String? typed}) =>
    cityId == null ? '' : cityChoiceLabel(ref, CityChoice(cityId, typed), lang) ?? '';

class _CityPickerSheet extends ConsumerStatefulWidget {
  const _CityPickerSheet({this.selected});

  final CityChoice? selected;

  @override
  ConsumerState<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends ConsumerState<_CityPickerSheet> {
  final _search = TextEditingController();
  final _typed = TextEditingController();
  Future<List<CityRow>>? _found;
  String _query = '';
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    final s = widget.selected;
    if (s != null && s.typed) {
      _typing = true;
      _typed.text = s.typedName ?? '';
    }
  }

  @override
  void dispose() {
    _search.dispose();
    _typed.dispose();
    super.dispose();
  }

  void _onSearch(String text) {
    final q = text.trim();
    if (q == _query) return;
    setState(() {
      _query = q;
      _found = q.isEmpty ? null : ref.read(contentRepositoryProvider).searchCities(q);
    });
  }

  void _startTyping() => setState(() {
        _typing = true;
        if (_typed.text.isEmpty) _typed.text = _search.text.trim();
      });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l = L.of(context);
    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 12, HazriSize.gutter, 8),
            child: Column(
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: c.rule, borderRadius: BorderRadius.circular(2)),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _typing ? l.cityTypedTitle : l.cityPickerTitle,
                        style: HazriText.display22.copyWith(color: c.ink),
                      ),
                    ),
                    CardIconButton(
                      icon: HazriIconData.close,
                      tooltip: l.actionClose,
                      background: c.card2,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(child: _typing ? _typingPane(context, scrollController) : _listPane(context, scrollController)),
        ],
      ),
    );
  }

  Widget _listPane(BuildContext context, ScrollController scrollController) {
    final c = context.colors;
    final l = L.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final core = ref.watch(citiesProvider).value ?? const <CityRow>[];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(HazriSize.gutter, 4, HazriSize.gutter, 8),
          child: TextField(
            controller: _search,
            onChanged: _onSearch,
            style: HazriText.body.copyWith(color: c.ink),
            decoration: InputDecoration(
              hintText: l.cityPickerSearch,
              hintStyle: HazriText.body.copyWith(color: c.muted),
              filled: true,
              fillColor: c.card2,
              prefixIcon: Padding(
                padding: const EdgeInsets.all(12),
                child: AppIcon(ProfileIcons.search, size: 20, color: c.muted),
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(HazriRadius.button),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: FutureBuilder<List<CityRow>>(
            future: _found,
            builder: (context, snap) {
              final cities = _query.isEmpty ? core : (snap.data ?? const <CityRow>[]);
              final waiting = _query.isNotEmpty && snap.connectionState != ConnectionState.done;
              if (cities.isEmpty && !waiting) {
                return ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(HazriSize.gutter),
                  children: [
                    Text(
                      l.cityPickerNoResults,
                      textAlign: TextAlign.center,
                      style: HazriText.body.copyWith(color: c.muted),
                    ),
                  ],
                );
              }
              return ListView.builder(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: HazriSize.gutter),
                itemCount: cities.length,
                itemBuilder: (context, i) {
                  final city = cities[i];
                  final isSelected = city.id == widget.selected?.id;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      cityName(city, lang),
                      style: HazriText.body.copyWith(
                        color: c.ink,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                      ),
                    ),
                    subtitle: Text(city.countryCode, style: HazriText.caption.copyWith(color: c.muted)),
                    trailing: isSelected ? AppIcon(HazriIconData.check, size: 20, color: c.sage) : null,
                    onTap: () => Navigator.of(context).pop(CityChoice(city.id)),
                  );
                },
              );
            },
          ),
        ),
        // CT3: always in view under the list, where "choose the nearest"
        // used to be.
        Padding(
          padding: EdgeInsets.fromLTRB(
            HazriSize.gutter,
            4,
            HazriSize.gutter,
            8 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: _TypeItButton(onPressed: _startTyping),
        ),
      ],
    );
  }

  Widget _typingPane(BuildContext context, ScrollController scrollController) {
    final c = context.colors;
    final l = L.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final place = ref.watch(typedCityPlaceProvider).value;
    final valid = validateCityName(_typed.text) == null;
    return ListView(
      controller: scrollController,
      padding: EdgeInsets.fromLTRB(
        HazriSize.gutter,
        8,
        HazriSize.gutter,
        16 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      children: [
        TextField(
          key: const ValueKey('typed-city'),
          controller: _typed,
          autofocus: true,
          maxLength: 60,
          textCapitalization: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
          style: HazriText.body.copyWith(color: c.ink),
          decoration: InputDecoration(labelText: l.cityTypedField),
        ),
        const SizedBox(height: 6),
        if (place != null)
          Text(
            l.cityTypedNote(cityName(place, lang)),
            style: HazriText.bodySmall.copyWith(color: c.ink2, height: 1.4),
          ),
        const SizedBox(height: 18),
        FilledButton(
          onPressed: !valid || place == null
              ? null
              : () => Navigator.of(context).pop(CityChoice(place.id, normalizeName(_typed.text))),
          child: Text(l.cityTypedUse),
        ),
      ],
    );
  }
}

class _TypeItButton extends StatelessWidget {
  const _TypeItButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextButton.icon(
      key: const ValueKey('type-city'),
      onPressed: onPressed,
      icon: AppIcon(HazriIconData.pin, size: 18, color: c.primary),
      label: Text(L.of(context).cityPickerTypeIt, textAlign: TextAlign.center),
    );
  }
}
