import 'package:flutter/foundation.dart';

/// The quiz competition as the phone holds it (24-quiz-competition.md,
/// ARCHITECTURE §6.7a). Days are IST `YYYY-MM-DD`.
enum CompPhase { upcoming, promo, live, results, past }

/// Words the admin typed in three languages; English when one is missing.
@immutable
class CompTexts {
  const CompTexts({this.en = '', this.pa = '', this.hi = ''});

  final String en;
  final String pa;
  final String hi;

  String of(String language) {
    final v = switch (language) {
      'pa' => pa,
      'hi' => hi,
      _ => en,
    };
    return v.isNotEmpty ? v : en;
  }

  bool get isEmpty => en.isEmpty && pa.isEmpty && hi.isEmpty;

  factory CompTexts.fromJson(Object? j) {
    if (j is! Map) return const CompTexts();
    String s(String k) => (j[k] as String?) ?? '';
    return CompTexts(en: s('en'), pa: s('pa'), hi: s('hi'));
  }

  Map<String, Object?> toJson() => {'en': en, 'pa': pa, 'hi': hi};
}

@immutable
class CompRound {
  const CompRound({required this.n, required this.day, required this.title, this.reminder});

  final int n;
  final String day;
  final CompTexts title;
  final CompTexts? reminder;

  factory CompRound.fromJson(Map<String, Object?> j) => CompRound(
    n: (j['n'] as num).toInt(),
    day: j['day'] as String,
    title: CompTexts.fromJson(j['title']),
    reminder: j['reminder'] == null ? null : CompTexts.fromJson(j['reminder']),
  );
}

/// How one round went for me.
@immutable
class CompMyRound {
  const CompMyRound({required this.points, required this.timeMs, required this.done});

  final int points;
  final int timeMs;
  final bool done;
}

@immutable
class CompMe {
  const CompMe({required this.points, required this.timeMs, this.place, this.rounds = const {}, this.ranked = true});

  /// False without a profile (QC4a): the rounds count, but on no board, and
  /// [place] is where the points would stand.
  final bool ranked;
  final int points;
  final int timeMs;

  /// Overall, null before the first round played.
  final int? place;
  final Map<int, CompMyRound> rounds;

  int get played => rounds.length;

  factory CompMe.fromJson(Map<String, Object?> j) => CompMe(
    points: (j['points'] as num?)?.toInt() ?? 0,
    timeMs: (j['timeMs'] as num?)?.toInt() ?? 0,
    place: (j['place'] as num?)?.toInt(),
    ranked: j['ranked'] != false,
    rounds: {
      for (final e in ((j['rounds'] as Map?) ?? const {}).entries)
        if (e.value is Map)
          int.parse(e.key as String): CompMyRound(
            points: ((e.value as Map)['points'] as num?)?.toInt() ?? 0,
            timeMs: ((e.value as Map)['timeMs'] as num?)?.toInt() ?? 0,
            done: (e.value as Map)['done'] == true,
          ),
    },
  );
}

@immutable
class Competition {
  const Competition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.prizes,
    required this.promoFromDay,
    required this.resultsUntilDay,
    required this.rounds,
    required this.reminderMorning,
    this.reminderLastCall,
    this.test = false,
    this.seconds = 30,
    this.questions = 5,
    this.players = 0,
  });

  final String id;
  final CompTexts title;
  final CompTexts subtitle;
  final CompTexts prizes;
  final String promoFromDay;
  final String resultsUntilDay;
  final List<CompRound> rounds;

  /// "HH:MM" on the phone's clock (QC18).
  final String reminderMorning;
  final String? reminderLastCall;
  final bool test;
  final int seconds;
  final int questions;
  final int players;

  String get firstDay => rounds.isEmpty ? '' : rounds.first.day;
  String get lastDay => rounds.isEmpty ? '' : rounds.last.day;

  /// QC12: the day after the last round.
  String get answersDay => lastDay.isEmpty ? '' : addIstDays(lastDay, 1);

  /// QC2, the server's rule, so a kept copy moves on with the days.
  CompPhase phaseOn(String today) {
    if (rounds.isEmpty) return CompPhase.upcoming;
    if (today.compareTo(resultsUntilDay) > 0) return CompPhase.past;
    if (today.compareTo(lastDay) > 0) return CompPhase.results;
    if (today.compareTo(firstDay) >= 0) return CompPhase.live;
    if (today.compareTo(promoFromDay) >= 0) return CompPhase.promo;
    return CompPhase.upcoming;
  }

  CompRound? roundOn(String day) {
    for (final r in rounds) {
      if (r.day == day) return r;
    }
    return null;
  }

  factory Competition.fromJson(Map<String, Object?> j) => Competition(
    id: j['id'] as String,
    title: CompTexts.fromJson(j['title']),
    subtitle: CompTexts.fromJson(j['subtitle']),
    prizes: CompTexts.fromJson(j['prizes']),
    promoFromDay: (j['promoFromDay'] as String?) ?? '',
    resultsUntilDay: (j['resultsUntilDay'] as String?) ?? '',
    rounds: [
      for (final r in (j['rounds'] as List? ?? const []))
        if (r is Map<String, Object?>) CompRound.fromJson(r),
    ],
    reminderMorning: (j['reminderMorning'] as String?) ?? '07:00',
    reminderLastCall: j['reminderLastCall'] as String?,
    test: j['status'] == 'TEST',
    seconds: (j['seconds'] as num?)?.toInt() ?? 30,
    questions: (j['questions'] as num?)?.toInt() ?? 5,
    players: (j['players'] as num?)?.toInt() ?? 0,
  );
}

