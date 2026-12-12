// 21-live-audio.md against the emulator: the admin's upload, the conversion,
// publish and remove, GET /live naming the recording, and the downloaded
// count with a profile only (LA10-LA14).
import { execFileSync } from 'child_process';
import request from 'supertest';
import { runLiveAudioConvert } from '../../src/live/audio';
import { clearFirestore, createProfile, describeEmu, harness, Harness } from './helpers';

// eslint-disable-next-line @typescript-eslint/no-require-imports
const ffmpeg = require('ffmpeg-static') as string;

const mp3 = (seconds: number) =>
  execFileSync(ffmpeg, ['-v', 'error', '-f', 'lavfi', '-i', `sine=f=233:d=${seconds}`, '-b:a', '64k', '-f', 'mp3', '-'], {
    maxBuffer: 32 * 1024 * 1024,
  });

describeEmu('live audio uploads', () => {
  let h: Harness;
  beforeEach(async () => {
    await clearFirestore();
    h = harness();
    h.clock.set('2026-12-03T06:00:00Z');
  });

  const upload = (group: string, bytes: Buffer, token = 'admin') =>
    request(h.app)
      .post(`/api/v1/admin/live-audio/${group}/upload?name=mool.mp3`)
      .set('Authorization', `Bearer ${token}`)
      .set('Content-Type', 'application/octet-stream')
      .send(bytes);
  const audioOf = async (uid: string, id: string) => {
    const res = await h.as(uid).get('/api/v1/live');
    return (res.body.groups as Array<{ id: string; audio: unknown }>).find((g) => g.id === id)!.audio;
  };
  const list = async () => (await h.admin().get('/api/v1/admin/live-audio')).body.groups as Array<{
    groupId: string;
    current: number | null;
    versions: Array<Record<string, unknown>>;
  }>;

  it('upload, convert, publish: GET /live names it, and phones with a profile are counted once (LA10, LA11)', async () => {
    const up = await upload('mool-mantar', mp3(30));
    expect(up.status).toBe(202);
    expect(up.body).toEqual({ version: 1, state: 'converting' });
    expect(h.audio.files.has('live-uploads/mool-mantar/1')).toBe(true);
    // Nothing reaches a phone before it is converted and published.
    expect(await audioOf('anon', 'mool-mantar')).toBeNull();

    await runLiveAudioConvert(h.db, h.audio, ffmpeg, 'mool-mantar', 1);
    // Idempotent: a second run of the trigger changes nothing.
    await runLiveAudioConvert(h.db, h.audio, ffmpeg, 'mool-mantar', 1);
    expect(h.audio.files.has('live-uploads/mool-mantar/1')).toBe(false);
    const draft = (await list()).find((g) => g.groupId === 'mool-mantar')!;
    expect(draft.current).toBeNull();
    expect(draft.versions[0]).toMatchObject({ version: 1, state: 'draft', fileName: 'mool.mp3', downloaded: 0 });
    expect(await audioOf('anon', 'mool-mantar')).toBeNull();

    expect((await h.admin().post('/api/v1/admin/live-audio/mool-mantar/versions/1/publish')).status).toBe(200);
    const audio = (await audioOf('anon', 'mool-mantar')) as Record<string, unknown>;
    expect(audio).toMatchObject({ version: 1, url: 'https://storage.test/live/mool-mantar/1.ogg' });
    expect(audio.sha256).toMatch(/^[0-9a-f]{64}$/);
    expect(Math.abs((audio.seconds as number) - 27)).toBeLessThan(0.1);
    expect(audio.size).toBe(h.audio.files.get('live/mool-mantar/1.ogg')!.length);
    // LA17: the iPhone's AAC copy beside it, its own file, size and sum.
    const m4a = h.audio.files.get('live/mool-mantar/1.m4a')!;
    expect(m4a.toString('latin1', 4, 8)).toBe('ftyp');
    expect(audio.apple).toEqual({ url: 'https://storage.test/live/mool-mantar/1.m4a', size: m4a.length, sha256: expect.stringMatching(/^[0-9a-f]{64}$/) });
    expect((audio.apple as { sha256: string }).sha256).not.toBe(audio.sha256);
    expect(await audioOf('anon', 'naam-simran')).toBeNull();

    // No profile: refused, and nothing counted (LA11).
    expect((await h.as('anon').post('/api/v1/live/mool-mantar/audio-downloaded', { version: 1 })).body.error.code).toBe('NO_PROFILE');
    await createProfile(h, 'u1');
    await createProfile(h, 'u2', { email: 'u2@example.com' });
    expect((await h.as('u1').post('/api/v1/live/mool-mantar/audio-downloaded', { version: 1 })).body.result).toBe('COUNTED');
    expect((await h.as('u1').post('/api/v1/live/mool-mantar/audio-downloaded', { version: 1 })).body.result).toBe('ALREADY_COUNTED');
    expect((await h.as('u2').post('/api/v1/live/mool-mantar/audio-downloaded', { version: 1 })).body.result).toBe('COUNTED');
    expect((await h.as('u1').post('/api/v1/live/mool-mantar/audio-downloaded', { version: 9 })).status).toBe(404);
    expect((await h.as('u1').post('/api/v1/live/mool-mantar/audio-downloaded', { version: 'x' })).status).toBe(400);
    const published = (await list()).find((g) => g.groupId === 'mool-mantar')!;
    expect(published.current).toBe(1);
    expect(published.versions[0]).toMatchObject({ state: 'published', downloaded: 2, days: [{ day: '2026-12-03', count: 2 }] });
  });

  it('a second version retires the first; Remove sends phones back to the app recording (LA4, LA14)', async () => {
    for (const n of [1, 2]) {
      await upload('naam-simran', mp3(25));
      await runLiveAudioConvert(h.db, h.audio, ffmpeg, 'naam-simran', n);
    }
    await h.admin().post('/api/v1/admin/live-audio/naam-simran/versions/1/publish');
    await h.admin().post('/api/v1/admin/live-audio/naam-simran/versions/2/publish');
    expect(await audioOf('anon', 'naam-simran')).toMatchObject({ version: 2 });
    const g = (await list()).find((x) => x.groupId === 'naam-simran')!;
    expect(g.versions.map((v) => [v.version, v.state])).toEqual([[2, 'published'], [1, 'retired']]);
    // A published or retired version cannot be deleted; a retired one can be published again.
    expect((await h.admin().del('/api/v1/admin/live-audio/naam-simran/versions/1')).status).toBe(409);
    await h.admin().post('/api/v1/admin/live-audio/naam-simran/versions/1/publish');
    expect(await audioOf('anon', 'naam-simran')).toMatchObject({ version: 1 });

    expect((await h.admin().post('/api/v1/admin/live-audio/naam-simran/remove')).status).toBe(200);
    expect(await audioOf('anon', 'naam-simran')).toBeNull();
    expect((await list()).find((x) => x.groupId === 'naam-simran')!.current).toBeNull();

    // Thirty days on, the next remove deletes the retired files (LA-2).
    h.clock.advance(31 * 86400);
    await h.admin().post('/api/v1/admin/live-audio/naam-simran/remove');
    expect(h.audio.files.has('live/naam-simran/1.ogg')).toBe(false);
    expect(h.audio.files.has('live/naam-simran/2.ogg')).toBe(false);
    // LA17: the iPhone's copies go with them.
    expect(h.audio.files.has('live/naam-simran/1.m4a')).toBe(false);
    expect(h.audio.files.has('live/naam-simran/2.m4a')).toBe(false);
    expect((await h.admin().post('/api/v1/admin/live-audio/naam-simran/versions/1/publish')).status).toBe(409);
  });

  it('refuses what is not a recording, too short, too big, or not the admin (LA13)', async () => {
    expect((await upload('mool-mantar', Buffer.from('<html>not audio</html>'))).body.error.code).toBe('NOT_AUDIO');
    expect((await upload('nowhere', mp3(25))).status).toBe(404);
    expect((await upload('mool-mantar', mp3(25), 'anon:u1')).status).toBe(403);
    const big = Buffer.concat([Buffer.from('ID3'), Buffer.alloc(10 * 1024 * 1024)]);
    expect((await upload('mool-mantar', big)).body.error.code).toBe('FILE_TOO_LARGE');

    await upload('mool-mantar', mp3(10));
    await runLiveAudioConvert(h.db, h.audio, ffmpeg, 'mool-mantar', 1);
    const v = (await list()).find((x) => x.groupId === 'mool-mantar')!.versions[0];
    expect(v).toMatchObject({ state: 'failed', failure: 'TOO_SHORT' });
    expect((await h.admin().post('/api/v1/admin/live-audio/mool-mantar/versions/1/publish')).status).toBe(409);
    // A failed or draft version can be deleted, with its files.
    expect((await h.admin().del('/api/v1/admin/live-audio/mool-mantar/versions/1')).status).toBe(200);
    expect((await list()).find((x) => x.groupId === 'mool-mantar')!.versions).toEqual([]);
  });

  // 23-live-captions.md: Save keeps them on the version, Done publishes a file
  // of their own beside the recording, a correction is a new rev, and none
  // sends phones null (LC9-LC12).
  it('captions: saved, published as a second file, corrected and removed (LC9-LC12)', async () => {
    await upload('mool-mantar', mp3(30));
    await runLiveAudioConvert(h.db, h.audio, ffmpeg, 'mool-mantar', 1);
    const P = '/api/v1/admin/live-audio/mool-mantar/versions/1/captions';
    const empty = await h.admin().get(P);
    expect(empty.body).toMatchObject({ version: 1, state: 'draft', lines: [], publishedRev: null, dirty: false });
    expect(empty.body.style).toEqual({
      size: 'medium', colour: 'white', font: 'serif', weight: 'regular', effect: 'fade', band: 'none', place: 'middle', next: true, glow: false,
    });

    // Untimed and out-of-order lines are refused with their numbers (LC3, LC5).
    const untimed = await h.admin().put(P, { lines: [{ t: 1, text: 'a' }, { text: 'b' }], style: {} });
    expect(untimed.status).toBe(400);
    expect(untimed.body.error.fields.lines).toBe('Line 2 has no time yet.');
    expect((await h.admin().put(P, { lines: [{ t: 5, text: 'a' }, { t: 4, text: 'b' }] })).body.error.fields.lines).toContain('Line 2 starts before');
    expect((await h.admin().put(P, { lines: [{ t: 99, text: 'a' }] })).body.error.fields.lines).toBe('Line 1 starts outside the recording.');

    const lines = [{ t: 0.5, text: 'one' }, { t: 3.25, text: 'two' }, { t: 8, text: '' }];
    const saved = await h.admin().put(P, { lines, style: { size: 'large', colour: 'gold', place: 'bottom' } });
    expect(saved.body).toEqual({ result: 'SAVED', checks: ['other', 'other', 'other'], dirty: true });
    // Saved is not sent: nothing reaches a phone yet (LC9).
    expect(await audioOf('anon', 'mool-mantar')).toBeNull();
    expect((await list()).find((g) => g.groupId === 'mool-mantar')!.versions[0]).toMatchObject({ captionLines: 3, captionsRev: null, captionsDirty: true });

    // Done on a draft: the recording and its captions together (LC10, LC11).
    expect((await h.admin().post('/api/v1/admin/live-audio/mool-mantar/versions/1/publish')).status).toBe(200);
    const a1 = (await audioOf('anon', 'mool-mantar')) as { version: number; captions: Record<string, unknown> };
    expect(a1.version).toBe(1);
    expect(a1.captions).toMatchObject({ rev: 1, url: 'https://storage.test/live/mool-mantar/1.captions.1.json' });
    const f1 = h.audio.files.get('live/mool-mantar/1.captions.1.json')!;
    expect(a1.captions.size).toBe(f1.length);
    const json = JSON.parse(f1.toString('utf8'));
    expect(json).toMatchObject({ format: 1, version: 1, rev: 1, lines });
    expect(json.style).toMatchObject({ size: 'large', colour: 'gold', place: 'bottom', next: true, band: 'none', effect: 'fade' });

    // A correction on the version playing: a new rev at a new path, the old
    // file gone, the recording the same (LC11).
    await h.admin().put(P, { lines: [{ t: 0.5, text: 'one' }, { t: 3.75, text: 'two' }], style: json.style });
    const published = (await list()).find((g) => g.groupId === 'mool-mantar')!.versions[0];
    expect(published).toMatchObject({ state: 'published', captionsRev: 1, captionsDirty: true });
    await h.admin().post('/api/v1/admin/live-audio/mool-mantar/versions/1/publish');
    const a2 = (await audioOf('anon', 'mool-mantar')) as { version: number; sha256: string; captions: { rev: number } };
    expect(a2.version).toBe(1);
    expect(a2.captions.rev).toBe(2);
    expect(h.audio.files.has('live/mool-mantar/1.captions.1.json')).toBe(false);
    expect(JSON.parse(h.audio.files.get('live/mool-mantar/1.captions.2.json')!.toString('utf8')).lines[1].t).toBe(3.75);

    // Publishing again with nothing changed writes nothing new.
    await h.admin().post('/api/v1/admin/live-audio/mool-mantar/versions/1/publish');
    expect(((await audioOf('anon', 'mool-mantar')) as { captions: { rev: number } }).captions.rev).toBe(2);

    // No lines, then Done: phones are told there are none (LC12).
    await h.admin().put(P, { lines: [], style: {} });
    await h.admin().post('/api/v1/admin/live-audio/mool-mantar/versions/1/publish');
    expect(((await audioOf('anon', 'mool-mantar')) as { captions: unknown }).captions).toBeNull();
    expect(h.audio.files.has('live/mool-mantar/1.captions.2.json')).toBe(false);
  });

  it('checks lines against the app\'s bani text (LC1)', async () => {
    const res = await h.admin().post('/api/v1/admin/live-audio/check', { lines: ['English', ''] });
    expect(res.body).toEqual({ checks: ['other', 'other'] });
    expect((await h.as('anon:u1').post('/api/v1/admin/live-audio/check', { lines: [] })).status).toBe(403);
  });
});
