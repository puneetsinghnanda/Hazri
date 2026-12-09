// A live group's captions (23-live-captions.md): the words the owner times on
// the admin website, checked against the app's own bani text (LC1), kept on
// the version as a draft, and published to Storage as a file of their own
// beside the recording (LC11).
import { createHash } from 'crypto';
import type { Timestamp } from 'firebase-admin/firestore';
import { ApiError, Errors } from '../errors';
import gurbaniText from './gurbani-text.json';

/** LC3. */
export const MAX_LINES = 500;
export const MAX_CHARS = 200;

export type CaptionSize = 'small' | 'medium' | 'large' | 'xlarge';
export type CaptionColour = 'white' | 'cream' | 'saffron' | 'gold' | 'sky';
export type CaptionFont = 'serif' | 'rounded';
export type CaptionWeight = 'regular' | 'bold';
export type CaptionEffect = 'fade' | 'rise' | 'sweep' | 'none';
export type CaptionBand = 'none' | 'dark' | 'light';
export type CaptionPlace = 'top' | 'middle' | 'bottom';

/** LC7: the choices, and what a version without any gets. */
export interface CaptionStyle {
  size: CaptionSize;
  colour: CaptionColour;
  font: CaptionFont;
  weight: CaptionWeight;
  effect: CaptionEffect;
  band: CaptionBand;
  place: CaptionPlace;
  next: boolean;
  glow: boolean;
}

export const DEFAULT_STYLE: CaptionStyle = {
  size: 'medium',
  colour: 'white',
  font: 'serif',
  weight: 'regular',
  effect: 'fade',
  band: 'none',
  place: 'middle',
  next: true,
  glow: false,
};

const SIZES: readonly CaptionSize[] = ['small', 'medium', 'large', 'xlarge'];
const COLOURS: readonly CaptionColour[] = ['white', 'cream', 'saffron', 'gold', 'sky'];
const FONTS: readonly CaptionFont[] = ['serif', 'rounded'];
const WEIGHTS: readonly CaptionWeight[] = ['regular', 'bold'];
const EFFECTS: readonly CaptionEffect[] = ['fade', 'rise', 'sweep', 'none'];
const BANDS: readonly CaptionBand[] = ['none', 'dark', 'light'];
const PLACES: readonly CaptionPlace[] = ['top', 'middle', 'bottom'];

/** LC2: a line and when it starts, in seconds from the loop's 0:00. */
export interface CaptionLine {
  t: number;
  text: string;
}

/** The draft kept on the version document. */
export interface CaptionsDraft {
  lines: CaptionLine[];
  style: CaptionStyle;
  savedAt: Timestamp;
  savedBy: string;
}

/** The published file, as the version document and GET /live name it. */
export interface CaptionsFile {
  rev: number;
  path: string;
  url: string;
  size: number;
  sha256: string;
}

/** What a phone needs to fetch and check the captions (LC11). */
export interface CaptionsDto {
  rev: number;
  url: string;
  size: number;
  sha256: string;
}

export const captionsDtoOf = (f: CaptionsFile | null | undefined): CaptionsDto | null =>
  f ? { rev: f.rev, url: f.url, size: f.size, sha256: f.sha256 } : null;

export const captionsPath = (groupId: string, version: number, rev: number) => `live/${groupId}/${version}.captions.${rev}.json`;

function pick<T extends string>(raw: unknown, allowed: readonly T[], fallback: T): T {
  return typeof raw === 'string' && (allowed as readonly string[]).includes(raw) ? (raw as T) : fallback;
}

/** Any style the admin sends, as one of LC7's choices. */
export function styleOf(raw: unknown): CaptionStyle {
  const s = (raw && typeof raw === 'object' ? raw : {}) as Record<string, unknown>;
  return {
    size: pick(s.size, SIZES, DEFAULT_STYLE.size),
    colour: pick(s.colour, COLOURS, DEFAULT_STYLE.colour),
    font: pick(s.font, FONTS, DEFAULT_STYLE.font),
    weight: pick(s.weight, WEIGHTS, DEFAULT_STYLE.weight),
    effect: pick(s.effect, EFFECTS, DEFAULT_STYLE.effect),
    band: pick(s.band, BANDS, DEFAULT_STYLE.band),
    place: pick(s.place, PLACES, DEFAULT_STYLE.place),
    next: typeof s.next === 'boolean' ? s.next : DEFAULT_STYLE.next,
    glow: typeof s.glow === 'boolean' ? s.glow : DEFAULT_STYLE.glow,
  };
}

