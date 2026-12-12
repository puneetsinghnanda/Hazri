// 24-quiz-competition.md QC1, QC2, QC6, QC7, QC9, QC19 as pure functions.
import { readFileSync } from 'fs';
import { join } from 'path';
import {
  answer,
  answersDay,
  compareRows,
  CompetitionDoc,
  lapse,
  newPlay,
  parseCompetition,
  parseQuestions,
  phaseOf,
  secondsLeft,
} from '../../src/competition/model';
import { pickCompetition, placeOrNull } from '../../src/routes/competition';

const days = ['2026-12-21', '2026-12-22', '2026-12-23', '2026-12-24', '2026-12-25', '2026-12-26', '2026-12-27', '2026-12-28'];
const comp = (over: Partial<CompetitionDoc> = {}): CompetitionDoc => ({
  title: { en: 'Sahibzade Shaheedi Quiz', pa: '', hi: '' },
  subtitle: { en: '', pa: '', hi: '' },
  prizes: { en: '', pa: '', hi: '' },
  status: 'PUBLISHED',
  promoFromDay: '2026-12-15',
  resultsUntilDay: '2026-12-31',
  rounds: days.map((day, i) => ({ n: i + 1, day, title: { en: `Round ${i + 1}`, pa: '', hi: '' } })),
  reminderMorning: '07:00',
  reminderLastCall: '21:00',
  testers: [],
  ...over,
});

describe('phases (QC2)', () => {
  const c = comp();
  it.each([
    ['2026-12-14', 'upcoming'],
    ['2026-12-15', 'promo'],
    ['2026-12-20', 'promo'],
    ['2026-12-21', 'live'],
    ['2026-12-28', 'live'],
    ['2026-12-29', 'results'],
    ['2026-12-31', 'results'],
    ['2027-01-01', 'past'],
  ])('%s is %s', (day, phase) => expect(phaseOf(c, day)).toBe(phase));
  it('answers open the day after the last round (QC12)', () => expect(answersDay(c)).toBe('2026-12-29'));
});

describe('which competition a caller sees (QC1)', () => {
  const live = { id: 'live', doc: comp() };
  const test = { id: 'test', doc: comp({ status: 'TEST', testers: ['owner@example.com'] }) };
  it('a test competition only for its testers, and first for them', () => {
    expect(pickCompetition([live, test], '2026-12-22', null)?.id).toBe('live');
    expect(pickCompetition([live, test], '2026-12-22', 'someone@example.com')?.id).toBe('live');
    expect(pickCompetition([live, test], '2026-12-22', 'owner@example.com')?.id).toBe('test');
  });
  it('a tester kept with a stray comma still matches (2026-12-11)', () => {
    const t = { id: 'test', doc: comp({ status: 'TEST', testers: ['owner@example.com,', ' Two@Example.com'] }) };
    expect(pickCompetition([t], '2026-12-22', 'owner@example.com')?.id).toBe('test');
    expect(pickCompetition([t], '2026-12-22', 'two@example.com')?.id).toBe('test');
  });
  it('none before its promotion; the last one once it ended', () => {
    expect(pickCompetition([live], '2026-12-01', null)).toBeNull();
    expect(pickCompetition([live], '2027-02-01', null)?.id).toBe('live');
  });
});

describe('a play, one question at a time (QC6, QC7)', () => {
  const t0 = 1_000_000;
  it('times each answer from when the question was sent, and scores ten a right one', () => {
    let p = newPlay('c', 1, 'p_x', t0);
    p = answer(p, 0, 'A', 'A', t0 + 4_000)!;
    p = answer(p, 1, 'B', 'A', p.servedAtMs + 10_000)!;
    expect(p.points).toBe(10);
    expect(p.timesMs).toEqual([4_000, 10_000]);
    // Three questions still to come count 30 s each until answered.
    expect(p.timeMs).toBe(14_000 + 3 * 30_000);
    expect(p.status).toBe('OPEN');
  });
  it('counts a late answer as wrong at 30 s, but allows five seconds for the network', () => {
    const p = newPlay('c', 1, 'p_x', t0);
    const inTime = answer(p, 0, 'A', 'A', t0 + 34_000)!;
    expect(inTime.points).toBe(10);
    expect(inTime.timesMs[0]).toBe(30_000);
    const late = answer(p, 0, 'A', 'A', t0 + 36_000)!;
    expect(late.points).toBe(0);
    expect(late.choices[0]).toBeNull();
  });
  it('refuses an answer to a question that is not the open one', () => {
    const p = newPlay('c', 1, 'p_x', t0);
    expect(answer(p, 1, 'A', 'A', t0 + 1_000)).toBeNull();
  });
  it('lapses an open question whose time ran out, and sends the next now', () => {
    const p = newPlay('c', 1, 'p_x', t0);
    expect(lapse(p, t0 + 20_000)).toBe(p);
    const q = lapse(p, t0 + 40_000);
    expect(q.index).toBe(1);
    expect(q.choices).toEqual([null]);
    expect(q.servedAtMs).toBe(t0 + 40_000);
    expect(secondsLeft(q, t0 + 40_000)).toBe(30);
  });
  it('finishes after the fifth', () => {
    let p = newPlay('c', 1, 'p_x', t0);
    for (let i = 0; i < 5; i++) p = answer(p, i, 'A', 'A', p.servedAtMs + 2_000)!;
    expect(p.status).toBe('DONE');
    expect(p.points).toBe(50);
    expect(p.timeMs).toBe(10_000);
    expect(answer(p, 4, 'A', 'A', p.servedAtMs + 1)).toBeNull();
  });
});

