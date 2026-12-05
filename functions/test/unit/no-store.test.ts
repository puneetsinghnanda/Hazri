// 01-accounts R15 (2026-12-01): no answer of the API may be kept by a cache
// between the phone and the server. A "404 NO_PROFILE" from before setup was
// replayed to the phone after the profile was made, with no request reaching
// the server: a 404 with no Cache-Control may be cached by default.
import request from 'supertest';
import type { Firestore } from 'firebase-admin/firestore';
import { createApp } from '../../src/app';
import { MemoryMailer } from '../../src/email/mailer';
import { MemoryMessenger } from '../../src/notifications/messenger';

// A database in which nobody owns a profile: GET /profile answers NO_PROFILE.
const db = {
  doc: () => ({ get: async () => ({ exists: false, get: () => undefined }), delete: async () => undefined }),
} as unknown as Firestore;

const app = createApp({
  db,
  verifier: { verifyIdToken: async () => ({ uid: 'u1', firebase: { sign_in_provider: 'anonymous' } }) },
  mailer: new MemoryMailer(),
  clock: { now: () => new Date('2026-12-01T17:29:08Z') },
  messenger: new MemoryMessenger(),
});

describe('no API answer may be cached (R15)', () => {
  it('GET /profile answering 404 NO_PROFILE says no-store', async () => {
    const res = await request(app).get('/api/v1/profile').set('Authorization', 'Bearer t');
    expect(res.status).toBe(404);
    expect(res.body.error.code).toBe('NO_PROFILE');
    expect(res.headers['cache-control']).toBe('no-store');
  });
  it('an error before any route (401) says no-store', async () => {
    const res = await request(app).get('/api/v1/profile');
    expect(res.status).toBe(401);
    expect(res.headers['cache-control']).toBe('no-store');
  });
  it('an unknown endpoint (404) says no-store', async () => {
    const res = await request(app).get('/api/v1/nothing').set('Authorization', 'Bearer t');
    expect(res.headers['cache-control']).toBe('no-store');
  });
});