/// One question as it is sent while a round is played: never its answer (QC3).
@immutable
class CompQuestion {
  const CompQuestion({required this.index, required this.total, required this.q, required this.options, required this.secondsLeft});

  final int index;
  final int total;
  final String q;
  final List<String> options;
  final int secondsLeft;

  factory CompQuestion.fromJson(Map<String, Object?> j) => CompQuestion(
    index: (j['index'] as num).toInt(),
    total: (j['total'] as num?)?.toInt() ?? 5,
    q: j['q'] as String,
    options: [for (final o in (j['options'] as List)) o as String],
    secondsLeft: (j['secondsLeft'] as num?)?.toInt() ?? 30,
  );
}

@immutable
class CompRoundResult {
  const CompRoundResult({
    required this.points,
    required this.timeMs,
    required this.answered,
    required this.place,
    required this.overallPoints,
    required this.overallPlace,
    this.ranked = true,
  });

  /// False without a profile (QC4a): the places are where it would stand.
  final bool ranked;
  final int points;
  final int timeMs;
  final int answered;

  /// Null when the server could not count it (2026-12-12): the points stand.
  final int? place;
  final int overallPoints;
  final int? overallPlace;

  factory CompRoundResult.fromJson(Map<String, Object?> j) => CompRoundResult(
    points: (j['points'] as num).toInt(),
    timeMs: (j['timeMs'] as num).toInt(),
    answered: (j['answered'] as num?)?.toInt() ?? 5,
    place: (j['place'] as num?)?.toInt(),
    overallPoints: (j['overallPoints'] as num?)?.toInt() ?? 0,
    overallPlace: (j['overallPlace'] as num?)?.toInt(),
    ranked: j['ranked'] != false,
  );
}

/// The answer to a start or an answer: the next question, or the result.
@immutable
class CompStep {
  const CompStep({this.question, this.result});

  final CompQuestion? question;
  final CompRoundResult? result;

  factory CompStep.fromJson(Map<String, Object?> j) => CompStep(
    question: j['question'] is Map<String, Object?> ? CompQuestion.fromJson(j['question'] as Map<String, Object?>) : null,
    result: j['result'] is Map<String, Object?> ? CompRoundResult.fromJson(j['result'] as Map<String, Object?>) : null,
  );
}

@immutable
class CompBoardRow {
  const CompBoardRow({
    required this.place,
    required this.name,
    this.cityId,
    this.cityName,
    required this.points,
    required this.timeMs,
    this.you = false,
  });

  final int place;
  final String name;
  final String? cityId;
  final String? cityName;
  final int points;
  final int timeMs;
  final bool you;

  factory CompBoardRow.fromJson(Map<String, Object?> j) => CompBoardRow(
    place: (j['place'] as num).toInt(),
    name: (j['name'] as String?) ?? '',
    cityId: j['cityId'] as String?,
    cityName: j['cityName'] as String?,
    points: (j['points'] as num).toInt(),
    timeMs: (j['timeMs'] as num).toInt(),
    you: j['you'] == true,
  );
}

@immutable
class CompBoard {
  const CompBoard({required this.played, required this.rows, this.me, this.above, this.below});

  final int played;
  final List<CompBoardRow> rows;
  final CompBoardRow? me;
  final CompBoardRow? above;
  final CompBoardRow? below;

