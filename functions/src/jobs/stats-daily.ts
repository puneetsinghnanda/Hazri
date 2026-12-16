// The daily figure (11-admin 4.9, ARCHITECTURE §5.19): Hazri keeps only each
// person's last day seen, so "opened the app" has no history of its own.
// Once a day, at 23:55 IST, the day's counts are written to
// `statsDaily/{day}`: numbers only, nothing about anybody. Writing the same
// day twice writes the same numbers (FN4).
import { AggregateField, Timestamp, type Firestore } from 'firebase-admin/firestore';
import type { InstallLister } from '../deps';
import { LIVE_GROUPS } from '../routes/live';
import { addDays, dayIst, istDayStart } from '../time';

const LIVE_SHARDS = 10;

export async function runStatsDaily(db: Firestore, installs: InstallLister | undefined, now: Date): Promise<Record<string, unknown>> {
  const day = dayIst(now);
  const profiles = db.collection('profiles');
  const start = Timestamp.fromDate(istDayStart(day));
  const end = Timestamp.fromDate(istDayStart(addDays(day, 1)));
  const [opened, total, created, paath, quiz, shards, list] = await Promise.all([
    profiles.where('lastSeenDay', '==', day).count().get(),
    profiles.count().get(),
    profiles.where('createdAt', '>=', start).where('createdAt', '<', end).count().get(),
    db.collection('contributions').where('day', '==', day).where('retracted', '==', false).aggregate({ n: AggregateField.sum('countedCount') }).get(),
    db.collection('quizSessions').where('dayIst', '==', day).count().get(),
    db.getAll(...LIVE_GROUPS.flatMap((g) => Array.from({ length: LIVE_SHARDS }, (_, s) => db.doc(`liveMinutes/${g}_${day}_${s}`)))),
    installs ? installs.list() : Promise.resolve(null),
  ]);
  const row: Record<string, unknown> = {
    day,
    opened: opened.data().count,
    profiles: total.data().count,
    newProfiles: created.data().count,
    paath: paath.data().n ?? 0,
    quizPlays: quiz.data().count,
    liveMinutes: shards.reduce((s, d) => s + ((d.get('minutes') as number | undefined) ?? 0), 0),
    at: Timestamp.fromDate(now),
  };
  if (list) {
    row.installs = list.length;
    row.installsActive = list.filter((r) => dayIst(new Date(r.lastActiveMs ?? r.createdMs)) === day).length;
    row.newInstalls = list.filter((r) => dayIst(new Date(r.createdMs)) === day).length;
  }
  await db.doc(`statsDaily/${day}`).set(row);
  return row;
}
