// profiles/{profileId} (ARCHITECTURE §5.4, 01-accounts §4.1 with §13 D9,
// D10, 13.8) and the Profile DTO of §6.0.
import type { DocumentReference, Firestore, Timestamp, Transaction } from 'firebase-admin/firestore';
import { Timestamp as Ts } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { Errors } from '../errors';
import type { EmailQuota } from '../quota';
import { toIso } from '../time';

export interface ProfileDoc {
  profileId: string;
  ownerUid: string;
  name: string;
  /** Null for a profile made without an email (2026-11-18). */
  email: string | null;
  emailNormalized: string | null;
  phone: string | null;
  cityId: string;
  /** The name typed for a `tz:` city (01-accounts §5.2); absent or null otherwise. */
  cityName?: string | null;
  lastSeenDay: string | null;
  emailVerified: boolean;
  emailVerifiedAt: Timestamp | null;
  createdAt: Timestamp;
  updatedAt: Timestamp;
  restoredAt: Timestamp | null;
  emailQuota: { lastSentAt: Timestamp | null; windowStartAt: Timestamp | null; countInWindow: number };
  pendingEmail: string | null;
  pendingEmailNormalized: string | null;
  /** True for a person added on the admin website (11-admin.md 4.4a): no
   *  install owns it, and its ownerUid is [adminOwnerUid]'s. */
  addedByAdmin?: boolean;
}

/** The ownerUid of a profile added on the admin website: never a Firebase
 *  uid (those have no underscore), so no install's caller matches it, and
 *  a restore by email moves it to a real install as for any profile. */
export const adminOwnerUid = (profileId: string) => `admin_${profileId}`;

export interface ProfileDto {
  profileId: string;
  name: string;
  email: string | null;
  phone: string | null;
  cityId: string;
  /** The typed name of a `tz:` city, else null (01-accounts §5.2). */
  cityName: string | null;
  emailVerified: boolean;
  createdAt: string | null;
  /** 13.8: the address waiting to be confirmed, or null. */
  pendingEmail: string | null;
}

/** Never ownerUid, emailNormalized, emailQuota or token data (§6.0). */
export function profileDto(p: ProfileDoc): ProfileDto {
  return {
    profileId: p.profileId,
    name: p.name,
    email: p.email ?? null,
    phone: p.phone ?? null,
    cityId: p.cityId,
    cityName: p.cityName ?? null,
    emailVerified: p.emailVerified === true,
    createdAt: toIso(p.createdAt),
    pendingEmail: p.pendingEmail ?? null,
  };
}

export function quotaOf(p: ProfileDoc): EmailQuota {
  const q = p.emailQuota ?? { lastSentAt: null, windowStartAt: null, countInWindow: 0 };
  return {
    lastSentAtMs: q.lastSentAt ? q.lastSentAt.toMillis() : null,
    windowStartAtMs: q.windowStartAt ? q.windowStartAt.toMillis() : null,
    countInWindow: q.countInWindow ?? 0,
  };
}

export function quotaDoc(next: { lastSentAtMs: number; windowStartAtMs: number; countInWindow: number }) {
  return {
    lastSentAt: Ts.fromMillis(next.lastSentAtMs),
    windowStartAt: Ts.fromMillis(next.windowStartAtMs),
    countInWindow: next.countInWindow,
  };
}

export interface OwnedProfile {
  ref: DocumentReference;
  doc: ProfileDoc;
}

/**
 * The caller's profile: owners/{uid} → profiles/{id}, and the profile must
 * still be owned by the caller (10-backup §6 "when it is missing, or its
 * profile's ownerUid is not the caller, it returns 404 NO_PROFILE").
 */
export async function ownedProfile(db: Firestore, uid: string, tx?: Transaction): Promise<OwnedProfile | null> {
  const ownerRef = db.doc(`owners/${uid}`);
  const owner = tx ? await tx.get(ownerRef) : await ownerRef.get();
  if (!owner.exists) return null;
  const profileId = owner.get('profileId') as string;
  const ref = db.doc(`profiles/${profileId}`);
  const snap = tx ? await tx.get(ref) : await ref.get();
  if (!snap.exists) return null;
  const doc = snap.data() as ProfileDoc;
  if (doc.ownerUid !== uid) return null;
  return { ref, doc };
}

export async function requireProfile(db: Firestore, uid: string, tx?: Transaction): Promise<OwnedProfile> {
  const p = await ownedProfile(db, uid, tx);
  if (!p) {
    // 01-accounts §8.3 R4: which uid was refused, for Cloud Logging.
    logger.warn('profile: NO_PROFILE', { uid });
    throw Errors.noProfile();
  }
  return p;
}

/** The profile id owned by a uid, from owners/{uid} alone (one read). */
export async function ownerProfileId(db: Firestore, uid: string, tx?: Transaction): Promise<string | null> {
  const ref = db.doc(`owners/${uid}`);
  const snap = tx ? await tx.get(ref) : await ref.get();
  return snap.exists ? ((snap.get('profileId') as string) ?? null) : null;
}

/**
 * 01-accounts §8.3 R9 (2026-11-21): whether owners/{uid} names a profile this
 * uid still owns. A profile removed by hand (an account deleted on request,
 * or in the console while testing) leaves owners/{uid} and its emailIndex
 * behind; read as a profile they refused setup with PROFILE_ALREADY_EXISTS
 * and restore with DEVICE_HAS_PROFILE, while GET /profile said NO_PROFILE.
 */
export async function ownsLiveProfile(db: Firestore, tx: Transaction, uid: string): Promise<{ ownerDoc: boolean; live: boolean }> {
  const owner = await tx.get(db.doc(`owners/${uid}`));
  if (!owner.exists) return { ownerDoc: false, live: false };
  const p = await tx.get(db.doc(`profiles/${owner.get('profileId') as string}`));
  return { ownerDoc: true, live: p.exists && p.get('ownerUid') === uid };
}

/** Whether an emailIndex document still names a profile with that email (R9). */
export async function indexIsLive(db: Firestore, tx: Transaction, emailHash: string, emailNormalized: string): Promise<{ indexDoc: boolean; live: boolean }> {
  const idx = await tx.get(db.doc(`emailIndex/${emailHash}`));
  if (!idx.exists) return { indexDoc: false, live: false };
  const p = await tx.get(db.doc(`profiles/${idx.get('profileId') as string}`));
  const live =
    p.exists && (p.get('emailNormalized') === emailNormalized || p.get('pendingEmailNormalized') === emailNormalized);
  return { indexDoc: true, live };
}

