// The Statistics page's arithmetic (11-admin 4.9), as pure functions over
// rows already read, so the unit tests need no Firestore. Days are IST.
import { addDays, dayIst } from '../time';

export interface Count {
  key: string;
  count: number;
}

/** The last `n` IST days ending at `today`, oldest first. */
export function lastDays(today: string, n: number): string[] {
  return Array.from({ length: n }, (_, i) => addDays(today, i - n + 1));
}

/** `YYYY-MM` of each of the last `n` months ending with `today`'s, oldest first. */
export function lastMonths(today: string, n: number): string[] {
  const [y, m] = today.split('-').map(Number);
  return Array.from({ length: n }, (_, i) => {
    const k = y * 12 + (m - 1) - (n - 1 - i);
    return `${Math.floor(k / 12)}-${String((k % 12) + 1).padStart(2, '0')}`;
  });
}

/** The Monday on or before an IST day: the start of its week on the cohort table. */
export function weekStartOf(day: string): string {
  const dow = new Date(`${day}T00:00:00Z`).getUTCDay(); // 0 Sunday
  return addDays(day, -((dow + 6) % 7));
}

/** Counts by key, most first, ties by key. */
export function tally(keys: Iterable<string>, limit = Infinity): Count[] {
  const m = new Map<string, number>();
  for (const k of keys) m.set(k, (m.get(k) ?? 0) + 1);
  return [...m.entries()]
    .map(([key, count]) => ({ key, count }))
    .sort((a, b) => b.count - a.count || a.key.localeCompare(b.key))
    .slice(0, limit);
}

/** A series over fixed days: how many of `days` (IST) fall on each. */
export function perDay(days: readonly string[], hits: Iterable<string>): { day: string; count: number }[] {
  const m = new Map(days.map((d) => [d, 0]));
  for (const h of hits) if (m.has(h)) m.set(h, m.get(h)! + 1);
  return days.map((day) => ({ day, count: m.get(day)! }));
}

// ------------------------------------------------------------------ installs

export interface InstallRow {
  createdMs: number;
  /** When the install last refreshed its sign-in, which it does while Hazri is in use; null if never. */
  lastActiveMs: number | null;
}

export function installStats(rows: readonly InstallRow[], withProfile: number, now: Date) {
  const today = dayIst(now);
  const since = (n: number) => addDays(today, -(n - 1));
  const lastDay = (r: InstallRow) => dayIst(new Date(r.lastActiveMs ?? r.createdMs));
  const days = lastDays(today, 30);
  return {
    available: true as const,
    total: rows.length,
    withProfile: Math.min(withProfile, rows.length),
    withoutProfile: Math.max(0, rows.length - withProfile),
    activeToday: rows.filter((r) => lastDay(r) === today).length,
    active7: rows.filter((r) => lastDay(r) >= since(7)).length,
    active30: rows.filter((r) => lastDay(r) >= since(30)).length,
    newPerDay: perDay(days, rows.map((r) => dayIst(new Date(r.createdMs)))),
  };
}

// ------------------------------------------------------------------ profiles

export interface ProfileRow {
  createdDay: string | null;
  lastSeenDay: string | null;
  country: string | null;
  city: string | null;
  email: boolean;
  emailVerified: boolean;
  phone: boolean;
  addedByAdmin: boolean;
}

