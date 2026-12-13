// 21-live-audio.md LA13: the upload made into a loop, with the real ffmpeg
// the Function ships (ffmpeg-static).
import { execFileSync } from 'child_process';
import { mkdtempSync, writeFileSync } from 'fs';
import { tmpdir } from 'os';
import { join } from 'path';
import { gainFor, convertUpload, looksLikeAudio, oggOpusSeconds, FADE_SECONDS } from '../../src/live/audio';

// eslint-disable-next-line @typescript-eslint/no-require-imports
const ffmpeg = require('ffmpeg-static') as string;

/** A tone of [seconds] as an MP3, whose period does not divide the length,
 * so a loop without the crossfade jumps at the repeat. */
function tone(seconds: number, format: 'mp3' | 'wav' = 'mp3'): Buffer {
  return execFileSync(ffmpeg, [
    '-v', 'error', '-f', 'lavfi', '-i', `sine=f=233:d=${seconds}`, '-af', 'volume=-20dB', '-ac', '2',
    ...(format === 'mp3' ? ['-b:a', '128k', '-f', 'mp3'] : ['-f', 'wav']), '-',
  ], { maxBuffer: 64 * 1024 * 1024 });
}

function decode(ogg: Buffer): Float32Array {
  const raw = execFileSync(ffmpeg, ['-v', 'error', '-i', '-', '-f', 'f32le', '-ac', '1', '-ar', '48000', '-'], {
    input: ogg,
    maxBuffer: 64 * 1024 * 1024,
  });
  return new Float32Array(raw.buffer, raw.byteOffset, raw.length / 4);
}

describe('live audio conversion (LA13)', () => {
  it('knows an MP3 and a WAV by their first bytes, and nothing else', () => {
    expect(looksLikeAudio(tone(1))).toBe(true);
    expect(looksLikeAudio(tone(1, 'wav'))).toBe(true);
    expect(looksLikeAudio(Buffer.from('<html><body>not audio</body></html>'))).toBe(false);
    expect(looksLikeAudio(Buffer.alloc(4))).toBe(false);
  });

  it('brings loudness to -16 LUFS but never lifts a peak above -1 dBFS', () => {
    expect(gainFor(-22, -10)).toBeCloseTo(6);
    expect(gainFor(-22, -4)).toBeCloseTo(3);
    expect(gainFor(-10, -0.5)).toBeCloseTo(-6);
    expect(gainFor(-Infinity, -Infinity)).toBe(0);
  });

  it('makes a mono Opus loop three seconds shorter, whose end runs into its start', async () => {
    const out = await convertUpload(ffmpeg, tone(25));
    if (typeof out === 'string') throw new Error(out);
    // An MP3 carries a few milliseconds of encoder padding.
    expect(Math.abs(out.seconds - (25 - FADE_SECONDS))).toBeLessThan(0.1);
    expect(oggOpusSeconds(out.bytes)).toBeCloseTo(out.seconds, 2);
    expect(out.sha256).toMatch(/^[0-9a-f]{64}$/);
    expect(out.bytes.toString('latin1', 0, 4)).toBe('OggS');
    const x = decode(out.bytes);
    // The step from the last sample to the first is no bigger than the
    // biggest step anywhere inside the loop: no click at the repeat.
    let inside = 0;
    for (let i = 48000; i < x.length - 48000; i++) inside = Math.max(inside, Math.abs(x[i] - x[i - 1]));
    const seam = Math.abs(x[0] - x[x.length - 1]);
    expect(seam).toBeLessThanOrEqual(inside * 1.5);
  });

  it('makes an AAC copy for iPhones, as long as the Ogg loop (LA17)', async () => {
    const out = await convertUpload(ffmpeg, tone(25));
    if (typeof out === 'string') throw new Error(out);
    expect(out.apple).not.toBeNull();
    const a = out.apple!;
    // An MP4: its first box is ftyp.
    expect(a.bytes.toString('latin1', 4, 8)).toBe('ftyp');
    expect(a.sha256).toMatch(/^[0-9a-f]{64}$/);
    expect(a.sha256).not.toBe(out.sha256);
    // The edit list skips the encoder's priming, so the copy starts on the
    // loop's first sample. ffmpeg's decoder still plays out the last AAC
    // frame's padding (under 1024 samples) where the iPhone's player stops
    // at the edit list's end; read from a file, as ffmpeg skips the edit
    // list on a pipe.
    const file = join(mkdtempSync(join(tmpdir(), 'apple-')), 'loop.m4a');
    writeFileSync(file, a.bytes);
    const raw = execFileSync(ffmpeg, ['-v', 'error', '-i', file, '-f', 'f32le', '-ac', '1', '-ar', '48000', '-'], { maxBuffer: 64 * 1024 * 1024 });
    const extra = raw.length / 4 / 48000 - out.seconds;
    expect(extra).toBeGreaterThanOrEqual(-0.001);
    expect(extra).toBeLessThan(1024 / 48000 + 0.001);
  });

  it('refuses a recording under 20 seconds, and a file that is not audio', async () => {
    expect(await convertUpload(ffmpeg, tone(10))).toBe('TOO_SHORT');
    expect(await convertUpload(ffmpeg, Buffer.from('ID3 but nothing after it at all'))).toBe('UNREADABLE');
  });
});
