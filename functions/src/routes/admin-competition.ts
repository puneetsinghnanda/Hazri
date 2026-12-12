// The admin website's Competitions page (24-quiz-competition.md QC19,
// 11-admin.md 4.8, ARCHITECTURE §6.6). Admin-only like every /admin route;
// every change writes adminAudit.
import { Router } from 'express';
import { FieldValue, Firestore } from 'firebase-admin/firestore';
import type { Deps, VerifiedToken } from '../deps';
import { ApiError, Errors } from '../errors';
import { bodyOf, h, param } from '../http';
import type { ProfileDoc } from '../profile/profile';
import { profileIdOfKey } from '../sangat/model';
import { dayIst, toIso } from '../time';
import {
  COMP_FLAG_MS_PER_QUESTION,
  COMP_QUESTIONS,
  CompetitionDoc,
  firstDay,
  lastDay,
  overallBoard,
  parseCompetition,
  parseQuestions,
  phaseOf,
  PlayDoc,
  Question,
  roundBoard,
  Status,
} from '../competition/model';
import { audit } from './admin';
import { forgetCompetitionCache } from './competition';

const STATUSES: Status[] = ['DRAFT', 'TEST', 'PUBLISHED'];

async function deleteWhere(db: Firestore, collection: string, field: string, value: string): Promise<number> {
  let n = 0;
  for (;;) {
    const snap = await db.collection(collection).where(field, '==', value).limit(400).get();
    if (snap.empty) return n;
    const batch = db.batch();
    snap.docs.forEach((d) => batch.delete(d.ref));
    await batch.commit();
    n += snap.size;
  }
}

