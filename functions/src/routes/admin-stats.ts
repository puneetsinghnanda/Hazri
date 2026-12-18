// The Statistics page (11-admin 4.9, ARCHITECTURE §6.6): four tabs, each
// counted from what Hazri already stores, only when the admin opens the tab
// or presses Refresh. Admin-only like every /admin route (AC3). Nothing here
// writes, and nothing reads the weekly backups: they are kept only so a
// restore can bring a diary back (PRD §8).
import { Router } from 'express';
import { AggregateField, FieldPath, Timestamp } from 'firebase-admin/firestore';
import type { Deps } from '../deps';
import { h, queryString } from '../http';
import { questionById } from '../quiz/bank';
import { BANIS, cityOf } from '../reference';
import { addDays, dayIst } from '../time';
import type { CompetitionDoc, PlayDoc, QuestionsDoc } from '../competition/model';
import { LIVE_GROUPS } from './live';
import {
  competitionStats,
  ContributionRow,
  installStats,
  lastDays,
  lastMonths,
  perDay,
  profileStats,
  ProfileRow,
  quizStats,
  SessionRow,
  sangatStats,
  sizeBuckets,
  tally,
} from '../stats/compute';

/** How far back the Sangat and quiz tabs look. Quiz sessions are kept 30 days. */
export const STATS_DAYS = 30;
/** Rows of the daily figure shown on the People tab. */
export const STATS_HISTORY_DAYS = 120;
const LIVE_SHARDS = 10;

const ms = (t: unknown): number | null => (t instanceof Timestamp ? t.toMillis() : null);

