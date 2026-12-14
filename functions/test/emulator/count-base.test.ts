// The count base (owner, 2026-12-08; 15-live-sangat LS7c, 07-simran CT4,
// 11-admin 4.1a): a number the admin sets, added to every live group's
// "listening" and to the globe's counted total as they leave the server.
import { forgetCountBase } from '../../src/count-base';
import { runBuildGlobeSnapshot } from '../../src/jobs/globe';
import { clearFirestore, createProfile, describeEmu, harness, Harness } from './helpers';

describeEmu('count base', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-11-18T06:00:00Z');
  });

  const listening = async () =>
    ((await h.as('anon').get('/api/v1/live')).body.groups as Array<{ id: string; listening: number }>).map((g) => g.listening);

  it('is 100 with nothing set, and is added to every live group', async () => {
    expect(await listening()).toEqual([100, 100, 100]);
    expect((await h.admin().get('/api/v1/admin/count-base')).body).toMatchObject({ base: 100, stored: false });
  });

  it('the admin changes it; the phones see the new base on top of the real count', async () => {
    await createProfile(h, 'u1', { name: 'Harpreet Kaur', cityId: 'ludhiana' });
    await h.as('u1').post('/api/v1/live/naam-simran/listen');
    const put = await h.admin().put('/api/v1/admin/count-base').send({ base: 250 });
    expect(put.body).toEqual({ result: 'COUNT_BASE_SET', base: 250, liveBase: 0 });
    expect(await listening()).toEqual([251, 250, 250]);
    expect((await h.admin().get('/api/v1/admin/count-base')).body).toMatchObject({ base: 250, stored: true });
    // The stored snapshot keeps the real count.
    const snap = await h.db.doc('liveSnapshot/current').get();
    expect(snap.get('groups')['naam-simran'].listening).toBe(1);
    const audit = await h.db.collection('adminAudit').where('action', '==', 'SET_COUNT_BASE').get();
    expect(audit.size).toBe(1);
  });

  it('refuses anything but a whole number from 0 to 100000', async () => {
    for (const base of [-1, 1.5, '100', null, 100001]) {
      const res = await h.admin().put('/api/v1/admin/count-base').send({ base });
      expect(res.status).toBe(400);
    }
    expect((await h.admin().put('/api/v1/admin/count-base').send({ base: 0 })).status).toBe(200);
    expect(await listening()).toEqual([0, 0, 0]);
  });

  it('is only for the admin', async () => {
    expect((await h.as('u1').put('/api/v1/admin/count-base').send({ base: 5 })).status).toBe(403);
  });

  it('joins the globe\'s counted total, not its cities', async () => {
    await createProfile(h, 'a', { email: 'a@example.com', cityId: 'new_delhi' });
    await h.as('a').post('/api/v1/presence/attendance');
    await runBuildGlobeSnapshot(h.db, h.clock.now());
    await h.db.doc('appConfig/counts').set({ base: 40 });
    forgetCountBase();
    const body = (await h.as('x').get('/api/v1/presence/globe')).body;
    expect(body).toMatchObject({ live: 1, counted: 41 });
    expect(body.countries.IN.s['IN-XX'].k).toEqual({ new_delhi: [1, 1] });
  });

  it('the live base (CT4a) raises live today and leaves here today as it was', async () => {
    await createProfile(h, 'a', { email: 'a@example.com', cityId: 'new_delhi' });
    await h.as('a').post('/api/v1/presence/attendance');
    await runBuildGlobeSnapshot(h.db, h.clock.now());
    expect((await h.admin().get('/api/v1/admin/count-base')).body).toMatchObject({ liveBase: 0 });
    const put = await h.admin().put('/api/v1/admin/count-base').send({ base: 40, liveBase: 7 });
    expect(put.body).toEqual({ result: 'COUNT_BASE_SET', base: 40, liveBase: 7 });
    const body = (await h.as('x').get('/api/v1/presence/globe')).body;
    // live 1 + 7; here today = counted - live = (1 + 40 + 7) - 8 = 40, as before.
    expect(body).toMatchObject({ live: 8, counted: 48 });
    expect(body.countries.IN.s['IN-XX'].k).toEqual({ new_delhi: [1, 1] });
    // The live groups take the base only.
    expect(await listening()).toEqual([40, 40, 40]);
    // A save without liveBase (an older admin page) keeps it.
    await h.admin().put('/api/v1/admin/count-base').send({ base: 50 });
    expect((await h.admin().get('/api/v1/admin/count-base')).body).toMatchObject({ base: 50, liveBase: 7 });
    expect((await h.admin().put('/api/v1/admin/count-base').send({ base: 50, liveBase: -1 })).status).toBe(400);
  });
});