export function adminCompetitionRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();
  const P = '/api/v1/admin/competitions';
  const by = (res: { locals: Record<string, unknown> }) => (res.locals.token as VerifiedToken).email ?? 'admin';

  async function load(id: string): Promise<CompetitionDoc> {
    const snap = await db.doc(`competitions/${id}`).get();
    if (!snap.exists) throw Errors.notFound('No such competition');
    return snap.data() as CompetitionDoc;
  }

  async function questionsOf(id: string, c: CompetitionDoc): Promise<Record<string, Question[]>> {
    const snaps = await Promise.all(c.rounds.map((x) => db.doc(`competitions/${id}/questions/r${x.n}`).get()));
    return Object.fromEntries(c.rounds.map((x, i) => [String(x.n), (snaps[i].get('questions') as Question[] | undefined) ?? []]));
  }

  r.get(
    P,
    h(async (_req, res) => {
      const today = dayIst(clock.now());
      const snap = await db.collection('competitions').get();
      res.json({
        today,
        competitions: snap.docs
          .map((d) => {
            const c = d.data() as CompetitionDoc;
            return { id: d.id, title: c.title, status: c.status, firstDay: firstDay(c), lastDay: lastDay(c), rounds: c.rounds.length, phase: phaseOf(c, today) };
          })
          .sort((a, b) => (b.firstDay > a.firstDay ? 1 : -1)),
      });
    }),
  );

  r.post(
    P,
    h(async (req, res) => {
      const { doc, errors } = parseCompetition(bodyOf(req));
      if (Object.keys(errors).length > 0) throw Errors.validation(errors);
      const ref = db.collection('competitions').doc();
      await ref.set({ ...doc, status: 'DRAFT', createdAt: FieldValue.serverTimestamp(), updatedAt: FieldValue.serverTimestamp() });
      await audit(db, by(res), 'CREATE_COMPETITION', ref.path, null, doc);
      res.status(201).json({ id: ref.id });
    }),
  );

  r.get(
    `${P}/:id`,
    h(async (req, res) => {
      const id = param(req, 'id');
      const c = await load(id);
      res.json({
        id,
        ...c,
        createdAt: toIso(c.createdAt),
        updatedAt: toIso(c.updatedAt),
        phase: phaseOf(c, dayIst(clock.now())),
        questions: await questionsOf(id, c),
      });
    }),
  );

  r.put(
    `${P}/:id`,
    h(async (req, res) => {
      const id = param(req, 'id');
      const before = await load(id);
      const { doc, errors } = parseCompetition(bodyOf(req));
      if (Object.keys(errors).length > 0) throw Errors.validation(errors);
      await db.doc(`competitions/${id}`).set({ ...doc, status: before.status, updatedAt: FieldValue.serverTimestamp() }, { merge: true });
      await audit(db, by(res), 'UPDATE_COMPETITION', `competitions/${id}`, { rounds: before.rounds.length }, { rounds: doc.rounds.length });
      forgetCompetitionCache();
      res.json({ result: 'SAVED' });
    }),
  );

  r.put(
    `${P}/:id/rounds/:n/questions`,
    h(async (req, res) => {
      const id = param(req, 'id');
      const n = Number(param(req, 'n'));
      const c = await load(id);
      const round = c.rounds.find((x) => x.n === n);
      if (!round) throw Errors.notFound('No such round');
      const { questions, errors } = parseQuestions(bodyOf(req).questions);
      if (Object.keys(errors).length > 0) throw Errors.validation(errors);
      // QC19: a published round's questions are fixed once it opens.
      if (c.status === 'PUBLISHED' && dayIst(clock.now()) >= round.day) {
        throw new ApiError(409, 'COMP_ROUND_OPENED', 'This round has opened; its questions can no longer change');
      }
      const ref = db.doc(`competitions/${id}/questions/r${n}`);
      await ref.set({ questions, updatedAt: FieldValue.serverTimestamp() });
      await audit(db, by(res), 'SET_COMPETITION_QUESTIONS', ref.path, null, { count: questions.length });
      forgetCompetitionCache();
      res.json({ result: 'SAVED' });
    }),
  );

  r.put(
    `${P}/:id/status`,
    h(async (req, res) => {
      const id = param(req, 'id');
      const c = await load(id);
      const status = bodyOf(req).status as Status;
      if (!STATUSES.includes(status)) throw Errors.validation({ status: 'DRAFT, TEST or PUBLISHED' });
      if (status !== 'DRAFT') {
        const qs = await questionsOf(id, c);
        const missing = c.rounds.filter((x) => (qs[String(x.n)] ?? []).length !== COMP_QUESTIONS).map((x) => x.n);
        if (missing.length > 0) throw Errors.validation({ questions: `Rounds without five questions: ${missing.join(', ')}` });
        if (status === 'TEST' && (c.testers ?? []).length === 0) throw Errors.validation({ testers: 'Add a tester email first' });
      }
      await db.doc(`competitions/${id}`).update({ status, updatedAt: FieldValue.serverTimestamp() });
      await audit(db, by(res), 'SET_COMPETITION_STATUS', `competitions/${id}`, { status: c.status }, { status });
      forgetCompetitionCache();
      res.json({ result: 'SAVED', status });
    }),
  );

  // Live: players per round and plays too fast to be read (QC19).
  r.get(
    `${P}/:id/live`,
    h(async (req, res) => {
      const id = param(req, 'id');
      const c = await load(id);
      const counts = await Promise.all(
        [overallBoard(id), ...c.rounds.map((x) => roundBoard(id, x.n))].map(async (b) =>
          (await db.collection('compScores').where('board', '==', b).count().get()).data().count,
        ),
      );
      const fast = await db
        .collection('compPlays')
        .where('compId', '==', id)
        .where('timeMs', '<', COMP_QUESTIONS * COMP_FLAG_MS_PER_QUESTION)
        .limit(50)
        .get();
      const flagged = fast.docs
        .map((d) => d.data() as PlayDoc)
        .filter((p) => p.status === 'DONE')
        .map((p) => ({ round: p.n, memberKey: p.memberKey, points: p.points, timeMs: p.timeMs, timesMs: p.timesMs }));
      res.json({
        players: counts[0],
        rounds: c.rounds.map((x, i) => ({ n: x.n, day: x.day, title: x.title.en, played: counts[i + 1] })),
        flagged,
      });
    }),
  );

  // Results: the overall top twenty with how to reach them for the prize (QC14).
  r.get(
    `${P}/:id/results`,
    h(async (req, res) => {
      const id = param(req, 'id');
      await load(id);
      const top = await db
        .collection('compScores')
        .where('board', '==', overallBoard(id))
        .orderBy('points', 'desc')
        .orderBy('timeMs', 'asc')
        .orderBy('at', 'asc')
        .limit(20)
        .get();
      const rows = await Promise.all(
        top.docs.map(async (d, i) => {
          const pid = profileIdOfKey(d.get('memberKey') as string);
          const p = pid ? await db.doc(`profiles/${pid}`).get() : null;
          const pd = p?.exists ? (p.data() as ProfileDoc) : null;
          return {
            place: i + 1,
            name: pd?.name ?? d.get('displayName'),
            city: pd?.cityName ?? pd?.cityId ?? d.get('cityId'),
            email: pd?.email ?? null,
            emailVerified: pd?.emailVerified === true,
            phone: pd?.phone ?? null,
            points: d.get('points'),
            timeMs: d.get('timeMs'),
            rounds: Object.keys((d.get('rounds') as object) ?? {}).length,
          };
        }),
      );
      res.json({ rows });
    }),
  );

  // Clears a test competition's plays and boards, so it can be played again.
  r.delete(
    `${P}/:id/results`,
    h(async (req, res) => {
      const id = param(req, 'id');
      const c = await load(id);
      if (c.status === 'PUBLISHED') throw new ApiError(409, 'COMP_PUBLISHED', 'A published competition keeps its results');
      const plays = await deleteWhere(db, 'compPlays', 'compId', id);
      const scores = await deleteWhere(db, 'compScores', 'compId', id);
      const boards = [overallBoard(id), ...c.rounds.map((x) => roundBoard(id, x.n))];
      await Promise.all(boards.map((b) => db.doc(`compBoards/${b}`).delete()));
      await audit(db, by(res), 'CLEAR_COMPETITION_RESULTS', `competitions/${id}`, { plays, scores }, null);
      res.json({ result: 'CLEARED', plays, scores });
    }),
  );

  return r;
}
