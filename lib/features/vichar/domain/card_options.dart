import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/db/content_db.dart';
import '../../../core/l10n/gen/app_localizations.dart';
import '../../../core/time/nanakshahi.dart';

/// The rules of the ਅੱਜ ਦਾ ਵਿਚਾਰ card, `16-sharing.md` VC3-VC12, kept free of
/// widgets so a test can hold each one.

/// VC3: the seven styles a person picks from.
enum CardStyle { ofDay, folio, dawn, night, phulkari, bold, photo }

/// What a card is drawn in: the seven, less Of the day, plus the two looks
/// only Of the day reaches (VC4).
enum CardLook { folio, dawn, night, phulkari, bold, photo, remembrance, prakash }

/// VC10.
enum CardSize {
  status(640),
  post(450),
  square(360);

  const CardSize(this.height);

  /// The height at the card's 360-point width; 3x is the picture.
  final double height;
}

/// VC9.
enum CardMeaning { pa, en, both, none }

/// VC7: the fixed list of greetings. Nobody types one.
enum CardGreeting { none, morning, fateh, shaheedi, purab }

/// VC5: the date's main event, or null. Supplementary rows are left out; the
/// order is prakash, gurgaddi, shaheedi, joti-jot, then any other kind, then id.
CalendarEventRow? mainEventOn(Iterable<CalendarEventRow> events, DateTime date) {
  final key =
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  const rank = {'prakash': 0, 'gurgaddi': 1, 'shaheedi': 2, 'joti-jot': 3};
  final day = events.where((e) => e.date == key && !e.supplementary).toList()
    ..sort((a, b) {
      final r = (rank[a.kind] ?? 4).compareTo(rank[b.kind] ?? 4);
      return r != 0 ? r : a.id.compareTo(b.id);
    });
  return day.firstOrNull;
}

/// VC4: what Of the day is on a day whose main event is of [kind].
CardLook lookOfDay(String? kind) => switch (kind) {
  'shaheedi' || 'joti-jot' => CardLook.remembrance,
  'prakash' || 'gurgaddi' => CardLook.prakash,
  _ => CardLook.dawn,
};

CardLook lookFor(CardStyle style, String? kind) => switch (style) {
  CardStyle.ofDay => lookOfDay(kind),
  CardStyle.folio => CardLook.folio,
  CardStyle.dawn => CardLook.dawn,
  CardStyle.night => CardLook.night,
  CardStyle.phulkari => CardLook.phulkari,
  CardStyle.bold => CardLook.bold,
  CardStyle.photo => CardLook.photo,
};

/// VC7: the choices for a day, the default first. A remembrance day never
/// offers one that celebrates.
List<CardGreeting> greetingsFor(String? kind) => switch (kind) {
  'shaheedi' => const [CardGreeting.shaheedi, CardGreeting.none, CardGreeting.fateh],
  'joti-jot' => const [CardGreeting.none, CardGreeting.fateh],
  'prakash' || 'gurgaddi' => const [CardGreeting.purab, CardGreeting.none, CardGreeting.fateh],
  _ => const [CardGreeting.none, CardGreeting.morning, CardGreeting.fateh],
};

/// VC9: Punjabi for pa and hi (no reviewed Hindi meaning exists), English
/// for en.
CardMeaning defaultMeaning(String language) => language == 'en' ? CardMeaning.en : CardMeaning.pa;

String greetingText(L l, CardGreeting g) => switch (g) {
  CardGreeting.none => '',
  CardGreeting.morning => l.vicharGreetMorning,
  CardGreeting.fateh => l.vicharGreetFateh,
  CardGreeting.shaheedi => l.vicharGreetShaheedi,
  CardGreeting.purab => l.vicharGreetPurab,
};

String greetingLabel(L l, CardGreeting g) => g == CardGreeting.none ? l.vicharGreetNone : greetingText(l, g);

String styleLabel(L l, CardStyle s) => switch (s) {
  CardStyle.ofDay => l.vicharStyleOfDay,
  CardStyle.folio => l.vicharStyleFolio,
  CardStyle.dawn => l.vicharStyleDawn,
  CardStyle.night => l.vicharStyleNight,
  CardStyle.phulkari => l.vicharStylePhulkari,
  CardStyle.bold => l.vicharStyleBold,
  CardStyle.photo => l.vicharStylePhoto,
};

String lookLabel(L l, CardLook look) => switch (look) {
  CardLook.remembrance => l.vicharStyleRemembrance,
  CardLook.prakash => l.vicharStylePrakash,
  CardLook.folio => l.vicharStyleFolio,
  CardLook.dawn => l.vicharStyleDawn,
  CardLook.night => l.vicharStyleNight,
  CardLook.phulkari => l.vicharStylePhulkari,
  CardLook.bold => l.vicharStyleBold,
  CardLook.photo => l.vicharStylePhoto,
};

const _gurmukhiDigits = ['੦', '੧', '੨', '੩', '੪', '੫', '੬', '੭', '੮', '੯'];

String gurmukhiNumber(int n) => n.toString().split('').map((d) => _gurmukhiDigits[int.parse(d)]).join();

/// VC6: "੧੭ ਮੱਘਰ ੫੫੮" in Punjabi, "17 Maghar 558" in English, the month in
/// Devanagari in Hindi.
String nanakshahiLine(NanakshahiDate d, String language) => language == 'pa'
    ? '${gurmukhiNumber(d.day)} ${d.monthPa} ${gurmukhiNumber(d.year)}'
    : '${d.day} ${d.monthName(language)} ${d.year}';

/// VC12: what is remembered (ARCHITECTURE §3.8). The greeting is not: it
/// belongs to the day.
class CardPrefs {
  CardPrefs(this._prefs);

  final SharedPreferences _prefs;

  static const styleKey = 'vichar_card_style';
  static const sizeKey = 'vichar_card_size';
  static const meaningKey = 'vichar_card_meaning';
  static const dateLineKey = 'vichar_card_date_line';
  static const fromKey = 'vichar_card_from';

  /// VC8: From holds at most this many characters.
  static const fromMax = 30;

  static const _styleNames = {
    CardStyle.ofDay: 'of_day',
    CardStyle.folio: 'folio',
    CardStyle.dawn: 'dawn',
    CardStyle.night: 'night',
    CardStyle.phulkari: 'phulkari',
    CardStyle.bold: 'bold',
    CardStyle.photo: 'photo',
  };

  CardStyle get style {
    final v = _prefs.getString(styleKey);
    return _styleNames.entries.where((e) => e.value == v).firstOrNull?.key ?? CardStyle.ofDay;
  }

  CardSize get size => CardSize.values.where((s) => s.name == _prefs.getString(sizeKey)).firstOrNull ?? CardSize.status;

  CardMeaning meaning(String language) =>
      CardMeaning.values.where((m) => m.name == _prefs.getString(meaningKey)).firstOrNull ?? defaultMeaning(language);

  bool get dateLine => _prefs.getBool(dateLineKey) ?? true;

  String get from => _prefs.getString(fromKey) ?? '';

  Future<void> save({
    required CardStyle style,
    required CardSize size,
    required CardMeaning meaning,
    required bool dateLine,
    required String from,
  }) async {
    await _prefs.setString(styleKey, _styleNames[style]!);
    await _prefs.setString(sizeKey, size.name);
    await _prefs.setString(meaningKey, meaning.name);
    await _prefs.setBool(dateLineKey, dateLine);
    final name = from.trim();
    if (name.isEmpty) {
      await _prefs.remove(fromKey);
    } else {
      await _prefs.setString(fromKey, name.length > fromMax ? name.substring(0, fromMax) : name);
    }
  }
}
