const { chromium } = require('playwright');
const fs = require('fs');
const css = fs.readFileSync('/home/user/Hazri/design/review/web-quiz/mock.css', 'utf8');
const Q = [
  { ask: 'Where was Sri Guru Arjan Dev Ji born?', opts: ['Amritsar', 'Goindwal Sahib', 'Kartarpur', 'Tarn Taran'], right: 1,
    why: 'He was born in 1563 at Goindwal Sahib, the youngest son of Sri Guru Ram Das Ji and Bibi Bhani Ji.' },
  { ask: 'Why was Sri Harmandir Sahib given a door on every side?', opts: ['To let in more light', 'As a sign that it was open to everyone', 'To face the four Takhts', 'To let the sangat leave quickly'], right: 1,
    why: 'Guru Arjan Dev Ji set it lower than the land around it, with a door on every side, as a sign that it was open to everyone.' },
  { ask: 'Who wrote down the Adi Granth as its scribe?', opts: ['Baba Budha Ji', 'Bhai Mani Singh Ji', 'Bhai Gurdas Ji', 'Bhai Mardana Ji'], right: 2,
    why: 'With Bhai Gurdas Ji as scribe, Guru Arjan Dev Ji gathered the bani of the first four Gurus, added his own, and included the Bhagats.' },
];
const L = 'ABCD';
const opts = (q, picked) => '<ol>' + q.opts.map((o, i) => {
  let cls = '';
  if (picked != null) cls = i === q.right ? 'right' : i === picked ? 'wrong' : 'faded';
  return `<li class="${cls}"><b>${cls === 'right' ? '✓' : cls === 'wrong' ? '✕' : L[i]}</b>${o}</li>`;
}).join('') + '</ol>';
const why = (q, ok) => `<div class="why"><strong>${ok ? 'Right.' : 'Not quite.'}</strong> ${q.why}</div>`;
const head = (sub) => `<small>Test yourself</small><h2>Three questions on this story</h2><div class="sub">${sub}</div>`;
const designs = {
  // A: one question at a time, progress bars, Next; then the score and the app.
  A: `<section class="q">${head('Tap an answer. Every answer is in the story above.')}
      <div class="row" style="margin-top:12px"><div class="dots"><i class="ok"></i><i class="on"></i><i></i></div><span class="sub">Question 2 of 3</span></div>
      <div class="ask">${Q[1].ask}</div>${opts(Q[1], 1)}${why(Q[1], true)}
      <div class="row"><span></span><a class="btn">Next question →</a></div></section>
      <section class="q"><small>Test yourself</small><h2>You got 2 of 3 right</h2>
      <div class="row" style="margin-top:10px"><div class="dots"><i class="ok"></i><i class="ok"></i><i class="no"></i></div></div>
      <div class="sub" style="margin-top:10px">Five more questions on Guru Arjan Dev Ji are waiting in the Gurmat Quiz.</div>
      <div class="row"><a class="btn kesri">Play the Gurmat Quiz in Hazri</a><span class="ghost">Try again</span></div></section>`,
  // B: all three open, each answered in place; the score under them.
  B: `<section class="q list">${head('Every answer is in the story above.')}
      <div class="item"><div class="ask">1. ${Q[0].ask}</div>${opts(Q[0], 1)}${why(Q[0], true)}</div>
      <div class="item"><div class="ask">2. ${Q[1].ask}</div>${opts(Q[1])}</div>
      <div class="item"><div class="ask">3. ${Q[2].ask}</div>${opts(Q[2])}</div>
      <div class="row"><span class="sub">1 of 3 answered</span><a class="btn kesri">Play the Gurmat Quiz in Hazri</a></div></section>`,
  // C: a navy panel like the app poster, answers as a 2x2 grid.
  C: `<section class="q navy">${head('Tap an answer. Every answer is in the story above.')}
      <div class="row" style="margin-top:12px"><div class="dots"><i class="ok"></i><i class="on"></i><i></i></div><span class="sub">2 of 3</span></div>
      <div class="ask">${Q[1].ask}</div>${opts(Q[1], 1)}${why(Q[1], true)}
      <div class="row"><span></span><a class="btn">Next question →</a></div></section>`,
  // D: a short teaser after the story that opens A in place.
  D: `<section class="q tease"><div class="ico">?</div><div class="txt"><small>Test yourself</small>
      <h2 style="font-size:22px">Three questions on this story</h2><div class="sub">About a minute · every answer is in the story</div></div>
      <a class="btn kesri">Start</a></section>
      <p class="label">After Start, it opens in place as A:</p>
      <section class="q">${head('')}
      <div class="row" style="margin-top:4px"><div class="dots"><i class="on"></i><i></i><i></i></div><span class="sub">Question 1 of 3</span></div>
      <div class="ask">${Q[0].ask}</div>${opts(Q[0])}</section>`,
};
(async () => {
  const b = await chromium.launch();
  for (const [w,h,tag,dpr] of [[1100,1200,'desk',1],[390,1300,'phone',2]]) {
    const p = await b.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: dpr });
    for (const [k, html] of Object.entries(designs)) {
      await p.goto('http://localhost:8765/gurpurab/prakash-purab-guru-arjan-dev-ji.html', { waitUntil: 'load' });
      await p.addStyleTag({ content: css });
      await p.evaluate((html) => { document.querySelector('.body').insertAdjacentHTML('afterend', html); }, html);
      await p.waitForTimeout(300);
      const el = await p.$('.q');
      const box = await el.boundingBox();
      await p.evaluate((y) => window.scrollTo(0, y - 120), box.y + (await p.evaluate(() => window.scrollY)));
      await p.waitForTimeout(150);
      await p.screenshot({ path: process.argv[2] + `/wq-${k}-${tag}.png` });
    }
    await p.close();
  }
  await b.close();
})();
