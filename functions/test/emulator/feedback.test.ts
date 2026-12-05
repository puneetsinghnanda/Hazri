// docs/features/20-feedback.md against the Firestore emulator.
import { clearFirestore, createProfile, describeEmu, harness, Harness } from './helpers';

describeEmu('feedback (20-feedback)', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-12-02T10:00:00Z');
  });

  it('with a profile: stored with its name and city from the profile, not the body (FB4)', async () => {
    const p = await createProfile(h, 'u1', { name: 'Akshnoor Kaur', cityId: 'ludhiana' });
    const res = await h.as('u1').post('/api/v1/feedback', {
      kind: 'idea', message: 'Hindi meanings for Rehras Sahib', contact: '98140 12345',
      appVersion: '1.0.2 (350)', device: 'Google Pixel 7, Android 15', language: 'pa', name: 'Someone else',
    });
    expect(res.status).toBe(201);
    const doc = (await h.db.doc(`feedback/${res.body.id}`).get()).data();
    expect(doc).toMatchObject({
      kind: 'idea', message: 'Hindi meanings for Rehras Sahib', contact: '98140 12345',
      name: 'Akshnoor Kaur', cityId: 'ludhiana', profileId: p.profileId,
      appVersion: '1.0.2 (350)', device: 'Google Pixel 7, Android 15', language: 'pa',
    });
  });

  it('without a profile: stored with no name or city (FB1)', async () => {
    const res = await h.as('u2').post('/api/v1/feedback', { kind: 'problem', message: 'The reminder did not come' });
    expect(res.status).toBe(201);
    const doc = (await h.db.doc(`feedback/${res.body.id}`).get()).data();
    expect(doc).toMatchObject({ name: null, cityId: null, profileId: null, contact: null });
  });

  it('five a day per install; the sixth is refused until 00:00 IST (FB6)', async () => {
    for (let i = 0; i < 5; i++) {
      expect((await h.as('u3').post('/api/v1/feedback', { kind: 'message', message: `m${i}` })).status).toBe(201);
    }
    const sixth = await h.as('u3').post('/api/v1/feedback', { kind: 'message', message: 'm5' });
    expect(sixth.status).toBe(429);
    expect(sixth.body.error.code).toBe('RATE_LIMITED');
    expect((await h.as('u4').post('/api/v1/feedback', { kind: 'message', message: 'other phone' })).status).toBe(201);
    h.clock.set('2026-12-02T18:31:00Z'); // 00:01 IST on the 3rd
    expect((await h.as('u3').post('/api/v1/feedback', { kind: 'message', message: 'next day' })).status).toBe(201);
  });

  it('the admin list: newest first, with everything the page shows (11-admin 4.6)', async () => {
    await h.as('u5').post('/api/v1/feedback', { kind: 'idea', message: 'first' });
    h.clock.set('2026-12-02T11:00:00Z');
    await h.as('u5').post('/api/v1/feedback', { kind: 'problem', message: 'second', device: 'Redmi Note 12, Android 13' });
    const res = await h.admin().get('/api/v1/admin/feedback');
    expect(res.status).toBe(200);
    expect(res.body.total).toBe(2);
    expect(res.body.messages.map((m: { message: string }) => m.message)).toEqual(['second', 'first']);
    expect(res.body.messages[0]).toMatchObject({ kind: 'problem', device: 'Redmi Note 12, Android 13', name: null, createdAt: expect.stringMatching(/Z$/) });
    expect(res.body.next).toBeNull();
  });
});
