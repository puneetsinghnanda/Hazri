// The world's cities and a city typed by hand (01-accounts §5.2, owner
// 2026-12-03), against the Firestore emulator: a person from any city of
// 15,000 people or more, or from a city typed by hand and placed at its time
// zone, shows on the globe, whether they set up in the app or were added on
// the admin website ("that was the whole idea"); and the admin sees every
// typed city with how many people name it.
import { clearFirestore, createProfile, describeEmu, harness, Harness } from './helpers';
import { runBuildGlobeSnapshot } from '../../src/jobs/globe';

describeEmu('the world city list and typed cities', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-12-03T10:00:00Z');
  });

  const globe = async () => {
    await runBuildGlobeSnapshot(h.db, h.clock.now());
    return (await h.db.doc('presenceSnapshot/current').get()).data()!;
  };

  it('somebody added on the admin website in São Paulo is on the globe', async () => {
    const ok = await h.admin().post('/api/v1/admin/people', { name: 'Gurpreet Kaur', cityId: 'g3448439' });
    expect(ok.status).toBe(201);
    const g = await globe();
    expect(g.counted).toBe(1);
    expect(g.countries.BR.s['BR-XX'].k).toEqual({ g3448439: [0, 1] });
  });

  it('a city typed in the app is placed at its time zone and counted there; the name is kept as typed', async () => {
    const res = await h.as('u1').post('/api/v1/profile', { name: 'Harjit Singh', cityId: 'tz:America/Sao_Paulo', cityName: 'Campinas do Sul' });
    expect(res.status).toBe(201);
    expect(res.body.profile).toMatchObject({ cityId: 'tz:America/Sao_Paulo', cityName: 'Campinas do Sul' });
    const g = await globe();
    expect(g.countries.BR.s['BR-XX'].k).toEqual({ 'tz:America/Sao_Paulo': [0, 1] });
    // Without its name it is refused.
    const bad = await h.as('u2').post('/api/v1/profile', { name: 'Harjit Singh', cityId: 'tz:America/Sao_Paulo' });
    expect(bad.body.error.fields).toHaveProperty('cityName');
  });

  it('moving to a listed city clears the typed name, and the new city is counted', async () => {
    await h.as('u1').post('/api/v1/profile', { name: 'Harjit Singh', cityId: 'tz:America/Lima', cityName: 'Chosica' });
    const res = await h.as('u1').patch('/api/v1/profile', { cityId: 'g3936456' }); // Lima
    expect(res.status).toBe(200);
    expect(res.body.profile).toMatchObject({ cityId: 'g3936456', cityName: null });
    const g = await globe();
    expect(g.countries.PE.s['PE-XX'].k).toEqual({ g3936456: [0, 1] });
  });

  it('the 92 still need no note and are still counted', async () => {
    await createProfile(h, 'u1', { cityId: 'amritsar' });
    expect((await h.db.collection('cityUse').get()).size).toBe(0);
    expect((await globe()).countries.IN.c).toBe(1);
  });

  it('the admin sees each typed city with how many people name it', async () => {
    await h.as('u1').post('/api/v1/profile', { name: 'Harjit Singh', cityId: 'tz:America/Sao_Paulo', cityName: 'Campinas do Sul' });
    await h.as('u2').post('/api/v1/profile', { name: 'Manjit Kaur', cityId: 'tz:America/Sao_Paulo', cityName: 'campinas do sul' });
    await h.admin().post('/api/v1/admin/people', { name: 'Gurdev Singh', cityId: 'tz:Asia/Kolkata', cityName: 'Pind Dadan Khan' });
    const res = await h.admin().get('/api/v1/admin/people/typed-cities');
    expect(res.body.cities).toEqual([
      { name: 'Campinas do Sul', zone: 'America/Sao_Paulo', country: 'BR', people: 2 },
      { name: 'Pind Dadan Khan', zone: 'Asia/Kolkata', country: 'IN', people: 1 },
    ]);
    // And the people list says the city in words.
    const all = await h.admin().get('/api/v1/admin/people/all');
    expect(all.body.people.map((p: { city: string }) => p.city).sort()).toEqual(['Campinas do Sul', 'Pind Dadan Khan', 'campinas do sul']);
  });

  it('the admin finds a world city by any word of its name, accents or not', async () => {
    const res = await h.admin().get('/api/v1/admin/cities?q=paulo');
    expect(res.body.cities[0]).toEqual({ id: 'g3448439', country: 'BR', name: 'São Paulo' });
    const none = await h.admin().get('/api/v1/admin/cities?q=sao%20pau');
    expect(none.body.cities[0].id).toBe('g3448439');
    const all = await h.admin().get('/api/v1/admin/cities');
    expect(all.body.cities).toHaveLength(92);
    expect(all.body.zones.length).toBeGreaterThan(400);
  });
});
