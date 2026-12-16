// What the api Function needs from the outside world, injected so tests can
// replace the token check, the mailer, FCM and the clock.
import type { Firestore } from 'firebase-admin/firestore';
import type { Mailer } from './email/mailer';
import type { Clock } from './time';
import type { Messenger } from './notifications/messenger';
import type { AudioStore } from './live/audio';
import type { InstallRow } from './stats/compute';

export interface VerifiedToken {
  uid: string;
  email?: string;
  email_verified?: boolean;
  firebase?: { sign_in_provider?: string };
}

export interface TokenVerifier {
  verifyIdToken(idToken: string): Promise<VerifiedToken>;
}

export interface Deps {
  db: Firestore;
  verifier: TokenVerifier;
  mailer: Mailer;
  clock: Clock;
  messenger: Messenger;
  /** Where live groups' uploaded recordings are kept (21-live-audio LA12). */
  audio?: AudioStore;
  /** Every install's anonymous sign-in, for the Statistics page (11-admin 4.9). */
  installs?: InstallLister;
}

/** The anonymous sign-ins Firebase Auth keeps: one per install that ever reached the server. */
export interface InstallLister {
  list(): Promise<InstallRow[]>;
}
