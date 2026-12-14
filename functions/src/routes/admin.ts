// Admin endpoints (11-admin §5, ARCHITECTURE §6.6), all under /api/v1/admin,
// admin-only (AC3). Every change writes adminAudit (AC5).
import { deleteProfile } from '../profile/delete';
import { Router } from 'express';
import type { DocumentReference, Firestore } from 'firebase-admin/firestore';
import { AggregateField, FieldPath, FieldValue, Timestamp } from 'firebase-admin/firestore';
import { COUNT_BASE_DEFAULT, COUNT_BASE_DOC, COUNT_BASE_MAX, LIVE_BASE_DEFAULT, forgetCountBase, validCountBase } from '../count-base';
import { CUSTOM_GROUP_MAX_MEMBERS, CUSTOM_GROUPS_ACTIVE_DEFAULT, GROUP_LIMIT_MAX, GROUP_LIMIT_MIN } from '../config';
import type { Deps, VerifiedToken } from '../deps';
import { ApiError, Errors } from '../errors';
import { bodyOf, h, param, queryString } from '../http';
import { adminOwnerUid, indexIsLive, type ProfileDoc } from '../profile/profile';
import { BANIS, CITIES, cityOf, LISTED_CITIES, TIME_ZONES } from '../reference';
import { noteCityUse } from '../presence/city-use';
import { goalDto, GoalDoc, GroupDoc, MemberDoc, profileIdOfKey, profileMemberKey } from '../sangat/model';
import { refreshTokenGroups } from '../sangat/tokenGroups';
import { parseNames, parseTemplate, writeGoalFromTemplate } from '../sangat/goals';
import { addDays, dayIst, istDayStart, toIso } from '../time';
import { emailHashOf, emailNormalizedOf, normalizeEmail, validateProfileInput } from '../validation';
import { runSangatTotals } from '../jobs/sangat';
import { deleteGroupEverywhere, writeJoin } from './sangat';

const notFound = () => Errors.notFound('Not found');
const PAGE = 50;

export async function audit(db: Firestore, by: string, action: string, target: string, before: unknown, after: unknown) {
  await db.collection('adminAudit').add({
    action,
    target,
    before: before ?? null,
    after: after ?? null,
    by,
    at: FieldValue.serverTimestamp(),
  });
}

/** Firestore values to plain JSON for the audit row and the website. */
function plain(v: unknown): unknown {
  if (v === null || v === undefined) return null;
  if (v instanceof Timestamp) return v.toDate().toISOString();
  if (Array.isArray(v)) return v.map(plain);
  if (typeof v === 'object') return Object.fromEntries(Object.entries(v as Record<string, unknown>).map(([k, x]) => [k, plain(x)]));
  return v;
}

function adminGroupDto(id: string, g: GroupDoc, goal: { id: string; doc: GoalDoc } | null, today: string) {
  return {
    groupId: id,
    kind: g.kind,
    name: g.name ?? null,
    names: g.names ?? null,
    status: g.status,
    creatorKey: g.creatorKey ?? null,
    memberCount: g.memberCount,
    endedOn: g.endedOn ?? null,
    endReason: g.endReason ?? null,
    goalTemplate: g.goalTemplate ?? null,
    currentGoal: goal ? goalDto(goal.id, goal.doc, today) : null,
    createdAt: toIso(g.createdAt),
  };
}

async function currentGoal(db: Firestore, groupId: string, g: GroupDoc) {
  if (!g.currentGoalId) return null;
  const s = await db.doc(`groups/${groupId}/goals/${g.currentGoalId}`).get();
  return s.exists ? { id: s.id, doc: s.data() as GoalDoc } : null;
}

/** People listed a page at a time (GET /people/all). */
const PEOPLE_PAGE = 50;

