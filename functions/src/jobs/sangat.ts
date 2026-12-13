// sangatTotals, sangatRollover and sangatProfileSync (08-sangat §7.14).
// Each is a plain function over Firestore and a time, so a test can run it
// twice (FN4, FN6); src/index.ts wraps them as Functions.
import type { DocumentReference, Firestore } from 'firebase-admin/firestore';
import { AggregateField, FieldPath, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { SANGAT_TOTALS_LOOKBACK_SECONDS } from '../config';
import { addDays, dayIst, diffDays } from '../time';
import { writeGoalFromTemplate } from '../sangat/goals';
import { GoalDoc, GoalTemplate, GroupDoc, MemberDoc, sortNameOf } from '../sangat/model';

/**
 * §7.14, every minute: whether this run has anything to add. True when a
 * shard was written in the last SANGAT_TOTALS_LOOKBACK_SECONDS (one read, a
 * collection-group query on `shards.at`), and on the run at minute 0 of every
 * hour whatever the shards say, which catches a missed run, a day change and
 * shards written before they carried `at`. A failed probe (the index not yet
 * deployed) recounts rather than skips.
 */
export async function totalsDue(db: Firestore, now: Date): Promise<boolean> {
  if (now.getUTCMinutes() === 0) return true;
  try {
    const since = Timestamp.fromMillis(now.getTime() - SANGAT_TOTALS_LOOKBACK_SECONDS * 1000);
    const recent = await db.collectionGroup('shards').where('at', '>=', since).select().limit(1).get();
    return !recent.empty;
  } catch (e) {
    logger.warn('sangatTotals: shard probe failed, recounting', { error: String(e) });
    return true;
  }
}

/**
 * Every minute: adds each active built-in goal's shards into `total` (and
 * today's and yesterday's day totals), and marks the goal COMPLETED at its
 * target. Recomputed from the shards each time, so running twice changes
 * nothing (FN4). Uses sum() aggregations: about one read per goal per field.
 * Skipped, at one read, when no shard moved (`totalsDue`; `force` recounts).
 */
export async function runSangatTotals(
  db: Firestore,
  now: Date,
  opts: { force?: boolean } = {},
): Promise<{ goalsUpdated: number; skipped?: true }> {
  if (!opts.force && !(await totalsDue(db, now))) return { goalsUpdated: 0, skipped: true };
  const today = dayIst(now);
  const yesterday = addDays(today, -1);
  const groups = await db.collection('groups').where('kind', '==', 'BUILT_IN').where('status', '==', 'ACTIVE').get();
  let goalsUpdated = 0;
  for (const g of groups.docs) {
    const goalId = g.get('currentGoalId') as string | null;
    if (!goalId) continue;
    const goalRef = g.ref.collection('goals').doc(goalId);
    const goalSnap = await goalRef.get();
    if (!goalSnap.exists || goalSnap.get('status') !== 'ACTIVE') continue;
    // Three separate queries: a query with several aggregations only counts
    // documents that hold every field, and a shard may lack a day.
    const shards = goalRef.collection('shards');
    const sumOf = async (field: string | FieldPath) =>
      Math.max(0, (await shards.aggregate({ s: AggregateField.sum(field) }).get()).data().s ?? 0);
    const [total, dayToday, dayYesterday] = await Promise.all([
      sumOf('count'),
      sumOf(new FieldPath('days', today)),
      sumOf(new FieldPath('days', yesterday)),
    ]);
    const changed = await db.runTransaction(async (tx) => {
      const s = await tx.get(goalRef);
      const goal = s.data() as GoalDoc | undefined;
      if (!goal || goal.status !== 'ACTIVE') return false;
      const completes = total >= goal.target;
      const same =
        goal.total === total &&
        (goal.dayTotals?.[today] ?? 0) === dayToday &&
        (goal.dayTotals?.[yesterday] ?? 0) === dayYesterday &&
        !completes;
      if (same) return false;
      const args: unknown[] = [
        new FieldPath('dayTotals', today),
        dayToday,
        new FieldPath('dayTotals', yesterday),
        dayYesterday,
      ];
      if (completes) args.push(new FieldPath('status'), 'COMPLETED', new FieldPath('completedAt'), FieldValue.serverTimestamp());
      tx.update(goalRef, new FieldPath('total'), total, ...args);
      return true;
    });
    if (changed) goalsUpdated++;
  }
  return { goalsUpdated };
}

/** Writes goals/{goalId}/members/{key} { memberKey, contribution } for a finished built-in goal (§6.3). */
async function archiveContributions(db: Firestore, groupRef: DocumentReference, goalId: string): Promise<number> {
  const members = await groupRef.collection('members').where('contributionGoalId', '==', goalId).get();
  const writer = db.bulkWriter();
  let n = 0;
  for (const m of members.docs) {
    const c = (m.get('contribution') as number) ?? 0;
    if (c <= 0) continue;
    void writer.set(groupRef.collection('goals').doc(goalId).collection('members').doc(m.id), {
      memberKey: m.id,
      contribution: c,
    });
    n++;
  }
  await writer.close();
  return n;
}

/**
 * The goal that follows a finished one (BI4, CG6 as of 2026-12-05): a
 * built-in group's from its template, which the admin may have edited; a
 * custom group's the same bani or minutes, target and length as the goal
 * that was met.
 */
export function nextGoalTemplate(group: GroupDoc, goal: GoalDoc): GoalTemplate | null {
  if (group.kind === 'BUILT_IN') return group.goalTemplate ?? null;
  return {
    type: goal.type,
    baniId: goal.type === 'BANI' ? goal.baniId : null,
    simranMinutes: null,
    target: goal.target,
    lengthDays: Math.max(1, diffDays(goal.startDay, goal.endDay) + 1),
  };
}

/**
 * 00:05 IST daily: expires goals past their end day; makes those custom
 * groups INACTIVE (CG6); starts the next goal of each built-in group whose
 * goal completed or expired (BI4), and of each custom group whose goal
 * completed (CG6, owner 2026-12-05), keeping every member. A custom group
 * ended on its target before that rule (INACTIVE, TARGET_MET) is reopened
 * the same way. Every step checks before it writes, and goal ids are
 * deterministic, so a second run does nothing (FN4).
 */
export async function runSangatRollover(
  db: Firestore,
  now: Date,
): Promise<{ expired: number; groupsEnded: number; goalsStarted: number; groupsReopened: number }> {
  const today = dayIst(now);
  let expired = 0;
  let groupsEnded = 0;
  let goalsStarted = 0;
  let groupsReopened = 0;

  // 1. Goals past their end day.
  const due = await db.collectionGroup('goals').where('status', '==', 'ACTIVE').where('endDay', '<', today).get();
  for (const d of due.docs) {
    const groupRef = d.ref.parent.parent;
    if (!groupRef || groupRef.parent.id !== 'groups') continue;
    const ended = await db.runTransaction(async (tx) => {
      const [gs, gl] = await Promise.all([tx.get(groupRef), tx.get(d.ref)]);
      const goal = gl.data() as GoalDoc | undefined;
      if (!goal || goal.status !== 'ACTIVE' || goal.endDay >= today) return { expired: false, ended: false };
      tx.update(d.ref, { status: 'EXPIRED' });
      const group = gs.data() as GroupDoc | undefined;
      if (group && group.kind === 'CUSTOM' && group.status === 'ACTIVE' && group.currentGoalId === d.id) {
        tx.update(groupRef, { status: 'INACTIVE', endedOn: today, endReason: 'END_DATE', updatedAt: FieldValue.serverTimestamp() });
        return { expired: true, ended: true };
      }
      return { expired: true, ended: false };
    });
    if (ended.expired) expired++;
    if (ended.ended) groupsEnded++;
  }

  // 2. Groups whose goal has finished: archive, then the next goal, same members.
  const [builtIn, custom, metBefore] = await Promise.all([
    db.collection('groups').where('kind', '==', 'BUILT_IN').where('status', '==', 'ACTIVE').get(),
    db.collection('groups').where('kind', '==', 'CUSTOM').where('status', '==', 'ACTIVE').get(),
    db.collection('groups').where('kind', '==', 'CUSTOM').where('status', '==', 'INACTIVE').where('endReason', '==', 'TARGET_MET').get(),
  ]);
  for (const g of [...builtIn.docs, ...custom.docs, ...metBefore.docs]) {
    const group = g.data() as GroupDoc;
    if (!group.currentGoalId) continue;
    const goalRef = g.ref.collection('goals').doc(group.currentGoalId);
    const goalSnap = await goalRef.get();
    if (!goalSnap.exists) continue;
    const goal = goalSnap.data() as GoalDoc;
    if (goal.status === 'ACTIVE') continue;
    // A custom group whose goal expired unmet has ended (step 1, CG6).
    if (group.kind === 'CUSTOM' && goal.status !== 'COMPLETED') continue;
    if (!nextGoalTemplate(group, goal)) continue;
    if (!goal.archivedAt) {
      await archiveContributions(db, g.ref, goalSnap.id);
      await goalRef.update({ archivedAt: FieldValue.serverTimestamp() });
    }
    const started = await db.runTransaction(async (tx) => {
      const fresh = (await tx.get(g.ref)).data() as GroupDoc | undefined;
      if (!fresh || fresh.currentGoalId !== goalSnap.id) return null;
      const reopen = fresh.kind === 'CUSTOM' && fresh.status === 'INACTIVE' && fresh.endReason === 'TARGET_MET';
      if (fresh.status !== 'ACTIVE' && !reopen) return null;
      const template = nextGoalTemplate(fresh, goal);
      if (!template) return null;
      writeGoalFromTemplate(tx, g.ref, template, goal.sequence + 1, today);
      if (reopen) tx.update(g.ref, { status: 'ACTIVE', endedOn: null, endReason: null });
      return { reopen };
    });
    if (started) goalsStarted++;
    if (started?.reopen) groupsReopened++;
  }
  logger.info('sangatRollover', { today, expired, groupsEnded, goalsStarted, groupsReopened });
  return { expired, groupsEnded, goalsStarted, groupsReopened };
}

/**
 * What a profile update changes on that person's member rows: the name
 * (and `sortName`) when the name changed, the city (08-sangat GG2) when the
 * city changed. Null when neither did, which is every other profile write
 * (lastSeenDay, email, quota), so those cost no query.
 */
export function profileSyncChange(
  before: { name?: unknown; cityId?: unknown; cityName?: unknown } | undefined,
  after: { name?: unknown; cityId?: unknown; cityName?: unknown } | undefined,
): { name?: string; cityId?: string; cityName?: string | null } | null {
  if (!after) return null;
  const change: { name?: string; cityId?: string; cityName?: string | null } = {};
  if (typeof after.name === 'string' && before?.name !== after.name) change.name = after.name;
  if (typeof after.cityId === 'string' && before?.cityId !== after.cityId) change.cityId = after.cityId;
  // 01-accounts §5.2: a typed city's name travels with it (null for a listed one).
  const nameOf = (x: unknown) => (typeof x === 'string' ? x : null);
  if (nameOf(before?.cityName) !== nameOf(after.cityName)) change.cityName = nameOf(after.cityName);
  return Object.keys(change).length > 0 ? change : null;
}

/**
 * On a profile update: when the name or the city changed, update `name` and
 * `sortName`, or `cityId`, on that member's rows in every group. Writes
 * member rows, never the profile that triggered it (FN3); skips rows already
 * right (FN4).
 */
export async function runSangatProfileSync(
  db: Firestore,
  profileId: string,
  before: { name?: unknown; cityId?: unknown } | undefined,
  after: { name?: unknown; cityId?: unknown } | undefined,
): Promise<{ rowsUpdated: number }> {
  const change = profileSyncChange(before, after);
  if (!change) return { rowsUpdated: 0 };
  const key = `p_${profileId}`;
  const rows = await db.collectionGroup('members').where('memberKey', '==', key).get();
  const writer = db.bulkWriter();
  let rowsUpdated = 0;
  for (const r of rows.docs) {
    // Only groups/{g}/members/{k}; the per-goal archive rows carry no name or city.
    if (r.ref.parent.parent?.parent.id !== 'groups') continue;
    const m = r.data() as MemberDoc;
    const update: Record<string, unknown> = {};
    if (change.name !== undefined && (m.name !== change.name || m.sortName !== sortNameOf(change.name))) {
      update.name = change.name;
      update.sortName = sortNameOf(change.name);
    }
    if (change.cityId !== undefined && m.cityId !== change.cityId) update.cityId = change.cityId;
    if (Object.keys(update).length === 0) continue;
    void writer.update(r.ref, { ...update, updatedAt: FieldValue.serverTimestamp() });
    rowsUpdated++;
  }
  await writer.close();
  return { rowsUpdated };
}
