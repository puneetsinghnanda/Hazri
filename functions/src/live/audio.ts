// A live group's recording, replaced from the admin website
// (21-live-audio.md). The owner uploads an MP3 or WAV; this file turns it
// into the loop every phone downloads: mono Opus 48 kbps in Ogg, at -16 LUFS,
// its last three seconds crossfaded equal-power into its first, as
// tools/live/build_loops.py bakes the bundled ones (LA13).
import { createHash } from 'crypto';
import { spawn } from 'child_process';
import { promises as fs } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import type { Firestore } from 'firebase-admin/firestore';
import { Timestamp } from 'firebase-admin/firestore';
import { logger } from 'firebase-functions';
import { CaptionsDraft, CaptionsDto, captionsDtoOf, CaptionsFile } from './captions';

/** LA13: the upload's limits and the loop's making. */
export const MAX_UPLOAD_BYTES = 10 * 1024 * 1024;
export const MIN_SECONDS = 20;
export const MAX_SECONDS = 15 * 60;
export const FADE_SECONDS = 3;
const RATE = 48000;
const TARGET_LUFS = -16;
/** The gain never lifts a peak above this (dBFS), so nothing clips. */
const PEAK_CEILING = -1;
/** LA-2: a replaced version's file is kept this long. */
export const RETIRED_KEPT_DAYS = 30;

export type VersionState = 'converting' | 'failed' | 'draft' | 'published' | 'retired';
export type Failure = 'UNREADABLE' | 'TOO_SHORT' | 'TOO_LONG';

/** Where the files live: Firebase Storage in production, memory in tests. */
export interface AudioStore {
  put(path: string, bytes: Buffer, contentType: string): Promise<void>;
  get(path: string): Promise<Buffer>;
  remove(path: string): Promise<void>;
  /** The address a phone downloads it from (LA12). */
  url(path: string): string;
}

export class MemoryAudioStore implements AudioStore {
  readonly files = new Map<string, Buffer>();
  async put(path: string, bytes: Buffer): Promise<void> {
    this.files.set(path, bytes);
  }
  async get(path: string): Promise<Buffer> {
    const b = this.files.get(path);
    if (!b) throw new Error(`no file ${path}`);
    return b;
  }
  async remove(path: string): Promise<void> {
    this.files.delete(path);
  }
  url(path: string): string {
    return `https://storage.test/${path}`;
  }
}

/** The project's bucket; the rules let anybody read `live/` (storage.rules). */
export function bucketStore(bucket: {
  name: string;
  file(p: string): { save(b: Buffer, o: object): Promise<void>; download(): Promise<[Buffer]>; delete(o: object): Promise<unknown> };
}): AudioStore {
  return {
    put: (path, bytes, contentType) =>
      bucket.file(path).save(bytes, { contentType, resumable: false, metadata: { cacheControl: 'public, max-age=31536000, immutable' } }),
    get: async (path) => (await bucket.file(path).download())[0],
    remove: async (path) => {
      await bucket.file(path).delete({ ignoreNotFound: true });
    },
    url: (path) => `https://firebasestorage.googleapis.com/v0/b/${bucket.name}/o/${encodeURIComponent(path)}?alt=media`,
  };
}

export const uploadPath = (groupId: string, version: number) => `live-uploads/${groupId}/${version}`;
export const loopPath = (groupId: string, version: number) => `live/${groupId}/${version}.ogg`;
/** LA17: the same loop as AAC, for the iPhone, which cannot play Ogg. */
export const appleLoopPath = (groupId: string, version: number) => `live/${groupId}/${version}.m4a`;

/** An MP3 (an ID3 tag or a frame sync) or a WAV (RIFF ... WAVE), by its first bytes. */
export function looksLikeAudio(b: Buffer): boolean {
  if (b.length < 12) return false;
  if (b.toString('latin1', 0, 3) === 'ID3') return true;
  if (b[0] === 0xff && (b[1] & 0xe0) === 0xe0) return true;
  return b.toString('latin1', 0, 4) === 'RIFF' && b.toString('latin1', 8, 12) === 'WAVE';
}

