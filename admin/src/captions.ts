// The Captions page of a live group's recording (docs/features/23-live-captions.md):
// paste the words, tap along to time them, correct any time, choose how they
// look, watch them on a phone-sized live page, and Done sends phones the
// recording and its caption file together (LC4-LC10).
import { api, ApiError } from './api';
import { runScene } from './scenes';
import serifMedium from '../../assets/fonts/NotoSerifGurmukhi-Medium.ttf?url';
import serifBold from '../../assets/fonts/NotoSerifGurmukhi-Bold.ttf?url';
import roundedMedium from '../../assets/fonts/BalooPaaji2-Medium.ttf?url';
import roundedBold from '../../assets/fonts/BalooPaaji2-Bold.ttf?url';

type Check = 'found' | 'missing' | 'other';

interface Style {
  size: 'small' | 'medium' | 'large' | 'xlarge';
  colour: 'white' | 'cream' | 'saffron' | 'gold' | 'sky';
  font: 'serif' | 'rounded';
  weight: 'regular' | 'bold';
  effect: 'fade' | 'rise' | 'sweep' | 'none';
  band: 'none' | 'dark' | 'light';
  place: 'top' | 'middle' | 'bottom';
  next: boolean;
  glow: boolean;
}

/** One click to a whole look; every field can still be changed after. */
const PRESETS: Array<{ name: string; style: Style }> = [
  { name: 'Classic', style: { size: 'medium', colour: 'white', font: 'serif', weight: 'regular', effect: 'fade', band: 'none', place: 'middle', next: true, glow: false } },
  { name: 'Kirtan', style: { size: 'large', colour: 'gold', font: 'serif', weight: 'bold', effect: 'sweep', band: 'none', place: 'middle', next: true, glow: true } },
  { name: 'Gentle', style: { size: 'medium', colour: 'cream', font: 'rounded', weight: 'regular', effect: 'rise', band: 'dark', place: 'bottom', next: true, glow: false } },
  { name: 'Big and clear', style: { size: 'xlarge', colour: 'white', font: 'rounded', weight: 'bold', effect: 'fade', band: 'dark', place: 'top', next: false, glow: false } },
];

interface Line {
  t: number | null;
  text: string;
  check: Check;
}

interface Loaded {
  groupId: string;
  version: number;
  state: 'converting' | 'failed' | 'draft' | 'published' | 'retired';
  url: string | null;
  seconds: number | null;
  fileName: string;
  lines: Array<{ t: number; text: string }>;
  style: Style;
  checks: Check[];
  savedAt: string | null;
  publishedRev: number | null;
  dirty: boolean;
}

const NAMES: Record<string, { latin: string; kind: string }> = {
  'naam-simran': { latin: 'Naam Simran', kind: 'MEDITATION' },
  'mool-mantar': { latin: 'Mool Mantar', kind: 'MEDITATION' },
  'chaupai-sahib': { latin: 'Chaupai Sahib', kind: 'JAAP' },
};

/** LC7, as the app draws them (live_captions_view.dart). */
const SIZE_SP: Record<Style['size'], number> = { small: 20, medium: 24, large: 30, xlarge: 36 };
const COLOUR: Record<Style['colour'], string> = { white: '#FFFFFF', cream: '#FFF3D6', saffron: '#F2A24E', gold: '#F2C27A', sky: '#BFE0FF' };
const FAMILY: Record<Style['font'], string> = { serif: "'Hazri Serif Gurmukhi', serif", rounded: "'Hazri Baloo Paaji', sans-serif" };

