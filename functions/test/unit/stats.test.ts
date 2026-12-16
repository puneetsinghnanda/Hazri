// The Statistics page's arithmetic (11-admin 4.9).
import {
  competitionStats,
  hourIn,
  installStats,
  lastMonths,
  profileStats,
  ProfileRow,
  quizStats,
  sangatStats,
  sizeBuckets,
  weekStartOf,
} from '../../src/stats/compute';

const profile = (over: Partial<ProfileRow>): ProfileRow => ({
  createdDay: '2026-12-01',
  lastSeenDay: null,
  country: 'IN',
  city: 'Amritsar',
  email: false,
  emailVerified: false,
  phone: false,
  addedByAdmin: false,
  ...over,
});

describe('statistics', () => {
  it('weeks start on Monday and months count back across a year', () => {
    expect(weekStartOf('2026-12-16')).toBe('2026-12-14'); // a Wednesday
    expect(weekStartOf('2026-12-14')).toBe('2026-12-14');
    expect(weekStartOf('2026-12-13')).toBe('2026-12-07'); // a Sunday
    expect(lastMonths('2026-02-10', 4)).toEqual(['2025-11', '2025-12', '2026-01', '2026-02']);
  });

  it('puts each profile in one activity bucket, and finds who came back', () => {
    const today = '2026-12-16';
    const s = profileStats(
      [
        profile({ lastSeenDay: '2026-12-16', createdDay: '2026-12-15', email: true, emailVerified: true }),
        profile({ lastSeenDay: '2026-12-09', createdDay: '2026-12-08', country: 'CA', city: 'Brampton' }),
        profile({ lastSeenDay: '2026-11-20', phone: true }),
        profile({ lastSeenDay: '2026-10-01' }),
        profile({ lastSeenDay: null, addedByAdmin: true }),
      ],
      today,
    );
    expect(s).toMatchObject({ total: 5, seenToday: 1, active7: 1, active30: 3, quiet: 1, neverSeen: 1, email: 1, emailVerified: 1, phone: 1, addedByAdmin: 1, outsideIndia: 1 });
    expect(s.cohorts).toHaveLength(8);
    expect(s.cohorts[7]).toEqual({ week: '2026-12-14', joined: 1, seenLast7: 1 });
    expect(s.cohorts[6]).toEqual({ week: '2026-12-07', joined: 1, seenLast7: 0 });
    expect(s.countries[0]).toEqual({ country: 'IN', people: 4 });
    expect(s.cities[0]).toEqual({ name: 'Amritsar', country: 'IN', people: 4 });
  });

  it('counts installs by their last sign-in, and those without a profile', () => {
    const now = new Date('2026-12-16T10:00:00Z');
    const day = 86_400_000;
    const s = installStats(
      [
        { createdMs: now.getTime() - 40 * day, lastActiveMs: now.getTime() - 1000 },
        { createdMs: now.getTime() - 40 * day, lastActiveMs: now.getTime() - 10 * day },
        { createdMs: now.getTime() - 2000, lastActiveMs: null },
      ],
      1,
      now,
    );
    expect(s).toMatchObject({ total: 3, withProfile: 1, withoutProfile: 2, activeToday: 2, active7: 2, active30: 3 });
    expect(s.newPerDay[29]).toEqual({ day: '2026-12-16', count: 1 });
  });

  it("reads the hour on the member's own clock, IST when it is not known", () => {
    const at = new Date('2026-12-16T00:00:00Z');
    expect(hourIn(at, null)).toBe(5); // 05:30 IST
    expect(hourIn(at, 'America/Toronto')).toBe(19);
    expect(hourIn(at, 'Not/AZone')).toBe(5);
  });

  it('adds paath, minutes and hours, leaving retractions out', () => {
    const at = new Date('2026-12-16T00:00:00Z');
    const s = sangatStats(
      [
        { memberKey: 'p_a', kind: 'BANI', baniId: 'japji', durationS: null, source: 'READER', day: '2026-12-16', at, retracted: false },
        { memberKey: 'p_a', kind: 'BANI', baniId: 'japji', durationS: null, source: 'AUDIO', day: '2026-12-16', at, retracted: true },
        { memberKey: 'p_b', kind: 'SIMRAN', baniId: null, durationS: 659, source: 'TIMER', day: '2026-12-15', at, retracted: false },
      ],
      ['2026-12-15', '2026-12-16'],
      (k) => (k === 'p_b' ? 'Europe/London' : null),
    );
    expect(s.perDay).toEqual([
      { day: '2026-12-15', paath: 0, simranMinutes: 10 },
      { day: '2026-12-16', paath: 1, simranMinutes: 0 },
    ]);
    expect(s).toMatchObject({ paath: 1, simranMinutes: 10, senders: 2 });
    expect(s.banis).toEqual([{ baniId: 'japji', paath: 1 }]);
    expect(s.hours[5]).toBe(1);
    expect(s.hours[0]).toBe(1);
    expect(sizeBuckets([1, 2, 5, 6, 30])).toEqual([
      { label: '1', groups: 1 },
      { label: '2-5', groups: 2 },
      { label: '6-10', groups: 1 },
      { label: '11-25', groups: 0 },
      { label: '26+', groups: 1 },
    ]);
  });

  it('finds the hardest questions and the players who come back', () => {
    const s = quizStats(
      [
        { memberKey: 'p_a', topicId: 't1', dayIst: '2026-12-15', questionIds: ['Q1', 'Q2'], correct: [true, false], points: 10 },
        { memberKey: 'p_a', topicId: 't1', dayIst: '2026-12-16', questionIds: ['Q1', 'Q2'], correct: [true, false], points: 10 },
        { memberKey: 'p_b', topicId: 't2', dayIst: '2026-12-16', questionIds: ['Q1'], correct: [false], points: 0 },
      ],
      ['2026-12-15', '2026-12-16'],
      () => 't1',
    );
    expect(s.perDay).toEqual([
      { day: '2026-12-15', plays: 1, players: 1 },
      { day: '2026-12-16', plays: 2, players: 2 },
    ]);
    expect(s.questions[0]).toEqual({ id: 'Q2', topicId: 't1', asked: 2, right: 0 });
    expect(s.topics[0]).toEqual({ topicId: 't1', plays: 2, avgPoints: 10 });
    expect(s.returning).toEqual([
      { label: '1 day', players: 1 },
      { label: '2-3 days', players: 1 },
      { label: '4-7 days', players: 0 },
      { label: '8+ days', players: 0 },
    ]);
  });

  it('follows a competition from round to round', () => {
    const rounds = [
      { n: 1, day: '2026-12-21', title: 'One', answers: ['A', 'B'], questions: ['q1', 'q2'] },
      { n: 2, day: '2026-12-22', title: 'Two', answers: ['C', 'D'], questions: ['q3', 'q4'] },
    ];
    const s = competitionStats(rounds, [
      { n: 1, memberKey: 'p_a', done: true, choices: ['A', 'C'], timesMs: [4000, 6000] },
      { n: 1, memberKey: 'u_x', done: false, choices: ['A'], timesMs: [2000] },
      { n: 2, memberKey: 'p_a', done: true, choices: ['C', null], timesMs: [1000, 30000] },
      { n: 2, memberKey: 'p_new', done: true, choices: ['B', 'D'], timesMs: [3000, 3000] },
    ]);
    expect(s).toMatchObject({ players: 3, withProfile: 2 });
    expect(s.rounds[0]).toMatchObject({ players: 2, withProfile: 1, finished: 1, fromFirstRound: 2 });
    expect(s.rounds[0].questions).toEqual([
      { q: 'q1', answered: 2, right: 2, avgMs: 3000 },
      { q: 'q2', answered: 1, right: 0, avgMs: 6000 },
    ]);
    expect(s.rounds[1]).toMatchObject({ players: 2, fromFirstRound: 1 });
    expect(s.rounds[1].questions[1]).toEqual({ q: 'q4', answered: 2, right: 1, avgMs: 16500 });
    expect(s.roundsPlayed).toEqual([
      { rounds: 1, players: 2 },
      { rounds: 2, players: 1 },
    ]);
  });
});