/** A list of line numbers as a sentence: "10", "10 and 11", "10, 11 and 12". */
function numbers(ns: number[]): string {
  if (ns.length === 1) return `${ns[0]}`;
  const shown = ns.slice(0, 8);
  const more = ns.length > shown.length ? ` and ${ns.length - shown.length} more` : '';
  return more ? `${shown.join(', ')}${more}` : `${shown.slice(0, -1).join(', ')} and ${shown[shown.length - 1]}`;
}

/**
 * The lines the admin sent, checked (LC2, LC3, LC5): trimmed, every one
 * timed inside the loop and later than the one before. Times are kept to
 * the millisecond.
 */
export function linesOf(raw: unknown, seconds: number): CaptionLine[] {
  if (!Array.isArray(raw)) throw Errors.validation({ lines: 'lines must be a list' });
  if (raw.length > MAX_LINES) throw Errors.validation({ lines: `At most ${MAX_LINES} lines.` });
  const untimed: number[] = [];
  const lines: CaptionLine[] = [];
  raw.forEach((r, i) => {
    const o = (r && typeof r === 'object' ? r : {}) as Record<string, unknown>;
    const text = typeof o.text === 'string' ? o.text.replace(/\s+/g, ' ').trim() : '';
    if ([...text].length > MAX_CHARS) throw Errors.validation({ lines: `Line ${i + 1} is longer than ${MAX_CHARS} characters.` });
    const t = o.t;
    if (typeof t !== 'number' || !Number.isFinite(t)) {
      untimed.push(i + 1);
      return;
    }
    lines.push({ t: Math.round(t * 1000) / 1000, text });
  });
  if (untimed.length) {
    throw Errors.validation({ lines: `${untimed.length === 1 ? 'Line' : 'Lines'} ${numbers(untimed)} ${untimed.length === 1 ? 'has' : 'have'} no time yet.` });
  }
  lines.forEach((l, i) => {
    if (l.t < 0 || l.t >= seconds) throw Errors.validation({ lines: `Line ${i + 1} starts outside the recording.` });
    if (i > 0 && l.t <= lines[i - 1].t) throw Errors.validation({ lines: `Line ${i + 1} starts before line ${i} ends: give it a later time.` });
  });
  return lines;
}

// ------------------------------------------------------------------ LC1

/** Gurmukhi letters and signs only: no spaces, dandas, numerals or Latin. */
export function normalise(s: string): string {
  let out = '';
  for (const c of s) {
    const n = c.codePointAt(0)!;
    // The Gurmukhi block, less its digits (U+0A66-U+0A6F); U+0A74 stays.
    if ((n >= 0x0a01 && n <= 0x0a65) || (n >= 0x0a70 && n <= 0x0a7f)) out += c;
  }
  return out;
}

const BANIS: string[] = Object.values(gurbaniText as Record<string, string>);

export type Check = 'found' | 'missing' | 'other';

/** LC1: found in a bani letter for letter, Gurmukhi not found, or not Gurmukhi at all. */
export function checkLine(text: string): Check {
  const n = normalise(text);
  if (n.length === 0) return 'other';
  return BANIS.some((b) => b.includes(n)) ? 'found' : 'missing';
}

// ------------------------------------------------------------------ the file

/** The file every phone downloads (LC11): the style, then the lines. */
export function captionsFileBytes(groupId: string, version: number, rev: number, draft: { lines: CaptionLine[]; style: CaptionStyle }): Buffer {
  return Buffer.from(
    JSON.stringify({ format: 1, group: groupId, version, rev, style: draft.style, lines: draft.lines.map((l) => ({ t: l.t, text: l.text })) }),
    'utf8',
  );
}

export const sha256Of = (b: Buffer) => createHash('sha256').update(b).digest('hex');

export const noCaptionsHere = () => new ApiError(409, 'NOT_READY', 'This version has no recording to caption');