/** The app's own Gurmukhi fonts, and the two ways a line arrives (LC7). */
function addStyles(): void {
  if (document.getElementById('cap-styles')) return;
  const el = document.createElement('style');
  el.id = 'cap-styles';
  el.textContent = `
    @font-face { font-family: 'Hazri Serif Gurmukhi'; font-weight: 500; src: url(${serifMedium}); }
    @font-face { font-family: 'Hazri Serif Gurmukhi'; font-weight: 700; src: url(${serifBold}); }
    @font-face { font-family: 'Hazri Baloo Paaji'; font-weight: 500; src: url(${roundedMedium}); }
    @font-face { font-family: 'Hazri Baloo Paaji'; font-weight: 700; src: url(${roundedBold}); }
    @keyframes cap-fade { from { opacity: 0 } to { opacity: 1 } }
    @keyframes cap-rise { from { opacity: 0; transform: translateY(35%) } to { opacity: 1; transform: none } }
    .cap-fade { animation: cap-fade .25s ease-out }
    .cap-rise { animation: cap-rise .35s cubic-bezier(.22,1,.36,1) }
    .presets button { padding: 4px 12px }`;
  document.head.appendChild(el);
}
const opt = (pairs: Array<[string, string]>) => pairs.map(([v, l]) => `<option value="${v}">${l}</option>`).join('');
/** The preview's scale: the phone is 390 x 844 dp (CLAUDE.md rule 1). */
const SCALE = 0.75;

let unsaved = false;

/** The router asks before it leaves a page with unsaved captions (LC9). */
export function canLeave(): boolean {
  if (!unsaved) return true;
  if (!confirm('Leave without saving the captions?')) return false;
  unsaved = false;
  return true;
}
window.addEventListener('beforeunload', (e) => {
  if (unsaved) e.preventDefault();
});

/** "1:05.3" from seconds. */
export function clock(s: number | null): string {
  if (s == null || !Number.isFinite(s)) return '';
  const m = Math.floor(s / 60);
  const rest = s - m * 60;
  return `${m}:${rest.toFixed(1).padStart(4, '0')}`;
}

/** Seconds from "1:05.3", "65.3" or "0:05". Null when it is not a time. */
export function parseClock(raw: string): number | null {
  const s = raw.trim();
  if (!s) return null;
  const m = /^(?:(\d+):)?(\d+(?:\.\d+)?)$/.exec(s);
  if (!m) return null;
  const v = (m[1] ? Number(m[1]) * 60 : 0) + Number(m[2]);
  return Number.isFinite(v) ? Math.round(v * 1000) / 1000 : null;
}

/** LC4: an LRC's timed lines, or plain text one line per caption. Tags such
 * as [ar:...] are dropped; a line with two times is two captions. */
export function parseLyrics(raw: string): Array<{ t: number | null; text: string }> {
  const out: Array<{ t: number | null; text: string }> = [];
  for (const line of raw.replace(/\r/g, '').split('\n')) {
    const times = [...line.matchAll(/\[(\d+):(\d+(?:\.\d+)?)\]/g)];
    if (times.length) {
      const text = line.replace(/\[[^\]]*\]/g, '').trim();
      for (const m of times) out.push({ t: Math.round((Number(m[1]) * 60 + Number(m[2])) * 1000) / 1000, text });
      continue;
    }
    if (/^\s*\[[a-z]+:.*\]\s*$/i.test(line)) continue;
    const text = line.trim();
    if (text) out.push({ t: null, text });
  }
  return out.sort((a, b) => (a.t ?? Infinity) - (b.t ?? Infinity));
}

/** The line showing at [t]: the last one that has started (LC2). */
export function lineAt(lines: Array<{ t: number | null }>, t: number): number {
  let at = -1;
  for (let i = 0; i < lines.length; i++) {
    const s = lines[i].t;
    if (s == null) continue;
    if (s <= t + 1e-6) at = i;
    else break;
  }
  return at;
}

