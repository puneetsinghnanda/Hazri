import 'package:flutter/foundation.dart';

/// What kind of thing an entry is: the eyebrow above every card. Four of
/// them are also the topics the chips filter by ([topics]); `article` is a
/// kind only, kept for an entry that names no topic.
enum EntryKind {
  article,
  gurdwara,
  guru,
  bani,
  day;

  /// The chips, in order. Sikh days comes first and lists every entry,
  /// because every story page is a day in the calendar (owner, 2026-10-19).
  static const topics = [day, gurdwara, guru, bani];

  static EntryKind parse(String? v) => EntryKind.values.firstWhere(
        (k) => k.name == v,
        orElse: () => EntryKind.article,
      );
}

/// How an article is laid out (owner, 2026-10-19; docs/vichar-content.md):
/// a Gurpurab as a calendar card, a place as a photo-led page, a day of
/// history as a timeline. `plain` is the reader for anything else.
enum EntryLayout {
  plain,
  calendar,
  photo,
  timeline;

  static EntryLayout parse(String? v) => EntryLayout.values.firstWhere(
        (k) => k.name == v,
        orElse: () => EntryLayout.plain,
      );
}

/// One thing to read or look up.
///
/// **Nothing in here is written in Dart.** The body of every entry comes from
/// the server, which is the same rule the banis follow for the same reason:
/// what the app says about Gurdwaras, the Guru Sahibans, the banis and the
/// Sikh days is written and reviewed by people, corrected in one place, and
/// never generated. An app with no entries shows none.
@immutable
class LibraryEntry {
  const LibraryEntry({
    required this.id,
    required this.kind,
    required this.title,
    this.summary = '',
    this.body = '',
    this.minutes = 0,
    this.facts = const {},
    this.place = '',
    this.tags = const {},
    this.dates = const [],
    this.layout = EntryLayout.plain,
    this.label = '',
    this.image,
    this.imageCaption = '',
    this.quiz = const [],
    this.quizTopic = '',
  });

  final String id;
  final EntryKind kind;
  final String title;
  final String summary;

  /// Paragraphs, split on blank lines when shown.
  final String body;

  /// Reading time, as the source states it. Not computed here: a word count
  /// is a poor guess in Gurmukhi and a worse one in a mixed script.
  final int minutes;

  /// The labelled rows on design 45 — Where, Marks, Open, Langar. An ordered
  /// map so the source decides what appears and in what order, rather than
  /// this class deciding for it.
  final Map<String, String> facts;

  /// A city or region, shown under the title of a place.
  final String place;

  /// The topics it is listed under. Empty means its [kind] alone.
  final Set<EntryKind> tags;

  /// The calendar days it tells the story of, YYYY-MM-DD, earliest first.
  final List<String> dates;

  final EntryLayout layout;

  /// The kind of day in words ("Prakash Purab"), as the source writes it.
  final String label;

  /// A Wikimedia Commons photo. Not loaded by the app: Wikimedia is not on
  /// PRD §8's list of places the app may reach, so the photo-led layout draws
  /// its own picture and names the place with [imageCaption].
  final String? image;
  final String imageCaption;

  /// The story's questions, written from its own text
  /// (docs/vichar-content.md Questions); the article shows one a day.
  final List<StoryQuestion> quiz;

  /// The Gurmat Quiz topic the question's Play the quiz opens; empty for none.
  final String quizTopic;

  /// The day's question: the same all day, the next one tomorrow, so a
  /// reader who comes back meets another (owner, 2026-12-02).
  StoryQuestion? questionOn(DateTime day) {
    if (quiz.isEmpty) return null;
    final days = DateTime.utc(day.year, day.month, day.day).difference(DateTime.utc(1970)).inDays;
    return quiz[days % quiz.length];
  }

  /// The body as paragraphs; one that starts "## " is a heading.
  List<String> get paragraphs => body
      .split(RegExp(r'\n\s*\n'))
      .map((p) => p.trim())
      .where((p) => p.isNotEmpty)
      .toList();

  /// Whether the chip for [topic] lists this entry. Sikh days lists them all.
  bool listedUnder(EntryKind topic) =>
      topic == EntryKind.day || tags.contains(topic) || kind == topic;

  /// The first of [dates] on or after [today] (YYYY-MM-DD), or null when they
  /// are all past or there are none.
  String? nextDate(String today) =>
      dates.where((d) => d.compareTo(today) >= 0).firstOrNull;

  /// Whether this entry matches what somebody typed.
  ///
  /// Deliberately plain: title, summary and place, case-folded, substring.
  /// There is no ranking because there are not enough entries for ranking to
  /// beat "it is in there somewhere".
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        summary.toLowerCase().contains(q) ||
        place.toLowerCase().contains(q);
  }

  /// One entry as `GET /api/v1/vichar/entries` returns it: `facts` is an
  /// ordered list of `{label, value}`, so the source decides the order.
  static LibraryEntry? fromJson(Map<String, Object?> data) {
    final id = data['id'] as String?;
    final title = (data['title'] as String?)?.trim();
    if (id == null || title == null || title.isEmpty) return null;
    final facts = <String, String>{};
    final raw = data['facts'];
    if (raw is List) {
      for (final f in raw) {
        if (f is Map && f['label'] is String && f['value'] is String) {
          facts[f['label'] as String] = f['value'] as String;
        }
      }
    }
    return LibraryEntry(
      id: id,
      kind: EntryKind.parse(data['kind'] as String?),
      title: title,
      summary: (data['summary'] as String?) ?? '',
      body: (data['body'] as String?) ?? '',
      minutes: ((data['minutes'] as num?) ?? 0).toInt(),
      place: (data['place'] as String?) ?? '',
      facts: facts,
      tags: {
        if (data['tags'] case final List<Object?> raw)
          for (final t in raw)
            if (t is String && EntryKind.topics.any((k) => k.name == t))
              EntryKind.parse(t),
      },
      dates: [
        if (data['dates'] case final List<Object?> raw)
          for (final d in raw)
            if (d is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(d)) d,
      ]..sort(),
      layout: EntryLayout.parse(data['layout'] as String?),
      label: (data['label'] as String?) ?? '',
      image: data['image'] as String?,
      imageCaption: (data['imageCaption'] as String?) ?? '',
      quiz: [
        if (data['quiz'] case final List<Object?> raw)
          for (final q in raw)
            if (StoryQuestion.fromJson(q) case final StoryQuestion question) question,
      ],
      quizTopic: (data['quizTopic'] as String?) ?? '',
    );
  }


  @override
  bool operator ==(Object other) => other is LibraryEntry && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// One of a story's questions: four options, the right one, and the line
/// that says why (docs/vichar-content.md Questions).
class StoryQuestion {
  const StoryQuestion({required this.question, required this.options, required this.answer, required this.why});

  final String question;
  final List<String> options;
  final int answer;
  final String why;

  /// Null unless whole: a question, four options, the right one among them.
  static StoryQuestion? fromJson(Object? data) {
    if (data is! Map) return null;
    final q = data['question'];
    final o = data['options'];
    final a = data['answer'];
    final w = data['why'];
    if (q is! String || o is! List || o.length != 4 || o.any((x) => x is! String) || a is! int || a < 0 || a > 3) {
      return null;
    }
    return StoryQuestion(question: q, options: o.cast<String>(), answer: a, why: w is String ? w : '');
  }
}