function run(ffmpeg: string, args: string[]): Promise<string> {
  return new Promise((resolve, reject) => {
    const p = spawn(ffmpeg, args, { stdio: ['ignore', 'ignore', 'pipe'] });
    let err = '';
    p.stderr.on('data', (d: Buffer) => {
      err += d.toString();
      if (err.length > 200_000) err = err.slice(-100_000);
    });
    p.on('error', reject);
    p.on('close', (code) => (code === 0 ? resolve(err) : reject(new Error(`ffmpeg ${code}: ${err.slice(-2000)}`))));
  });
}

/** Integrated loudness (LUFS) and true peak (dBFS) of [input], mono. */
export async function measure(ffmpeg: string, input: string): Promise<{ lufs: number; peak: number; seconds: number }> {
  const log = await run(ffmpeg, ['-hide_banner', '-nostats', '-i', input, '-ac', '1', '-af', 'ebur128=peak=true:framelog=quiet', '-f', 'null', '-']);
  const summary = log.slice(log.lastIndexOf('Summary:'));
  const lufs = Number(/I:\s+(-?[\d.]+|-inf) LUFS/.exec(summary)?.[1]);
  const peak = Number(/Peak:\s+(-?[\d.]+|-inf) dBFS/.exec(summary)?.[1]);
  const t = [...log.matchAll(/time=(\d+):(\d+):([\d.]+)/g)].pop();
  const seconds = t ? Number(t[1]) * 3600 + Number(t[2]) * 60 + Number(t[3]) : NaN;
  return { lufs, peak, seconds };
}

/** The gain (dB) that brings [lufs] to -16 without lifting [peak] above -1 dBFS. */
export function gainFor(lufs: number, peak: number): number {
  if (!Number.isFinite(lufs)) return 0;
  const g = TARGET_LUFS - lufs;
  return Number.isFinite(peak) ? Math.min(g, PEAK_CEILING - peak) : g;
}

/** Seconds of audio in an Ogg Opus file: the last page's granule position
 * less the pre-skip, at 48 kHz. Also the proof the encode finished. */
export function oggOpusSeconds(b: Buffer): number {
  const head = b.indexOf('OpusHead');
  const last = b.lastIndexOf('OggS');
  if (head < 0 || last < 0 || last + 14 > b.length) return NaN;
  const preSkip = b.readUInt16LE(head + 10);
  const granule = Number(b.readBigUInt64LE(last + 6));
  return (granule - preSkip) / RATE;
}

/**
 * [input] to the loop at [output]. One decode, split in two inside ffmpeg,
 * so both halves are cut from the same samples: the body is x[C:], whose last
 * C seconds fade out (quarter sine) as x[0:C] fades in. On repeat, x[C]
 * follows, which is what follows x[0:C] in the recording.
 */
export async function makeLoop(ffmpeg: string, input: string, output: string, gainDb: number): Promise<void> {
  const c = FADE_SECONDS * RATE;
  const graph =
    `[0:a]aformat=sample_fmts=fltp:channel_layouts=mono,aresample=${RATE},volume=${gainDb.toFixed(2)}dB,asplit=2[a][b];` +
    `[a]atrim=start_sample=${c},asetpts=PTS-STARTPTS[body];` +
    `[b]atrim=end_sample=${c},asetpts=PTS-STARTPTS[head];` +
    `[body][head]acrossfade=ns=${c}:c1=qsin:c2=qsin[out]`;
  await run(ffmpeg, [
    '-v', 'error', '-y', '-i', input, '-filter_complex', graph, '-map', '[out]',
    '-c:a', 'libopus', '-b:a', '48k', '-application', 'audio', '-map_metadata', '-1', '-f', 'ogg', output,
  ]);
}

