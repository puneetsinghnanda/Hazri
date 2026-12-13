// Live groups' recordings replaced from the admin website (21-live-audio.md):
// the admin's upload, publish, remove and list, and the phone's report that
// it downloaded a version (with a profile only, LA11).
import express, { Router } from 'express';
import type { Firestore } from 'firebase-admin/firestore';
import { Timestamp } from 'firebase-admin/firestore';
import { callerUid } from '../auth';
import type { Deps, VerifiedToken } from '../deps';
import { ApiError, Errors } from '../errors';
import { bodyOf, h, param, queryString } from '../http';
import {
  AudioStore,
  audioDtoOf,
  deleteOldFiles,
  looksLikeAudio,
  MAX_UPLOAD_BYTES,
  uploadPath,
  VersionDoc,
  versionRef,
} from '../live/audio';
import {
  CaptionsFile,
  captionsFileBytes,
  captionsPath,
  checkLine,
  DEFAULT_STYLE,
  linesOf,
  MAX_LINES,
  noCaptionsHere,
  sha256Of,
  styleOf,
} from '../live/captions';
import { requireProfile } from '../profile/profile';
import { addDays, dayIst, toIso } from '../time';
import { audit } from './admin';
import { invalidateSnapshot, LIVE_GROUPS } from './live';

const VERSIONS_LISTED = 20;
/** The by-day figure covers the current version's last two weeks (LA14). */
const DAYS_SHOWN = 14;

const groupRef = (db: Firestore, groupId: string) => db.doc(`liveAudio/${groupId}`);
const isLiveGroup = (id: string) => (LIVE_GROUPS as readonly string[]).includes(id);
const notLive = () => new ApiError(404, 'NOT_FOUND', 'No such live group');
const noVersion = () => new ApiError(404, 'NOT_FOUND', 'No such version');

function storeOf(deps: Deps): AudioStore {
  if (!deps.audio) throw new ApiError(503, 'STORAGE_NOT_CONFIGURED', 'Storage is not configured');
  return deps.audio;
}

function versionNumber(raw: string): number {
  const n = Number(raw);
  if (!Number.isInteger(n) || n < 1) throw noVersion();
  return n;
}

