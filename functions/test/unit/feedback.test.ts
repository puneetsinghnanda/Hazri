// docs/features/20-feedback.md at the HTTP seam and in the validator, with no
// Firestore: every request below is settled before any read.
import request from 'supertest';
import type { Firestore } from 'firebase-admin/firestore';
import { createApp } from '../../src/app';
import type { VerifiedToken } from '../../src/deps';
import { MemoryMailer } from '../../src/email/mailer';
import { MemoryMessenger } from '../../src/notifications/messenger';
import { FEEDBACK_MAX_CHARS, secondsToIstMidnight, validateFeedback } from '../../src/routes/feedback';

const tokens: Record<string, VerifiedToken> = { anon: { uid: 'u1', firebase: { sign_in_provider: 'anonymous' } } };
const app = createApp({
  db: {} as Firestore,
  verifier: {
    verifyIdToken: async (t: string) => {
      const v = tokens[t];
      if (!v) throw new Error('bad token');
      return v;
    },
  },
  mailer: new MemoryMailer(),
  clock: { now: () => new Date('2026-12-02T10:00:00Z') },
  messenger: new MemoryMessenger(),
});

describe('validateFeedback (FB1-FB5)', () => {
  it('only the kind and the message are required', () => {
    expect(validateFeedback({ kind: 'idea', message: '  Add Hindi meanings  ' })).toEqual({
      value: { kind: 'idea', message: 'Add Hindi meanings', contact: null, appVersion: null, device: null, language: null },
    });
  });
  it('an empty message and an unknown kind are both named', () => {
    expect(validateFeedback({ kind: 'spam', message: '   ' })).toEqual({
      fields: { kind: 'Unknown kind', message: 'Write a message' },
    });
  });
  it('255 characters is the most, counted as typed, Gurmukhi included', () => {
    const gurmukhi = 'ਵ'.repeat(FEEDBACK_MAX_CHARS);
    expect('value' in validateFeedback({ kind: 'message', message: gurmukhi })).toBe(true);
    expect(validateFeedback({ kind: 'message', message: gurmukhi + 'ਵ' })).toEqual({
      fields: { message: 'At most 255 characters' },
    });
  });
  it('an email or a phone number is kept; anything else is refused; blank is none', () => {
    const ok = (contact: string) => validateFeedback({ kind: 'idea', message: 'x', contact });
    expect(ok('harpreet@example.com')).toMatchObject({ value: { contact: 'harpreet@example.com' } });
    expect(ok('+91 98140 12345')).toMatchObject({ value: { contact: '+91 98140 12345' } });
    expect(ok('   ')).toMatchObject({ value: { contact: null } });
    expect(ok('call me')).toEqual({ fields: { contact: 'Not an email or phone number' } });
    expect(ok('a@b')).toEqual({ fields: { contact: 'Not an email or phone number' } });
  });
  it('name and city in the body are ignored: they come from the profile (FB4)', () => {
    const v = validateFeedback({ kind: 'idea', message: 'x', name: 'Someone else', cityId: 'delhi' });
    expect(v).toEqual({ value: expect.not.objectContaining({ name: expect.anything() }) });
  });
});

describe('the daily limit resets at 00:00 IST (FB6)', () => {
  it('from 15:30 IST there are 8.5 hours left', () => {
    expect(secondsToIstMidnight(new Date('2026-12-02T10:00:00Z'))).toBe(8.5 * 3600);
  });
  it('one second before midnight IST, one second', () => {
    expect(secondsToIstMidnight(new Date('2026-12-02T18:29:59Z'))).toBe(1);
  });
});

describe('POST /feedback and GET /admin/feedback at the HTTP seam', () => {
  it('a message with nothing in it is refused before any read', async () => {
    const res = await request(app).post('/api/v1/feedback').set('Authorization', 'Bearer anon').send({ kind: 'idea', message: '' });
    expect(res.status).toBe(400);
    expect(res.body.error.fields).toEqual({ message: 'Write a message' });
  });
  it('no sign-in, no message', async () => {
    const res = await request(app).post('/api/v1/feedback').send({ kind: 'idea', message: 'hi' });
    expect(res.status).toBe(401);
  });
  it('the admin list is for the admin only', async () => {
    const res = await request(app).get('/api/v1/admin/feedback').set('Authorization', 'Bearer anon');
    expect(res.status).toBe(403);
    expect(res.body.error.code).toBe('NOT_ADMIN');
  });
});
