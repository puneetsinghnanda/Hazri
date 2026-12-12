// The quiz competition for the phones (24-quiz-competition.md, ARCHITECTURE
// §6.7a). The schedule can be read and a round played by any install; only a
// profile's plays reach the boards (QC4a). Questions are sent one at a time and timed here (QC6).
import { Firestore } from 'firebase-admin/firestore';
import { Router } from 'express';
import { callerUid } from '../auth';
import type { Deps } from '../deps';
import { ApiError, Errors } from '../errors';
import { bodyOf, h, param, queryString } from '../http';
import { ownedProfile } from '../profile/profile';
import { anonMemberKey, profileMemberKey } from '../sangat/model';
import { dayIst } from '../time';
import { displayNameOf } from '../quiz/model';
import {
  answer,
  answersDay,
  CHOICES,
  Choice,
  COMP_BOARD_SECONDS,
  COMP_BOARD_SIZE,
  COMP_QUESTIONS,
  COMP_SECONDS,
  CompetitionDoc,
  firstDay,
  lapse,
  lastDay,
  newPlay,
  overallBoard,
  phaseOf,
  PlayDoc,
  Question,
  roundBoard,
  secondsLeft,
} from '../competition/model';

export const CompErrors = {
  notFound: () => new ApiError(404, 'COMP_NOT_FOUND', 'No such competition'),
  roundClosed: () => new ApiError(409, 'COMP_ROUND_CLOSED', 'This round is not open'),
  alreadyPlayed: () => new ApiError(409, 'COMP_ALREADY_PLAYED', 'This round has been played'),
  notStarted: () => new ApiError(409, 'COMP_NOT_STARTED', 'Start the round first'),
  answersClosed: () => new ApiError(409, 'COMP_ANSWERS_CLOSED', 'The answers open after the last round'),
};

// ------------------------------------------------------------------ caches

const CACHE_MS = 60_000;
let listCache: { at: number; rows: Array<{ id: string; doc: CompetitionDoc }> } | null = null;
const questionCache = new Map<string, { at: number; qs: Question[] }>();

/** After the admin saves, and between tests. */
export function forgetCompetitionCache(): void {
  listCache = null;
  questionCache.clear();
}

async function shownCompetitions(db: Firestore, nowMs: number): Promise<Array<{ id: string; doc: CompetitionDoc }>> {
  if (listCache && nowMs - listCache.at < CACHE_MS && nowMs >= listCache.at) return listCache.rows;
  const snap = await db.collection('competitions').where('status', 'in', ['PUBLISHED', 'TEST']).get();
  const rows = snap.docs.map((d) => ({ id: d.id, doc: d.data() as CompetitionDoc })).filter((r) => r.doc.rounds?.length > 0);
  listCache = { at: nowMs, rows };
  return rows;
}

export async function roundQuestions(db: Firestore, compId: string, n: number, nowMs: number): Promise<Question[]> {
  const k = `${compId}/${n}`;
  const c = questionCache.get(k);
  if (c && nowMs - c.at < CACHE_MS && nowMs >= c.at) return c.qs;
  const snap = await db.doc(`competitions/${compId}/questions/r${n}`).get();
  const qs = ((snap.get('questions') as Question[] | undefined) ?? []).slice(0, COMP_QUESTIONS);
  questionCache.set(k, { at: nowMs, qs });
  return qs;
}

/**
 * QC1: the competition shown to a caller: one whose window holds today
 * (the latest to start), else the latest that ended. A TEST one only for a
 * tester's email.
 */
/** Kept addresses are compared without stray commas or spaces (2026-12-11). */
function isTester(doc: CompetitionDoc, email: string | null): boolean {
  if (email === null) return false;
  return (doc.testers ?? []).some((t) => t.replace(/[\s,;]+/g, '').toLowerCase() === email);
}

export function pickCompetition(
  rows: Array<{ id: string; doc: CompetitionDoc }>,
  today: string,
  email: string | null,
): { id: string; doc: CompetitionDoc } | null {
  const seen = rows.filter((r) => r.doc.status === 'PUBLISHED' || isTester(r.doc, email));
  const open = seen
    .filter((r) => r.doc.promoFromDay <= today && today <= r.doc.resultsUntilDay)
    .sort((a, b) => (firstDay(b.doc) > firstDay(a.doc) ? 1 : -1));
  if (open.length > 0) {
    // A tester sees the test one first, so it can be tried beside a live one.
    return open.find((r) => r.doc.status === 'TEST') ?? open[0];
  }
  const ended = seen.filter((r) => r.doc.resultsUntilDay < today).sort((a, b) => (b.doc.resultsUntilDay > a.doc.resultsUntilDay ? 1 : -1));
  return ended[0] ?? null;
}

