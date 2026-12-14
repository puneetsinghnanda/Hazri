// Presence (07-simran §6, ARCHITECTURE §6.2).
import { gzipSync } from 'node:zlib';
import { Router } from 'express';
import { logger } from 'firebase-functions';
import { callerUid } from '../auth';
import { countBases } from '../count-base';
import { GLOBE_CACHE_SECONDS, GLOBE_SNAPSHOT_SECONDS } from '../config';
import type { Deps } from '../deps';
import { Errors } from '../errors';
import { h } from '../http';
import { runBuildGlobeSnapshot, StoredSnapshot } from '../jobs/globe';
import { snapshotIsFresh } from '../presence/snapshot';
import { dayIst, toIso } from '../time';

interface CachedGlobe {
  at: number;
  json: string;
  gzip: Buffer;
}

export function presenceRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();
  // One snapshot per instance for GLOBE_CACHE_SECONDS (§6.2).
  let cache: CachedGlobe | null = null;

  // §6.1 POST /presence/attendance: 2 reads, at most 1 write; updatedAt untouched.
  r.post(
    '/api/v1/presence/attendance',
    h(async (_req, res) => {
      const uid = callerUid(res);
      const owner = await db.doc(`owners/${uid}`).get();
      if (!owner.exists) throw Errors.noProfile();
      const ref = db.doc(`profiles/${owner.get('profileId') as string}`);
      const snap = await ref.get();
      if (!snap.exists || snap.get('ownerUid') !== uid) throw Errors.noProfile();
      const today = dayIst(clock.now());
      if (snap.get('lastSeenDay') !== today) await ref.update({ lastSeenDay: today });
      res.status(200).json({ result: 'ATTENDANCE_MARKED', day: today });
    }),
  );

  // §6.2 GET /presence/globe: the snapshot, built again first when it is older
  // than GLOBE_SNAPSHOT_SECONDS or was built for another day (§5.4); builtAt as
  // ISO, gzip. Nobody looking means nothing built and nothing read.
  r.get(
    '/api/v1/presence/globe',
    h(async (req, res) => {
      const now = clock.now();
      const nowMs = now.getTime();
      if (!cache || nowMs - cache.at >= GLOBE_CACHE_SECONDS * 1000) {
        const snap = await db.doc('presenceSnapshot/current').get();
        let data = (snap.exists ? snap.data() : null) as Partial<StoredSnapshot> | null;
        if (!snapshotIsFresh(data, dayIst(now), now, GLOBE_SNAPSHOT_SECONDS)) {
          try {
            data = await runBuildGlobeSnapshot(db, now, data);
          } catch (e) {
            // An older snapshot is better than none (GB3 keeps the app's last one too).
            if (!data) throw e;
            logger.warn('presence/globe: rebuild failed, serving the stored snapshot', { error: String(e) });
          }
        }
        const { countedAt: _c, profiles: _p, ...body } = data ?? {};
        // CT4: the admin's base joins the counted total, so "here today"
        // (counted less live) carries it. CT4a: the live base joins live and
        // counted alike, so it raises "live today" and leaves "here today"
        // as it was. The cities and dots stay real.
        const { base, liveBase } = await countBases(db, nowMs);
        const counted = typeof body.counted === 'number' ? body.counted : 0;
        const live = typeof body.live === 'number' ? body.live : 0;
        const json = JSON.stringify({
          ...body,
          live: live + liveBase,
          counted: counted + base + liveBase,
          builtAt: toIso(body.builtAt),
        });
        cache = { at: nowMs, json, gzip: gzipSync(json) };
      }
      res.setHeader('Content-Type', 'application/json; charset=utf-8');
      res.setHeader('Cache-Control', 'private, max-age=60');
      res.setHeader('Vary', 'Accept-Encoding');
      if (/\bgzip\b/.test(req.header('accept-encoding') ?? '')) {
        res.setHeader('Content-Encoding', 'gzip');
        res.status(200).send(cache.gzip);
      } else {
        res.status(200).send(cache.json);
      }
    }),
  );

  return r;
}