export function adminStatsRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();
  const P = '/api/v1/admin/stats';

  // People: installs, profiles, where people are, languages, and the daily history.
  r.get(
    `${P}/people`,
    h(async (_req, res) => {
      const now = clock.now();
      const today = dayIst(now);
      const [profiles, owners, tokens, history, installs] = await Promise.all([
        db.collection('profiles').select('createdAt', 'lastSeenDay', 'cityId', 'cityName', 'email', 'emailVerified', 'phone', 'addedByAdmin').get(),
        db.collection('owners').count().get(),
        db.collection('fcmTokens').select('locale', 'tz', 'announcements').get(),
        db.collection('statsDaily').where(FieldPath.documentId(), '>=', addDays(today, -(STATS_HISTORY_DAYS - 1))).get(),
        deps.installs ? deps.installs.list() : Promise.resolve(null),
      ]);
      const rows: ProfileRow[] = profiles.docs.map((d) => {
        const p = d.data();
        const city = typeof p.cityId === 'string' ? cityOf(p.cityId) : undefined;
        const created = ms(p.createdAt);
        return {
          createdDay: created === null ? null : dayIst(new Date(created)),
          lastSeenDay: typeof p.lastSeenDay === 'string' ? p.lastSeenDay : null,
          country: city?.country ?? null,
          city: (p.cityName as string | null) ?? city?.name ?? null,
          email: typeof p.email === 'string' && p.email !== '',
          emailVerified: p.emailVerified === true,
          phone: typeof p.phone === 'string' && p.phone !== '',
          addedByAdmin: p.addedByAdmin === true,
        };
      });
      const tok = tokens.docs.map((d) => d.data());
      res.json({
        day: today,
        installs: installs ? installStats(installs, owners.data().count, now) : { available: false },
        profiles: profileStats(rows, today),
        languages: tally(tok.map((t) => String(t.locale ?? '?'))).map((c) => ({ locale: c.key, phones: c.count })),
        phones: tok.length,
        announcementsOff: tok.filter((t) => t.announcements === false).length,
        timeZones: tally(tok.map((t) => String(t.tz ?? '?')), 12).map((c) => ({ tz: c.key, phones: c.count })),
        history: history.docs.map((d) => ({ ...d.data(), at: undefined })),
      });
    }),
  );

  // Sangat: the last 30 days of paath sent by group members, and the groups.
  r.get(
    `${P}/sangat`,
    h(async (_req, res) => {
      const now = clock.now();
      const today = dayIst(now);
      const days = lastDays(today, STATS_DAYS);
      const from = Timestamp.fromDate(new Date(now.getTime() - STATS_DAYS * 86_400_000));
      const [contributions, tokens, groups, goals, members] = await Promise.all([
        db.collection('contributions').where('createdAt', '>=', from).select('memberKey', 'kind', 'baniId', 'durationS', 'source', 'day', 'at', 'retracted').get(),
        db.collection('fcmTokens').select('profileId', 'tz').get(),
        db.collection('groups').select('kind', 'name', 'names', 'status', 'memberCount', 'createdAt').get(),
        db.collectionGroup('goals').select('status').get(),
        db.collectionGroup('members').where('status', '==', 'ACTIVE').orderBy('sortName').select('cityId').get(),
      ]);
      // The phone's own time zone for the hour of a paath, where the member has a token.
      const tz = new Map<string, string>();
      for (const d of tokens.docs) {
        const zone = d.get('tz') as string | undefined;
        if (!zone) continue;
        tz.set(`u_${d.id}`, zone);
        const pid = d.get('profileId') as string | undefined;
        if (pid) tz.set(`p_${pid}`, zone);
      }
      const rows: ContributionRow[] = contributions.docs.map((d) => {
        const c = d.data();
        const at = ms(c.at);
        return {
          memberKey: String(c.memberKey),
          kind: c.kind === 'SIMRAN' ? 'SIMRAN' : 'BANI',
          baniId: (c.baniId as string | null) ?? null,
          durationS: (c.durationS as number | null) ?? null,
          source: String(c.source ?? '?'),
          day: String(c.day),
          at: new Date(at ?? 0),
          retracted: c.retracted === true,
        };
      });
      const s = sangatStats(rows, days, (k) => tz.get(k) ?? null);
      const kindOf = new Map(groups.docs.map((g) => [g.id, g.get('kind') as string]));
      const custom = groups.docs.filter((g) => g.get('kind') === 'CUSTOM');
      const goalStatus = goals.docs
        .filter((g) => g.ref.parent.parent && kindOf.get(g.ref.parent.parent.id) === 'CUSTOM')
        .map((g) => String(g.get('status')));
      // Active members by city, per group: the built-in groups, then the ten largest custom groups.
      const byGroup = new Map<string, string[]>();
      for (const m of members.docs) {
        const gid = m.ref.parent.parent?.id;
        if (!gid || !kindOf.has(gid)) continue; // a past goal's members, or a stray row
        const city = m.get('cityId') as string | null;
        (byGroup.get(gid) ?? byGroup.set(gid, []).get(gid)!).push(city ?? '?');
      }
      const shown = [
        ...groups.docs.filter((g) => g.get('kind') === 'BUILT_IN'),
        ...custom.filter((g) => g.get('status') === 'ACTIVE').sort((a, b) => (b.get('memberCount') ?? 0) - (a.get('memberCount') ?? 0)).slice(0, 10),
      ];
      res.json({
        from: days[0],
        to: today,
        ...s,
        banis: s.banis.map((b) => ({ ...b, name: BANIS.find((x) => x.id === b.baniId)?.en ?? b.baniId })),
        customGroups: {
          total: custom.length,
          active: custom.filter((g) => g.get('status') === 'ACTIVE').length,
          createdPerDay: perDay(days, custom.map((g) => ms(g.get('createdAt'))).filter((x): x is number => x !== null).map((x) => dayIst(new Date(x)))),
          sizes: sizeBuckets(custom.filter((g) => g.get('status') === 'ACTIVE').map((g) => (g.get('memberCount') as number) ?? 0)),
          goals: {
            completed: goalStatus.filter((x) => x === 'COMPLETED').length,
            expired: goalStatus.filter((x) => x === 'EXPIRED').length,
            running: goalStatus.filter((x) => x === 'ACTIVE').length,
          },
        },
        groupCities: shown.map((g) => {
          const cities = byGroup.get(g.id) ?? [];
          return {
            groupId: g.id,
            kind: g.get('kind'),
            name: (g.get('names') as { en?: string } | null)?.en ?? g.get('name') ?? g.id,
            members: cities.length,
            cities: tally(cities, 6).map((c) => {
              const city = cityOf(c.key);
              return { name: city?.name ?? (c.key === '?' ? 'No city' : c.key), country: city?.country ?? '', members: c.count };
            }),
          };
        }),
      });
    }),
  );

  // Quiz: the last 30 days of sessions (all that are kept), the players, and a competition.
  r.get(
    `${P}/quiz`,
    h(async (req, res) => {
      const now = clock.now();
      const today = dayIst(now);
      const days = lastDays(today, STATS_DAYS);
      const from = Timestamp.fromDate(new Date(now.getTime() - STATS_DAYS * 86_400_000));
      const [sessions, players, comps] = await Promise.all([
        db.collection('quizSessions').where('createdAt', '>=', from).select('memberKey', 'topicId', 'dayIst', 'questionIds', 'correct', 'points', 'status').get(),
        // One aggregation per query: two sums in one query need a composite
        // index on (attempts, points), which production does not have.
        Promise.all([
          db.collection('quizPlayers').count().get(),
          db.collection('quizPlayers').aggregate({ s: AggregateField.sum('attempts') }).get(),
          db.collection('quizPlayers').aggregate({ s: AggregateField.sum('points') }).get(),
        ]),
        db.collection('competitions').select('title', 'status', 'promoFromDay', 'resultsUntilDay', 'rounds', 'createdAt').get(),
      ]);
      const rows: SessionRow[] = sessions.docs
        .map((d) => d.data())
        .filter((s) => s.status === 'SUBMITTED')
        .map((s) => ({
          memberKey: String(s.memberKey),
          topicId: String(s.topicId),
          dayIst: String(s.dayIst),
          questionIds: (s.questionIds as string[]) ?? [],
          correct: (s.correct as boolean[]) ?? [],
          points: (s.points as number) ?? 0,
        }));
      const q = quizStats(rows, days, (id) => questionById(id)?.topic ?? null);

      // The competition asked for, else the published one running now, else the newest.
      const list = comps.docs.map((d) => ({ id: d.id, doc: d.data() as CompetitionDoc, created: ms(d.get('createdAt')) ?? 0 }));
      const asked = queryString(req, 'competition');
      const pick =
        (asked && list.find((c) => c.id === asked)) ||
        list.find((c) => c.doc.status === 'PUBLISHED' && c.doc.promoFromDay <= today && today <= c.doc.resultsUntilDay) ||
        [...list].sort((a, b) => b.created - a.created).find((c) => c.doc.status === 'PUBLISHED') ||
        [...list].sort((a, b) => b.created - a.created)[0];
      let competition = null;
      if (pick) {
        const [plays, ...qdocs] = await Promise.all([
          db.collection('compPlays').where('compId', '==', pick.id).select('n', 'memberKey', 'status', 'choices', 'timesMs').get(),
          ...pick.doc.rounds.map((x) => db.doc(`competitions/${pick.id}/questions/r${x.n}`).get()),
        ]);
        const rounds = pick.doc.rounds.map((x, i) => {
          const qs = ((qdocs[i].data() as QuestionsDoc | undefined)?.questions ?? []);
          return { n: x.n, day: x.day, title: x.title?.en ?? `Round ${x.n}`, answers: qs.map((y) => y.answer), questions: qs.map((y) => y.q) };
        });
        competition = {
          id: pick.id,
          title: pick.doc.title?.en ?? pick.id,
          status: pick.doc.status,
          ...competitionStats(
            rounds,
            plays.docs.map((d) => {
              const p = d.data() as PlayDoc;
              return { n: p.n, memberKey: p.memberKey, done: p.status === 'DONE', choices: p.choices ?? [], timesMs: p.timesMs ?? [] };
            }),
          ),
        };
      }
      const [count, attempts, points] = players;
      const agg = { n: count.data().count, attempts: attempts.data().s, points: points.data().s };
      res.json({
        from: days[0],
        to: today,
        ...q,
        allTime: { players: agg.n ?? 0, attempts: agg.attempts ?? 0, points: agg.points ?? 0 },
        competitions: list.sort((a, b) => b.created - a.created).map((c) => ({ id: c.id, title: c.doc.title?.en ?? c.id, status: c.doc.status })),
        competition,
      });
    }),
  );

  // Live: minutes by day and month, listeners of the last 24 hours, members and joins.
  r.get(
    `${P}/live`,
    h(async (_req, res) => {
      const now = clock.now();
      const today = dayIst(now);
      const days = lastDays(today, STATS_DAYS);
      const months = lastMonths(today, 6);
      const since = Timestamp.fromDate(new Date(now.getTime() - 86_400_000));
      const shardRefs = (g: string, period: string) => Array.from({ length: LIVE_SHARDS }, (_, s) => db.doc(`liveMinutes/${g}_${period}_${s}`));
      const [members, ...perGroup] = await Promise.all([
        db.collection('liveMembers').select('groupId', 'joinedAt').get(),
        ...LIVE_GROUPS.map(async (g) => {
          const periods = [...days, ...months];
          const shards = await db.getAll(...periods.flatMap((p) => shardRefs(g, p)));
          const sum = new Map<string, number>();
          shards.forEach((s, i) => {
            const p = periods[Math.floor(i / LIVE_SHARDS)];
            sum.set(p, (sum.get(p) ?? 0) + ((s.get('minutes') as number | undefined) ?? 0));
          });
          const listens = await db.collection(`liveGroups/${g}/listens`).where('lastAt', '>=', since).select('cityId').get();
          return { g, sum, cities: listens.docs.map((d) => (d.get('cityId') as string | null) ?? '?') };
        }),
      ]);
      res.json({
        from: days[0],
        to: today,
        groups: perGroup.map(({ g, sum, cities }) => {
          const mine = members.docs.filter((m) => m.get('groupId') === g);
          return {
            id: g,
            members: mine.length,
            listening24h: cities.length,
            perDay: days.map((day) => ({ day, minutes: sum.get(day) ?? 0 })),
            perMonth: months.map((month) => ({ month, minutes: sum.get(month) ?? 0 })),
            cities: tally(cities, 10).map((c) => {
              const city = cityOf(c.key);
              return { name: city?.name ?? (c.key === '?' ? 'No city' : c.key), country: city?.country ?? '', listeners: c.count };
            }),
            joinsPerDay: perDay(days, mine.map((m) => ms(m.get('joinedAt'))).filter((x): x is number => x !== null).map((x) => dayIst(new Date(x)))),
          };
        }),
      });
    }),
  );

  return r;
}
