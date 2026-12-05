// Send feedback (docs/features/20-feedback.md, PRD 3.1, owner 2026-12-02):
// POST /feedback from the app, GET /admin/feedback for the admin website.
// Nothing is mailed anywhere; the admin page is the only reader.
import { Router } from 'express';
import type { Request } from 'express';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import { callerUid } from '../auth';
import type { Deps } from '../deps';
import { Errors } from '../errors';
import { bodyOf, h } from '../http';
import { ownedProfile } from '../profile/profile';
import { dayIst } from '../time';

export const FEEDBACK_KINDS = ['idea', 'problem', 'message'] as const;
export type FeedbackKind = (typeof FEEDBACK_KINDS)[number];

/** FB2: at most this many characters (code points, so Gurmukhi counts as typed). */
export const FEEDBACK_MAX_CHARS = 255;
/** FB6: messages an install may send in one IST day. */
export const FEEDBACK_PER_DAY = 5;
/** FB3: an email or a phone number, at most this long. */
export const FEEDBACK_CONTACT_MAX = 100;
/** The admin page's page size. */
export const FEEDBACK_PAGE = 100;

const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const PHONE = /^\+?[\d\s\-().]{6,24}$/;

export interface FeedbackInput {
  kind: FeedbackKind;
  message: string;
  contact: string | null;
  appVersion: string | null;
  device: string | null;
  language: string | null;
}

function shortText(v: unknown, max: number): string | null {
  if (typeof v !== 'string') return null;
  const t = v.trim();
  return t === '' ? null : [...t].slice(0, max).join('');
}

/** FB1-FB5: the body, checked; every failing field is named. */
export function validateFeedback(body: Record<string, unknown>): { value: FeedbackInput } | { fields: Record<string, string> } {
  const fields: Record<string, string> = {};
  const kind = body.kind;
  if (typeof kind !== 'string' || !(FEEDBACK_KINDS as readonly string[]).includes(kind)) fields.kind = 'Unknown kind';
  const message = typeof body.message === 'string' ? body.message.trim() : '';
  if (message === '') fields.message = 'Write a message';
  else if ([...message].length > FEEDBACK_MAX_CHARS) fields.message = `At most ${FEEDBACK_MAX_CHARS} characters`;
  let contact: string | null = null;
  if (body.contact !== undefined && body.contact !== null) {
    if (typeof body.contact !== 'string') fields.contact = 'Not an email or phone number';
    else {
      const c = body.contact.trim();
      if (c !== '') {
        const looksRight = c.includes('@') ? EMAIL.test(c) : PHONE.test(c) && c.replace(/\D/g, '').length >= 6;
        if (c.length > FEEDBACK_CONTACT_MAX || !looksRight) fields.contact = 'Not an email or phone number';
        else contact = c;
      }
    }
  }
  if (Object.keys(fields).length > 0) return { fields };
  return {
    value: {
      kind: kind as FeedbackKind,
      message,
      contact,
      appVersion: shortText(body.appVersion, 40),
      device: shortText(body.device, 80),
      language: shortText(body.language, 8),
    },
  };
}

function toIso(t: unknown): string | null {
  return t instanceof Timestamp ? t.toDate().toISOString() : null;
}

function queryString(req: Request, key: string): string | null {
  const v = req.query[key];
  return typeof v === 'string' && v !== '' ? v : null;
}

export function feedbackRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();

  // POST /feedback (FB1-FB7). Anybody signed in, with or without a profile.
  r.post(
    '/api/v1/feedback',
    h(async (req, res) => {
      const uid = callerUid(res);
      const v = validateFeedback(bodyOf(req));
      if ('fields' in v) throw Errors.validation(v.fields);
      const now = clock.now();
      const today = dayIst(now);
      // FB4: name and city come from the profile, never from the body.
      const profile = await ownedProfile(db, uid);
      const ref = db.collection('feedback').doc();
      await db.runTransaction(async (tx) => {
        const quotaRef = db.doc(`feedbackQuota/${uid}`);
        const quota = await tx.get(quotaRef);
        const sent = quota.exists && quota.get('day') === today ? ((quota.get('count') as number) ?? 0) : 0;
        if (sent >= FEEDBACK_PER_DAY) {
          throw Errors.rateLimited(secondsToIstMidnight(now), 'You have sent the most messages for today');
        }
        tx.set(quotaRef, { day: today, count: sent + 1 });
        tx.create(ref, {
          ...v.value,
          profileId: profile?.doc.profileId ?? null,
          name: profile?.doc.name ?? null,
          cityId: profile?.doc.cityId ?? null,
          createdAt: FieldValue.serverTimestamp(),
        });
      });
      res.status(201).json({ result: 'FEEDBACK_SENT', id: ref.id });
    }),
  );

  // GET /admin/feedback?after=<id> (11-admin.md 4.6): newest first, a page at
  // a time; the kind filter and the search run on the page in the browser.
  r.get(
    '/api/v1/admin/feedback',
    h(async (req, res) => {
      const after = queryString(req, 'after');
      let q = db.collection('feedback').orderBy('createdAt', 'desc').limit(FEEDBACK_PAGE);
      if (after) {
        const cursor = await db.doc(`feedback/${after}`).get();
        if (!cursor.exists) throw Errors.validation({ after: 'Not a message' });
        q = q.startAfter(cursor);
      }
      const [page, total] = await Promise.all([q.get(), db.collection('feedback').count().get()]);
      res.json({
        total: total.data().count,
        messages: page.docs.map((d) => {
          const m = d.data();
          return {
            id: d.id,
            kind: m.kind ?? null,
            message: m.message ?? '',
            contact: m.contact ?? null,
            name: m.name ?? null,
            cityId: m.cityId ?? null,
            appVersion: m.appVersion ?? null,
            device: m.device ?? null,
            language: m.language ?? null,
            createdAt: toIso(m.createdAt),
          };
        }),
        next: page.docs.length === FEEDBACK_PAGE ? page.docs[page.docs.length - 1].id : null,
      });
    }),
  );

  return r;
}

/** Seconds from [now] to the next 00:00 IST, for Retry-After. */
export function secondsToIstMidnight(now: Date): number {
  const ist = new Date(now.getTime() + 330 * 60_000);
  const next = Date.UTC(ist.getUTCFullYear(), ist.getUTCMonth(), ist.getUTCDate() + 1) - 330 * 60_000;
  return Math.max(1, Math.ceil((next - now.getTime()) / 1000));
}