export interface Converted {
  bytes: Buffer;
  seconds: number;
  sha256: string;
  /** LA17: the loop as AAC for the iPhone, or null when that encode failed
   * (Android phones are not held back for it; iPhones keep the bundled loop). */
  apple: { bytes: Buffer; sha256: string } | null;
}

/**
 * LA17: the finished Ogg loop to mono AAC-LC, 64 kbps, 48 kHz, in MP4, as
 * `tools/ios/build_apple_audio.py` makes the bundled ones. The MP4 muxer
 * writes an edit list over the encoder's priming, so the iPhone's copy is as
 * long as the Ogg to the sample and loops at the same seam.
 */
export async function makeAppleCopy(ffmpeg: string, ogg: string, output: string): Promise<void> {
  await run(ffmpeg, [
    '-v', 'error', '-y', '-i', ogg, '-map', '0:a:0', '-ac', '1', '-ar', String(RATE),
    '-c:a', 'aac', '-b:a', '64k', '-map_metadata', '-1', '-movflags', '+faststart', '-f', 'mp4', output,
  ]);
}

const sha256Of = (b: Buffer) => createHash('sha256').update(b).digest('hex');

/** The upload to its loop, or why not (LA13). */
export async function convertUpload(ffmpeg: string, upload: Buffer): Promise<Converted | Failure> {
  const dir = await fs.mkdtemp(join(tmpdir(), 'live-'));
  try {
    const input = join(dir, 'in');
    const output = join(dir, 'out.ogg');
    await fs.writeFile(input, upload);
    let m: { lufs: number; peak: number; seconds: number };
    try {
      m = await measure(ffmpeg, input);
    } catch (e) {
      logger.warn('live audio: unreadable upload', { error: String(e).slice(0, 500) });
      return 'UNREADABLE';
    }
    if (!Number.isFinite(m.seconds) || m.seconds <= 0) return 'UNREADABLE';
    if (m.seconds < MIN_SECONDS) return 'TOO_SHORT';
    if (m.seconds > MAX_SECONDS) return 'TOO_LONG';
    try {
      await makeLoop(ffmpeg, input, output, gainFor(m.lufs, m.peak));
    } catch (e) {
      logger.warn('live audio: conversion failed', { error: String(e).slice(0, 500) });
      return 'UNREADABLE';
    }
    const bytes = await fs.readFile(output);
    const seconds = oggOpusSeconds(bytes);
    if (!Number.isFinite(seconds) || seconds < MIN_SECONDS - FADE_SECONDS) return 'UNREADABLE';
    let apple: Converted['apple'] = null;
    try {
      const m4a = join(dir, 'out.m4a');
      await makeAppleCopy(ffmpeg, output, m4a);
      const a = await fs.readFile(m4a);
      if (a.length > 0) apple = { bytes: a, sha256: sha256Of(a) };
    } catch (e) {
      logger.warn('live audio: no AAC copy for iPhones', { error: String(e).slice(0, 500) });
    }
    return { bytes, seconds: Math.round(seconds * 1000) / 1000, sha256: sha256Of(bytes), apple };
  } finally {
    await fs.rm(dir, { recursive: true, force: true });
  }
}

export interface VersionDoc {
  groupId: string;
  version: number;
  state: VersionState;
  fileName: string;
  uploadedBy: string;
  uploadedAt: Timestamp;
  failure?: Failure | null;
  path?: string | null;
  url?: string | null;
  size?: number | null;
  sha256?: string | null;
  seconds?: number | null;
  publishedAt?: Timestamp | null;
  retiredAt?: Timestamp | null;
  fileDeleted?: boolean;
  /** LA17: the iPhone's AAC copy, when one was made. */
  applePath?: string | null;
  appleUrl?: string | null;
  appleSize?: number | null;
  appleSha256?: string | null;
  /** 23-live-captions LC9: the captions as last saved, not yet on phones
   * while `captionsDirty`. */
  captions?: CaptionsDraft | null;
  captionsDirty?: boolean;
  /** LC11: the file phones have, and the last rev given. */
  captionsFile?: CaptionsFile | null;
  captionsRev?: number;
}