export function liveAudioRouter(deps: Deps): Router {
  const { db, clock } = deps;
  const r = Router();
  const P = '/api/v1/admin/live-audio';
  const by = (res: { locals: Record<string, unknown> }) => (res.locals.token as VerifiedToken).email ?? 'admin';

  // GET /admin/live-audio: each group's current version and its last twenty.
  r.get(
    P,
    h(async (_req, res) => {
      const today = dayIst(clock.now());
      const groups = await Promise.all(
        LIVE_GROUPS.map(async (groupId) => {
          const [g, versions] = await Promise.all([
            groupRef(db, groupId).get(),
            db.collection(`liveAudio/${groupId}/versions`).orderBy('version', 'desc').limit(VERSIONS_LISTED).get(),
          ]);
          const current = (g.get('current') as number | null | undefined) ?? null;
          const rows = await Promise.all(
            versions.docs.map(async (d) => {
              const v = d.data() as VersionDoc;
              const phones = d.ref.collection('phones');
              const downloaded = v.state === 'published' || v.state === 'retired' ? (await phones.count().get()).data().count : 0;
              let days: Array<{ day: string; count: number }> = [];
              if (v.version === current && v.publishedAt) {
                const from = dayIst(v.publishedAt.toDate());
                const list = Array.from({ length: DAYS_SHOWN }, (_, i) => addDays(today, -i)).filter((day) => day >= from);
                days = await Promise.all(
                  list.map(async (day) => ({ day, count: (await phones.where('day', '==', day).count().get()).data().count })),
                );
              }
              return {
                version: v.version,
                state: v.state,
                failure: v.failure ?? null,
                fileName: v.fileName,
                uploadedBy: v.uploadedBy,
                uploadedAt: toIso(v.uploadedAt),
                publishedAt: v.publishedAt ? toIso(v.publishedAt) : null,
                retiredAt: v.retiredAt ? toIso(v.retiredAt) : null,
                seconds: v.seconds ?? null,
                size: v.size ?? null,
                url: v.fileDeleted ? null : (v.url ?? null),
                // 23-live-captions: how many lines, and whether phones have them.
                captionLines: v.captions?.lines.length ?? 0,
                captionsRev: v.captionsFile?.rev ?? null,
                captionsDirty: v.captionsDirty === true,
                downloaded,
                days,
              };
            }),
          );
          return { groupId, current, versions: rows };
        }),
      );
      res.json({ groups });
    }),
  );

  // POST /admin/live-audio/:id/upload?name=<file name>: the file itself as
  // the body. Kept as the upload and a version "converting"; the
  // liveAudioConvert Function makes the loop (LA13).
  r.post(
    `${P}/:id/upload`,
    express.raw({ type: () => true, limit: MAX_UPLOAD_BYTES + 64 * 1024 }),
    h(async (req, res) => {
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const store = storeOf(deps);
      const bytes = Buffer.isBuffer(req.body) ? (req.body as Buffer) : Buffer.alloc(0);
      if (bytes.length > MAX_UPLOAD_BYTES) throw new ApiError(413, 'FILE_TOO_LARGE', 'The file must be 10 MB or less.');
      if (!looksLikeAudio(bytes)) throw new ApiError(400, 'NOT_AUDIO', 'Choose an MP3 or WAV file.');
      const fileName = (queryString(req, 'name') ?? 'recording').slice(0, 120);
      const now = clock.now();
      const version = await db.runTransaction(async (tx) => {
        const g = await tx.get(groupRef(db, groupId));
        const n = ((g.get('next') as number | undefined) ?? 0) + 1;
        tx.set(groupRef(db, groupId), { next: n, current: g.get('current') ?? null }, { merge: true });
        return n;
      });
      // The upload goes in first, so the conversion never finds it missing.
      await store.put(uploadPath(groupId, version), bytes, 'application/octet-stream');
      const doc: VersionDoc = {
        groupId,
        version,
        state: 'converting',
        fileName,
        uploadedBy: by(res),
        uploadedAt: Timestamp.fromDate(now),
        failure: null,
      };
      await versionRef(db, groupId, version).set(doc);
      await audit(db, by(res), 'liveAudio.upload', `${groupId}/${version}`, null, { fileName, size: bytes.length });
      res.status(202).json({ version, state: 'converting' });
    }),
  );

  // POST /admin/live-audio/:id/versions/:n/publish: phones fetch it from
  // their next check (LA6). A retired version can be published again while
  // its file is kept (LA-2).
  r.post(
    `${P}/:id/versions/:n/publish`,
    h(async (req, res) => {
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const n = versionNumber(param(req, 'n'));
      const store = storeOf(deps);
      const now = Timestamp.fromDate(clock.now());
      // 23-live-captions LC10, LC11: captions saved since the last publish go
      // out as a new file first, so the version never names a file that is
      // not there yet.
      const pre = await versionRef(db, groupId, n).get();
      if (!pre.exists) throw noVersion();
      const preDoc = pre.data() as VersionDoc;
      let captionsFile: CaptionsFile | null = preDoc.captionsFile ?? null;
      let captionsRev = preDoc.captionsRev ?? 0;
      const replaced = preDoc.captionsDirty ? (preDoc.captionsFile?.path ?? null) : null;
      if (preDoc.captionsDirty && preDoc.url && !preDoc.fileDeleted) {
        const draft = preDoc.captions;
        if (draft && draft.lines.length) {
          captionsRev += 1;
          const path = captionsPath(groupId, n, captionsRev);
          const bytes = captionsFileBytes(groupId, n, captionsRev, draft);
          await store.put(path, bytes, 'application/json');
          captionsFile = { rev: captionsRev, path, url: store.url(path), size: bytes.length, sha256: sha256Of(bytes) };
        } else {
          captionsFile = null;
        }
      }
      const before = await db.runTransaction(async (tx) => {
        const [g, v] = await Promise.all([tx.get(groupRef(db, groupId)), tx.get(versionRef(db, groupId, n))]);
        if (!v.exists) throw noVersion();
        const doc = { ...(v.data() as VersionDoc), captionsFile };
        const audio = audioDtoOf(doc);
        if (!(doc.state === 'draft' || doc.state === 'retired' || doc.state === 'published') || doc.fileDeleted || !audio) {
          throw new ApiError(409, 'NOT_READY', 'This version cannot be published');
        }
        const current = (g.get('current') as number | null | undefined) ?? null;
        if (current !== null && current !== n) tx.update(versionRef(db, groupId, current), { state: 'retired', retiredAt: now });
        tx.update(v.ref, {
          state: 'published',
          publishedAt: doc.state === 'published' ? (doc.publishedAt ?? now) : now,
          retiredAt: null,
          captionsFile,
          captionsRev,
          captionsDirty: false,
        });
        tx.set(groupRef(db, groupId), { current: n, audio }, { merge: true });
        return current;
      });
      await invalidateSnapshot(db);
      // The caption file this one replaced: a phone that still asks for it
      // finds nothing and asks again at its next check (LC13).
      if (replaced && replaced !== captionsFile?.path) await store.remove(replaced);
      await deleteOldFiles(db, store, groupId, clock.now());
      await audit(db, by(res), 'liveAudio.publish', `${groupId}/${n}`, { current: before }, { current: n, captionsRev: captionsFile?.rev ?? null });
      res.json({ result: 'PUBLISHED', current: n });
    }),
  );

  // POST /admin/live-audio/:id/remove: back to the recording in the app (LA4).
  r.post(
    `${P}/:id/remove`,
    h(async (req, res) => {
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const store = storeOf(deps);
      const now = Timestamp.fromDate(clock.now());
      const before = await db.runTransaction(async (tx) => {
        const g = await tx.get(groupRef(db, groupId));
        const current = (g.get('current') as number | null | undefined) ?? null;
        if (current !== null) tx.update(versionRef(db, groupId, current), { state: 'retired', retiredAt: now });
        tx.set(groupRef(db, groupId), { current: null, audio: null }, { merge: true });
        return current;
      });
      await invalidateSnapshot(db);
      await deleteOldFiles(db, store, groupId, clock.now());
      await audit(db, by(res), 'liveAudio.remove', groupId, { current: before }, { current: null });
      res.json({ result: 'REMOVED' });
    }),
  );

  // DELETE /admin/live-audio/:id/versions/:n: a draft or a failed upload
  // that was never published (LA14).
  r.delete(
    `${P}/:id/versions/:n`,
    h(async (req, res) => {
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const n = versionNumber(param(req, 'n'));
      const store = storeOf(deps);
      const ref = versionRef(db, groupId, n);
      const v = await ref.get();
      if (!v.exists) throw noVersion();
      const doc = v.data() as VersionDoc;
      if (doc.state !== 'draft' && doc.state !== 'failed') {
        throw new ApiError(409, 'NOT_A_DRAFT', 'Only a version that was never published can be deleted');
      }
      if (doc.path) await store.remove(doc.path);
      if (doc.applePath) await store.remove(doc.applePath);
      await store.remove(uploadPath(groupId, n));
      await ref.delete();
      await audit(db, by(res), 'liveAudio.delete', `${groupId}/${n}`, { fileName: doc.fileName }, null);
      res.json({ result: 'DELETED' });
    }),
  );

  // POST /admin/live-audio/check {lines: [text]}: each line found in the
  // app's bani text, not found, or not Gurmukhi (23-live-captions LC1).
  r.post(
    `${P}/check`,
    h(async (req, res) => {
      const raw = bodyOf(req).lines;
      if (!Array.isArray(raw) || raw.length > MAX_LINES) throw Errors.validation({ lines: `A list of at most ${MAX_LINES} lines` });
      res.json({ checks: raw.map((t) => checkLine(typeof t === 'string' ? t : '')) });
    }),
  );

  // GET /admin/live-audio/:id/versions/:n/captions: the version's recording
  // and its captions as last saved (LC9).
  r.get(
    `${P}/:id/versions/:n/captions`,
    h(async (req, res) => {
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const n = versionNumber(param(req, 'n'));
      const v = await versionRef(db, groupId, n).get();
      if (!v.exists) throw noVersion();
      const doc = v.data() as VersionDoc;
      const lines = doc.captions?.lines ?? [];
      res.json({
        groupId,
        version: n,
        state: doc.state,
        url: doc.fileDeleted ? null : (doc.url ?? null),
        seconds: doc.seconds ?? null,
        fileName: doc.fileName,
        lines,
        style: doc.captions?.style ?? DEFAULT_STYLE,
        checks: lines.map((l) => checkLine(l.text)),
        savedAt: doc.captions?.savedAt ? toIso(doc.captions.savedAt) : null,
        publishedRev: doc.captionsFile?.rev ?? null,
        dirty: doc.captionsDirty === true,
      });
    }),
  );

  // PUT /admin/live-audio/:id/versions/:n/captions {lines, style}: Save
  // (LC9). Phones get nothing until Done publishes them (LC10).
  r.put(
    `${P}/:id/versions/:n/captions`,
    h(async (req, res) => {
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const n = versionNumber(param(req, 'n'));
      const ref = versionRef(db, groupId, n);
      const v = await ref.get();
      if (!v.exists) throw noVersion();
      const doc = v.data() as VersionDoc;
      const playable = doc.state === 'draft' || doc.state === 'published' || doc.state === 'retired';
      if (!playable || !doc.url || !doc.seconds || doc.fileDeleted) throw noCaptionsHere();
      const body = bodyOf(req);
      const lines = linesOf(body.lines, doc.seconds);
      const style = styleOf(body.style);
      await ref.update({
        captions: { lines, style, savedAt: Timestamp.fromDate(clock.now()), savedBy: by(res) },
        captionsDirty: true,
      });
      await audit(db, by(res), 'liveAudio.captions', `${groupId}/${n}`, null, { lines: lines.length, style });
      res.json({ result: 'SAVED', checks: lines.map((l) => checkLine(l.text)), dirty: true });
    }),
  );

  // POST /live/:id/audio-downloaded {version}: a phone with a profile kept
  // the version (LA11). Once per profile per version; a repeat changes
  // nothing. Counted with count(), so a thousand phones at once write a
  // thousand documents and never one document a thousand times.
  r.post(
    '/api/v1/live/:id/audio-downloaded',
    h(async (req, res) => {
      const uid = callerUid(res);
      const groupId = param(req, 'id');
      if (!isLiveGroup(groupId)) throw notLive();
      const raw = bodyOf(req).version;
      if (typeof raw !== 'number' || !Number.isInteger(raw) || raw < 1) throw Errors.validation({ version: 'version must be a whole number' });
      const p = await requireProfile(db, uid);
      const v = await versionRef(db, groupId, raw).get();
      const state = v.exists ? (v.get('state') as string) : null;
      if (state !== 'published' && state !== 'retired') throw noVersion();
      const now = clock.now();
      const phone = v.ref.collection('phones').doc(p.doc.profileId);
      const result = await db.runTransaction(async (tx) => {
        if ((await tx.get(phone)).exists) return 'ALREADY_COUNTED';
        tx.set(phone, { day: dayIst(now), at: Timestamp.fromDate(now) });
        return 'COUNTED';
      });
      res.json({ result });
    }),
  );

  return r;
}
