// Draws sample app-install ads for Instagram / Meta and Google App campaigns
// into store/ads/ (2026-12-05), from ads.json: three ads, each in English and
// Punjabi, each in four sizes.
//
//   <id>-<lang>-feed.png        1080 x 1080  Instagram feed (1:1)
//   <id>-<lang>-portrait.png    1080 x 1350  Instagram feed (4:5)
//   <id>-<lang>-story.png       1080 x 1920  Stories and Reels (9:16)
//   google/<id>-<lang>-*.png    1200 x 1200, 1200 x 1500, 1200 x 628
//
//   node tools/ads/build.js
//
// The phones show current design screens (design/html/, at 3x), as the Play
// listing does (tools/store/build.js). Stories keep words out of the top 250
// and bottom 340 px, where Instagram draws its own bars and the button.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '..', '..');
const out = path.join(root, 'store', 'ads');
const cfg = JSON.parse(fs.readFileSync(path.join(__dirname, 'ads.json'), 'utf8'));
const fontUrl = (f) => 'file://' + path.join(root, 'assets', 'fonts', f);

const NAVY = '#262C63', INK = '#1B1D3A', KESRI = '#D9730D', KESRI_D = '#F2A24E';

const mark = (size, arc, sun) => `<svg width="${size}" height="${size}" viewBox="0 0 40 40">
  <path d="M4 27 A16 16 0 0 1 36 27" fill="none" stroke="${arc}" stroke-width="2.6"/>
  <path d="M12 27 A8 8 0 0 1 28 27 Z" fill="${sun}"/>
  <path d="M6 31.5 H34" stroke="${arc}" stroke-width="2.6" stroke-linecap="round"/></svg>`;

const css = `
@font-face { font-family: 'Baloo Paaji 2'; font-weight: 700; src: url(${fontUrl('BalooPaaji2-Bold.ttf')}); }
@font-face { font-family: 'Baloo Paaji 2'; font-weight: 600; src: url(${fontUrl('BalooPaaji2-SemiBold.ttf')}); }
@font-face { font-family: 'Baloo Paaji 2'; font-weight: 500; src: url(${fontUrl('BalooPaaji2-Medium.ttf')}); }
* { box-sizing: border-box; margin: 0; }
body { font-family: Inter, system-ui, sans-serif; -webkit-font-smoothing: antialiased; }
.stage { position: relative; overflow: hidden; }
.en h1 { font-family: 'Inter Display', Inter, sans-serif; font-weight: 900; letter-spacing: -.025em; line-height: 1.02; }
.pa h1 { font-family: 'Baloo Paaji 2', Inter, sans-serif; font-weight: 700; line-height: 1.12; }
.pa p, .pa .chip, .pa .pill { font-family: 'Baloo Paaji 2', Inter, sans-serif; font-weight: 500; }
h1, p { text-wrap: balance; }
.phone { position: absolute; border-radius: 9% / 4.2%; background: #0B0C14;
  box-shadow: 0 50px 110px rgba(0,0,0,.32), inset 0 0 0 4px #2a2c36; }
.phone img { width: 100%; display: block; border-radius: 7.6% / 3.5%; }
.chip { display: inline-flex; align-items: center; gap: .45em; white-space: nowrap; border-radius: 999px; font-weight: 600; }
.dot { width: .55em; height: .55em; border-radius: 50%; }
.pill { display: inline-flex; align-items: center; gap: .5em; border-radius: 999px; font-weight: 700; white-space: nowrap; }
`;

// Background, text colours and accents by tone.
const tones = {
  dawn: { bg: 'linear-gradient(180deg,#FFF8EE 0%,#FDEBD3 45%,#F9CF9C 100%)', ink: INK, sub: '#4a4560',
    key: KESRI, arc: NAVY, sun: KESRI, chipBg: '#fff', chipInk: INK, dots: [KESRI, '#2E7A57', NAVY],
    pillBg: NAVY, pillInk: '#fff' },
  night: { bg: 'linear-gradient(180deg,#070A1E 0%,#10143A 45%,#232659 78%,#5E3550 100%)', ink: '#fff', sub: '#C6C5DD',
    key: KESRI_D, arc: '#fff', sun: KESRI_D, chipBg: 'rgba(255,255,255,.1)', chipInk: '#fff', dots: [KESRI_D, '#5BD38D', '#6FA8FF'],
    pillBg: KESRI_D, pillInk: INK, stars: true },
  navy: { bg: `radial-gradient(90% 70% at 30% 20%, #343B7E 0%, ${NAVY} 45%, #161A40 100%)`, ink: '#fff', sub: '#CBCDE6',
    key: KESRI_D, arc: '#fff', sun: KESRI_D, chipBg: 'rgba(255,255,255,.1)', chipInk: '#fff', dots: [KESRI_D, '#5BD38D', '#6FA8FF'],
    pillBg: KESRI_D, pillInk: INK },
};

