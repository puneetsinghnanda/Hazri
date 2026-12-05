// Adding a person on the admin website (11-admin.md 4.4a, owner 2026-12-03),
// against the Firestore emulator: name and city required, email and phone
// optional, nothing sent, no install owns it; the email stays unique, and a
// person who later sets Hazri up with it can bring the profile back.
import { clearFirestore, createProfile, describeEmu, harness, Harness, lastToken } from './helpers';
import { emailHashOf } from '../../src/validation';

describeEmu('admin: add a person', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-12-03T10:00:00Z');
  });

  const add = (body: object) => h.admin().post('/api/v1/admin/people', body);

  it('needs a name and a known city; email and phone are optional', async () => {
    const res = await add({ name: '', cityId: 'nowhere' });
    expect(res.status).toBe(400);
    expect(Object.keys(res.body.error.fields).sort()).toEqual(['cityId', 'name']);
    expect((await add({ name: 'Gurdev Singh', cityId: 'amritsar', email: 'not-an-email' })).body.error.fields).toHaveProperty('email');

    const ok = await add({ name: 'Gurdev Singh', cityId: 'amritsar' });
    expect(ok.status).toBe(201);
    expect(ok.body).toMatchObject({ result: 'PROFILE_ADDED', name: 'Gurdev Singh' });
    const p = (await h.db.doc(`profiles/${ok.body.profileId}`).get()).data()!;
    expect(p).toMatchObject({ name: 'Gurdev Singh', cityId: 'amritsar', email: null, phone: null, addedByAdmin: true,
      ownerUid: `admin_${ok.body.profileId}` });
    // No install owns it, and nothing was mailed.
    expect((await h.db.collection('owners').get()).size).toBe(0);
    expect(h.mailer.sent).toHaveLength(0);
    // It is in the list, marked as added here.
    const all = await h.admin().get('/api/v1/admin/people/all');
    expect(all.body.people).toEqual([expect.objectContaining({ profileId: ok.body.profileId, addedByAdmin: true })]);
    // And the audit says who added whom.
    const audit = (await h.db.collection('adminAudit').where('action', '==', 'ADD_PROFILE').get()).docs;
    expect(audit).toHaveLength(1);
  });

  it('an email already in use is refused; one given is indexed like the app\'s', async () => {
    await createProfile(h, 'u1', { email: 'taken@example.com' });
    const dup = await add({ name: 'Somebody', cityId: 'amritsar', email: 'Taken@Example.com' });
    expect(dup.status).toBe(409);
    expect(dup.body.error.code).toBe('EMAIL_EXISTS');

    const ok = await add({ name: 'Bibi Jasbir Kaur', cityId: 'ludhiana', email: 'jasbir@example.com', phone: '+91 98765 43210' });
    expect(ok.status).toBe(201);
    const idx = await h.db.doc(`emailIndex/${emailHashOf('jasbir@example.com')}`).get();
    expect(idx.get('profileId')).toBe(ok.body.profileId);
    expect((await h.db.doc(`profiles/${ok.body.profileId}`).get()).get('phone')).toBe('+919876543210');
    // The app cannot make a second profile with it either.
    const app = await h.as('u9').post('/api/v1/profile', { name: 'Jasbir', email: 'jasbir@example.com', cityId: 'ludhiana' });
    expect(app.body.error.code).toBe('EMAIL_EXISTS');
  });

  it('the person can later bring it onto their phone with the restore link, and it can be deleted', async () => {
    const ok = await add({ name: 'Bibi Jasbir Kaur', cityId: 'ludhiana', email: 'jasbir@example.com' });
    expect((await h.as('phone').post('/api/v1/profile/restore-request', { email: 'jasbir@example.com' })).status).toBeLessThan(300);
    const v = await h.as('phone').post('/api/v1/tokens/verify', { token: lastToken(h.mailer) });
    expect(v.body).toMatchObject({ result: 'PROFILE_RESTORED', profile: { profileId: ok.body.profileId, name: 'Bibi Jasbir Kaur' } });
    expect((await h.as('phone').get('/api/v1/profile')).status).toBe(200);

    const other = await add({ name: 'Gurdev Singh', cityId: 'amritsar' });
    expect((await h.admin().del(`/api/v1/admin/people/${other.body.profileId}`)).status).toBe(200);
    expect((await h.db.doc(`profiles/${other.body.profileId}`).get()).exists).toBe(false);
  });

  it('only the admin can add', async () => {
    const res = await h.as('u1').post('/api/v1/admin/people', { name: 'X', cityId: 'amritsar' });
    expect(res.status).toBeGreaterThanOrEqual(401);
    expect((await h.db.collection('profiles').get()).size).toBe(0);
  });
});
