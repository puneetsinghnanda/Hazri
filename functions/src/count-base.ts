// The number added to the counts every phone is shown (owner, 2026-12-08):
// a live group's "listening" (15-live-sangat LS7c) and the Simran tab's
// "here today" (07-simran CT4). It lives in Firestore at appConfig/counts so
// the admin website can change it without a release, and is added only as an
// answer leaves the server: the stored counts, the admin's figures and the
// globe's dots stay the real ones.
import type { Firestore } from 'firebase-admin/firestore';

export const COUNT_BASE_DOC = 'appConfig/counts';
/** Used when the document is missing or unreadable. */
export const COUNT_BASE_DEFAULT = 100;
export const COUNT_BASE_MAX = 100000;
/** How long one instance keeps the value before reading it again. */
const CACHE_MS = 60 * 1000;

let cached: { at: number; base: number } | null = null;

export function validCountBase(v: unknown): v is number {
  return typeof v === 'number' && Number.isInteger(v) && v >= 0 && v <= COUNT_BASE_MAX;
}

/** The base as stored, or the default; read at most once a minute per instance. */
export async function countBase(db: Firestore, nowMs: number): Promise<number> {
  if (cached && nowMs - cached.at < CACHE_MS && nowMs >= cached.at) return cached.base;
  let base = COUNT_BASE_DEFAULT;
  try {
    const v = (await db.doc(COUNT_BASE_DOC).get()).get('base');
    if (validCountBase(v)) base = v;
  } catch (e) {
    console.warn('countBase: read failed, using the default', e);
  }
  cached = { at: nowMs, base };
  return base;
}

/** After the admin saves, and between tests. */
export function forgetCountBase(): void {
  cached = null;
}
