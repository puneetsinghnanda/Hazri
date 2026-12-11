// 24-quiz-competition.md against the emulator: the admin sets it up, a
// player plays a round one question at a time, the boards, answers and test
// mode.
import { forgetCompetitionCache } from '../../src/routes/competition';
import { clearFirestore, createProfile, describeEmu, harness, Harness } from './helpers';

const DAYS = ['2026-12-21', '2026-12-22', '2026-12-23'];
const QUESTIONS = (round: number) =>
  [0, 1, 2, 3, 4].map((i) => ({
    q: `Round ${round} question ${i + 1}?`,
    options: ['One', 'Two', 'Three', 'Four'],
    answer: 'C',
    explanation: `Because ${i + 1}.`,
  }));

describeEmu('Quiz competition', () => {
  let h: Harness;
  let id: string;

  beforeEach(async () => {
    await clearFirestore();
    forgetCompetitionCache();
    h = harness();
    h.clock.set('2026-12-21T02:00:00Z'); // 07:30 IST, round 1's day
    const made = await h.admin().post('/api/v1/admin/competitions', {
      title: { en: 'Sahibzade Shaheedi Quiz', pa: '', hi: '' },
      subtitle: { en: 'A round each day of the Saka', pa: '', hi: '' },
      prizes: { en: 'Books', pa: '', hi: '' },
      promoFromDay: '2026-12-15',
      resultsUntilDay: '2026-12-31',
      reminderMorning: '07:00',
      reminderLastCall: '21:00',
      testers: ['tester@example.com'],
      rounds: DAYS.map((day, i) => ({ day, title: { en: `Round ${i + 1}`, pa: '', hi: '' } })),
    });
    expect(made.status).toBe(201);
    id = made.body.id;
    for (const n of [1, 2, 3]) {
      expect((await h.admin().put(`/api/v1/admin/competitions/${id}/rounds/${n}/questions`, { questions: QUESTIONS(n) })).status).toBe(200);
    }
  });

  const publish = async (status = 'PUBLISHED') => {
    const res = await h.admin().put(`/api/v1/admin/competitions/${id}/status`, { status });
    expect(res.status).toBe(200);
    forgetCompetitionCache();
  };

  async function playRound(uid: string, n: number, picks: string[], secondsEach = 5) {
    let res = await h.as(uid).post(`/api/v1/competition/${id}/rounds/${n}/start`);
    expect(res.status).toBe(200);
    for (let i = 0; i < 5; i++) {
      expect(res.body.question.index).toBe(i);
      // Never the answer while it runs (QC3, QC8).
      expect(res.body.question.answer).toBeUndefined();
      h.clock.advance(secondsEach);
      res = await h.as(uid).post(`/api/v1/competition/${id}/rounds/${n}/answer`, { index: i, choice: picks[i] });
      expect(res.status).toBe(200);
    }
    return res.body.result as { points: number; timeMs: number; place: number; overallPoints: number; overallPlace: number };
  }

  it('a draft is shown to nobody; published, it is shown to every install (QC1)', async () => {
    expect((await h.as('anon1').get('/api/v1/competition')).body.competition).toBeNull();
    await publish();
    const res = await h.as('anon1').get('/api/v1/competition');
    expect(res.body.competition.phase).toBe('live');
    expect(res.body.competition.rounds).toHaveLength(3);
    expect(res.body.me).toMatchObject({ ranked: false, points: 0 });
    expect(JSON.stringify(res.body)).not.toContain('question 1?');
  });

  it('plays a round, scores and ranks it, and allows one try (QC5, QC6, QC9)', async () => {
    await publish();
    await createProfile(h, 'u1');
    await createProfile(h, 'u2', { name: 'Manpreet Singh', email: 'u2@example.com' });
    const r1 = await playRound('u1', 1, ['C', 'C', 'C', 'A', 'B'], 6);
    expect(r1.points).toBe(30);
    expect(r1.timeMs).toBe(30_000);
    const r2 = await playRound('u2', 1, ['C', 'C', 'C', 'A', 'A'], 4);
    expect(r2.points).toBe(30);
    expect(r2.place).toBe(1); // faster on the same points

    const again = await h.as('u1').post(`/api/v1/competition/${id}/rounds/1/start`);
    expect(again.status).toBe(409);
    expect(again.body.error.code).toBe('COMP_ALREADY_PLAYED');

    const board = await h.as('u1').get(`/api/v1/competition/${id}/board?round=all`);
    expect(board.status).toBe(200);
    expect(board.body.rows.map((r: { name: string }) => r.name)).toEqual(['Manpreet S.', 'Harpreet K.']);
    expect(board.body.me.place).toBe(2);
    expect(board.body.above.name).toBe('Manpreet S.');
    expect(board.body.below).toBeNull();

    const me = (await h.as('u1').get('/api/v1/competition')).body.me;
    expect(me.place).toBe(2);
    expect(me.rounds['1']).toMatchObject({ points: 30, done: true });
  });

  it('a round opens only on its day (QC5)', async () => {
    await publish();
    await createProfile(h, 'u1');
    const res = await h.as('u1').post(`/api/v1/competition/${id}/rounds/2/start`);
    expect(res.status).toBe(409);
    expect(res.body.error.code).toBe('COMP_ROUND_CLOSED');
  });

  it('coming back after a question ran out counts it unanswered and sends the next (QC7)', async () => {
    await publish();
    await createProfile(h, 'u1');
    await h.as('u1').post(`/api/v1/competition/${id}/rounds/1/start`);
    h.clock.advance(10);
    const resumed = await h.as('u1').post(`/api/v1/competition/${id}/rounds/1/start`);
    expect(resumed.body.question.index).toBe(0);
    expect(resumed.body.question.secondsLeft).toBe(20);
    h.clock.advance(40);
    const next = await h.as('u1').post(`/api/v1/competition/${id}/rounds/1/start`);
    expect(next.body.question.index).toBe(1);
  });

  it('without a profile, a round is played and scored but on no board (QC4a)', async () => {
    await publish();
    await createProfile(h, 'u1');
    await playRound('u1', 1, ['C', 'C', 'A', 'A', 'A'], 5);
    const res = await playRound('anon1', 1, ['C', 'C', 'C', 'C', 'A'], 5) as unknown as { points: number; place: number; ranked: boolean };
    expect(res.points).toBe(40);
    expect(res.ranked).toBe(false);
    expect(res.place).toBe(1); // where they would stand
    const plays = await h.db.collection('compPlays').get();
    const keys = plays.docs.map((d) => d.data().memberKey as string);
    expect(keys).toContain('u_anon1');
    expect(keys.filter((k) => k.startsWith('p_'))).toHaveLength(1);
    expect((await h.db.collection('compScores').get()).docs.every((d) => d.data().memberKey !== 'u_anon1')).toBe(true);
    const board = await h.as('u1').get(`/api/v1/competition/${id}/board?round=all`);
    expect(board.body.rows).toHaveLength(1);
    const me = (await h.as('anon1').get('/api/v1/competition')).body.me;
    expect(me).toMatchObject({ ranked: false, points: 40 });
    expect(me.rounds['1']).toMatchObject({ points: 40, done: true });
    const again = await h.as('anon1').post(`/api/v1/competition/${id}/rounds/1/start`);
    expect(again.body.error.code).toBe('COMP_ALREADY_PLAYED');
  });

  it('the answers open the day after the last round (QC12)', async () => {
    await publish();
    await createProfile(h, 'u1');
    await playRound('u1', 1, ['C', 'A', 'C', 'C', 'C']);
    expect((await h.as('u1').get(`/api/v1/competition/${id}/answers`)).status).toBe(409);
    h.clock.set('2026-12-24T02:00:00Z');
    forgetCompetitionCache();
    const res = await h.as('u1').get(`/api/v1/competition/${id}/answers`);
    expect(res.status).toBe(200);
    expect(res.body.rounds[0].questions[1]).toMatchObject({ answer: 'C', mine: 'A' });
  });

  it('a test competition is seen by its testers only, and its results can be cleared (QC1)', async () => {
    await publish('TEST');
    await createProfile(h, 'u1');
    await createProfile(h, 't1', { email: 'tester@example.com' });
    expect((await h.as('u1').get('/api/v1/competition')).body.competition).toBeNull();
    expect((await h.as('t1').get('/api/v1/competition')).body.competition.status).toBe('TEST');
    await playRound('t1', 1, ['C', 'C', 'C', 'C', 'C']);
    const results = await h.admin().get(`/api/v1/admin/competitions/${id}/results`);
    expect(results.body.rows[0]).toMatchObject({ place: 1, email: 'tester@example.com', points: 50 });
    const cleared = await h.admin().del(`/api/v1/admin/competitions/${id}/results`);
    expect(cleared.status).toBe(200);
    expect((await h.db.collection('compScores').get()).size).toBe(0);
  });

  it('publishing wants five questions in every round (QC19)', async () => {
    await h.admin().put(`/api/v1/admin/competitions/${id}`, {
      title: { en: 'X', pa: '', hi: '' },
      promoFromDay: '2026-12-15',
      resultsUntilDay: '2026-12-31',
      reminderMorning: '07:00',
      rounds: [...DAYS, '2026-12-24'].map((day, i) => ({ day, title: { en: `Round ${i + 1}`, pa: '', hi: '' } })),
    });
    const res = await h.admin().put(`/api/v1/admin/competitions/${id}/status`, { status: 'PUBLISHED' });
    expect(res.status).toBe(400);
    expect(res.body.error.fields.questions).toContain('4');
  });
});