interface Caller {
  key: string | null;
  email: string | null;
  name: string;
  cityId: string | null;
  cityName: string | null;
  /** Whose plays these are: the profile's key, else the install's (QC4a). */
  playKey: string;
}

async function callerOf(db: Firestore, uid: string): Promise<Caller> {
  const p = await ownedProfile(db, uid);
  if (!p) return { key: null, email: null, name: '', cityId: null, cityName: null, playKey: anonMemberKey(uid) };
  return {
    playKey: profileMemberKey(p.doc.profileId),
    key: profileMemberKey(p.doc.profileId),
    email: p.doc.emailNormalized ?? null,
    name: displayNameOf(p.doc.name),
    cityId: p.doc.cityId ?? null,
    cityName: p.doc.cityName ?? null,
  };
}

async function visible(db: Firestore, compId: string, caller: Caller, nowMs: number): Promise<CompetitionDoc> {
  const rows = await shownCompetitions(db, nowMs);
  const row = rows.find((r) => r.id === compId);
  if (!row) throw CompErrors.notFound();
  if (row.doc.status === 'TEST' && !isTester(row.doc, caller.email)) throw CompErrors.notFound();
  return row.doc;
}

// ------------------------------------------------------------------ places

interface ScoreDoc {
  board: string;
  compId: string;
  memberKey: string;
  points: number;
  timeMs: number;
  at: number;
  displayName: string;
  cityId: string | null;
  cityName: string | null;
  rounds?: Record<string, { points: number; timeMs: number }>;
}

/** QC9: one more than the rows ahead: more points, or the same and less time. */
export async function placeIn(db: Firestore, board: string, points: number, timeMs: number): Promise<number> {
  const scores = db.collection('compScores').where('board', '==', board);
  const [more, faster] = await Promise.all([
    scores.where('points', '>', points).count().get(),
    scores.where('points', '==', points).where('timeMs', '<', timeMs).count().get(),
  ]);
  return more.data().count + faster.data().count + 1;
}

/**
 * [placeIn], or null when it cannot be counted: a place is never worth losing
 * the points or the round's answer for. The count needs the compScores
 * indexes (firestore.indexes.json); without them Firestore refuses the query
 * with FAILED_PRECONDITION, which is logged here for the developer.
 */
export async function placeOrNull(db: Firestore, board: string, points: number, timeMs: number): Promise<number | null> {
  try {
    return await placeIn(db, board, points, timeMs);
  } catch (e) {
    console.error('competition: place not counted', { board, error: String(e) });
    return null;
  }
}

function rowOut(d: ScoreDoc, place: number, key: string | null) {
  return { place, name: d.displayName, cityId: d.cityId, cityName: d.cityName ?? null, points: d.points, timeMs: d.timeMs, you: key !== null && d.memberKey === key };
}

interface BoardCache {
  rows: ScoreDoc[];
  played: number;
  builtAtMs: number;
}

async function topOf(db: Firestore, board: string, nowMs: number): Promise<BoardCache> {
  const ref = db.doc(`compBoards/${board}`);
  const snap = await ref.get();
  const was = snap.exists ? (snap.data() as BoardCache) : null;
  if (was && nowMs - was.builtAtMs < COMP_BOARD_SECONDS * 1000 && nowMs >= was.builtAtMs) return was;
  const scores = db.collection('compScores').where('board', '==', board);
  let top, played;
  try {
    [top, played] = await Promise.all([
      scores.orderBy('points', 'desc').orderBy('timeMs', 'asc').orderBy('at', 'asc').limit(COMP_BOARD_SIZE).get(),
      scores.count().get(),
    ]);
  } catch (e) {
    // Most often a compScores index still building, or never deployed.
    console.error('competition: board not read', { board, error: String(e) });
    throw e;
  }
  const built: BoardCache = { rows: top.docs.map((d) => d.data() as ScoreDoc), played: played.data().count, builtAtMs: nowMs };
  await ref.set(built);
  return built;
}