  /// QC10: when the one above has the same points, the seconds that would
  /// have put me in their place.
  int? get secondsToPass {
    final a = above;
    final m = me;
    if (a == null || m == null || a.points != m.points) return null;
    final s = ((m.timeMs - a.timeMs) / 1000).ceil();
    return s > 0 ? s : null;
  }

  factory CompBoard.fromJson(Map<String, Object?> j) {
    CompBoardRow? row(String k) => j[k] is Map<String, Object?> ? CompBoardRow.fromJson(j[k] as Map<String, Object?>) : null;
    return CompBoard(
      played: (j['played'] as num?)?.toInt() ?? 0,
      rows: [
        for (final r in (j['rows'] as List? ?? const []))
          if (r is Map<String, Object?>) CompBoardRow.fromJson(r),
      ],
      me: row('me'),
      above: row('above'),
      below: row('below'),
    );
  }
}

@immutable
class CompAnswer {
  const CompAnswer({required this.q, required this.options, required this.answer, required this.explanation, this.mine});

  final String q;
  final List<String> options;
  final String answer;
  final String explanation;
  final String? mine;

  factory CompAnswer.fromJson(Map<String, Object?> j) => CompAnswer(
    q: j['q'] as String,
    options: [for (final o in (j['options'] as List)) o as String],
    answer: j['answer'] as String,
    explanation: (j['explanation'] as String?) ?? '',
    mine: j['mine'] as String?,
  );
}

@immutable
class CompAnswerRound {
  const CompAnswerRound({required this.n, required this.day, required this.title, required this.questions});

  final int n;
  final String day;
  final CompTexts title;
  final List<CompAnswer> questions;

  factory CompAnswerRound.fromJson(Map<String, Object?> j) => CompAnswerRound(
    n: (j['n'] as num).toInt(),
    day: j['day'] as String,
    title: CompTexts.fromJson(j['title']),
    questions: [
      for (final q in (j['questions'] as List? ?? const []))
        if (q is Map<String, Object?>) CompAnswer.fromJson(q),
    ],
  );
}

// ---------------------------------------------------------------- IST days

const _ist = Duration(hours: 5, minutes: 30);

/// The IST day of an instant, `YYYY-MM-DD` (QC2).
String istDayOf(DateTime at) {
  final t = at.toUtc().add(_ist);
  return '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
}

String addIstDays(String day, int n) {
  final p = day.split('-').map(int.parse).toList();
  final d = DateTime.utc(p[0], p[1], p[2] + n);
  return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// The instant an IST day starts.
DateTime istDayStart(String day) {
  final p = day.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]).subtract(_ist);
}

/// The calendar date of an IST day, for the phone's own reminders and labels.
DateTime dateOfDay(String day) {
  final p = day.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// `1m 52s`, or `52s` under a minute.
String formatCompTime(int ms) {
  final s = (ms / 1000).round();
  final m = s ~/ 60;
  return m == 0 ? '${s}s' : '${m}m ${(s % 60).toString().padLeft(2, '0')}s';
}

/// What the morning reminder of a round day should say, and when (QC18).
@immutable
class CompReminder {
  const CompReminder({required this.round, required this.at, required this.lastCall, this.missed, this.left = 0});

  final CompRound round;
  final DateTime at;
  final bool lastCall;

  /// QC18a: the round before this one, when the reader played an earlier
  /// round but not that one; the morning then says so.
  final int? missed;

  /// Rounds still to play from this one on, this one included.
  final int left;
}

/// The reminders from [now] on: each round day at the morning time, and
/// at the last call when that round is not yet played.
List<CompReminder> compRemindersFrom(Competition c, DateTime now, Set<int> played) {
  DateTime at(String day, String hhmm) {
    final d = dateOfDay(day);
    final p = hhmm.split(':').map(int.parse).toList();
    return DateTime(d.year, d.month, d.day, p[0], p[1]);
  }

  final out = <CompReminder>[];
  for (final r in c.rounds) {
    final morning = at(r.day, c.reminderMorning);
    final missed = r.n > 1 && !played.contains(r.n - 1) && played.any((k) => k < r.n - 1) ? r.n - 1 : null;
    final left = c.rounds.where((o) => o.n >= r.n).length;
    if (morning.isAfter(now)) {
      out.add(CompReminder(round: r, at: morning, lastCall: false, missed: missed, left: left));
    }
    final lc = c.reminderLastCall;
    if (lc != null && lc.isNotEmpty && !played.contains(r.n)) {
      final last = at(r.day, lc);
      if (last.isAfter(now)) out.add(CompReminder(round: r, at: last, lastCall: true));
    }
  }
  return out;
}