export async function captionsPage(
  app: HTMLElement,
  groupId: string,
  version: number,
  helpers: { esc: (s: unknown) => string; fail: (e: unknown) => void },
): Promise<void> {
  const { esc, fail } = helpers;
  app.innerHTML = '<p class="muted">Loading…</p>';
  const data = await api<Loaded>('GET', `/live-audio/${groupId}/versions/${version}/captions`);
  if (!location.hash.startsWith('#/live-audio/')) return;
  const name = NAMES[groupId] ?? { latin: groupId, kind: '' };
  if (!data.url || !data.seconds) {
    app.innerHTML = `<p><a href="#/live-audio">← Live audio</a></p><div class="card"><p>This version has no recording to caption yet.</p></div>`;
    return;
  }
  const seconds = data.seconds;
  let lines: Line[] = data.lines.map((l, i) => ({ t: l.t, text: l.text, check: data.checks[i] ?? 'other' }));
  let style: Style = { ...data.style };
  let state = data.state;
  let publishedRev = data.publishedRev;
  let dirtyOnServer = data.dirty;
  unsaved = false;
  /** Tap to time (LC5): the line the next tap starts, or null when not tapping. */
  let tapping: number | null = null;

  const doneLabel = () =>
    state === 'draft' ? 'Done: publish recording and captions' : state === 'published' ? 'Done: send captions to phones' : 'Save';
  const stateText = () =>
    state === 'published'
      ? `Playing on phones${publishedRev ? ` · captions on phones: version ${publishedRev}` : ' · no captions on phones yet'}`
      : state === 'draft'
        ? 'Draft: not on phones yet'
        : 'Replaced: not on phones';

  app.innerHTML = `
    <p><a href="#/live-audio">← Live audio</a></p>
    <h2 style="margin-bottom:4px">Captions · ${esc(name.latin)} · version ${version}</h2>
    <p class="muted small" id="cap-state" style="margin-top:0"></p>
    <div class="editor">
      <div>
        <div class="card">
          <audio id="cap-audio" controls preload="auto" src="${esc(data.url)}" style="width:100%"></audio>
          <div class="row" style="align-items:center;margin-top:8px">
            <button id="cap-tapstart" class="quiet">Tap to time from the start</button>
            <button id="cap-tap" hidden>Tap: next line starts now (space)</button>
            <button id="cap-tapstop" class="quiet" hidden>Stop tapping</button>
            <span class="muted small" id="cap-tapnote"></span>
          </div>
        </div>
        <div class="card">
          <h3 style="margin-top:0">Words</h3>
          <p class="muted small" style="margin-top:0">Paste the words, one line per caption, or load a .txt or .lrc file (an LRC keeps its times). An empty line is a pause. Every Gurmukhi line is checked against the app's own bani text: ✓ found, <span class="error">✗ not found</span>, — not Gurmukhi.</p>
          <textarea id="cap-paste" rows="5" placeholder="One line per caption"></textarea>
          <div class="row" style="align-items:center;margin-top:6px">
            <button id="cap-use" class="quiet">Use these words</button>
            <input type="file" id="cap-file" accept=".txt,.lrc,text/plain">
          </div>
        </div>
        <div class="card">
          <div class="row" style="justify-content:space-between;align-items:center">
            <h3 style="margin:0">Lines</h3>
            <span class="row small" style="align-items:center">Shift lines from #<input id="cap-shiftfrom" type="number" min="1" value="1" style="width:64px"> by <input id="cap-shiftby" type="number" step="0.1" value="0.5" style="width:72px"> s <button id="cap-shift" class="quiet">Shift</button></span>
          </div>
          <table style="margin-top:8px"><thead><tr><th>#</th><th>Starts, then the words</th></tr></thead><tbody id="cap-rows"></tbody></table>
          <p><button id="cap-add" class="quiet">Add a line</button></p>
        </div>
      </div>
      <div>
        <div class="card" style="position:sticky;top:12px">
          <h3 style="margin-top:0">How it looks</h3>
          <div class="row small presets" style="align-items:center;margin-bottom:4px">Looks: ${PRESETS.map((p, i) => `<button class="quiet" data-preset="${i}">${p.name}</button>`).join(' ')}</div>
          <div class="row">
            <label><span>Size</span><select id="cap-size">${opt([['small', 'Small'], ['medium', 'Medium'], ['large', 'Large'], ['xlarge', 'Extra large']])}</select></label>
            <label><span>Colour</span><select id="cap-colour">${opt([['white', 'White'], ['cream', 'Cream'], ['saffron', 'Saffron'], ['gold', 'Gold'], ['sky', 'Sky blue']])}</select></label>
            <label><span>Font</span><select id="cap-font">${opt([['serif', 'Gurmukhi serif'], ['rounded', 'Rounded']])}</select></label>
            <label><span>Weight</span><select id="cap-weight">${opt([['regular', 'Regular'], ['bold', 'Bold']])}</select></label>
          </div>
          <div class="row">
            <label><span>New line</span><select id="cap-effect">${opt([['fade', 'Fades in'], ['rise', 'Rises in'], ['sweep', 'Light sweeps as it is said'], ['none', 'At once']])}</select></label>
            <label><span>Behind the words</span><select id="cap-band">${opt([['none', 'Nothing'], ['dark', 'Dark band'], ['light', 'Light band']])}</select></label>
            <label><span>Place</span><select id="cap-place">${opt([['top', 'Top'], ['middle', 'Middle'], ['bottom', 'Bottom']])}</select></label>
          </div>
          <div class="row">
            <label style="display:flex;gap:6px;align-items:center"><input type="checkbox" id="cap-next"> Next line, faded</label>
            <label style="display:flex;gap:6px;align-items:center"><input type="checkbox" id="cap-glow"> Glow round the letters</label>
          </div>
          <div id="cap-phone" style="position:relative;width:${390 * SCALE}px;height:${844 * SCALE}px;border-radius:${36 * SCALE}px;overflow:hidden;margin:10px auto 0;background:#03040f;box-shadow:0 0 0 6px #111, 0 8px 24px rgba(0,0,0,.25);font-family:system-ui,sans-serif">
            <canvas id="cap-scene" style="position:absolute;inset:0;width:100%;height:100%;display:block"></canvas>
            <div style="position:absolute;inset:0;background:linear-gradient(rgba(0,0,0,.45),rgba(0,0,0,0) 45%,rgba(0,0,0,.6))"></div>
            <div style="position:absolute;left:${16 * SCALE}px;top:${52 * SCALE}px;right:${16 * SCALE}px;color:#fff">
              <span style="display:inline-block;background:#e0412f;border-radius:999px;padding:1px 8px;font:700 ${11 * SCALE}px system-ui">● LIVE</span>
              <span style="font:600 ${13 * SCALE}px system-ui;margin-left:6px">listening now</span>
              <div style="margin-top:${14 * SCALE}px;margin-left:${12 * SCALE}px;color:#F2C27A;font:700 ${11 * SCALE}px system-ui;letter-spacing:.1em">${esc(name.kind)}</div>
              <div style="margin-left:${12 * SCALE}px;font:500 ${30 * SCALE}px Georgia,serif">${esc(name.latin)}</div>
            </div>
            <div id="cap-words" style="position:absolute;left:${20 * SCALE}px;right:${20 * SCALE}px;text-align:center;transform:translateY(-50%)"></div>
            <div style="position:absolute;left:0;right:0;bottom:${150 * SCALE}px;display:flex;justify-content:center;gap:${10 * SCALE}px">
              <span style="width:${56 * SCALE}px;height:${56 * SCALE}px;border-radius:50%;background:#ffffff22"></span>
              <span style="width:${56 * SCALE}px;height:${56 * SCALE}px;border-radius:50%;background:#ffffff22"></span>
            </div>
            <div style="position:absolute;left:0;right:0;bottom:0;height:${92 * SCALE}px;background:#fbf7f1;border-radius:${22 * SCALE}px ${22 * SCALE}px 0 0"></div>
          </div>
          <p class="muted small" style="text-align:center">The live page at a phone's size, its scene moving as on the phone. Play or drag the player to check any line.</p>
          <div class="row" style="align-items:center;justify-content:center">
            <button id="cap-save" class="quiet">Save</button>
            <button id="cap-done"></button>
          </div>
          <p class="small" id="cap-note" style="text-align:center"></p>
        </div>
      </div>
    </div>`;

  const $ = <T extends HTMLElement>(id: string) => document.getElementById(id) as T;
  const audio = $<HTMLAudioElement>('cap-audio');
  const rows = $('cap-rows');
  const note = $('cap-note');
  const words = $('cap-words');

  const missing = () => lines.filter((l) => l.check === 'missing').length;
  const untimed = () => lines.map((l, i) => (l.t == null ? i + 1 : 0)).filter(Boolean);

  function refreshState(): void {
    $('cap-state').textContent = `${stateText()} · ${clock(seconds)} long · ${data.fileName}`;
    $('cap-done').textContent = doneLabel();
    $('cap-done').hidden = state !== 'draft' && state !== 'published';
    const bits: string[] = [];
    if (unsaved) bits.push('Not saved yet.');
    else if (dirtyOnServer && state === 'published') bits.push('Saved, not on phones yet: press Done.');
    else if (data.savedAt || publishedRev) bits.push('Saved.');
    const m = missing();
    if (m) bits.push(`${m === 1 ? '1 line is' : `${m} lines are`} not found in the app's bani text.`);
    note.innerHTML = bits.map((b) => (b.includes('not found') ? `<span class="error">${esc(b)}</span>` : esc(b))).join(' ');
  }

  function changed(): void {
    unsaved = true;
    refreshState();
  }

  const mark = (c: Check) => (c === 'found' ? '<span title="Found in the app\'s bani text" style="color:var(--sage)">✓</span>' : c === 'missing' ? '<span class="error" title="Not found in the app\'s bani text">✗</span>' : '<span class="muted">—</span>');

  function renderRows(): void {
    rows.innerHTML = lines
      .map(
        (l, i) => `<tr data-i="${i}">
          <td class="muted" style="width:28px">${i + 1}</td>
          <td>
            <div class="row" style="align-items:center;gap:6px">
              <input data-t="${i}" value="${esc(clock(l.t))}" placeholder="—" style="width:76px${l.t == null ? ';border-color:var(--danger)' : ''}">
              <button class="quiet" style="padding:4px 10px" data-nudge="${i}:-0.1" title="0.1 s earlier">−0.1</button>
              <button class="quiet" style="padding:4px 10px" data-nudge="${i}:0.1" title="0.1 s later">+0.1</button>
              <button class="quiet" style="padding:4px 10px" data-now="${i}" title="The player's time now">Now</button>
              <button class="quiet" style="padding:4px 10px" data-play="${i}" title="Play from a second before">▶</button>
              <span style="margin-left:auto">${mark(l.check)}</span>
              <button class="quiet" style="padding:4px 10px" data-del="${i}" title="Remove this line">✕</button>
            </div>
            <input data-text="${i}" value="${esc(l.text)}" placeholder="(pause)" style="width:100%;font-size:17px;margin-top:6px">
          </td>
        </tr>`,
      )
      .join('');
    rows.querySelectorAll<HTMLInputElement>('[data-t]').forEach((inp) => {
      inp.onchange = () => {
        const i = Number(inp.dataset.t);
        const v = parseClock(inp.value);
        if (inp.value.trim() && v == null) {
          inp.style.borderColor = 'var(--danger)';
          return;
        }
        lines[i].t = v;
        changed();
        renderRows();
      };
    });
    rows.querySelectorAll<HTMLInputElement>('[data-text]').forEach((inp) => {
      inp.onchange = () => {
        const i = Number(inp.dataset.text);
        lines[i].text = inp.value;
        changed();
        void recheck();
      };
    });
    rows.querySelectorAll<HTMLButtonElement>('[data-nudge]').forEach((b) => {
      b.onclick = () => {
        const [i, d] = b.dataset.nudge!.split(':').map(Number);
        const base = lines[i].t ?? audio.currentTime;
        lines[i].t = Math.max(0, Math.round((base + d) * 1000) / 1000);
        changed();
        renderRows();
      };
    });
    rows.querySelectorAll<HTMLButtonElement>('[data-now]').forEach((b) => {
      b.onclick = () => {
        lines[Number(b.dataset.now)].t = Math.round(audio.currentTime * 1000) / 1000;
        changed();
        renderRows();
      };
    });
    rows.querySelectorAll<HTMLButtonElement>('[data-play]').forEach((b) => {
      b.onclick = () => {
        const t = lines[Number(b.dataset.play)].t;
        if (t == null) return;
        audio.currentTime = Math.max(0, t - 1);
        void audio.play();
      };
    });
    rows.querySelectorAll<HTMLButtonElement>('[data-del]').forEach((b) => {
      b.onclick = () => {
        lines.splice(Number(b.dataset.del), 1);
        changed();
        renderRows();
      };
    });
    refreshState();
  }

  /** LC1: each line against the app's bani text, on the server. */
  async function recheck(): Promise<void> {
    try {
      const { checks } = await api<{ checks: Check[] }>('POST', '/live-audio/check', { lines: lines.map((l) => l.text) });
      checks.forEach((c, i) => {
        if (lines[i]) lines[i].check = c;
      });
      renderRows();
    } catch (e) {
      fail(e);
    }
  }

  // ---- the style (LC7)
  const sel = (id: string) => $<HTMLSelectElement>(id);
  const SELECTS = ['size', 'colour', 'font', 'weight', 'effect', 'band', 'place'] as const;
  const CHECKS = ['next', 'glow'] as const;
  const showStyle = () => {
    SELECTS.forEach((k) => (sel(`cap-${k}`).value = style[k]));
    CHECKS.forEach((k) => ($<HTMLInputElement>(`cap-${k}`).checked = style[k]));
  };
  showStyle();
  const readStyle = () => {
    const next = { ...style } as Record<string, string | boolean>;
    SELECTS.forEach((k) => (next[k] = sel(`cap-${k}`).value));
    CHECKS.forEach((k) => (next[k] = $<HTMLInputElement>(`cap-${k}`).checked));
    style = next as unknown as Style;
    shown = -2;
    changed();
  };
  [...SELECTS, ...CHECKS].forEach((k) => ($(`cap-${k}`).onchange = readStyle));
  app.querySelectorAll<HTMLButtonElement>('[data-preset]').forEach((b) => {
    b.onclick = () => {
      style = { ...PRESETS[Number(b.dataset.preset)].style };
      showStyle();
      shown = -2;
      changed();
    };
  });

  // ---- the preview, driven by the player (LC8)
  let shown = -2;
  addStyles();
  // The scene moves on its own clock, as on the phone.
  const t0 = performance.now();
  runScene($<HTMLCanvasElement>('cap-scene'), groupId, () => (performance.now() - t0) / 1000 + 8);
  function paint(): void {
    if (!document.body.contains(words)) return;
    const timed = lines.filter((l) => l.t != null);
    const i = lineAt(timed, audio.currentTime);
    if (i !== shown) {
      const first = shown === -2;
      shown = i;
      const now = i >= 0 ? timed[i].text : '';
      const next = style.next && i + 1 < timed.length ? timed[i + 1].text : '';
      const px = SIZE_SP[style.size] * SCALE;
      const top = style.place === 'top' ? 0.36 : style.place === 'middle' ? 0.52 : 0.66;
      words.style.top = `${top * 100}%`;
      const weight = style.weight === 'bold' ? 700 : 500;
      const colour = COLOUR[style.colour];
      const shadow = `0 1px 6px #0009${style.glow ? `, 0 0 ${px * 0.6}px ${colour}d9` : ''}`;
      const bandBg = style.band === 'dark' ? 'rgba(0,0,0,.45)' : style.band === 'light' ? 'rgba(255,255,255,.14)' : '';
      const band = bandBg && (now || next) ? `background:${bandBg};border-radius:${14 * SCALE}px;padding:${10 * SCALE}px ${14 * SCALE}px;display:inline-block` : 'display:inline-block';
      const anim = first || style.effect === 'none' ? '' : style.effect === 'rise' ? 'cap-rise' : 'cap-fade';
      words.innerHTML = `<div class="${anim}" style="${band}">
        <div id="cap-now" style="color:${colour};font:${weight} ${px}px/1.45 ${FAMILY[style.font]};text-shadow:${shadow}">${esc(now)}</div>
        ${next ? `<div style="color:#fff;opacity:.5;margin-top:${6 * SCALE}px;font:${weight} ${px * 0.72}px/1.45 ${FAMILY[style.font]}">${esc(next)}</div>` : ''}
      </div>`;
      // The row being said is lit in the list.
      rows.querySelectorAll('tr').forEach((tr) => (tr.style.background = ''));
      const at = i >= 0 ? lines.indexOf(timed[i]) : -1;
      const tr = rows.querySelector<HTMLElement>(`tr[data-i="${at}"]`);
      if (tr) tr.style.background = '#fdf1e2';
    }
    // The sweep: a light passes along the line as it is said (LC7).
    const nowEl = document.getElementById('cap-now');
    if (nowEl) {
      if (style.effect === 'sweep' && i >= 0) {
        const from = timed[i].t!;
        const to = i + 1 < timed.length ? timed[i + 1].t! : seconds;
        const m = Math.min(1, Math.max(0, (audio.currentTime - from) / Math.max(0.001, to - from))) * 100;
        const mask = `linear-gradient(90deg,#fff 0%,#fff ${Math.max(0, m - 8)}%,#fff ${m}%,rgba(255,255,255,.6) ${Math.min(100, m + 8)}%,rgba(255,255,255,.6) 100%)`;
        nowEl.style.setProperty('-webkit-mask-image', mask);
        nowEl.style.setProperty('mask-image', mask);
      } else {
        nowEl.style.removeProperty('-webkit-mask-image');
        nowEl.style.removeProperty('mask-image');
      }
    }
    requestAnimationFrame(paint);
  }
  requestAnimationFrame(paint);
  audio.addEventListener('seeked', () => (shown = -2));

  // ---- the words in (LC4)
  const useWords = (raw: string) => {
    const parsed = parseLyrics(raw);
    if (!parsed.length) return;
    if (lines.length && !confirm(`Replace the ${lines.length} lines with these ${parsed.length}?`)) return;
    lines = parsed.map((p) => ({ ...p, check: 'other' as Check }));
    changed();
    renderRows();
    void recheck();
  };
  $('cap-use').onclick = () => useWords($<HTMLTextAreaElement>('cap-paste').value);
  $<HTMLInputElement>('cap-file').onchange = async (e) => {
    const f = (e.target as HTMLInputElement).files?.[0];
    if (f) useWords(await f.text());
  };
  $('cap-add').onclick = () => {
    lines.push({ t: null, text: '', check: 'other' });
    changed();
    renderRows();
  };
  $('cap-shift').onclick = () => {
    const from = Math.max(1, Number($<HTMLInputElement>('cap-shiftfrom').value)) - 1;
    const by = Number($<HTMLInputElement>('cap-shiftby').value);
    if (!Number.isFinite(by) || by === 0) return;
    for (let i = from; i < lines.length; i++) {
      const t = lines[i].t;
      if (t != null) lines[i].t = Math.max(0, Math.round((t + by) * 1000) / 1000);
    }
    changed();
    renderRows();
  };

  // ---- tap to time (LC5)
  const tapNote = $('cap-tapnote');
  const showTap = () => {
    $('cap-tap').hidden = tapping === null;
    $('cap-tapstop').hidden = tapping === null;
    $('cap-tapstart').hidden = tapping !== null;
    tapNote.textContent = tapping === null ? '' : tapping < lines.length ? `Next: line ${tapping + 1} · ${lines[tapping].text || '(pause)'}` : 'Every line is timed.';
  };
  const tap = () => {
    if (tapping === null || tapping >= lines.length) return;
    lines[tapping].t = Math.round(audio.currentTime * 1000) / 1000;
    tapping++;
    changed();
    renderRows();
    showTap();
    if (tapping >= lines.length) {
      tapping = null;
      showTap();
    }
  };
  $('cap-tapstart').onclick = () => {
    if (!lines.length) return void (tapNote.textContent = 'Add the words first.');
    tapping = 0;
    audio.currentTime = 0;
    void audio.play();
    showTap();
  };
  $('cap-tap').onclick = tap;
  $('cap-tapstop').onclick = () => {
    tapping = null;
    showTap();
  };
  const onKey = (e: KeyboardEvent) => {
    if (!document.body.contains(audio)) return document.removeEventListener('keydown', onKey);
    if (tapping !== null && e.code === 'Space' && !(e.target instanceof HTMLInputElement || e.target instanceof HTMLTextAreaElement)) {
      e.preventDefault();
      tap();
    }
  };
  document.addEventListener('keydown', onKey);

  // ---- Save and Done (LC9, LC10)
  async function save(): Promise<boolean> {
    const u = untimed();
    if (u.length) {
      note.innerHTML = `<span class="error">${u.length === 1 ? `Line ${u[0]} has` : `Lines ${u.slice(0, 8).join(', ')}${u.length > 8 ? '…' : ''} have`} no time yet.</span>`;
      return false;
    }
    try {
      const res = await api<{ checks: Check[] }>('PUT', `/live-audio/${groupId}/versions/${version}/captions`, {
        lines: lines.map((l) => ({ t: l.t, text: l.text })),
        style,
      });
      // The server keeps them trimmed and in order; show what it kept.
      lines = lines.map((l, i) => ({ ...l, text: l.text.replace(/\s+/g, ' ').trim(), check: res.checks[i] ?? l.check }));
      unsaved = false;
      dirtyOnServer = true;
      data.savedAt = new Date().toISOString();
      renderRows();
      return true;
    } catch (e) {
      note.innerHTML = `<span class="error">${esc(e instanceof ApiError ? Object.values(e.fields).join(' ') || e.message : String(e))}</span>`;
      return false;
    }
  }
  $('cap-save').onclick = () => void save();
  $('cap-done').onclick = async () => {
    const b = $<HTMLButtonElement>('cap-done');
    const m = missing();
    const what =
      state === 'draft'
        ? `Publish version ${version} of ${name.latin} with ${lines.length} caption lines? Every phone downloads the recording and its captions and plays them from then on.`
        : lines.length
          ? `Send these ${lines.length} caption lines to every phone playing ${name.latin}?`
          : `Take the captions off ${name.latin} on every phone?`;
    if (!confirm(m ? `${what}\n\n${m === 1 ? '1 line is' : `${m} lines are`} not found in the app's bani text.` : what)) return;
    b.disabled = true;
    try {
      if (!(await save())) return;
      await api('POST', `/live-audio/${groupId}/versions/${version}/publish`);
      state = 'published';
      dirtyOnServer = false;
      publishedRev = lines.length ? (publishedRev ?? 0) + 1 : null;
      refreshState();
      note.innerHTML = '<b>Sent. Phones pick it up at their next check, within two minutes on an open live page.</b>';
    } catch (e) {
      fail(e);
    } finally {
      b.disabled = false;
    }
  };

  renderRows();
}
