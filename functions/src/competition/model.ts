// The quiz competition's data and its pure rules (24-quiz-competition.md,
// ARCHITECTURE §5.13a). Days are IST `YYYY-MM-DD`.
import { addDays, isValidDay } from '../time';

export type Choice = 'A' | 'B' | 'C' | 'D';
export const CHOICES: Choice[] = ['A', 'B', 'C', 'D'];
export type Status = 'DRAFT' | 'TEST' | 'PUBLISHED';
export type Phase = 'upcoming' | 'promo' | 'live' | 'results' | 'past';
export type Texts = { en: string; pa: string; hi: string };

export const COMP_QUESTIONS = 5;
export const COMP_SECONDS = 30;
/** QC6: the network's allowance on top of the 30 seconds. */
export const COMP_GRACE_SECONDS = 5;
export const COMP_POINTS = 10;
export const COMP_MAX_ROUNDS = 14;
export const COMP_BOARD_SECONDS = 60;
export const COMP_BOARD_SIZE = 20;
/** Plays faster than this a question are flagged on the admin's Live page (QC19). */
export const COMP_FLAG_MS_PER_QUESTION = 2000;

export interface Question {
  q: string;
  options: [string, string, string, string];
  answer: Choice;
  explanation: string;
}

export interface Round {
  n: number;
  day: string;
  title: Texts;
  /** An optional morning reminder text; the app's own line otherwise. */
  reminder?: Texts | null;
}

export interface CompetitionDoc {
  title: Texts;
  subtitle: Texts;
  prizes: Texts;
  status: Status;
  promoFromDay: string;
  resultsUntilDay: string;
  rounds: Round[];
  /** "HH:MM" IST-free local time on the phone (QC18). */
  reminderMorning: string;
  reminderLastCall: string | null;
  testers: string[];
  updatedAt?: unknown;
  createdAt?: unknown;
}

/** `competitions/{id}/questions/r{n}`. */
export interface QuestionsDoc {
  questions: Question[];
}

export interface PlayDoc {
  compId: string;
  n: number;
  memberKey: string;
  status: 'OPEN' | 'DONE';
  /** The question now open, 0-4; 5 once done. */
  index: number;
  /** When the open question was sent, ms. */
  servedAtMs: number;
  choices: Array<Choice | null>;
  timesMs: number[];
  points: number;
  timeMs: number;
  startedAtMs: number;
  finishedAtMs: number | null;
}

export function firstDay(c: Pick<CompetitionDoc, 'rounds'>): string {
  return c.rounds[0]?.day ?? '';
}
export function lastDay(c: Pick<CompetitionDoc, 'rounds'>): string {
  return c.rounds[c.rounds.length - 1]?.day ?? '';
}
/** QC12: the day after the last round. */
export function answersDay(c: Pick<CompetitionDoc, 'rounds'>): string {
  const last = lastDay(c);
  return last ? addDays(last, 1) : '';
}

/** QC2. */
export function phaseOf(c: Pick<CompetitionDoc, 'rounds' | 'promoFromDay' | 'resultsUntilDay'>, today: string): Phase {
  const start = firstDay(c);
  const end = lastDay(c);
  if (!start) return 'upcoming';
  if (today > c.resultsUntilDay) return 'past';
  if (today > end) return 'results';
  if (today >= start) return 'live';
  if (today >= c.promoFromDay) return 'promo';
  return 'upcoming';
}

export function roundOn(c: Pick<CompetitionDoc, 'rounds'>, day: string): Round | null {
  return c.rounds.find((r) => r.day === day) ?? null;
}

export function emptyTexts(): Texts {
  return { en: '', pa: '', hi: '' };
}

export function newPlay(compId: string, n: number, memberKey: string, nowMs: number): PlayDoc {
  return {
    compId,
    n,
    memberKey,
    status: 'OPEN',
    index: 0,
    servedAtMs: nowMs,
    choices: [],
    timesMs: [],
    points: 0,
    timeMs: COMP_QUESTIONS * COMP_SECONDS * 1000,
    startedAtMs: nowMs,
    finishedAtMs: null,
  };
}

/** QC7: the play's time as it stands, every question not yet answered at 30 s. */
export function boardTimeMs(p: Pick<PlayDoc, 'timesMs'>): number {
  const spent = p.timesMs.reduce((a, b) => a + b, 0);
  return spent + (COMP_QUESTIONS - p.timesMs.length) * COMP_SECONDS * 1000;
}

