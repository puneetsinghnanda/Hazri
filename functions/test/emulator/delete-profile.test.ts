// Deleting a person from the admin website (11-admin.md 4.4, 2026-12-02),
// against the Firestore emulator: everything held about them goes, what was
// counted stays, and nobody else is touched.
import { clearFirestore, createProfile, describeEmu, harness, Harness } from './helpers';
import { emailHashOf } from '../../src/validation';

describeEmu('admin: delete a person', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-12-02T10:00:00Z');
  });

  async function seedEverywhere(uid: string, profileId: string, groupId: string) {
    const key = `p_${profileId}`;
    const db = h.db;
    await Promise.all([
      db.doc(`groups/${groupId}`).set({ name: 'G', memberCount: 2 }, { merge: true }),
      db.doc(`groups/${groupId}/members/${key}`).set({ status: 'ACTIVE', name: 'X', role: 'MEMBER' }),
      db.doc(`memberships/${key}`).set({ groupIds: [groupId] }),
      db.doc(`contributions/${key}_c1`).set({ memberKey: key, count: 1 }),
      db.doc(`contributionCaps/${key}_${groupId}_2026-12-02`).set({ memberKey: key }),
      db.doc(`badgeFacts/${key}`).set({ goalsReached: [], joins: [] }),
      db.doc(`quizPlayers/${key}`).set({ points: 10 }),
      db.doc(`quizScores/all_${key}`).set({ memberKey: key, score: 10 }),
      db.doc(`groupLimits/${profileId}`).set({ limit: 10 }),
      db.doc(`fcmTokens/${uid}`).set({ profileId, token: 't' }),
      db.doc(`liveMembers/naam-simran_${profileId}`).set({ name: 'X' }),
      db.doc(`liveGroups/naam-simran/listens/${profileId}`).set({ lastAt: 1 }),
      db.doc('liveAudio/mool-mantar/versions/1').set({ version: 1, state: 'published' }),
      db.doc(`liveAudio/mool-mantar/versions/1/phones/${profileId}`).set({ day: '2026-12-03' }),
      db.doc(`announcements/a1`).set({ title: { en: 'Hi' } }),
      db.doc(`announcements/a1/opens/${profileId}`).set({ name: 'X' }),
      db.doc(`profiles/${profileId}/backupMeta/manifest`).set({ weeks: 1 }),
      db.doc(`profiles/${profileId}/backupWeeks/2026-W48`).set({ rows: [] }),
      db.doc(`verificationTokens/tok-${profileId}`).set({ profileId, status: 'ACTIVE' }),
    ]);
    expect((await h.as(uid).post('/api/v1/feedback', { kind: 'idea', message: 'hello' })).status).toBe(201);
  }

  it('removes everything held about them, keeps the counts, touches nobody else', async () => {
    const gone = await createProfile(h, 'u1', { name: 'Duplicate Person', email: 'dup@example.com' });
    const kept = await createProfile(h, 'u2', { name: 'Other Person', email: 'other@example.com' });
    await seedEverywhere('u1', gone.profileId, 'g1');
    await seedEverywhere('u2', kept.profileId, 'g1');
    await h.db.doc('groups/g1').set({ memberCount: 2, total: 7 }, { merge: true });

    const res = await h.admin().del(`/api/v1/admin/people/${gone.profileId}`);
    expect(res.status).toBe(200);
    expect(res.body).toMatchObject({ result: 'PROFILE_DELETED', profileId: gone.profileId, name: 'Duplicate Person' });

    const k = `p_${gone.profileId}`;
    const paths = [
      `profiles/${gone.profileId}`, `profiles/${gone.profileId}/backupMeta/manifest`, `profiles/${gone.profileId}/backupWeeks/2026-W48`,
      'owners/u1', `emailIndex/${emailHashOf('dup@example.com')}`, `memberships/${k}`, `groups/g1/members/${k}`,
      `contributions/${k}_c1`, `contributionCaps/${k}_g1_2026-12-02`, `badgeFacts/${k}`, `quizPlayers/${k}`,
      `quizScores/all_${k}`, `groupLimits/${gone.profileId}`, 'fcmTokens/u1', `liveMembers/naam-simran_${gone.profileId}`,
      `liveGroups/naam-simran/listens/${gone.profileId}`, `announcements/a1/opens/${gone.profileId}`,
      `liveAudio/mool-mantar/versions/1/phones/${gone.profileId}`,
      `verificationTokens/tok-${gone.profileId}`,
    ];
    for (const p of paths) expect([p, (await h.db.doc(p).get()).exists]).toEqual([p, false]);
    expect((await h.db.collection('feedback').where('profileId', '==', gone.profileId).get()).size).toBe(0);

    // The group counts one fewer; its total stays.
    const g = (await h.db.doc('groups/g1').get()).data();
    expect(g).toMatchObject({ memberCount: 1, total: 7 });
    // The other person is untouched.
    expect((await h.db.doc(`profiles/${kept.profileId}`).get()).exists).toBe(true);
    expect((await h.db.doc(`groups/g1/members/p_${kept.profileId}`).get()).exists).toBe(true);
    expect((await h.db.collection('feedback').where('profileId', '==', kept.profileId).get()).size).toBe(1);
    expect((await h.as('u2').get('/api/v1/profile')).status).toBe(200);
    // The install that owned it now has none, and may make a new profile.
    expect((await h.as('u1').get('/api/v1/profile')).status).toBe(404);
    expect((await h.as('u1').post('/api/v1/profile', { name: 'Fresh Start', email: 'dup@example.com', cityId: 'amritsar' })).status).toBe(201);
    // The audit names it and what went, not the data.
    const audit = (await h.db.collection('adminAudit').where('action', '==', 'DELETE_PROFILE').get()).docs[0].data();
    expect(audit.target).toBe(`profiles/${gone.profileId}`);
    expect(audit.before).toEqual({ name: 'Duplicate Person' });
    expect(audit.after.removed.profiles).toBe(1);
  });

  it('a profile that is not there: 404, and a second delete changes nothing', async () => {
    const p = await createProfile(h, 'u3');
    expect((await h.admin().del(`/api/v1/admin/people/${p.profileId}`)).status).toBe(200);
    expect((await h.admin().del(`/api/v1/admin/people/${p.profileId}`)).status).toBe(404);
  });

  it('only the admin may delete', async () => {
    const p = await createProfile(h, 'u4');
    expect((await h.as('u4').del(`/api/v1/admin/people/${p.profileId}`)).status).toBe(403);
    expect((await h.db.doc(`profiles/${p.profileId}`).get()).exists).toBe(true);
  });
});