let ss = {};
const coverUrl = (c) => 'data:image/webp;base64,' + fs.readFileSync(path.join(root, 'assets', 'saakhi', c, 'cover.webp')).toString('base64');
// One phone in the middle with saakhi covers fanned behind it, or two phones.
function devices(a, pw, cx, py) {
  if (!a.covers) {
    const [back, front] = a.screens;
      return phone(back, pw, cx - pw * 1.0, py + pw * .12, -7, 1) + phone(front, pw, cx, py, 5, 2);
  }
  const cw = pw * .62;
  const lefts = [cx - pw * .5 - cw * .8, cx - cw / 2, cx + pw * .5 - cw * .2];
  const cv = a.covers.map((c, k) => `<img src="${coverUrl(c)}" style="position:absolute;width:${cw}px;left:${lefts[k]}px;top:${py + [.2, -.08, .26][k] * pw}px;
    transform:rotate(${[-9, 0, 8][k]}deg);border-radius:${cw * .08}px;border:${cw * .025}px solid #fff;box-shadow:0 30px 70px rgba(0,0,0,.35);z-index:${[1, 0, 1][k]}">`).join('');
  return cv + phone(a.screens[0], pw, cx - pw / 2, py + pw * .35, 0, 2);
}
const phone = (n, w, x, y, rot, z) =>
  `<div class="phone" style="width:${w}px;left:${x}px;top:${y}px;padding:${w * 0.026}px;transform:rotate(${rot}deg);z-index:${z}"><img src="${ss[n]}"></div>`;
const stars = (w, h) => `<svg width="${w}" height="${h}" style="position:absolute;inset:0">${Array.from({ length: Math.round(w * h / 9000) }, (_, i) => {
  const x = (i * 197) % w, y = (i * 113) % (h * .7), r = (i % 3) * .5 + .7;
  return `<circle cx="${x}" cy="${y}" r="${r}" fill="#fff" opacity="${.2 + (i % 5) * .12}"/>`; }).join('')}</svg>`;
const glow = (t) => t.stars ? `<div style="position:absolute;left:0;right:0;bottom:-10%;height:45%;background:radial-gradient(55% 60% at 60% 100%, rgba(242,162,78,.5), transparent 70%)"></div>` : '';

function words(a, lang, t) {
  const c = a[lang];
  const title = c.title.replace(c.key, `<span style="color:${t.key}">${c.key}</span>`);
  const pill = lang === 'pa' ? 'ਗੂਗਲ ਪਲੇ ’ਤੇ ਮੁਫ਼ਤ' : 'Free on Google Play';
  return { title, sub: c.sub, chips: c.chips, pill };
}
const brand = (t, size, font, live) => `<div style="display:flex;align-items:center;gap:${size * .25}px">${mark(size, t.arc, t.sun)}
  <span style="font-size:${font}px;font-weight:700;color:${t.ink}">Hazri</span>${live ? `<span style="margin-left:${size * .2}px;display:inline-flex;align-items:center;gap:${font * .25}px;background:#E5484D;color:#fff;border-radius:${font * .2}px;padding:${font * .12}px ${font * .3}px;font-size:${font * .5}px;font-weight:800;letter-spacing:.1em"><span style="width:${font * .22}px;height:${font * .22}px;border-radius:50%;background:#fff"></span>LIVE</span>` : ''}</div>`;
const chipRow = (chips, t, fs, pad) => `<div style="display:flex;flex-wrap:wrap;gap:${fs * .5}px">${chips.map((c, k) =>
  `<span class="chip" style="font-size:${fs}px;padding:${pad}px ${pad * 1.7}px;background:${t.chipBg};color:${t.chipInk};${t.chipBg === '#fff' ? 'box-shadow:0 10px 30px rgba(27,29,58,.12)' : 'border:1.5px solid rgba(255,255,255,.18)'}"><span class="dot" style="background:${t.dots[k]}"></span>${c}</span>`).join('')}</div>`;
const pillEl = (p, t, fs) => `<span class="pill" style="font-size:${fs}px;padding:${fs * .55}px ${fs * 1.1}px;background:${t.pillBg};color:${t.pillInk}">
  <svg width="${fs * .8}" height="${fs * .8}" viewBox="0 0 24 24"><path d="M12 4v11m0 0l-5-5m5 5l5-5M5 20h14" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>${p}</span>`;

