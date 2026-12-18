// The Statistics page (11-admin 4.9) and the daily figure (ARCHITECTURE
// §5.19), against the emulator: real profiles, paath, quizzes and listening
// through the API, then each tab as the admin sees it.
import { runStatsDaily } from '../../src/jobs/stats-daily';
import { questionById } from '../../src/quiz/bank';
import { dayIst } from '../../src/time';
import { hourIn } from '../../src/stats/compute';
import { clearFirestore, createProfile, describeEmu, harness, Harness, uuid } from './helpers';

const TOPIC = 'guru-ram-das-ji';

describeEmu('statistics', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-12-16T06:00:00Z'); // 11:30 IST
  });

  it('is only for the admin', async () => {
    for (const tab of ['people', 'sangat', 'quiz', 'live']) {
      expect((await h.as('u1').get(`/api/v1/admin/stats/${tab}`)).status).toBe(403);
    }
  });

  it('People: installs, profiles, places, languages and the daily history', async () => {
    // Profiles carry the server's own createdAt, so this test runs on the real clock.
    h.clock.set(new Date().toISOString());
    const today = dayIst(h.clock.now());
    const now = h.clock.now().getTime();
    h.installs.push(
      { createdMs: now - 3_600_000, lastActiveMs: now },
      { createdMs: now - 40 * 86_400_000, lastActiveMs: now - 20 * 86_400_000 },
      { createdMs: now - 2 * 86_400_000, lastActiveMs: null },
    );
    await createProfile(h, 'u1', { cityId: 'amritsar' });
    await createProfile(h, 'u2', { cityId: 'tz:America/Toronto', cityName: 'Brampton', email: '' });
    await h.as('u1').post('/api/v1/presence/attendance');
    await h.as('u1').post('/api/v1/devices/fcm-token', { token: 't1', locale: 'pa', tz: 'Asia/Kolkata', announcements: true });
    await h.as('u2').post('/api/v1/devices/fcm-token', { token: 't2', locale: 'en', tz: 'America/Toronto', announcements: false });
    const row = await runStatsDaily(h.db, { list: async () => h.installs }, h.clock.now());
    expect(row).toMatchObject({ day: today, opened: 1, profiles: 2, newProfiles: 2, installs: 3, installsActive: 1, newInstalls: 1 });

    const res = await h.admin().get('/api/v1/admin/stats/people');
    expect(res.status).toBe(200);
    expect(res.body.installs).toMatchObject({ available: true, total: 3, withProfile: 2, withoutProfile: 1, activeToday: 1, active7: 2, active30: 3 });
    expect(res.body.profiles).toMatchObject({ total: 2, seenToday: 1, neverSeen: 1, email: 1, outsideIndia: 1 });
    expect(res.body.profiles.countries).toEqual(expect.arrayContaining([{ country: 'IN', people: 1 }, { country: 'CA', people: 1 }]));
    expect(res.body.profiles.cities).toEqual(expect.arrayContaining([expect.objectContaining({ name: 'Brampton', people: 1 })]));
    expect(res.body.languages).toEqual([{ locale: 'en', phones: 1 }, { locale: 'pa', phones: 1 }]);
    expect(res.body.announcementsOff).toBe(1);
    expect(res.body.history).toEqual([expect.objectContaining({ day: today, opened: 1 })]);
  });

  it('Sangat: paath by bani, the hour on the phone, and the custom groups', async () => {
    // A group carries the server's own createdAt, so this test runs on the real clock,
    // with the paath two hours ago, ten minutes after that, and an hour after that.
    h.clock.set(new Date().toISOString());
    const base = h.clock.now().getTime() - 2 * 3_600_000;
    const at = (min: number) => new Date(base + min * 60_000).toISOString();
    const hour = (min: number) => hourIn(new Date(base + min * 60_000), 'Asia/Kolkata');
    await createProfile(h, 'u1');
    await h.as('u1').post('/api/v1/devices/fcm-token', { token: 't1', locale: 'pa', tz: 'Asia/Kolkata', announcements: true });
    const g = await h.as('u1').post('/api/v1/sangat/groups', { name: 'Gill Parivar' });
    const gid = g.body.group.groupId as string;
    await h.as('u1').post(`/api/v1/sangat/groups/${gid}/goal`, { type: 'BANI', baniId: 'JAPJ', target: 10, endDay: '2027-03-31' });
    const items = [
      { id: uuid(1), kind: 'BANI', baniId: 'JAPJ', source: 'READER', at: at(0), action: 'ADD' },
      { id: uuid(2), kind: 'BANI', baniId: 'JAAP', source: 'AUDIO', at: at(10), action: 'ADD' },
      { id: uuid(3), kind: 'SIMRAN', durationS: 1260, source: 'TIMER', at: at(60), action: 'ADD' },
    ];
    expect((await h.as('u1').post('/api/v1/sangat/contributions', { items })).status).toBe(200);

    const res = await h.admin().get('/api/v1/admin/stats/sangat');
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ paath: 2, simranMinutes: 21, senders: 1 });
    const sum = (k: 'paath' | 'simranMinutes') => res.body.perDay.reduce((a: number, d: Record<string, number>) => a + d[k], 0);
    expect([sum('paath'), sum('simranMinutes')]).toEqual([2, 21]);
    expect(res.body.banis.map((b: { baniId: string }) => b.baniId).sort()).toEqual(['JAAP', 'JAPJ']);
    const hours = Array.from({ length: 24 }, () => 0);
    [0, 10, 60].forEach((m) => hours[hour(m)]++);
    expect(res.body.hours).toEqual(hours);
    expect(res.body.customGroups).toMatchObject({ total: 1, active: 1, goals: { running: 1 } });
    expect(res.body.customGroups.createdPerDay[29].count).toBe(1);
    expect(res.body.groupCities).toEqual([
      expect.objectContaining({ groupId: gid, members: 1, cities: [{ name: 'Amritsar', country: 'IN', members: 1 }] }),
    ]);
  });

  it('Quiz: questions, topics, players, and a competition round by round', async () => {
    await createProfile(h, 'u1');
    const s = await h.as('u1').post('/api/v1/quiz/sessions', { topicId: TOPIC, bankVersion: 10 });
    const ids = s.body.questionIds as string[];
    h.clock.advance(60);
    const choices = ids.map((id, i) => (i < 3 ? questionById(id)!.answer : questionById(id)!.answer === 'A' ? 'B' : 'A'));
    expect((await h.as('u1').post(`/api/v1/quiz/sessions/${s.body.sessionId}/answers`, { choices })).status).toBe(200);

    await h.db.doc('competitions/c1').set({
      title: { en: 'Sahibzade Shaheedi Quiz', pa: '', hi: '' },
      status: 'PUBLISHED',
      promoFromDay: '2026-12-15',
      resultsUntilDay: '2026-12-31',
      rounds: [{ n: 1, day: '2026-12-21', title: { en: 'Round one', pa: '', hi: '' } }],
    });
    await h.db.doc('competitions/c1/questions/r1').set({
      questions: [1, 2, 3, 4, 5].map((i) => ({ q: `Question ${i}`, options: ['a', 'b', 'c', 'd'], answer: 'A', explanation: '' })),
    });
    await h.db.doc('compPlays/c1_1_p_x').set({ compId: 'c1', n: 1, memberKey: 'p_x', status: 'DONE', choices: ['A', 'A', 'B', 'A', null], timesMs: [5000, 5000, 5000, 5000, 30000] });
    await h.db.doc('compPlays/c1_1_u_y').set({ compId: 'c1', n: 1, memberKey: 'u_y', status: 'OPEN', choices: ['B'], timesMs: [3000] });

    const res = await h.admin().get('/api/v1/admin/stats/quiz');
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ plays: 1, players: 1, allTime: { players: 1, attempts: 1, points: 30 } });
    expect(res.body.topics).toEqual([{ topicId: TOPIC, plays: 1, avgPoints: 30 }]);
    expect(res.body.questions).toHaveLength(5);
    expect(res.body.competition).toMatchObject({ id: 'c1', players: 2, withProfile: 1 });
    expect(res.body.competition.rounds[0]).toMatchObject({ players: 2, finished: 1, withProfile: 1 });
    expect(res.body.competition.rounds[0].questions[0]).toEqual({ q: 'Question 1', answered: 2, right: 1, avgMs: 4000 });
    expect(res.body.competition.rounds[0].questions[4]).toEqual({ q: 'Question 5', answered: 1, right: 0, avgMs: 30000 });
  });

  it('Live: minutes, listeners of the last day by city, members and joins', async () => {
    await createProfile(h, 'u1', { cityId: 'ludhiana' });
    expect((await h.as('u1').post('/api/v1/live/naam-simran/join')).status).toBe(200);
    expect((await h.as('u1').post('/api/v1/live/naam-simran/listen')).status).toBe(200);
    h.clock.advance(300);
    expect((await h.as('u1').post('/api/v1/live/naam-simran/listen')).status).toBe(200);

    const res = await h.admin().get('/api/v1/admin/stats/live');
    expect(res.status).toBe(200);
    const ns = res.body.groups.find((g: { id: string }) => g.id === 'naam-simran');
    expect(ns).toMatchObject({ members: 1, listening24h: 1, cities: [{ name: 'Ludhiana', country: 'IN', listeners: 1 }] });
    expect(ns.perDay[29].minutes).toBeGreaterThan(0);
    expect(ns.perMonth[5]).toEqual({ month: '2026-12', minutes: ns.perDay[29].minutes });
    expect(ns.joinsPerDay[29]).toEqual({ day: '2026-12-16', count: 1 });
  });
});