export const versionRef = (db: Firestore, groupId: string, version: number) =>
  db.doc(`liveAudio/${groupId}/versions/${version}`);

/**
 * The conversion, run by the `liveAudioConvert` Function when an upload's
 * version document is created. Idempotent: only a version still converting
 * is converted, and the upload is deleted once the loop is kept.
 */
export async function runLiveAudioConvert(db: Firestore, store: AudioStore, ffmpeg: string, groupId: string, version: number): Promise<void> {
  const ref = versionRef(db, groupId, version);
  const snap = await ref.get();
  if (!snap.exists || (snap.get('state') as VersionState) !== 'converting') return;
  let upload: Buffer;
  try {
    upload = await store.get(uploadPath(groupId, version));
  } catch (e) {
    logger.error('live audio: the upload is missing', { groupId, version, error: String(e) });
    await ref.update({ state: 'failed', failure: 'UNREADABLE' });
    return;
  }
  const out = await convertUpload(ffmpeg, upload);
  if (typeof out === 'string') {
    await ref.update({ state: 'failed', failure: out });
  } else {
    const path = loopPath(groupId, version);
    await store.put(path, out.bytes, 'audio/ogg');
    let apple: Pick<VersionDoc, 'applePath' | 'appleUrl' | 'appleSize' | 'appleSha256'> = {
      applePath: null, appleUrl: null, appleSize: null, appleSha256: null,
    };
    if (out.apple) {
      const ap = appleLoopPath(groupId, version);
      await store.put(ap, out.apple.bytes, 'audio/mp4');
      apple = { applePath: ap, appleUrl: store.url(ap), appleSize: out.apple.bytes.length, appleSha256: out.apple.sha256 };
    }
    await ref.update({
      state: 'draft',
      failure: null,
      path,
      url: store.url(path),
      size: out.bytes.length,
      sha256: out.sha256,
      seconds: out.seconds,
      ...apple,
    });
  }
  await store.remove(uploadPath(groupId, version));
}

/** What a phone needs to fetch and check the current loop (LA10). */
export interface LiveAudioDto {
  version: number;
  url: string;
  size: number;
  sha256: string;
  seconds: number;
  /** 23-live-captions LC11: the caption file, or null for none. */
  captions: CaptionsDto | null;
  /** LA17: the iPhone's AAC copy, or null for none (an iPhone then keeps
   * the bundled loop). */
  apple: { url: string; size: number; sha256: string } | null;
}

export function audioDtoOf(v: VersionDoc): LiveAudioDto | null {
  if (!v.url || !v.size || !v.sha256 || !v.seconds) return null;
  return {
    version: v.version,
    url: v.url,
    size: v.size,
    sha256: v.sha256,
    seconds: v.seconds,
    captions: captionsDtoOf(v.captionsFile),
    apple: v.appleUrl && v.appleSize && v.appleSha256 ? { url: v.appleUrl, size: v.appleSize, sha256: v.appleSha256 } : null,
  };
}

/** Files of versions retired more than 30 days ago are deleted (LA-2), at
 * the next publish or remove. */
export async function deleteOldFiles(db: Firestore, store: AudioStore, groupId: string, now: Date): Promise<void> {
  const cutoff = Timestamp.fromMillis(now.getTime() - RETIRED_KEPT_DAYS * 86400_000);
  const old = await db.collection(`liveAudio/${groupId}/versions`).where('state', '==', 'retired').get();
  for (const d of old.docs) {
    const v = d.data() as VersionDoc;
    if (v.fileDeleted || !v.retiredAt || v.retiredAt.toMillis() > cutoff.toMillis()) continue;
    if (v.path) await store.remove(v.path);
    if (v.applePath) await store.remove(v.applePath);
    if (v.captionsFile?.path) await store.remove(v.captionsFile.path);
    await d.ref.update({ fileDeleted: true, url: null, appleUrl: null });
  }
}
