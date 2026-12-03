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
});
