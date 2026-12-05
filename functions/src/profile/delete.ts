// Deleting a person, from the admin website (11-admin.md 4.4, 01-accounts
// §12 as amended 2026-12-02): for duplicate and inactive profiles, and for a
// deletion asked for at hazri.me/delete-account. Everything held about the
// profile goes; what was counted into a group's total or the sangat's minutes
// stays, as it does when somebody leaves a group (CT6), because it holds no
// name.
import type { DocumentReference, Firestore } from 'firebase-admin/firestore';
import { FieldValue } from 'firebase-admin/firestore';
import { LIVE_GROUPS } from '../routes/live';
import { emailHashOf } from '../validation';
import type { ProfileDoc } from './profile';

export interface DeletionReport {
  profileId: string;
  name: string;
  /** How many documents went, by kind, for the audit and the admin's screen. */
  removed: Record<string, number>;
}

/** Deletes in chunks the size Firestore allows in one batch. */
async function deleteAll(db: Firestore, refs: DocumentReference[]): Promise<number> {
  for (let i = 0; i < refs.length; i += 400) {
    const batch = db.batch();
    for (const r of refs.slice(i, i + 400)) batch.delete(r);
    await batch.commit();
  }
  return refs.length;
}

/** Null when there is no such profile. */
export async function deleteProfile(db: Firestore, profileId: string): Promise<DeletionReport | null> {
  const profileRef = db.doc(`profiles/${profileId}`);
  const snap = await profileRef.get();
  if (!snap.exists) return null;
  const p = snap.data() as ProfileDoc;
  const memberKey = `p_${profileId}`;
  const removed: Record<string, number> = {};
  const count = (k: string, n: number) => {
    if (n > 0) removed[k] = (removed[k] ?? 0) + n;
  };

  // Groups: the member's row goes and the group counts one fewer if they
  // were in it; the group, its goals and its totals stay.
  const membership = await db.doc(`memberships/${memberKey}`).get();
  const groupIds = membership.exists ? ((membership.get('groupIds') as string[] | undefined) ?? []) : [];
  for (const groupId of groupIds) {
    await db.runTransaction(async (tx) => {
      const memberRef = db.doc(`groups/${groupId}/members/${memberKey}`);
      const m = await tx.get(memberRef);
      if (!m.exists) return;
      if (m.get('status') === 'ACTIVE') {
        tx.update(db.doc(`groups/${groupId}`), { memberCount: FieldValue.increment(-1), updatedAt: FieldValue.serverTimestamp() });
      }
      tx.delete(memberRef);
    });
    count('groupMembers', 1);
  }

  const byField = async (collection: string, field: string, value: string) =>
    (await db.collection(collection).where(field, '==', value).get()).docs.map((d) => d.ref);

  const [contributions, caps, tokens, scores, feedback, announcements, ...liveVersions] = await Promise.all([
    byField('contributions', 'memberKey', memberKey),
    byField('contributionCaps', 'memberKey', memberKey),
    byField('verificationTokens', 'profileId', profileId),
    byField('quizScores', 'memberKey', memberKey),
    byField('feedback', 'profileId', profileId),
    db.collection('announcements').select().get(),
    // 21-live-audio LA11: which recordings this profile downloaded.
    ...LIVE_GROUPS.map((g) => db.collection(`liveAudio/${g}/versions`).select().get()),
  ]);
  count('contributions', await deleteAll(db, contributions));
  count('contributionCaps', await deleteAll(db, caps));
  count('verificationTokens', await deleteAll(db, tokens));
  count('quizScores', await deleteAll(db, scores));
  count('feedback', await deleteAll(db, feedback));

  // Single documents, keyed by the profile, its member key, its email or the
  // install that owned it; each counted only if it was there.
  const singles: DocumentReference[] = [
    db.doc(`memberships/${memberKey}`),
    db.doc(`badgeFacts/${memberKey}`),
    db.doc(`quizPlayers/${memberKey}`),
    db.doc(`groupLimits/${profileId}`),
    db.doc(`owners/${p.ownerUid}`),
    db.doc(`fcmTokens/${p.ownerUid}`),
    ...(p.emailNormalized ? [db.doc(`emailIndex/${emailHashOf(p.emailNormalized)}`)] : []),
    ...(p.pendingEmailNormalized ? [db.doc(`emailIndex/${emailHashOf(p.pendingEmailNormalized)}`)] : []),
    ...LIVE_GROUPS.map((g) => db.doc(`liveMembers/${g}_${profileId}`)),
    ...LIVE_GROUPS.map((g) => db.doc(`liveGroups/${g}/listens/${profileId}`)),
    ...announcements.docs.map((a) => db.doc(`announcements/${a.id}/opens/${profileId}`)),
    ...liveVersions.flatMap((q) => q.docs.map((v) => v.ref.collection('phones').doc(profileId))),
  ];
  const there = singles.length ? await db.getAll(...singles) : [];
  const present = there.filter((d) => d.exists);
  // owners/{uid} only when it still names this profile: a restore may have
  // moved the install on to another.
  const toDelete = present.filter((d) => !d.ref.path.startsWith('owners/') || d.get('profileId') === profileId);
  await deleteAll(db, toDelete.map((d) => d.ref));
  for (const d of toDelete) count(d.ref.path.split('/')[0], 1);

  // Last, the profile and its backups (backupMeta, backupGoals, backupWeeks,
  // backupBadges), so a deletion stopped half way can be run again.
  await db.recursiveDelete(profileRef);
  count('profiles', 1);

  return { profileId, name: p.name, removed };
}