function close(p: PlayDoc, nowMs: number): PlayDoc {
  return p.index >= COMP_QUESTIONS ? { ...p, status: 'DONE', finishedAtMs: p.finishedAtMs ?? nowMs } : p;
}

/**
 * QC6, QC7: the open question's time has run out (with the allowance): it
 * counts unanswered at 30 s, and the next question is sent now.
 * Returns the play unchanged when the open question is still open.
 */
export function lapse(p: PlayDoc, nowMs: number): PlayDoc {
  if (p.status === 'DONE') return p;
  const limit = (COMP_SECONDS + COMP_GRACE_SECONDS) * 1000;
  if (nowMs - p.servedAtMs <= limit) return p;
  const next: PlayDoc = {
    ...p,
    choices: [...p.choices, null],
    timesMs: [...p.timesMs, COMP_SECONDS * 1000],
    index: p.index + 1,
    servedAtMs: nowMs,
  };
  next.timeMs = boardTimeMs(next);
  return close(next, nowMs);
}

/**
 * QC6: an answer to question `index`. A late one is wrong at 30 s. Returns
 * null when `index` is not the open question (a repeat, or out of order).
 */
export function answer(p: PlayDoc, index: number, choice: Choice | null, correct: Choice, nowMs: number): PlayDoc | null {
  if (p.status === 'DONE' || index !== p.index) return null;
  const elapsed = Math.max(0, nowMs - p.servedAtMs);
  const late = elapsed > (COMP_SECONDS + COMP_GRACE_SECONDS) * 1000;
  const taken = late ? COMP_SECONDS * 1000 : Math.min(elapsed, COMP_SECONDS * 1000);
  const counted = late ? null : choice;
  const right = counted !== null && counted === correct;
  const next: PlayDoc = {
    ...p,
    choices: [...p.choices, counted],
    timesMs: [...p.timesMs, taken],
    points: p.points + (right ? COMP_POINTS : 0),
    index: p.index + 1,
    servedAtMs: nowMs,
  };
  next.timeMs = boardTimeMs(next);
  return close(next, nowMs);
}

/** The seconds the open question still has, for a phone coming back to it. */
export function secondsLeft(p: PlayDoc, nowMs: number): number {
  return Math.max(0, Math.ceil(COMP_SECONDS - (nowMs - p.servedAtMs) / 1000));
}

/** QC9: higher points, then lower time, then earlier finish. */
export function compareRows(a: { points: number; timeMs: number; at: number }, b: { points: number; timeMs: number; at: number }): number {
  return b.points - a.points || a.timeMs - b.timeMs || a.at - b.at;
}

/** `{compId}_all` and `{compId}_r{n}`. */
export const overallBoard = (compId: string) => `${compId}_all`;
export const roundBoard = (compId: string, n: number) => `${compId}_r${n}`;

// ---------------------------------------------------------------- validation

const HHMM = /^([01]\d|2[0-3]):[0-5]\d$/;

function texts(v: unknown, max: number, required: boolean, field: string, errors: Record<string, string>): Texts {
  const o = (v && typeof v === 'object' ? v : {}) as Record<string, unknown>;
  const out = emptyTexts();
  for (const k of ['en', 'pa', 'hi'] as const) {
    const s = o[k];
    if (s !== undefined && s !== null && typeof s !== 'string') errors[`${field}.${k}`] = 'Text expected';
    out[k] = typeof s === 'string' ? s.trim() : '';
    if (out[k].length > max) errors[`${field}.${k}`] = `At most ${max} characters`;
  }
  if (required && !out.en) errors[`${field}.en`] = 'English is required';
  return out;
}