export function profileStats(rows: readonly ProfileRow[], today: string) {
  const since = (n: number) => addDays(today, -(n - 1));
  const seen = (r: ProfileRow, n: number) => r.lastSeenDay !== null && r.lastSeenDay >= since(n);
  const thisWeek = weekStartOf(today);
  const weeks = Array.from({ length: 8 }, (_, i) => addDays(thisWeek, -7 * (7 - i)));
  const outside = rows.filter((r) => r.country !== null && r.country !== 'IN').length;
  return {
    total: rows.length,
    seenToday: rows.filter((r) => r.lastSeenDay === today).length,
    active7: rows.filter((r) => seen(r, 7)).length,
    active30: rows.filter((r) => seen(r, 30)).length,
    quiet: rows.filter((r) => r.lastSeenDay !== null && !seen(r, 30)).length,
    neverSeen: rows.filter((r) => r.lastSeenDay === null).length,
    email: rows.filter((r) => r.email).length,
    emailVerified: rows.filter((r) => r.emailVerified).length,
    phone: rows.filter((r) => r.phone).length,
    addedByAdmin: rows.filter((r) => r.addedByAdmin).length,
    outsideIndia: outside,
    // Of the people who made a profile in each of the last eight weeks, how
    // many opened Hazri in the last seven days.
    cohorts: weeks.map((week) => {
      const joined = rows.filter((r) => r.createdDay !== null && weekStartOf(r.createdDay) === week);
      return { week, joined: joined.length, seenLast7: joined.filter((r) => seen(r, 7)).length };
    }),
    countries: tally(rows.map((r) => r.country ?? '?'), 20).map((c) => ({ country: c.key, people: c.count })),
    cities: tally(rows.filter((r) => r.city).map((r) => `${r.city}|${r.country ?? ''}`), 20).map((c) => {
      const [name, country] = c.key.split('|');
      return { name, country, people: c.count };
    }),
  };
}

// --------------------------------------------------------------------- sangat

export interface ContributionRow {
  memberKey: string;
  kind: 'BANI' | 'SIMRAN';
  baniId: string | null;
  durationS: number | null;
  source: string;
  day: string;
  at: Date;
  retracted: boolean;
}

const hourFormats = new Map<string, Intl.DateTimeFormat>();
/** The hour (0-23) of an instant in a time zone, IST when the zone is unknown or invalid. */
export function hourIn(at: Date, tz: string | null): number {
  const zone = tz ?? 'Asia/Kolkata';
  let f = hourFormats.get(zone);
  if (!f) {
    try {
      f = new Intl.DateTimeFormat('en-GB', { timeZone: zone, hour: '2-digit', hourCycle: 'h23' });
    } catch {
      return hourIn(at, null);
    }
    hourFormats.set(zone, f);
  }
  return Number(f.format(at)) % 24;
}

export function sangatStats(rows: readonly ContributionRow[], days: readonly string[], tzOf: (memberKey: string) => string | null) {
  const live = rows.filter((r) => !r.retracted);
  const paath = live.filter((r) => r.kind === 'BANI');
  const sittings = live.filter((r) => r.kind === 'SIMRAN');
  const byDay = new Map(days.map((d) => [d, { paath: 0, simranMinutes: 0 }]));
  for (const r of paath) {
    const d = byDay.get(r.day);
    if (d) d.paath++;
  }
  for (const r of sittings) {
    const d = byDay.get(r.day);
    if (d) d.simranMinutes += Math.floor((r.durationS ?? 0) / 60);
  }
  const hours = Array.from({ length: 24 }, () => 0);
  for (const r of live) hours[hourIn(r.at, tzOf(r.memberKey))]++;
  return {
    perDay: days.map((day) => ({ day, ...byDay.get(day)! })),
    paath: paath.length,
    simranMinutes: sittings.reduce((s, r) => s + Math.floor((r.durationS ?? 0) / 60), 0),
    senders: new Set(live.map((r) => r.memberKey)).size,
    banis: tally(paath.map((r) => r.baniId ?? '?')).map((c) => ({ baniId: c.key, paath: c.count })),
    sources: tally(live.map((r) => r.source)).map((c) => ({ source: c.key, count: c.count })),
    hours,
  };
}

/** Groups of each size, for the custom groups card. */
export function sizeBuckets(sizes: readonly number[]): { label: string; groups: number }[] {
  const buckets: [string, number, number][] = [
    ['1', 1, 1],
    ['2-5', 2, 5],
    ['6-10', 6, 10],
    ['11-25', 11, 25],
    ['26+', 26, Infinity],
  ];
  return buckets.map(([label, lo, hi]) => ({ label, groups: sizes.filter((s) => s >= lo && s <= hi).length }));
}

// ----------------------------------------------------------------------- quiz

export interface SessionRow {
  memberKey: string;
  topicId: string;
  dayIst: string;
  questionIds: string[];
  correct: boolean[];
  points: number;
}

