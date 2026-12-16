// Every Function of the project (ARCHITECTURE §6, §7.1, §7.2). All obey the
// contract of §5.3: maxInstances 10, minInstances 0, asia-south1, idempotent,
// never writing what triggers them.
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { getMessaging } from 'firebase-admin/messaging';
import { getStorage } from 'firebase-admin/storage';
import { defineSecret } from 'firebase-functions/params';
import { onDocumentCreated, onDocumentUpdated } from 'firebase-functions/v2/firestore';
import { onRequest } from 'firebase-functions/v2/https';
import { onSchedule } from 'firebase-functions/v2/scheduler';
import { createApp } from './app';
import { BACKGROUND_DEFAULTS, BREVO_SECRET_NAME, FUNCTION_DEFAULTS } from './config';
import { BrevoMailer } from './email/mailer';
import { runBadgeGoalReached } from './jobs/badges';
import { runSangatDispatch, runSangatMilestone } from './jobs/notify';
import { runQuizProfileSync } from './jobs/quiz';
import { bucketStore, runLiveAudioConvert } from './live/audio';
import { runStatsDaily } from './jobs/stats-daily';
import { runSangatProfileSync, runSangatRollover, runSangatTotals } from './jobs/sangat';
import { FcmMessenger } from './notifications/messenger';
import { systemClock } from './time';
import type { InstallLister } from './deps';

initializeApp();
const db = getFirestore();
db.settings({ ignoreUndefinedProperties: true });

const brevoApiKey = defineSecret(BREVO_SECRET_NAME);
/** Every anonymous sign-in, one per install (11-admin 4.9). Listing users is
 * the Auth Admin API, not Firestore, so it bills no reads. */
const installs: InstallLister = {
  async list() {
    const out: { createdMs: number; lastActiveMs: number | null }[] = [];
    let pageToken: string | undefined;
    do {
      const page = await getAuth().listUsers(1000, pageToken);
      for (const u of page.users) {
        if (u.providerData.length > 0) continue; // the admin's Google account
        const last = u.metadata.lastRefreshTime ?? u.metadata.lastSignInTime;
        out.push({ createdMs: Date.parse(u.metadata.creationTime), lastActiveMs: last ? Date.parse(last) : null });
      }
      pageToken = page.pageToken;
    } while (pageToken);
    return out;
  },
};

const messenger = new FcmMessenger(() => getMessaging());
// The project's default bucket (21-live-audio LA12), opened on first use.
const audio = bucketStore({
  get name() {
    return getStorage().bucket().name;
  },
  file: (p: string) => getStorage().bucket().file(p),
});

/** The one HTTPS Function: Express under /api/v1, behind the Hosting rewrite /api/**. */
export const api = onRequest(
  { ...FUNCTION_DEFAULTS, secrets: [brevoApiKey], memory: '512MiB', timeoutSeconds: 120 },
  createApp({
    db,
    verifier: { verifyIdToken: (t) => getAuth().verifyIdToken(t) },
    mailer: new BrevoMailer(() => brevoApiKey.value()),
    clock: systemClock,
    messenger,
    audio,
    installs,
  }),
);

/** An upload's version was created: make its loop (21-live-audio LA13). Its
 * own trigger is the create, so the update it writes never runs it again. */
export const liveAudioConvert = onDocumentCreated(
  { ...FUNCTION_DEFAULTS, document: 'liveAudio/{groupId}/versions/{version}', memory: '1GiB', cpu: 1, timeoutSeconds: 300 },
  async (event) => {
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const ffmpeg = require('ffmpeg-static') as string;
    await runLiveAudioConvert(db, audio, ffmpeg, event.params.groupId, Number(event.params.version));
  },
);

/** Every minute: built-in goals' shards into `total`, when a shard moved (08-sangat §7.14). */
export const sangatTotals = onSchedule(
  { ...BACKGROUND_DEFAULTS, schedule: 'every 1 minutes', timeZone: 'Asia/Kolkata' },
  async () => {
    await runSangatTotals(db, new Date());
  },
);

/** 00:05 IST daily: expiries, ended custom groups, built-in resets. */
export const sangatRollover = onSchedule(
  { ...BACKGROUND_DEFAULTS, schedule: '5 0 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 540, memory: '512MiB' },
  async () => {
    await runSangatRollover(db, new Date());
  },
);

/** Profile name or city change → the member's rows (name, sortName, cityId). */
export const sangatProfileSync = onDocumentUpdated({ ...BACKGROUND_DEFAULTS, document: 'profiles/{profileId}' }, async (event) => {
  await runSangatProfileSync(db, event.params.profileId, event.data?.before.data(), event.data?.after.data());
  // The quiz's name and city on the current boards (14-quiz.md QZ31).
  await runQuizProfileSync(db, event.params.profileId, event.data?.before.data(), event.data?.after.data(), new Date());
});

/** Hourly at :00: the 21:00 digest, the creator's 20:00 joins, held 07:00 milestones. */
export const sangatDispatch = onSchedule(
  { ...BACKGROUND_DEFAULTS, schedule: '0 * * * *', timeZone: 'Etc/UTC', timeoutSeconds: 540, memory: '512MiB' },
  async () => {
    await runSangatDispatch(db, messenger, new Date());
  },
);

/** A goal's total moved: milestone notices at 25/50/75/100 %. */
export const sangatMilestone = onDocumentUpdated(
  { ...BACKGROUND_DEFAULTS, document: 'groups/{groupId}/goals/{goalId}' },
  async (event) => {
    await runSangatMilestone(
      db,
      messenger,
      event.params.groupId,
      event.params.goalId,
      event.data?.before.data(),
      event.data?.after.data(),
      new Date(),
    );
  },
);

/** A goal's status became COMPLETED: Sevadar facts (12-badges SF1). */
export const badgeGoalReached = onDocumentUpdated(
  { ...BACKGROUND_DEFAULTS, document: 'groups/{groupId}/goals/{goalId}', timeoutSeconds: 300 },
  async (event) => {
    await runBadgeGoalReached(
      db,
      event.params.groupId,
      event.params.goalId,
      event.data?.before.get('status'),
      event.data?.after.get('status'),
    );
  },
);

// buildGlobeSnapshot is gone (2026-11-09): GET /presence/globe builds the
// snapshot when it is stale, so nothing is counted while nobody is looking.

/** 23:55 IST daily: the day's figures for the Statistics page's history (11-admin 4.9). */
export const statsDaily = onSchedule(
  { ...BACKGROUND_DEFAULTS, schedule: '55 23 * * *', timeZone: 'Asia/Kolkata', timeoutSeconds: 120, memory: '512MiB' },
  async () => {
    await runStatsDaily(db, installs, new Date());
  },
);
