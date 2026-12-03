// 01-accounts.md §5: normalise first, then validate the normalised value.
// The server is authoritative; the app runs the same rules.
import { createHash } from 'node:crypto';
import { isCityId, isTypedCityId } from './reference';

export const NAME_REGEX = new RegExp("^[\\p{L}\\p{M}][\\p{L}\\p{M} .'\\-]{1,49}$", 'u');
/** A city typed by hand (01-accounts §5.2): letters, digits, spaces and . , ' ( ) -, 2–60. */
export const CITY_NAME_REGEX = new RegExp("^[\\p{L}\\p{M}\\p{N}][\\p{L}\\p{M}\\p{N} .,'()\\-]{1,59}$", 'u');
export const EMAIL_REGEX = new RegExp('^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$', 'u');

export const MESSAGES = {
  nameEmpty: 'Please enter your name',
  nameInvalid: "Name must be 2–50 letters (spaces, . ' - allowed)",
  emailEmpty: 'Please enter your email',
  emailInvalid: 'Please enter a valid email address',
  cityEmpty: 'Please choose your city',
  cityNameInvalid: "Please type your city's name",
} as const;

/** Length in Unicode code points (§5 "Length checks count Unicode code points"). */
export function codePoints(s: string): number {
  return Array.from(s).length;
}

/** Name: trim; collapse runs of whitespace to one space. */
export function normalizeName(raw: unknown): string {
  return typeof raw === 'string' ? raw.trim().replace(/\s+/gu, ' ') : '';
}

export function validateName(name: string): string | null {
  if (name === '') return MESSAGES.nameEmpty;
  const n = codePoints(name);
  if (n < 2 || n > 50 || !NAME_REGEX.test(name)) return MESSAGES.nameInvalid;
  return null;
}

/** Email: trim (store as typed otherwise). */
export function normalizeEmail(raw: unknown): string {
  return typeof raw === 'string' ? raw.trim() : '';
}

export function emailNormalizedOf(email: string): string {
  return email.trim().toLowerCase();
}

export function validateEmail(email: string): string | null {
  if (email === '') return MESSAGES.emailEmpty;
  if (codePoints(email) > 254 || !EMAIL_REGEX.test(email)) return MESSAGES.emailInvalid;
  return null;
}

/**
 * Phone (§13 D2, P3): every character that is not a digit is removed, a
 * leading `+` is kept if typed; empty becomes null. Always valid.
 */
export function normalizePhone(raw: unknown): string | null {
  if (raw === null || raw === undefined) return null;
  if (typeof raw !== 'string' && typeof raw !== 'number') return null;
  const s = String(raw).trim();
  const plus = s.startsWith('+');
  const digits = s.replace(/\D/g, '');
  if (digits === '') return null;
  return plus ? `+${digits}` : digits;
}

/** City (§13 D9): an id from the app's city list. */
export function validateCityId(raw: unknown): string | null {
  if (typeof raw !== 'string' || raw.trim() === '' || !isCityId(raw.trim())) return MESSAGES.cityEmpty;
  return null;
}

/**
 * The typed name that goes with a city (01-accounts §5.2): required for a
 * `tz:` id, whose point is only its time zone's, and dropped (null) for any
 * other, whose name comes from the list. Normalised as a name is.
 */
export function validateCityName(cityId: string, raw: unknown): { value: string | null } | { error: string } {
  if (!isTypedCityId(cityId)) return { value: null };
  const name = normalizeName(raw);
  const n = codePoints(name);
  if (n < 2 || n > 60 || !CITY_NAME_REGEX.test(name)) return { error: MESSAGES.cityNameInvalid };
  return { value: name };
}

export function sha256Hex(s: string): string {
  return createHash('sha256').update(s, 'utf8').digest('hex');
}

export function emailHashOf(emailNormalized: string): string {
  return sha256Hex(emailNormalized);
}

export interface ProfileInput {
  name: string;
  /** Optional since 2026-11-18 (owner): null when none was typed. */
  email: string | null;
  phone: string | null;
  cityId: string;
  /** The typed name of a `tz:` city, else null (01-accounts §5.2). */
  cityName: string | null;
}

/** POST /profile body (§6.2 step 1): every failing field in `fields`. */
export function validateProfileInput(body: Record<string, unknown>): { value: ProfileInput } | { fields: Record<string, string> } {
  const name = normalizeName(body.name);
  const email = normalizeEmail(body.email);
  const phone = normalizePhone(body.phone);
  const cityId = typeof body.cityId === 'string' ? body.cityId.trim() : '';
  const fields: Record<string, string> = {};
  const n = validateName(name);
  if (n) fields.name = n;
  // An email is optional (owner, 2026-11-18): empty is no email, anything
  // typed must still be a real address.
  const e = email === '' ? null : validateEmail(email);
  if (e) fields.email = e;
  const c = validateCityId(cityId);
  if (c) fields.cityId = c;
  const cn = c ? { value: null } : validateCityName(cityId, body.cityName);
  if ('error' in cn) fields.cityName = cn.error;
  if (Object.keys(fields).length > 0) return { fields };
  return { value: { name, email: email === '' ? null : email, phone, cityId, cityName: 'value' in cn ? cn.value : null } };
}