export function quizStats(rows: readonly SessionRow[], days: readonly string[], topicOf: (questionId: string) => string | null) {
  const players = new Map<string, Set<string>>(); // day -> memberKeys
  const playerDays = new Map<string, Set<string>>(); // memberKey -> days
  const topics = new Map<string, { plays: number; points: number }>();
  const questions = new Map<string, { asked: number; right: number }>();
  for (const r of rows) {
    (players.get(r.dayIst) ?? players.set(r.dayIst, new Set()).get(r.dayIst)!).add(r.memberKey);
    (playerDays.get(r.memberKey) ?? playerDays.set(r.memberKey, new Set()).get(r.memberKey)!).add(r.dayIst);
    const t = topics.get(r.topicId) ?? { plays: 0, points: 0 };
    t.plays++;
    t.points += r.points;
    topics.set(r.topicId, t);
    r.questionIds.forEach((q, i) => {
      const s = questions.get(q) ?? { asked: 0, right: 0 };
      s.asked++;
      if (r.correct[i] === true) s.right++;
      questions.set(q, s);
    });
  }
  const dayCounts = [...playerDays.values()].map((s) => s.size);
  return {
    perDay: days.map((day) => ({
      day,
      plays: rows.filter((r) => r.dayIst === day).length,
      players: players.get(day)?.size ?? 0,
    })),
    plays: rows.length,
    players: playerDays.size,
    topics: [...topics.entries()]
      .map(([topicId, t]) => ({ topicId, plays: t.plays, avgPoints: Math.round((t.points / t.plays) * 10) / 10 }))
      .sort((a, b) => b.plays - a.plays),
    questions: [...questions.entries()]
      .map(([id, q]) => ({ id, topicId: topicOf(id), asked: q.asked, right: q.right }))
      .sort((a, b) => a.right / a.asked - b.right / b.asked || b.asked - a.asked),
    // How many days each player played in the window.
    returning: [
      { label: '1 day', players: dayCounts.filter((n) => n === 1).length },
      { label: '2-3 days', players: dayCounts.filter((n) => n >= 2 && n <= 3).length },
      { label: '4-7 days', players: dayCounts.filter((n) => n >= 4 && n <= 7).length },
      { label: '8+ days', players: dayCounts.filter((n) => n >= 8).length },
    ],
  };
}

export interface PlayRow {
  n: number;
  memberKey: string;
  done: boolean;
  choices: Array<string | null>;
  timesMs: number[];
}

/** A competition round by round: who played, who came back, each question's share right and time. */
export function competitionStats(
  rounds: readonly { n: number; day: string; title: string; answers: string[]; questions: string[] }[],
  plays: readonly PlayRow[],
) {
  const firstRound = new Set(plays.filter((p) => p.n === rounds[0]?.n).map((p) => p.memberKey));
  const perPlayer = tally(plays.map((p) => p.memberKey));
  return {
    players: perPlayer.length,
    withProfile: perPlayer.filter((p) => p.key.startsWith('p_')).length,
    rounds: rounds.map((r) => {
      const mine = plays.filter((p) => p.n === r.n);
      return {
        n: r.n,
        day: r.day,
        title: r.title,
        players: mine.length,
        withProfile: mine.filter((p) => p.memberKey.startsWith('p_')).length,
        finished: mine.filter((p) => p.done).length,
        fromFirstRound: mine.filter((p) => firstRound.has(p.memberKey)).length,
        questions: r.questions.map((q, i) => {
          const answered = mine.filter((p) => p.timesMs.length > i);
          const ms = answered.map((p) => p.timesMs[i]);
          return {
            q,
            answered: answered.length,
            right: answered.filter((p) => p.choices[i] != null && p.choices[i] === r.answers[i]).length,
            avgMs: ms.length ? Math.round(ms.reduce((a, b) => a + b, 0) / ms.length) : null,
          };
        }),
      };
    }),
    roundsPlayed: Array.from({ length: rounds.length }, (_, i) => ({
      rounds: i + 1,
      players: perPlayer.filter((p) => p.count === i + 1).length,
    })),
  };
}
