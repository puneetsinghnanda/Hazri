// The number added to the counts every phone is shown (owner, 2026-12-08):
// a live group's "listening" (15-live-sangat LS7c) and the Simran tab's
// "here today" (07-simran CT4). It lives in Firestore at appConfig/counts so
// the admin website can change it without a release, and is added only as an
// answer leaves the server: the stored counts, the admin's figures and the
// globe's dots stay the real ones.
//
// Since 2026-12-14 the same document also holds `liveBase` (07-simran CT4a),
// added to the Simran tab's "live today" only, 0 until the admin sets it.
import type { Firestore } from 'firebase-admin/firestore';

export const COUNT_BASE_DOC = 'appConfig/counts';
/** Used when the document is missing or unreadable. */
export const COUNT_BASE_DEFAULT = 100;
export const COUNT_BASE_MAX = 100000;
/** How long one instance keeps the value before reading it again. */
const CACHE_MS = 60 * 1000;

export const LIVE_BASE_DEFAULT = 0;

export interface CountBases {
  /** Live groups' listening and Simran's here today (CT4, LS7c). */
  base: number;
  /** Simran's live today (CT4a). */
  liveBase: number;
}

let cached: { at: number; bases: CountBases } | null = null;

export function validCountBase(v: unknown): v is number {
  return typeof v === 'number' && Number.isInteger(v) && v >= 0 && v <= COUNT_BASE_MAX;
}

/** Both bases as stored, or the defaults; read at most once a minute per instance. */
export async function countBases(db: Firestore, nowMs: number): Promise<CountBases> {
  if (cached && nowMs - cached.at < CACHE_MS && nowMs >= cached.at) return cached.bases;
  const bases: CountBases = { base: COUNT_BASE_DEFAULT, liveBase: LIVE_BASE_DEFAULT };
  try {
    const doc = await db.doc(COUNT_BASE_DOC).get();
    const v = doc.get('base');
    if (validCountBase(v)) bases.base = v;
    const l = doc.get('liveBase');
    if (validCountBase(l)) bases.liveBase = l;
  } catch (e) {
    console.warn('countBases: read failed, using the defaults', e);
  }
  cached = { at: nowMs, bases };
  return bases;
}

/** The base alone (live groups, here today). */
export async function countBase(db: Firestore, nowMs: number): Promise<number> {
  return (await countBases(db, nowMs)).base;
}

/** After the admin saves, and between tests. */
export function forgetCountBase(): void {
  cached = null;
}
