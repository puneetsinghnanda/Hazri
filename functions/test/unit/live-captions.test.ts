// 23-live-captions.md: the lines checked (LC2, LC3), the style (LC7), the
// Gurbani check against the app's own text (LC1) and the file (LC11). The
// Gurmukhi used here is read from content/source/, never typed (rule 3).
import { readFileSync } from 'fs';
import { join } from 'path';
import { ApiError } from '../../src/errors';
import { captionsFileBytes, checkLine, DEFAULT_STYLE, linesOf, normalise, styleOf } from '../../src/live/captions';

const source = JSON.parse(readFileSync(join(__dirname, '../../../content/source/japji_sahib.json'), 'utf8')) as {
  lines: Array<{ text: { gurmukhi: string } }>;
};
const first = source.lines[0].text.gurmukhi;

function reason(fn: () => unknown): string {
  try {
    fn();
  } catch (e) {
    if (e instanceof ApiError) return Object.values(e.extras.fields ?? {}).join(' ');
    throw e;
  }
  throw new Error('did not throw');
}

describe('live captions (23-live-captions.md)', () => {
  it('keeps timed lines in order, trimmed, to the millisecond (LC2)', () => {
    expect(linesOf([{ t: 0.12345, text: '  one \n two ' }, { t: 4, text: '' }], 60)).toEqual([
      { t: 0.123, text: 'one two' },
      { t: 4, text: '' },
    ]);
  });

  it('names the lines with no time (LC5)', () => {
    expect(reason(() => linesOf([{ t: 1, text: 'a' }, { text: 'b' }, { t: null, text: 'c' }, { text: 'd' }], 60))).toBe(
      'Lines 2, 3 and 4 have no time yet.',
    );
    expect(reason(() => linesOf([{ text: 'b' }], 60))).toBe('Line 1 has no time yet.');
  });

  it('refuses a line that starts before the one above it, or outside the loop (LC3)', () => {
    expect(reason(() => linesOf([{ t: 31, text: 'a' }, { t: 30.5, text: 'b' }], 60))).toBe(
      'Line 2 starts before line 1 ends: give it a later time.',
    );
    expect(reason(() => linesOf([{ t: 31, text: 'a' }, { t: 31, text: 'b' }], 60))).toContain('Line 2 starts before');
    expect(reason(() => linesOf([{ t: 60, text: 'a' }], 60))).toBe('Line 1 starts outside the recording.');
    expect(reason(() => linesOf([{ t: -1, text: 'a' }], 60))).toBe('Line 1 starts outside the recording.');
  });

  it('refuses too many lines and too long a line (LC3)', () => {
    expect(reason(() => linesOf(Array.from({ length: 501 }, (_, i) => ({ t: i / 10, text: 'x' })), 600))).toBe('At most 500 lines.');
    expect(reason(() => linesOf([{ t: 1, text: 'x'.repeat(201) }], 60))).toBe('Line 1 is longer than 200 characters.');
  });

  it('turns any style into one of the choices (LC7)', () => {
    expect(styleOf(undefined)).toEqual(DEFAULT_STYLE);
    const all = { size: 'xlarge', colour: 'sky', font: 'rounded', weight: 'bold', effect: 'sweep', band: 'light', place: 'bottom', next: false, glow: true };
    expect(styleOf(all)).toEqual(all);
    expect(styleOf({ size: 'huge', colour: '#ff0000', font: 'comic', effect: 'spin', band: 'red', place: 'left', next: 'yes', glow: 1 })).toEqual(
      DEFAULT_STYLE,
    );
  });

  it('finds a bani line letter for letter, spaces, dandas and numerals aside (LC1)', () => {
    expect(checkLine(first)).toBe('found');
    expect(checkLine(first.replace(/ /g, '  ').replace('॥', ''))).toBe('found');
    // Part of a line is found too: a kirtan may sing half a pankti.
    const half = first.split(' ').slice(1, 4).join(' ');
    expect(checkLine(half)).toBe('found');
  });

  it('marks a typo as missing, and English or nothing as other (LC1)', () => {
    // One sign taken out of the middle of a real line.
    const n = normalise(first);
    const cut = [...first].findIndex((c, i) => i > 6 && /[ਾ-੍]/.test(c));
    const typo = [...first].filter((_, i) => i !== cut).join('');
    expect(normalise(typo)).not.toBe(n);
    expect(checkLine(typo)).toBe('missing');
    expect(checkLine('Waheguru')).toBe('other');
    expect(checkLine('')).toBe('other');
  });

  it('writes the file every phone reads (LC11)', () => {
    const b = captionsFileBytes('mool-mantar', 4, 2, { lines: [{ t: 1.5, text: 'a' }], style: DEFAULT_STYLE });
    expect(JSON.parse(b.toString('utf8'))).toEqual({
      format: 1,
      group: 'mool-mantar',
      version: 4,
      rev: 2,
      style: DEFAULT_STYLE,
      lines: [{ t: 1.5, text: 'a' }],
    });
  });
});