/** The competition's settings as the admin sends them (QC19). */
export function parseCompetition(body: Record<string, unknown>): { doc: Omit<CompetitionDoc, 'status'>; errors: Record<string, string> } {
  const errors: Record<string, string> = {};
  const title = texts(body.title, 60, true, 'title', errors);
  const subtitle = texts(body.subtitle, 140, false, 'subtitle', errors);
  const prizes = texts(body.prizes, 600, false, 'prizes', errors);
  const promoFromDay = body.promoFromDay;
  const resultsUntilDay = body.resultsUntilDay;
  if (!isValidDay(promoFromDay)) errors.promoFromDay = 'A day, YYYY-MM-DD';
  if (!isValidDay(resultsUntilDay)) errors.resultsUntilDay = 'A day, YYYY-MM-DD';
  const morning = body.reminderMorning;
  if (typeof morning !== 'string' || !HHMM.test(morning)) errors.reminderMorning = 'A time, HH:MM';
  const lastCall = body.reminderLastCall;
  if (lastCall !== null && lastCall !== undefined && lastCall !== '' && (typeof lastCall !== 'string' || !HHMM.test(lastCall))) {
    errors.reminderLastCall = 'A time, HH:MM, or empty';
  }
  const rawRounds = Array.isArray(body.rounds) ? body.rounds : [];
  if (rawRounds.length < 1 || rawRounds.length > COMP_MAX_ROUNDS) errors.rounds = `From 1 to ${COMP_MAX_ROUNDS} rounds`;
  const rounds: Round[] = rawRounds.slice(0, COMP_MAX_ROUNDS).map((r, i) => {
    const o = (r && typeof r === 'object' ? r : {}) as Record<string, unknown>;
    if (!isValidDay(o.day)) errors[`rounds.${i + 1}.day`] = 'A day, YYYY-MM-DD';
    const rem = o.reminder ? texts(o.reminder, 180, false, `rounds.${i + 1}.reminder`, errors) : null;
    return {
      n: i + 1,
      day: typeof o.day === 'string' ? o.day : '',
      title: texts(o.title, 60, true, `rounds.${i + 1}.title`, errors),
      reminder: rem && (rem.en || rem.pa || rem.hi) ? rem : null,
    };
  });
  for (let i = 1; i < rounds.length; i++) {
    if (rounds[i].day && rounds[i - 1].day && rounds[i].day <= rounds[i - 1].day) errors[`rounds.${i + 1}.day`] = 'One round a day, each after the one before';
  }
  const first = rounds[0]?.day ?? '';
  const last = rounds[rounds.length - 1]?.day ?? '';
  if (isValidDay(promoFromDay) && first && promoFromDay > first) errors.promoFromDay = 'On or before the first round';
  if (isValidDay(resultsUntilDay) && last && resultsUntilDay <= last) errors.resultsUntilDay = 'After the last round';
  const testers = (Array.isArray(body.testers) ? body.testers : [])
    .filter((t): t is string => typeof t === 'string')
    // Typed as a list with commas, an address once kept its comma (2026-12-11).
    .flatMap((t) => t.split(/[\s,;]+/))
    .map((t) => t.trim().toLowerCase())
    .filter(Boolean)
    .slice(0, 20);
  return {
    doc: {
      title,
      subtitle,
      prizes,
      promoFromDay: typeof promoFromDay === 'string' ? promoFromDay : '',
      resultsUntilDay: typeof resultsUntilDay === 'string' ? resultsUntilDay : '',
      rounds,
      reminderMorning: typeof morning === 'string' ? morning : '07:00',
      reminderLastCall: typeof lastCall === 'string' && lastCall ? lastCall : null,
      testers,
    },
    errors,
  };
}

/** A round's five questions as the admin sends them. */
export function parseQuestions(v: unknown): { questions: Question[]; errors: Record<string, string> } {
  const errors: Record<string, string> = {};
  const raw = Array.isArray(v) ? v : [];
  if (raw.length !== COMP_QUESTIONS) errors.questions = `Exactly ${COMP_QUESTIONS} questions`;
  const questions = raw.slice(0, COMP_QUESTIONS).map((x, i) => {
    const o = (x && typeof x === 'object' ? x : {}) as Record<string, unknown>;
    const n = i + 1;
    const q = typeof o.q === 'string' ? o.q.trim() : '';
    if (!q || q.length > 300) errors[`q${n}.q`] = 'A question of 1 to 300 characters';
    const opts = Array.isArray(o.options) ? o.options : [];
    const options = [0, 1, 2, 3].map((k) => (typeof opts[k] === 'string' ? (opts[k] as string).trim() : '')) as [string, string, string, string];
    options.forEach((s, k) => {
      if (!s || s.length > 120) errors[`q${n}.${CHOICES[k]}`] = 'An option of 1 to 120 characters';
    });
    if (new Set(options.map((s) => s.toLowerCase())).size !== 4) errors[`q${n}.options`] = 'Four different options';
    const answer = o.answer;
    if (!CHOICES.includes(answer as Choice)) errors[`q${n}.answer`] = 'A, B, C or D';
    const explanation = typeof o.explanation === 'string' ? o.explanation.trim() : '';
    if (explanation.length > 600) errors[`q${n}.explanation`] = 'At most 600 characters';
    return { q, options, answer: (answer as Choice) ?? 'A', explanation };
  });
  return { questions, errors };
}