// ------------------------------------------------------------------ writes

function scoreRow(board: string, compId: string, c: Caller, points: number, timeMs: number, at: number): ScoreDoc {
  return { board, compId, memberKey: c.key!, points, timeMs, at, displayName: c.name, cityId: c.cityId, cityName: c.cityName };
}

function questionOut(qs: Question[], p: PlayDoc, nowMs: number) {
  const q = qs[p.index];
  return { index: p.index, total: COMP_QUESTIONS, q: q.q, options: q.options, secondsLeft: secondsLeft(p, nowMs) };
}

export function competitionRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();

  // GET /competition: the one shown, its phase and, with a profile, my standing (QC1, QC15-QC18).
  r.get(
    '/api/v1/competition',
    h(async (_req, res) => {
      const now = clock.now();
      const today = dayIst(now);
      const caller = await callerOf(db, callerUid(res));
      const row = pickCompetition(await shownCompetitions(db, now.getTime()), today, caller.email);
      if (!row) {
        const tests = (await shownCompetitions(db, now.getTime())).filter((r) => r.doc.status === 'TEST').length;
        if (tests > 0) console.log('competition: TEST hidden', { uid: callerUid(res), profile: caller.key !== null, email: caller.email !== null });
        res.json({ competition: null, today });
        return;
      }
      const { id, doc } = row;
      let me: Record<string, unknown> | null = null;
      {
        const [overall, plays] = await Promise.all([
          caller.key ? db.doc(`compScores/${overallBoard(id)}_${caller.key}`).get() : Promise.resolve(null),
          db.collection('compPlays').where('compId', '==', id).where('memberKey', '==', caller.playKey).get(),
        ]);
        const rounds: Record<string, { points: number; timeMs: number; done: boolean }> = {};
        for (const d of plays.docs) {
          const p = d.data() as PlayDoc;
          rounds[String(p.n)] = { points: p.points, timeMs: p.timeMs, done: p.status === 'DONE' };
        }
        if (overall?.exists) {
          const o = overall.data() as ScoreDoc;
          me = { ranked: true, points: o.points, timeMs: o.timeMs, place: await placeOrNull(db, overallBoard(id), o.points, o.timeMs), rounds };
        } else if (caller.key) {
          me = { ranked: true, points: 0, timeMs: 0, place: null, rounds };
        } else {
          // QC4a: without a profile, the plays of this install, on no board.
          const done = Object.values(rounds).filter((x) => x.done);
          const points = done.reduce((a, b) => a + b.points, 0);
          const timeMs = done.reduce((a, b) => a + b.timeMs, 0);
          me = { ranked: false, points, timeMs, place: done.length ? await placeOrNull(db, overallBoard(id), points, timeMs) : null, rounds };
        }
      }
      const players = (await db.collection('compScores').where('board', '==', overallBoard(id)).count().get()).data().count;
      res.json({
        today,
        competition: {
          id,
          status: doc.status,
          title: doc.title,
          subtitle: doc.subtitle,
          prizes: doc.prizes,
          phase: phaseOf(doc, today),
          promoFromDay: doc.promoFromDay,
          firstDay: firstDay(doc),
          lastDay: lastDay(doc),
          answersDay: answersDay(doc),
          resultsUntilDay: doc.resultsUntilDay,
          reminderMorning: doc.reminderMorning,
          reminderLastCall: doc.reminderLastCall,
          seconds: COMP_SECONDS,
          questions: COMP_QUESTIONS,
          rounds: doc.rounds.map((x) => ({ n: x.n, day: x.day, title: x.title, reminder: x.reminder ?? null })),
          players,
        },
        me,
      });
    }),
  );

  // POST /competition/:id/rounds/:n/start: the open question, or the first (QC5, QC7).
  r.post(
    '/api/v1/competition/:id/rounds/:n/start',
    h(async (req, res) => {
      const nowMs = clock.now().getTime();
      const compId = param(req, 'id');
      const n = Number(param(req, 'n'));
      const uid = callerUid(res);
      const caller = await callerOf(db, uid);
      const doc = await visible(db, compId, caller, nowMs);
      const round = doc.rounds.find((x) => x.n === n);
      if (!round) throw CompErrors.notFound();
      const qs = await roundQuestions(db, compId, n, nowMs);
      if (qs.length !== COMP_QUESTIONS) throw CompErrors.roundClosed();
      const ref = db.doc(`compPlays/${compId}_${n}_${caller.playKey}`);
      const out = await db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        if (snap.exists) {
          const was = snap.data() as PlayDoc;
          const p = lapse(was, nowMs);
          if (p !== was) tx.set(ref, p);
          return { done: p.status === 'DONE', p };
        }
        if (dayIst(new Date(nowMs)) !== round.day) throw CompErrors.roundClosed();
        const p = newPlay(compId, n, caller.playKey, nowMs);
        tx.set(ref, p);
        return { done: false as const, p };
      });
      if (out.done) {
        // A play that lapsed to its end on coming back is written as finished.
        await writeScores(compId, n, caller, out.p);
        throw CompErrors.alreadyPlayed();
      }
      res.json({ question: questionOut(qs, out.p, nowMs) });
    }),
  );

  async function writeScores(compId: string, n: number, caller: Caller, p: PlayDoc): Promise<void> {
    // QC4a: a play without a profile goes on no board.
    if (!caller.key) return;
    const at = p.finishedAtMs ?? p.startedAtMs;
    const overallRef = db.doc(`compScores/${overallBoard(compId)}_${caller.key}`);
    await db.runTransaction(async (tx) => {
      const o = await tx.get(overallRef);
      const rounds = { ...((o.get('rounds') as ScoreDoc['rounds']) ?? {}), [String(n)]: { points: p.points, timeMs: p.timeMs } };
      const vals = Object.values(rounds);
      const points = vals.reduce((a, b) => a + b.points, 0);
      const timeMs = vals.reduce((a, b) => a + b.timeMs, 0);
      tx.set(db.doc(`compScores/${roundBoard(compId, n)}_${caller.key}`), scoreRow(roundBoard(compId, n), compId, caller, p.points, p.timeMs, at));
      tx.set(overallRef, { ...scoreRow(overallBoard(compId), compId, caller, points, timeMs, at), rounds });
    });
  }

  // POST /competition/:id/rounds/:n/answer { index, choice }: the next question, or the round's result (QC6, QC8).
  r.post(
    '/api/v1/competition/:id/rounds/:n/answer',
    h(async (req, res) => {
      const nowMs = clock.now().getTime();
      const compId = param(req, 'id');
      const n = Number(param(req, 'n'));
      const body = bodyOf(req);
      const index = body.index;
      const choice = body.choice;
      if (typeof index !== 'number' || !Number.isInteger(index) || index < 0 || index >= COMP_QUESTIONS) {
        throw Errors.validation({ index: '0 to 4' });
      }
      if (choice !== null && !CHOICES.includes(choice as Choice)) throw Errors.validation({ choice: 'A, B, C, D or null' });
      const uid = callerUid(res);
      const caller = await callerOf(db, uid);
      await visible(db, compId, caller, nowMs);
      const qs = await roundQuestions(db, compId, n, nowMs);
      if (qs.length !== COMP_QUESTIONS) throw CompErrors.notFound();
      const ref = db.doc(`compPlays/${compId}_${n}_${caller.playKey}`);
      const p = await db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        if (!snap.exists) throw CompErrors.notStarted();
        let cur = snap.data() as PlayDoc;
        const answered = cur.status === 'DONE' ? null : answer(cur, index, choice as Choice | null, qs[index].answer, nowMs);
        // A repeat of the last answer (the phone retried) or a lapsed question: the play as it stands.
        cur = answered ?? lapse(cur, nowMs);
        tx.set(ref, cur);
        return cur;
      });
      await writeScores(compId, n, caller, p);
      if (p.status === 'OPEN') {
        res.json({ question: questionOut(qs, p, nowMs) });
        return;
      }
      const place = await placeOrNull(db, roundBoard(compId, n), p.points, p.timeMs);
      let overallPoints: number;
      let overallTimeMs: number;
      if (caller.key) {
        const o = (await db.doc(`compScores/${overallBoard(compId)}_${caller.key}`).get()).data() as ScoreDoc;
        overallPoints = o.points;
        overallTimeMs = o.timeMs;
      } else {
        // QC4a: where this install's rounds would place it; it is on no board.
        const plays = await db.collection('compPlays').where('compId', '==', compId).where('memberKey', '==', caller.playKey).get();
        const done = plays.docs.map((d) => d.data() as PlayDoc).filter((x) => x.status === 'DONE');
        overallPoints = done.reduce((a, b) => a + b.points, 0);
        overallTimeMs = done.reduce((a, b) => a + b.timeMs, 0);
      }
      res.json({
        result: {
          ranked: caller.key !== null,
          points: p.points,
          timeMs: p.timeMs,
          answered: p.choices.filter((c) => c !== null).length,
          place,
          overallPoints,
          overallPlace: await placeOrNull(db, overallBoard(compId), overallPoints, overallTimeMs),
        },
      });
    }),
  );

  // GET /competition/:id/board?round=all|n: the podium, you and your neighbours (QC9, QC10).
  r.get(
    '/api/v1/competition/:id/board',
    h(async (req, res) => {
      const nowMs = clock.now().getTime();
      const compId = param(req, 'id');
      const caller = await callerOf(db, callerUid(res));
      const doc = await visible(db, compId, caller, nowMs);
      const which = queryString(req, 'round') ?? 'all';
      let board: string;
      if (which === 'all') board = overallBoard(compId);
      else {
        const n = Number(which);
        if (!doc.rounds.some((x) => x.n === n)) throw Errors.validation({ round: 'all or a round number' });
        board = roundBoard(compId, n);
      }
      const top = await topOf(db, board, nowMs);
      let me = null;
      let above = null;
      let below = null;
      if (caller.key) {
        const mine = await db.doc(`compScores/${board}_${caller.key}`).get();
        if (mine.exists) {
          const m = mine.data() as ScoreDoc;
          const place = await placeOrNull(db, board, m.points, m.timeMs);
          if (place !== null) {
            me = rowOut(m, place, caller.key);
            // The neighbours are a nicety: a refused query leaves them out, never the board.
            try {
              const ordered = db
                .collection('compScores')
                .where('board', '==', board)
                .orderBy('points', 'desc')
                .orderBy('timeMs', 'asc')
                .orderBy('at', 'asc');
              const [a, b] = await Promise.all([
                ordered.endBefore(m.points, m.timeMs, m.at).limitToLast(1).get(),
                ordered.startAfter(m.points, m.timeMs, m.at).limit(1).get(),
              ]);
              if (!a.empty) above = rowOut(a.docs[0].data() as ScoreDoc, Math.max(1, place - 1), caller.key);
              if (!b.empty) below = rowOut(b.docs[0].data() as ScoreDoc, place + 1, caller.key);
            } catch (e) {
              console.error('competition: neighbours not read', { board, error: String(e) });
            }
          }
        }
      }
      let place = 0;
      const rows = top.rows.map((d, i) => {
        const prev = top.rows[i - 1];
        if (!prev || prev.points !== d.points || prev.timeMs !== d.timeMs) place = i + 1;
        return rowOut(d, place, caller.key);
      });
      res.json({ board, played: top.played, builtAt: new Date(top.builtAtMs).toISOString(), rows, me, above, below });
    }),
  );

  // GET /competition/:id/answers: every question, its answer and explanation, and mine (QC12).
  r.get(
    '/api/v1/competition/:id/answers',
    h(async (req, res) => {
      const now = clock.now();
      const compId = param(req, 'id');
      const caller = await callerOf(db, callerUid(res));
      const doc = await visible(db, compId, caller, now.getTime());
      if (dayIst(now) < answersDay(doc)) throw CompErrors.answersClosed();
      const plays = await db.collection('compPlays').where('compId', '==', compId).where('memberKey', '==', caller.playKey).get();
      const mine = new Map<number, PlayDoc>();
      for (const d of plays.docs) mine.set(d.get('n') as number, d.data() as PlayDoc);
      const rounds = await Promise.all(
        doc.rounds.map(async (x) => ({
          n: x.n,
          day: x.day,
          title: x.title,
          questions: (await roundQuestions(db, compId, x.n, now.getTime())).map((q, i) => ({
            q: q.q,
            options: q.options,
            answer: q.answer,
            explanation: q.explanation,
            mine: mine.get(x.n)?.choices[i] ?? null,
          })),
        })),
      );
      res.json({ rounds });
    }),
  );

  return r;
}