// Vertical sizes: words on top, two phones rising from the foot.
function vertical(a, lang, W, H, story) {
  const t = tones[a.tone], w = words(a, lang, t);
  const top = story ? 250 : 64, pad = 72;
  const long = a[lang].title.length > 24;
  const tsize = story ? (long ? 104 : 120) : (H > 1100 ? (long ? 84 : 98) : (long ? 72 : 86));
  const pw = story ? 600 : (H > 1100 ? 510 : 430);
  const py = story ? 960 : (H > 1100 ? 560 : 470);
  return `<div class="stage ${lang}" style="width:${W}px;height:${H}px;background:${t.bg};color:${t.ink}">
    ${t.stars ? stars(W, H) : ''}${glow(t)}
    <div style="position:absolute;left:${pad}px;right:${pad}px;top:${top}px;display:flex;flex-direction:column;gap:${story ? 34 : 22}px;align-items:${story ? 'center' : 'flex-start'};text-align:${story ? 'center' : 'left'}">
      ${brand(t, story ? 64 : 52, story ? 46 : 38, a.live)}
      <h1 style="font-size:${tsize}px">${w.title}</h1>
      <p style="font-size:${story ? 40 : 32}px;line-height:1.35;color:${t.sub};max-width:${story ? 900 : 860}px">${w.sub}</p>
      ${story ? chipRow(w.chips, t, 34, 16) : ''}
      ${story ? '' : pillEl(w.pill, t, 28)}
    </div>
    ${devices(a, pw, W / 2, py)}
  </div>`;
}
// Google's landscape 1.91:1: words left, phones right.
function landscape(a, lang) {
  const t = tones[a.tone], w = words(a, lang, t), W = 1200, H = 628;
  const long = a[lang].title.length > 24;
  return `<div class="stage ${lang}" style="width:${W}px;height:${H}px;background:${t.bg};color:${t.ink}">
    ${t.stars ? stars(W, H) : ''}${glow(t)}
    <div style="position:absolute;left:64px;top:60px;width:${a.covers ? 540 : 610}px;display:flex;flex-direction:column;gap:20px">
      ${brand(t, 50, 36, a.live)}
      <h1 style="font-size:${long ? 62 : 72}px">${w.title}</h1>
      <p style="font-size:28px;line-height:1.35;color:${t.sub}">${w.sub}</p>
      <div>${pillEl(w.pill, t, 26)}</div>
    </div>
    ${a.covers ? devices(a, 210, 975, 50) : devices(a, 270, 905, 70)}
  </div>`;
}

(async () => {
  const browser = await chromium.launch();
  const raw = await browser.newPage({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 3 });
  for (const n of new Set(cfg.ads.flatMap((a) => a.screens))) {
    await raw.goto('file://' + path.join(root, 'design', 'html', n + '.html'));
    await raw.waitForTimeout(700);
    ss[n] = 'data:image/png;base64,' + (await raw.screenshot()).toString('base64');
  }
  const render = async (html, w, h, scale, rel) => {
    const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: scale });
    await page.setContent(`<!doctype html><meta charset="utf-8"><style>${css}</style>${html}`, { waitUntil: 'load' });
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(out, rel) });
    await page.close();
    console.log(rel);
  };
  fs.mkdirSync(path.join(out, 'google'), { recursive: true });
  const only = process.argv.slice(2);
  for (const a of cfg.ads.filter((x) => !only.length || only.includes(x.id))) for (const lang of ['en', 'pa']) {
    const b = `${a.id}-${lang}`;
    await render(vertical(a, lang, 1080, 1080, false), 1080, 1080, 1, `${b}-feed.png`);
    await render(vertical(a, lang, 1080, 1350, false), 1080, 1350, 1, `${b}-portrait.png`);
    await render(vertical(a, lang, 1080, 1920, true), 1080, 1920, 1, `${b}-story.png`);
    // Google: the same drawings at 1200 wide, and a landscape one.
    await render(vertical(a, lang, 1080, 1080, false), 1080, 1080, 1200 / 1080, `google/${b}-1200x1200.png`);
    await render(vertical(a, lang, 1080, 1350, false), 1080, 1350, 1200 / 1080, `google/${b}-1200x1500.png`);
    await render(landscape(a, lang), 1200, 628, 1, `google/${b}-1200x628.png`);
  }
  await browser.close();
})();