export function adminRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();
  const P = '/api/v1/admin';
  const by = (res: { locals: Record<string, unknown> }) => (res.locals.token as VerifiedToken).email ?? 'admin';

  // 4.1 Dashboard: counted when the page opens; nothing polls.
  r.get(
    `${P}/dashboard`,
    h(async (_req, res) => {
      const now = clock.now();
      const today = dayIst(now);
      const profiles = db.collection('profiles');
      const days = Array.from({ length: 30 }, (_, i) => addDays(today, -29 + i));
      const [opened, total, perDay, activeCustom, builtIn, paath, openReports] = await Promise.all([
        profiles.where('lastSeenDay', '==', today).count().get(),
        profiles.count().get(),
        Promise.all(
          days.map((d) =>
            profiles
              .where('createdAt', '>=', Timestamp.fromDate(istDayStart(d)))
              .where('createdAt', '<', Timestamp.fromDate(istDayStart(addDays(d, 1))))
              .count()
              .get()
              .then((s) => ({ day: d, count: s.data().count })),
          ),
        ),
        db.collection('groups').where('kind', '==', 'CUSTOM').where('status', '==', 'ACTIVE').count().get(),
        db.collection('groups').where('kind', '==', 'BUILT_IN').get(),
        db
          .collection('contributions')
          .where('day', '==', today)
          .where('retracted', '==', false)
          .aggregate({ n: AggregateField.sum('countedCount') })
          .get(),
        db.collection('groupReports').where('status', '==', 'OPEN').count().get(),
      ]);
      const builtInGroups = await Promise.all(
        builtIn.docs.map(async (d) => adminGroupDto(d.id, d.data() as GroupDoc, await currentGoal(db, d.id, d.data() as GroupDoc), today)),
      );
      res.json({
        day: today,
        openedToday: opened.data().count,
        totalProfiles: total.data().count,
        newProfilesPerDay: perDay,
        activeCustomGroups: activeCustom.data().count,
        builtInGroups,
        sangatPaathToday: paath.data().n ?? 0,
        openReports: openReports.data().count,
      });
    }),
  );

  // 4.1a The count base (owner, 2026-12-08): the number added to every live
  // group's "listening" and to the Simran tab's "here today" on the phones.
  r.get(
    `${P}/count-base`,
    h(async (_req, res) => {
      const snap = await db.doc(COUNT_BASE_DOC).get();
      const v = snap.get('base');
      const l = snap.get('liveBase');
      res.json({
        base: validCountBase(v) ? v : COUNT_BASE_DEFAULT,
        liveBase: validCountBase(l) ? l : LIVE_BASE_DEFAULT,
        stored: snap.exists,
        updatedAt: toIso(snap.get('updatedAt')),
        updatedBy: (snap.get('updatedBy') as string | undefined) ?? null,
      });
    }),
  );

  r.put(
    `${P}/count-base`,
    h(async (req, res) => {
      // `base` is required; `liveBase` (CT4a) is optional and kept as it was
      // when an older admin page leaves it out.
      const body = bodyOf(req);
      const base = body.base;
      if (!validCountBase(base)) throw Errors.validation({ base: `base must be a whole number from 0 to ${COUNT_BASE_MAX}` });
      if (body.liveBase !== undefined && !validCountBase(body.liveBase)) {
        throw Errors.validation({ liveBase: `liveBase must be a whole number from 0 to ${COUNT_BASE_MAX}` });
      }
      const ref = db.doc(COUNT_BASE_DOC);
      const before = await ref.get();
      const kept = before.get('liveBase');
      const liveBase = body.liveBase !== undefined ? (body.liveBase as number) : validCountBase(kept) ? kept : LIVE_BASE_DEFAULT;
      await ref.set({ base, liveBase, updatedBy: by(res), updatedAt: FieldValue.serverTimestamp() });
      await audit(
        db,
        by(res),
        'SET_COUNT_BASE',
        COUNT_BASE_DOC,
        before.exists ? { base: before.get('base'), liveBase: before.get('liveBase') ?? null } : null,
        { base, liveBase },
      );
      forgetCountBase();
      res.json({ result: 'COUNT_BASE_SET', base, liveBase });
    }),
  );

  // GET /groups?kind=&status=&cursor=
  r.get(
    `${P}/groups`,
    h(async (req, res) => {
      const kind = queryString(req, 'kind');
      const status = queryString(req, 'status');
      const cursor = queryString(req, 'cursor');
      if (kind && kind !== 'BUILT_IN' && kind !== 'CUSTOM') throw Errors.validation({ kind: 'kind must be BUILT_IN or CUSTOM' });
      if (status && !['ACTIVE', 'INACTIVE', 'DISABLED'].includes(status)) {
        throw Errors.validation({ status: 'status must be ACTIVE, INACTIVE or DISABLED' });
      }
      let q: FirebaseFirestore.Query = db.collection('groups');
      if (kind) q = q.where('kind', '==', kind);
      if (status) q = q.where('status', '==', status);
      q = q.orderBy(FieldPath.documentId());
      if (cursor) q = q.startAfter(cursor);
      const snap = await q.limit(PAGE + 1).get();
      const docs = snap.docs.slice(0, PAGE);
      const today = dayIst(clock.now());
      const groups = await Promise.all(
        docs.map(async (d) => adminGroupDto(d.id, d.data() as GroupDoc, await currentGoal(db, d.id, d.data() as GroupDoc), today)),
      );
      res.json({ groups, next: snap.docs.length > PAGE ? docs[docs.length - 1].id : null });
    }),
  );

  // GET /groups/{groupId}: one group, for the report page (4.3).
  r.get(
    `${P}/groups/:groupId`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const snap = await db.doc(`groups/${id}`).get();
      if (!snap.exists) throw notFound();
      const g = snap.data() as GroupDoc;
      res.json({ group: adminGroupDto(id, g, await currentGoal(db, id, g), dayIst(clock.now())) });
    }),
  );

  // POST /groups/built-in { names, goalTemplate }
  r.post(
    `${P}/groups/built-in`,
    h(async (req, res) => {
      const b = bodyOf(req);
      const names = parseNames(b.names);
      const template = parseTemplate(b.goalTemplate);
      const fields = { ...(names.ok ? {} : names.fields), ...(template.ok ? {} : template.fields) };
      if (!names.ok || !template.ok) throw Errors.validation(fields);
      const ref = db.collection('groups').doc();
      const ts = FieldValue.serverTimestamp();
      const doc = {
        kind: 'BUILT_IN',
        name: null,
        names: names.value,
        creatorKey: null,
        status: 'ACTIVE',
        endedOn: null,
        endReason: null,
        currentGoalId: null,
        memberCount: 0,
        inviteCode: null,
        inviteExpiresAt: null,
        goalTemplate: template.value,
        createdAt: ts,
        updatedAt: ts,
      };
      await ref.create(doc);
      await audit(db, by(res), 'CREATE_BUILT_IN_GROUP', `groups/${ref.id}`, null, { names: names.value, goalTemplate: template.value });
      const g = (await ref.get()).data() as GroupDoc;
      res.status(201).json({ group: adminGroupDto(ref.id, g, null, dayIst(clock.now())) });
    }),
  );

  // PATCH /groups/{groupId} { names?, goalTemplate?, status? }
  r.patch(
    `${P}/groups/:groupId`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const b = bodyOf(req);
      const ref = db.doc(`groups/${id}`);
      const out = await db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        if (!snap.exists) throw notFound();
        const g = snap.data() as GroupDoc;
        const update: Record<string, unknown> = {};
        const fields: Record<string, string> = {};
        if (b.names !== undefined) {
          if (g.kind !== 'BUILT_IN') fields.names = 'Only built-in groups have three names';
          else {
            const n = parseNames(b.names);
            if (n.ok) update.names = n.value;
            else Object.assign(fields, n.fields);
          }
        }
        let goalChange: { ref: DocumentReference; before: { target: number; endDay: string }; after: { target: number; endDay: string } } | null = null;
        if (b.goalTemplate !== undefined) {
          if (g.kind !== 'BUILT_IN') fields.goalTemplate = 'Only built-in groups have a goal template';
          else {
            const t = parseTemplate(b.goalTemplate);
            if (t.ok) {
              update.goalTemplate = t.value;
              // 4.2: the template applies to the running goal too -- its target
              // and length, never its bani, which its total was counted in.
              if (g.currentGoalId) {
                const goalRef = ref.collection('goals').doc(g.currentGoalId);
                const goal = (await tx.get(goalRef)).data() as GoalDoc | undefined;
                if (goal && goal.status === 'ACTIVE') {
                  const today = dayIst(clock.now());
                  const end = addDays(goal.startDay, t.value.lengthDays - 1);
                  const after = { target: t.value.target, endDay: end < today ? today : end };
                  if (after.target !== goal.target || after.endDay !== goal.endDay) {
                    goalChange = { ref: goalRef, before: { target: goal.target, endDay: goal.endDay }, after };
                  }
                }
              }
            } else Object.assign(fields, t.fields);
          }
        }
        if (b.status !== undefined) {
          if (b.status === 'DISABLED') {
            if (g.status !== 'DISABLED') {
              update.status = 'DISABLED';
              update.statusBeforeDisable = g.status;
            }
          } else if (b.status === 'ACTIVE') {
            if (g.status === 'DISABLED') {
              update.status = g.statusBeforeDisable ?? 'ACTIVE';
              update.statusBeforeDisable = null;
            }
          } else fields.status = 'status must be ACTIVE or DISABLED';
        }
        if (Object.keys(fields).length > 0) throw Errors.validation(fields);
        if (Object.keys(update).length > 0) tx.update(ref, { ...update, updatedAt: FieldValue.serverTimestamp() });
        if (goalChange) tx.update(goalChange.ref, goalChange.after);
        const before: Record<string, unknown> = Object.fromEntries(Object.keys(update).map((k) => [k, plain((g as unknown as Record<string, unknown>)[k])]));
        const after: Record<string, unknown> = plain(update) as Record<string, unknown>;
        if (goalChange) {
          before.currentGoal = goalChange.before;
          after.currentGoal = goalChange.after;
        }
        return { before, after };
      });
      await audit(db, by(res), 'UPDATE_GROUP', `groups/${id}`, out.before, out.after);
      // A target at or under the total completes the goal now: sangatTotals
      // only recounts when a shard moves or on the hour (08-sangat §7.14).
      if (out.after.currentGoal) await runSangatTotals(db, clock.now(), { force: true });
      const g = (await ref.get()).data() as GroupDoc;
      res.json({ group: adminGroupDto(id, g, await currentGoal(db, id, g), dayIst(clock.now())) });
    }),
  );

  // POST /groups/{groupId}/start: the first goal of a built-in group, from today (IST).
  r.post(
    `${P}/groups/:groupId/start`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const ref = db.doc(`groups/${id}`);
      const today = dayIst(clock.now());
      const goalId = await db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        if (!snap.exists) throw notFound();
        const g = snap.data() as GroupDoc;
        if (g.kind !== 'BUILT_IN') throw Errors.validation({ groupId: 'Only built-in groups are started here' });
        if (g.currentGoalId) throw new ApiError(409, 'GOAL_ALREADY_SET', 'This group has already been started');
        if (!g.goalTemplate) throw Errors.validation({ goalTemplate: 'Set a goal template first' });
        return writeGoalFromTemplate(tx, ref, g.goalTemplate, 1, today);
      });
      await audit(db, by(res), 'START_GROUP', `groups/${id}`, null, { goalId, startDay: today });
      const g = (await ref.get()).data() as GroupDoc;
      res.json({ group: adminGroupDto(id, g, await currentGoal(db, id, g), today) });
    }),
  );

  // DELETE /groups/{groupId} { confirmName }
  r.delete(
    `${P}/groups/:groupId`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const ref = db.doc(`groups/${id}`);
      const snap = await ref.get();
      if (!snap.exists) throw notFound();
      const g = snap.data() as GroupDoc;
      const name = g.kind === 'BUILT_IN' ? (g.names?.en ?? '') : (g.name ?? '');
      const confirm = bodyOf(req).confirmName;
      if (typeof confirm !== 'string' || confirm.trim() !== name.trim()) {
        throw new ApiError(409, 'CONFIRM_MISMATCH', 'The name typed does not match the group');
      }
      await ref.update({ status: 'DISABLED', updatedAt: FieldValue.serverTimestamp() });
      await deleteGroupEverywhere(db, id, g.inviteCode ?? null);
      await audit(db, by(res), 'DELETE_GROUP', `groups/${id}`, plain(g), null);
      res.json({ result: 'GROUP_DELETED', groupId: id });
    }),
  );

  // GET /groups/{groupId}/history: past goals.
  r.get(
    `${P}/groups/:groupId/history`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const gSnap = await db.doc(`groups/${id}`).get();
      if (!gSnap.exists) throw notFound();
      const g = gSnap.data() as GroupDoc;
      const goals = await db.collection(`groups/${id}/goals`).orderBy('sequence', 'desc').get();
      const today = dayIst(clock.now());
      const past = await Promise.all(
        goals.docs
          .filter((d) => d.get('status') !== 'ACTIVE')
          .map(async (d) => {
            const memberCount =
              // A finished goal's contributions are archived for both kinds since 2026-12-05 (CG6).
              g.kind === 'BUILT_IN' || d.get('archivedAt') ? (await d.ref.collection('members').count().get()).data().count : g.memberCount;
            return { ...goalDto(d.id, d.data() as GoalDoc, today), memberCount };
          }),
      );
      res.json({ goals: past });
    }),
  );

  // GET /groups/{groupId}/members?after=<memberKey> (4.3a, owner 2026-12-05):
  // the group's member rows, names first as in the app (VS4), 50 a page,
  // with left and removed rows marked.
  r.get(
    `${P}/groups/:groupId/members`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const groupRef = db.doc(`groups/${id}`);
      if (!(await groupRef.get()).exists) throw notFound();
      let q = groupRef.collection('members').orderBy('sortName').limit(PAGE);
      const after = queryString(req, 'after');
      if (after) {
        const cursor = await groupRef.collection('members').doc(after).get();
        if (!cursor.exists) throw Errors.validation({ after: 'Not a member of this group' });
        q = q.startAfter(cursor);
      }
      const snap = await q.get();
      const keys = snap.docs.map((d) => d.id);
      res.json({
        members: snap.docs.map((d) => {
          const m = d.data() as MemberDoc;
          return {
            memberKey: d.id,
            profileId: profileIdOfKey(d.id),
            name: m.name ?? null,
            role: m.role,
            status: m.status,
            joinedDay: m.joinedDay ?? null,
            contribution: m.contribution ?? 0,
            contributionGoalId: m.contributionGoalId ?? null,
          };
        }),
        next: snap.docs.length === PAGE ? keys[keys.length - 1] : null,
      });
    }),
  );

  // POST /groups/{groupId}/members { profileId } (4.3a): the admin adds a
  // person with a profile to a built-in or a custom group, as a join would
  // (MB3), with no invite and nothing sent to them. Only an active group,
  // and a custom one only under its member limit.
  r.post(
    `${P}/groups/:groupId/members`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const profileId = bodyOf(req).profileId;
      if (typeof profileId !== 'string' || profileId === '' || profileId.includes('/')) {
        throw Errors.validation({ profileId: 'Choose a person' });
      }
      const groupRef = db.doc(`groups/${id}`);
      const now = clock.now();
      const out = await db.runTransaction(async (tx) => {
        const [gSnap, pSnap] = await Promise.all([tx.get(groupRef), tx.get(db.doc(`profiles/${profileId}`))]);
        if (!gSnap.exists) throw notFound();
        const p = pSnap.data() as ProfileDoc | undefined;
        if (!p) throw Errors.validation({ profileId: 'Not a profile' });
        const g = gSnap.data() as GroupDoc;
        if (g.status === 'DISABLED') throw new ApiError(409, 'GROUP_DISABLED', 'This group is disabled. Enable it first.');
        if (g.status !== 'ACTIVE') throw new ApiError(409, 'GROUP_INACTIVE', 'This group has ended.');
        const key = profileMemberKey(profileId);
        const mSnap = await tx.get(groupRef.collection('members').doc(key));
        if (mSnap.exists && mSnap.get('status') === 'ACTIVE') return { result: 'ALREADY_MEMBER', key, p };
        if (g.kind === 'CUSTOM' && g.memberCount >= CUSTOM_GROUP_MAX_MEMBERS) throw new ApiError(409, 'GROUP_FULL', 'This group is full.');
        writeJoin(db, tx, groupRef, { memberKey: key, name: p.name, cityId: p.cityId ?? null }, mSnap.exists ? (mSnap.data() as MemberDoc) : null, now);
        return { result: 'MEMBER_ADDED', key, p };
      });
      if (out.result === 'MEMBER_ADDED') {
        await refreshTokenGroups(db, out.p.ownerUid, out.key);
        await audit(db, by(res), 'ADD_MEMBER', `groups/${id}/members/${out.key}`, null, { name: out.p.name });
      }
      res.json({ result: out.result, groupId: id, memberKey: out.key });
    }),
  );

  // DELETE /groups/{groupId}/members/{memberKey} (4.3a): as the creator's
  // Remove (MB4): the row shows as removed, the contributions stay. A custom
  // group's creator cannot be removed (CG9).
  r.delete(
    `${P}/groups/:groupId/members/:memberKey`,
    h(async (req, res) => {
      const id = param(req, 'groupId');
      const key = param(req, 'memberKey');
      const groupRef = db.doc(`groups/${id}`);
      const name = await db.runTransaction(async (tx) => {
        const gSnap = await tx.get(groupRef);
        if (!gSnap.exists) throw notFound();
        const ref = groupRef.collection('members').doc(key);
        const snap = await tx.get(ref);
        if (!snap.exists || snap.get('status') !== 'ACTIVE') throw new ApiError(404, 'MEMBER_NOT_FOUND', 'Member not found');
        if (snap.get('role') === 'CREATOR') {
          throw new ApiError(409, 'CREATOR_CANNOT_BE_REMOVED', 'The person who started a group cannot be removed from it');
        }
        const ts = FieldValue.serverTimestamp();
        tx.update(ref, { status: 'REMOVED', updatedAt: ts });
        tx.update(groupRef, { memberCount: FieldValue.increment(-1), updatedAt: ts });
        tx.set(db.doc(`memberships/${key}`), { groupIds: FieldValue.arrayRemove(id), updatedAt: ts }, { merge: true });
        return (snap.get('name') as string | null) ?? null;
      });
      const profileId = profileIdOfKey(key);
      if (profileId) {
        const p = await db.doc(`profiles/${profileId}`).get();
        if (p.exists) await refreshTokenGroups(db, p.get('ownerUid') as string, key);
      }
      await audit(db, by(res), 'REMOVE_MEMBER', `groups/${id}/members/${key}`, { name }, null);
      res.json({ result: 'MEMBER_REMOVED', groupId: id, memberKey: key });
    }),
  );

  // GET /reports?status=
  r.get(
    `${P}/reports`,
    h(async (req, res) => {
      const status = queryString(req, 'status');
      if (status && !['OPEN', 'ACTIONED', 'DISMISSED'].includes(status)) {
        throw Errors.validation({ status: 'status must be OPEN, ACTIONED or DISMISSED' });
      }
      let q: FirebaseFirestore.Query = db.collection('groupReports');
      if (status) q = q.where('status', '==', status);
      const snap = await q.orderBy('createdAt', 'desc').limit(200).get();
      const groupIds = [...new Set(snap.docs.map((d) => d.get('groupId') as string))];
      const info = new Map<string, { name: string | null; kind: string | null; status: string | null; reports: number }>();
      await Promise.all(
        groupIds.map(async (gid) => {
          const [g, n] = await Promise.all([
            db.doc(`groups/${gid}`).get(),
            db.collection('groupReports').where('groupId', '==', gid).count().get(),
          ]);
          const gd = g.data() as GroupDoc | undefined;
          info.set(gid, {
            name: gd ? (gd.name ?? gd.names?.en ?? null) : null,
            kind: gd?.kind ?? null,
            status: gd?.status ?? null,
            reports: n.data().count,
          });
        }),
      );
      const reports = snap.docs.map((d) => {
        const gi = info.get(d.get('groupId') as string);
        return {
          reportId: d.id,
          groupId: d.get('groupId') as string,
          groupName: gi?.name ?? null,
          groupKind: gi?.kind ?? null,
          groupStatus: gi?.status ?? null,
          reportsForGroup: gi?.reports ?? 0,
          memberKey: d.get('memberKey') as string,
          reason: d.get('reason') as string,
          note: (d.get('note') as string | null) ?? null,
          status: d.get('status') as string,
          createdAt: toIso(d.get('createdAt')),
        };
      });
      // 4.3: open reports first.
      reports.sort((a, b) => (a.status === 'OPEN' ? 0 : 1) - (b.status === 'OPEN' ? 0 : 1));
      res.json({ reports });
    }),
  );

  // PATCH /reports/{reportId} { status }
  r.patch(
    `${P}/reports/:reportId`,
    h(async (req, res) => {
      const id = param(req, 'reportId');
      const status = bodyOf(req).status;
      if (status !== 'DISMISSED' && status !== 'ACTIONED') throw Errors.validation({ status: 'status must be DISMISSED or ACTIONED' });
      const ref = db.doc(`groupReports/${id}`);
      const snap = await ref.get();
      if (!snap.exists) throw notFound();
      await ref.update({ status });
      await audit(db, by(res), 'UPDATE_REPORT', `groupReports/${id}`, { status: snap.get('status') }, { status });
      res.json({ result: 'REPORT_UPDATED', reportId: id, status });
    }),
  );

  // GET /people/all?after=<profileId>: every registered person, newest
  // first, 50 a page (owner, 2026-11-19: "see all the users who registered").
  // Full details, for the one admin only: name, city, email and whether it
  // is confirmed, phone, joined, the last IST day the app was opened, and the
  // groups they are in. No index: a single orderBy on createdAt.
  r.get(
    `${P}/people/all`,
    h(async (req, res) => {
      const after = queryString(req, 'after');
      let q = db.collection('profiles').orderBy('createdAt', 'desc').limit(PEOPLE_PAGE);
      if (after) {
        const cursor = await db.doc(`profiles/${after}`).get();
        if (!cursor.exists) throw Errors.validation({ after: 'Not a profile' });
        q = q.startAfter(cursor);
      }
      const [page, total] = await Promise.all([q.get(), db.collection('profiles').count().get()]);
      const profiles = page.docs.map((d) => d.data() as ProfileDoc);
      const memberships = profiles.length
        ? await db.getAll(...profiles.map((p) => db.doc(`memberships/p_${p.profileId}`)))
        : [];
      const groupIds = [...new Set(memberships.flatMap((m) => (m.exists ? ((m.get('groupIds') as string[]) ?? []) : [])))];
      const groupDocs = groupIds.length ? await db.getAll(...groupIds.map((id) => db.doc(`groups/${id}`))) : [];
      const groupName = new Map(
        groupDocs.filter((g) => g.exists).map((g) => [g.id, ((g.get('names') as { en?: string } | undefined)?.en ?? (g.get('name') as string)) ?? g.id]),
      );
      res.json({
        total: total.data().count,
        people: profiles.map((p, i) => ({
          profileId: p.profileId,
          name: p.name,
          cityId: p.cityId,
          city: cityLabelOf(p),
          email: p.email ?? null,
          emailVerified: p.emailVerified === true,
          phone: p.phone ?? null,
          createdAt: toIso(p.createdAt),
          lastSeenDay: p.lastSeenDay ?? null,
          addedByAdmin: p.addedByAdmin === true,
          groups: (memberships[i]?.exists ? ((memberships[i].get('groupIds') as string[]) ?? []) : []).map(
            (id) => groupName.get(id) ?? id,
          ),
        })),
        next: profiles.length === PEOPLE_PAGE ? profiles[profiles.length - 1].profileId : null,
      });
    }),
  );

  // GET /people/search?q= (4.3a): people to add to a group. An email is
  // looked up in the index; anything else matches names, case and accents
  // folded, over every profile (one read each: admin only, by hand). 20 at most.
  r.get(
    `${P}/people/search`,
    h(async (req, res) => {
      const raw = (queryString(req, 'q') ?? '').trim();
      if (raw.length < 2) throw Errors.validation({ q: 'Type at least two letters' });
      let found: ProfileDoc[] = [];
      if (raw.includes('@')) {
        const norm = emailNormalizedOf(normalizeEmail(raw));
        const idx = await db.doc(`emailIndex/${emailHashOf(norm)}`).get();
        const p = idx.exists ? ((await db.doc(`profiles/${idx.get('profileId') as string}`).get()).data() as ProfileDoc | undefined) : undefined;
        if (p && p.emailNormalized === norm) found = [p];
      } else {
        const q = foldName(raw);
        const snap = await db.collection('profiles').select('profileId', 'name', 'cityId', 'cityName', 'email').get();
        found = snap.docs
          .map((d) => ({ ...(d.data() as ProfileDoc), profileId: d.id }))
          .filter((p) => foldName(p.name ?? '').includes(q))
          .sort((a, b) => (a.name ?? '').localeCompare(b.name ?? ''))
          .slice(0, 20);
      }
      res.json({
        people: found.map((p) => ({ profileId: p.profileId, name: p.name, city: cityLabelOf(p), email: p.email ?? null })),
      });
    }),
  );

  // GET /people?email= (4.4)
  r.get(
    `${P}/people`,
    h(async (req, res) => {
      const email = normalizeEmail(queryString(req, 'email') ?? '');
      if (email === '') throw Errors.validation({ email: 'Please enter an email' });
      const norm = emailNormalizedOf(email);
      const idx = await db.doc(`emailIndex/${emailHashOf(norm)}`).get();
      if (!idx.exists) throw notFound();
      const pSnap = await db.doc(`profiles/${idx.get('profileId') as string}`).get();
      const p = pSnap.data() as ProfileDoc | undefined;
      if (!p || p.emailNormalized !== norm) throw notFound();
      const [active, limit] = await Promise.all([
        db
          .collection('groups')
          .where('creatorKey', '==', `p_${p.profileId}`)
          .where('kind', '==', 'CUSTOM')
          .where('status', '==', 'ACTIVE')
          .count()
          .get(),
        db.doc(`groupLimits/${p.profileId}`).get(),
      ]);
      res.json({
        person: {
          profileId: p.profileId,
          name: p.name,
          email: p.email,
          cityId: p.cityId,
          city: cityLabelOf(p),
          emailVerified: p.emailVerified,
          createdAt: toIso(p.createdAt),
          lastSeenDay: p.lastSeenDay ?? null,
          activeCustomGroups: active.data().count,
          groupLimit: limit.exists ? (limit.get('limit') as number) : CUSTOM_GROUPS_ACTIVE_DEFAULT,
        },
      });
    }),
  );

  // PUT /people/{profileId}/group-limit { limit }
  r.put(
    `${P}/people/:profileId/group-limit`,
    h(async (req, res) => {
      const profileId = param(req, 'profileId');
      const limit = bodyOf(req).limit;
      if (typeof limit !== 'number' || !Number.isInteger(limit) || limit < GROUP_LIMIT_MIN || limit > GROUP_LIMIT_MAX) {
        throw Errors.validation({ limit: `limit must be ${GROUP_LIMIT_MIN}–${GROUP_LIMIT_MAX}` });
      }
      const p = await db.doc(`profiles/${profileId}`).get();
      if (!p.exists) throw notFound();
      const ref = db.doc(`groupLimits/${profileId}`);
      const before = await ref.get();
      await ref.set({ limit, setBy: by(res), updatedAt: FieldValue.serverTimestamp() });
      await audit(db, by(res), 'SET_GROUP_LIMIT', `groupLimits/${profileId}`, before.exists ? { limit: before.get('limit') } : null, { limit });
      res.json({ result: 'GROUP_LIMIT_SET', profileId, limit });
    }),
  );

  // POST /people { name, cityId, email?, phone? } (4.4a, owner 2026-12-03):
  // the admin adds a person. Name and city are required, as in the app;
  // email and phone optional. Nothing is sent to the person and no install
  // owns the profile. With an email it is indexed like any other, so the
  // email cannot be used twice, and if they later set Hazri up with it the
  // app offers to bring this profile back (the restore link).
  r.post(
    `${P}/people`,
    h(async (req, res) => {
      const v = validateProfileInput(bodyOf(req));
      if ('fields' in v) throw Errors.validation(v.fields);
      const { name, email, phone, cityId, cityName } = v.value;
      const emailNormalized = email === null ? null : emailNormalizedOf(email);
      const emailHash = emailNormalized === null ? null : emailHashOf(emailNormalized);
      const profileRef = db.collection('profiles').doc();
      await db.runTransaction(async (tx) => {
        const index = emailHash === null || emailNormalized === null ? null : await indexIsLive(db, tx, emailHash, emailNormalized);
        if (index?.live) throw new ApiError(409, 'EMAIL_EXISTS', 'Somebody already has a profile with this email');
        const now = FieldValue.serverTimestamp();
        const doc: Omit<ProfileDoc, 'createdAt' | 'updatedAt'> & { createdAt: FieldValue; updatedAt: FieldValue } = {
          profileId: profileRef.id,
          ownerUid: adminOwnerUid(profileRef.id),
          name,
          email,
          emailNormalized,
          phone,
          cityId,
          cityName,
          lastSeenDay: null,
          emailVerified: false,
          emailVerifiedAt: null,
          createdAt: now,
          updatedAt: now,
          restoredAt: null,
          emailQuota: { lastSentAt: null, windowStartAt: null, countInWindow: 0 },
          pendingEmail: null,
          pendingEmailNormalized: null,
          addedByAdmin: true,
        };
        tx.create(profileRef, doc);
        noteCityUse(db, tx, cityId);
        if (emailHash !== null) tx.set(db.doc(`emailIndex/${emailHash}`), { profileId: profileRef.id, createdAt: now });
      });
      await audit(db, by(res), 'ADD_PROFILE', `profiles/${profileRef.id}`, null, { name, cityId, cityName, withEmail: email !== null, withPhone: phone !== null });
      res.status(201).json({ result: 'PROFILE_ADDED', profileId: profileRef.id, name });
    }),
  );

  // GET /cities?q=: the listed cities whose name starts a word with q (the
  // 92 first, then by population), 30 at most, for the Add person form
  // (4.4a); without q, the 92. `zones` is every time zone, for a city typed
  // by hand (01-accounts §5.2).
  r.get(
    `${P}/cities`,
    h(async (req, res) => {
      const q = foldName(queryString(req, 'q') ?? '');
      const found = q === ''
        ? CITIES
        : searchable().filter((s) => s.words.some((w) => w.startsWith(q)) || s.folded.startsWith(q)).slice(0, 30).map((s) => s.city);
      res.json({
        cities: found.map((c) => ({ id: c.id, country: c.country, name: c.name ?? c.id })),
        zones: q === '' ? TIME_ZONES.map((z) => ({ id: z.id, country: z.country })) : undefined,
      });
    }),
  );

  // GET /people/typed-cities (4.4b, owner 2026-12-03): every city typed by
  // hand, as typed, with its country, its time zone and how many people name
  // it, most first, so a city typed often can be added to the list.
  r.get(
    `${P}/people/typed-cities`,
    h(async (_req, res) => {
      const snap = await db
        .collection('profiles')
        .where('cityId', '>=', 'tz:')
        .where('cityId', '<', 'tz;')
        .select('cityId', 'cityName')
        .get();
      const byKey = new Map<string, { name: string; zone: string; country: string; people: number }>();
      for (const d of snap.docs) {
        const zone = (d.get('cityId') as string).slice(3);
        const name = ((d.get('cityName') as string | null) ?? '').trim();
        const key = `${foldName(name)}|${zone}`;
        const row = byKey.get(key) ?? { name, zone, country: cityOf(`tz:${zone}`)?.country ?? '', people: 0 };
        row.people++;
        // One spelling per city: the first written with capitals, as a place's name is.
        if (row.name === row.name.toLowerCase() && name !== name.toLowerCase()) row.name = name;
        byKey.set(key, row);
      }
      res.json({ cities: [...byKey.values()].sort((a, b) => b.people - a.people || a.name.localeCompare(b.name)) });
    }),
  );

  // DELETE /people/{profileId} (4.4, owner 2026-12-02): a person and
  // everything held about them, for duplicates, inactive profiles and
  // deletion requests. The audit keeps the name and what went, not the data.
  r.delete(
    `${P}/people/:profileId`,
    h(async (req, res) => {
      const profileId = param(req, 'profileId');
      const report = await deleteProfile(db, profileId);
      if (!report) throw notFound();
      await audit(db, by(res), 'DELETE_PROFILE', `profiles/${profileId}`, { name: report.name }, { removed: report.removed });
      res.json({ result: 'PROFILE_DELETED', ...report });
    }),
  );

  // GET /banis: for the goal form (4.2), from content.db.
  r.get(
    `${P}/banis`,
    h(async (_req, res) => {
      res.json({ banis: BANIS.map((b) => ({ id: b.id, nameEn: b.en, namePa: b.pa, nameHi: b.hi })) });
    }),
  );

  return r;
}

/** Case and accents folded, as the app's search does (São Paulo -> sao paulo). */
export function foldName(s: string): string {
  return s.normalize('NFKD').replace(/\p{M}/gu, '').toLowerCase().trim();
}


let searchCache: { city: (typeof LISTED_CITIES)[number]; folded: string; words: string[] }[] | null = null;
function searchable() {
  searchCache ??= LISTED_CITIES.map((city) => {
    const folded = foldName(city.name ?? '');
    return { city, folded, words: folded.split(/[\s\-'’.]+/u).filter(Boolean) };
  });
  return searchCache;
}

/** A person's city in words for the admin: the typed name, else the list's (01-accounts §5.2). */
export function cityLabelOf(p: Pick<ProfileDoc, 'cityId' | 'cityName'>): string {
  if (p.cityName) return p.cityName;
  const c = cityOf(p.cityId);
  return c?.name ?? p.cityId;
}