describe('ranking (QC9)', () => {
  it('points, then time, then who finished first', () => {
    const rows = [
      { id: 'slow', points: 40, timeMs: 112_000, at: 1 },
      { id: 'fast', points: 40, timeMs: 101_000, at: 2 },
      { id: 'top', points: 50, timeMs: 140_000, at: 3 },
      { id: 'later', points: 40, timeMs: 101_000, at: 5 },
    ].sort(compareRows);
    expect(rows.map((r) => r.id)).toEqual(['top', 'fast', 'later', 'slow']);
  });
});

describe('the admin\'s settings and questions (QC19)', () => {
  it('accepts the first competition', () => {
    const c = comp();
    const { errors } = parseCompetition({ ...c });
    expect(errors).toEqual({});
  });
  it('refuses rounds out of order and results that end before the last round', () => {
    const c = comp();
    const rounds = [...c.rounds];
    rounds[2] = { ...rounds[2], day: '2026-12-21' };
    const { errors } = parseCompetition({ ...c, rounds, resultsUntilDay: '2026-12-27' });
    expect(errors['rounds.3.day']).toBeDefined();
    expect(errors.resultsUntilDay).toBeDefined();
  });
  it('wants five questions of four different options', () => {
    const q = { q: 'How many Sahibzade?', options: ['Two', 'Three', 'Four', 'Five'], answer: 'C', explanation: '' };
    expect(parseQuestions([q, q, q, q, q]).errors).toEqual({});
    expect(parseQuestions([q, q, q, q]).errors.questions).toBeDefined();
    const same = { ...q, options: ['Two', 'two', 'Four', 'Five'] };
    expect(parseQuestions([q, q, q, q, same]).errors['q5.options']).toBeDefined();
    expect(parseQuestions([q, q, q, q, { ...q, answer: 'E' }]).errors['q5.answer']).toBeDefined();
  });
});

describe('composite indexes the competition needs', () => {
  const indexes: Array<{ collectionGroup: string; fields: Array<{ fieldPath: string }> }> = JSON.parse(
    readFileSync(join(__dirname, '../../../firestore.indexes.json'), 'utf8'),
  ).indexes;
  const has = (g: string, f: string[]) => indexes.some((i) => i.collectionGroup === g && i.fields.map((x) => x.fieldPath).join(',') === f.join(','));
  it('board order, place and the flagged plays', () => {
    expect(has('compScores', ['board', 'points', 'timeMs', 'at'])).toBe(true);
    expect(has('compScores', ['board', 'points', 'timeMs'])).toBe(true);
    expect(has('compPlays', ['compId', 'timeMs'])).toBe(true);
    // The place count: board ==, points > (2026-12-12, after the live board refused).
    expect(has('compScores', ['board', 'points'])).toBe(true);
  });
});

describe('a place that cannot be counted', () => {
  it('is null, never a failed answer (2026-12-12: a missing index broke the last question)', async () => {
    const refused = Object.assign(new Error('9 FAILED_PRECONDITION: The query requires an index.'), { code: 9 });
    const query: Record<string, unknown> = {};
    query.where = () => query;
    query.count = () => ({ get: () => Promise.reject(refused) });
    const db = { collection: () => query } as unknown as Parameters<typeof placeOrNull>[0];
    const err = jest.spyOn(console, 'error').mockImplementation(() => undefined);
    await expect(placeOrNull(db, 'c_all', 40, 1000)).resolves.toBeNull();
    expect(err).toHaveBeenCalled();
    err.mockRestore();
  });
});
