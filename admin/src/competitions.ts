// The Competitions page (docs/features/24-quiz-competition.md QC19,
// 11-admin.md 4.8): set a competition up, type or paste its questions, try
// it on your own phone in test mode, publish it, watch it, and see who won.
import { api, ApiError } from './api';

type Texts = { en: string; pa: string; hi: string };
type Status = 'DRAFT' | 'TEST' | 'PUBLISHED';
interface Round {
  n: number;
  day: string;
  title: Texts;
  reminder: Texts | null;
}
interface Question {
  q: string;
  options: [string, string, string, string];
  answer: 'A' | 'B' | 'C' | 'D';
  explanation: string;
}
interface Competition {
  id: string;
  title: Texts;
  subtitle: Texts;
  prizes: Texts;
  status: Status;
  phase: string;
  promoFromDay: string;
  resultsUntilDay: string;
  rounds: Round[];
  reminderMorning: string;
  reminderLastCall: string | null;
  testers: string[];
  questions: Record<string, Question[]>;
}
interface Helpers {
  esc: (s: unknown) => string;
  fail: (e: unknown) => void;
}

const TABS = [
  ['details', 'Details'],
  ['questions', 'Rounds and questions'],
  ['publish', 'Test and publish'],
  ['live', 'Live'],
  ['results', 'Results and prizes'],
] as const;
const LANGS = [
  ['en', 'English'],
  ['pa', 'ਪੰਜਾਬੀ'],
  ['hi', 'हिन्दी'],
] as const;
const STATUS_TEXT: Record<Status, string> = {
  DRAFT: 'Draft: nobody sees it',
  TEST: 'Test: only the testers below see it',
  PUBLISHED: 'Published: every phone sees it',
};

const empty = (): Texts => ({ en: '', pa: '', hi: '' });
const val = (id: string) => (document.getElementById(id) as HTMLInputElement | HTMLTextAreaElement | null)?.value ?? '';
const secs = (ms: number) => `${Math.floor(ms / 60000)}m ${String(Math.round((ms % 60000) / 1000)).padStart(2, '0')}s`;

function addDays(day: string, n: number): string {
  const d = new Date(`${day}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

/** The first competition, as designed with the owner on 2026-12-09. */
function sahibzadeDefaults(): Omit<Competition, 'id' | 'status' | 'phase' | 'questions'> {
  const titles = [
    'Leaving Sri Anandpur Sahib',
    'Separation at the Sirsa',
    'Saka Chamkaur Sahib',
    'Bhai Sangat Singh Ji and the road to Machhiwara',
    'Mata Gujri Ji and the Thanda Burj',
    'The court at Sirhind',
    'Diwan Todar Mal and Baba Moti Ram Mehra',
    'Shaheedi of the younger Sahibzade and Mata Gujri Ji',
  ];
  return {
    title: { en: 'Sahibzade Shaheedi Quiz', pa: 'ਸਾਹਿਬਜ਼ਾਦੇ ਸ਼ਹੀਦੀ ਕੁਇਜ਼', hi: 'साहिबज़ादे शहीदी क्विज़' },
    subtitle: { en: 'A round each day of the Saka. Remember the Sahibzade and learn their story with your family.', pa: '', hi: '' },
    prizes: { en: '1st: a set of Sikh history books and langar seva in your name\n2nd and 3rd: a set of Sikh history books\nEveryone who plays: a certificate', pa: '', hi: '' },
    promoFromDay: '2026-12-15',
    resultsUntilDay: '2026-12-31',
    reminderMorning: '07:00',
    reminderLastCall: '21:00',
    testers: [],
    rounds: titles.map((t, i) => ({ n: i + 1, day: addDays('2026-12-21', i), title: { en: t, pa: '', hi: '' }, reminder: null })),
  };
}

export async function competitionsPage(app: HTMLElement, id: string | null, tab: string, h: Helpers): Promise<void> {
  if (id === null) return list(app, h);
  if (id === 'new') return details(app, null, h);
  const c = await api<Competition>('GET', `/competitions/${encodeURIComponent(id)}`);
  const head = `<p><a href="#/competitions">← Competitions</a></p>
    <div class="row" style="justify-content:space-between"><h2>${h.esc(c.title.en)}</h2><span class="pill">${h.esc(c.status)} · ${h.esc(c.phase)}</span></div>
    <div class="tabs">${TABS.map(([k, label]) => `<a href="#/competitions/${h.esc(c.id)}/${k}"><button class="tab${k === tab ? ' on' : ''}">${label}</button></a>`).join('')}</div>
    <div id="body"></div>`;
  app.innerHTML = head;
  const body = document.getElementById('body')!;
  if (tab === 'questions') return questions(body, c, h);
  if (tab === 'publish') return publish(body, c, h);
  if (tab === 'live') return live(body, c, h);
  if (tab === 'results') return results(body, c, h);
  return details(body, c, h);
}

async function list(app: HTMLElement, h: Helpers): Promise<void> {
  const r = await api<{ today: string; competitions: Array<{ id: string; title: Texts; status: Status; firstDay: string; lastDay: string; rounds: number; phase: string }> }>('GET', '/competitions');
  app.innerHTML = `
    <div class="row" style="justify-content:space-between"><h2>Competitions</h2><a href="#/competitions/new/details"><button>New competition</button></a></div>
    <p class="muted">A quiz competition: one round a day, five questions each, one try, 30 seconds a question. Phones see one at a time.
      Make it, add the questions, try it on your phone in test mode, then publish.</p>
    <div class="card">${
      r.competitions.length === 0
        ? '<p class="muted">None yet.</p>'
        : `<table><tr><th>Name</th><th>Days</th><th>Rounds</th><th>Status</th><th>Now</th><th></th></tr>${r.competitions
            .map(
              (c) => `<tr><td>${h.esc(c.title.en)}</td><td>${h.esc(c.firstDay)} → ${h.esc(c.lastDay)}</td><td>${c.rounds}</td>
                <td>${h.esc(c.status)}</td><td>${h.esc(c.phase)}</td><td><a href="#/competitions/${h.esc(c.id)}/details">Open</a></td></tr>`,
            )
            .join('')}</table>`
    }</div>`;
}

function textsInputs(prefix: string, label: string, t: Texts, h: Helpers, area = false, max = 60): string {
  return `<div class="row">${LANGS.map(([k, name]) =>
    area
      ? `<label style="flex:1;min-width:220px"><span>${label} · ${name}</span><textarea id="${prefix}-${k}" rows="3" maxlength="${max}">${h.esc(t[k])}</textarea></label>`
      : `<label style="flex:1;min-width:200px"><span>${label} · ${name}</span><input id="${prefix}-${k}" maxlength="${max}" value="${h.esc(t[k])}" style="width:100%"></label>`,
  ).join('')}</div>`;
}
const readTexts = (prefix: string): Texts => ({ en: val(`${prefix}-en`), pa: val(`${prefix}-pa`), hi: val(`${prefix}-hi`) });

function roundRow(r: Round, i: number, h: Helpers): string {
  return `<tr data-round="${i}"><td>${i + 1}</td>
    <td><input type="date" id="r${i}-day" value="${h.esc(r.day)}"></td>
    <td>${LANGS.map(([k, name]) => `<input id="r${i}-t-${k}" placeholder="Title · ${name}" maxlength="60" value="${h.esc(r.title[k])}" style="width:100%;margin-bottom:4px">`).join('')}</td>
    <td><textarea id="r${i}-rem-en" rows="2" maxlength="180" placeholder="Optional; the app's own line otherwise">${h.esc(r.reminder?.en ?? '')}</textarea></td>
    <td><button class="quiet" data-remove="${i}">Remove</button></td></tr>`;
}

async function details(app: HTMLElement, c: Competition | null, h: Helpers): Promise<void> {
  const d = c ?? { ...sahibzadeDefaults(), id: '', status: 'DRAFT' as Status, phase: '', questions: {} };
  let rounds: Round[] = d.rounds.map((r) => ({ ...r }));
  const draw = () => {
    app.innerHTML = `
      ${c ? '' : '<p><a href="#/competitions">← Competitions</a></p><h2>New competition</h2><p class="muted">Filled in with the Sahibzade Shaheedi Quiz as designed; change anything.</p>'}
      <div class="card"><h3>Name and words</h3>
        ${textsInputs('title', 'Name', d.title, h)}
        ${textsInputs('subtitle', 'One line under the name', d.subtitle, h, true, 140)}
        ${textsInputs('prizes', 'Prizes, one per line', d.prizes, h, true, 600)}
      </div>
      <div class="card"><h3>Days (IST)</h3>
        <div class="row">
          <label><span>Promotion from</span><input type="date" id="promo" value="${h.esc(d.promoFromDay)}"></label>
          <label><span>Results shown until</span><input type="date" id="until" value="${h.esc(d.resultsUntilDay)}"></label>
        </div>
        <p class="muted small">From the promotion day Today shows a sheet once a day. Answers open the day after the last round. After “results shown until”, the quiz page keeps it under Past competitions.</p>
        <table><tr><th>#</th><th>Day</th><th>Title</th><th>Morning reminder (English)</th><th></th></tr>${rounds.map((r, i) => roundRow(r, i, h)).join('')}</table>
        <button class="quiet" id="add-round" style="margin-top:8px">Add a round</button>
      </div>
      <div class="card"><h3>Reminders</h3>
        <p class="muted small">Every phone reminds itself on each round's day, with or without a profile.</p>
        <div class="row">
          <label><span>Morning reminder at</span><input type="time" id="morning" value="${h.esc(d.reminderMorning)}"></label>
          <label><span>Last call at (empty for none)</span><input type="time" id="lastcall" value="${h.esc(d.reminderLastCall ?? '')}"></label>
        </div>
      </div>
      <div class="card"><h3>Testers</h3>
        <p class="muted small">In test mode only profiles with these emails see the competition. One per line.</p>
        <textarea id="testers" rows="3">${h.esc(d.testers.join('\n'))}</textarea>
      </div>
      <div class="row"><button id="save">${c ? 'Save' : 'Create'}</button><span id="note" class="muted"></span></div>`;
    document.getElementById('add-round')!.onclick = () => {
      rounds = readRounds();
      const last = rounds[rounds.length - 1]?.day;
      rounds.push({ n: rounds.length + 1, day: last ? addDays(last, 1) : '', title: empty(), reminder: null });
      draw();
    };
    app.querySelectorAll<HTMLButtonElement>('[data-remove]').forEach((b) => {
      b.onclick = () => {
        rounds = readRounds();
        rounds.splice(Number(b.dataset.remove), 1);
        draw();
      };
    });
    document.getElementById('save')!.onclick = async () => {
      const body = {
        title: readTexts('title'),
        subtitle: readTexts('subtitle'),
        prizes: readTexts('prizes'),
        promoFromDay: val('promo'),
        resultsUntilDay: val('until'),
        reminderMorning: val('morning'),
        reminderLastCall: val('lastcall') || null,
        testers: val('testers').split(/[\s,;]+/).filter(Boolean),
        rounds: readRounds(),
      };
      const note = document.getElementById('note')!;
      try {
        if (c) {
          await api('PUT', `/competitions/${encodeURIComponent(c.id)}`, body);
          note.textContent = 'Saved.';
        } else {
          const made = await api<{ id: string }>('POST', '/competitions', body);
          location.hash = `#/competitions/${made.id}/questions`;
        }
      } catch (e) {
        showFields(e, h);
      }
    };
  };
  const readRounds = (): Round[] =>
    rounds.map((r, i) => {
      const rem = val(`r${i}-rem-en`).trim();
      return {
        n: i + 1,
        day: val(`r${i}-day`),
        title: { en: val(`r${i}-t-en`), pa: val(`r${i}-t-pa`), hi: val(`r${i}-t-hi`) },
        reminder: rem ? { en: rem, pa: r.reminder?.pa ?? '', hi: r.reminder?.hi ?? '' } : null,
      };
    });
  draw();
}

function showFields(e: unknown, h: Helpers): void {
  if (e instanceof ApiError && Object.keys(e.fields).length > 0) {
    h.fail(new Error(Object.entries(e.fields).map(([k, v]) => `${k}: ${v}`).join(' · ')));
  } else h.fail(e);
}

function questionCard(n: number, qs: Question[], h: Helpers, locked: boolean): string {
  const blank = (): Question => ({ q: '', options: ['', '', '', ''], answer: 'A', explanation: '' });
  const list = [0, 1, 2, 3, 4].map((i) => qs[i] ?? blank());
  return list
    .map(
      (q, i) => `<div class="testbox"><b>Question ${i + 1}</b>
      <label><span>Question</span><textarea id="q${n}-${i}-q" rows="2" maxlength="300" ${locked ? 'disabled' : ''}>${h.esc(q.q)}</textarea></label>
      <div class="row">${['A', 'B', 'C', 'D']
        .map(
          (k, j) => `<label style="flex:1;min-width:160px"><span><input type="radio" name="q${n}-${i}-ans" value="${k}" ${q.answer === k ? 'checked' : ''} ${locked ? 'disabled' : ''}> ${k}${q.answer === k ? ' · the answer' : ''}</span>
          <input id="q${n}-${i}-${k}" maxlength="120" value="${h.esc(q.options[j])}" style="width:100%" ${locked ? 'disabled' : ''}></label>`,
        )
        .join('')}</div>
      <label><span>Explanation, shown with the answers from the day after the last round</span><textarea id="q${n}-${i}-x" rows="2" maxlength="600" ${locked ? 'disabled' : ''}>${h.esc(q.explanation)}</textarea></label>
    </div>`,
    )
    .join('');
}

function readQuestions(n: number): Question[] {
  return [0, 1, 2, 3, 4].map((i) => ({
    q: val(`q${n}-${i}-q`),
    options: ['A', 'B', 'C', 'D'].map((k) => val(`q${n}-${i}-${k}`)) as Question['options'],
    answer: ((document.querySelector(`input[name="q${n}-${i}-ans"]:checked`) as HTMLInputElement | null)?.value ?? 'A') as Question['answer'],
    explanation: val(`q${n}-${i}-x`),
  }));
}

/** Tab-separated rows, as copied from a spreadsheet: round, question, A, B, C, D, answer, explanation. */
export function parseSheet(text: string): { byRound: Map<number, Question[]>; problems: string[] } {
  const byRound = new Map<number, Question[]>();
  const problems: string[] = [];
  text
    .split(/\r?\n/)
    .map((l) => l.split('\t'))
    .forEach((cells, i) => {
      if (cells.every((c) => !c.trim())) return;
      const n = Number(cells[0]);
      if (!Number.isInteger(n) || n < 1) {
        if (i > 0) problems.push(`Line ${i + 1}: the first column is not a round number`);
        return;
      }
      const answer = (cells[6] ?? '').trim().toUpperCase();
      if (!['A', 'B', 'C', 'D'].includes(answer)) problems.push(`Line ${i + 1}: the answer is not A, B, C or D`);
      const q: Question = {
        q: (cells[1] ?? '').trim(),
        options: [2, 3, 4, 5].map((k) => (cells[k] ?? '').trim()) as Question['options'],
        answer: (answer || 'A') as Question['answer'],
        explanation: (cells[7] ?? '').trim(),
      };
      byRound.set(n, [...(byRound.get(n) ?? []), q]);
    });
  for (const [n, qs] of byRound) if (qs.length !== 5) problems.push(`Round ${n} has ${qs.length} questions, not 5`);
  return { byRound, problems };
}

async function questions(app: HTMLElement, c: Competition, h: Helpers): Promise<void> {
  const today = new Date(Date.now() + 330 * 60000).toISOString().slice(0, 10);
  app.innerHTML = `
    <div class="card"><h3>Paste from a spreadsheet</h3>
      <p class="muted small">One question per row, columns in this order: round, question, option A, B, C, D, answer (A to D), explanation. Copy the rows (a header row is skipped) and paste here; every round you paste is saved.</p>
      <textarea id="sheet" rows="5" placeholder="1&#9;How many Sahibzade did Guru Gobind Singh Ji have?&#9;Two&#9;Three&#9;Four&#9;Five&#9;C&#9;…"></textarea>
      <div class="row"><button id="import">Save pasted questions</button><span id="import-note" class="muted"></span></div>
    </div>
    ${c.rounds
      .map((r) => {
        const locked = c.status === 'PUBLISHED' && today >= r.day;
        const have = (c.questions[String(r.n)] ?? []).length;
        return `<div class="card"><div class="row" style="justify-content:space-between"><h3>Round ${r.n} · ${h.esc(r.day)} · ${h.esc(r.title.en)}</h3><span class="pill">${have} of 5</span></div>
          ${locked ? '<p class="muted">This round has opened, so its questions are fixed.</p>' : ''}
          <p class="muted small">No question may quote Gurbani.</p>
          ${questionCard(r.n, c.questions[String(r.n)] ?? [], h, locked)}
          ${locked ? '' : `<div class="row" style="margin-top:8px"><button data-save="${r.n}">Save round ${r.n}</button><span id="note-${r.n}" class="muted"></span></div>`}
        </div>`;
      })
      .join('')}`;
  app.querySelectorAll<HTMLButtonElement>('[data-save]').forEach((b) => {
    b.onclick = async () => {
      const n = Number(b.dataset.save);
      try {
        await api('PUT', `/competitions/${encodeURIComponent(c.id)}/rounds/${n}/questions`, { questions: readQuestions(n) });
        document.getElementById(`note-${n}`)!.textContent = 'Saved.';
      } catch (e) {
        showFields(e, h);
      }
    };
  });
  document.getElementById('import')!.onclick = async () => {
    const note = document.getElementById('import-note')!;
    const { byRound, problems } = parseSheet(val('sheet'));
    if (problems.length > 0) {
      note.textContent = problems.join(' · ');
      return;
    }
    try {
      for (const [n, qs] of byRound) await api('PUT', `/competitions/${encodeURIComponent(c.id)}/rounds/${n}/questions`, { questions: qs });
      location.reload();
    } catch (e) {
      showFields(e, h);
    }
  };
}

async function publish(app: HTMLElement, c: Competition, h: Helpers): Promise<void> {
  const missing = c.rounds.filter((r) => (c.questions[String(r.n)] ?? []).length !== 5).map((r) => r.n);
  app.innerHTML = `
    <div class="card"><h3>Now: ${STATUS_TEXT[c.status]}</h3>
      ${missing.length ? `<p class="error">Rounds still without five questions: ${missing.join(', ')}</p>` : '<p class="muted">Every round has five questions.</p>'}
      <p class="muted small">To try it on your phone before it goes live, add your profile's email as a tester on Details, then choose Test.
        A test competition is played like the real one; make one with today's date as a round to play it now, and clear its results after.</p>
      <div class="row">
        <button class="quiet" data-status="DRAFT" ${c.status === 'DRAFT' ? 'disabled' : ''}>Back to draft</button>
        <button class="quiet" data-status="TEST" ${c.status === 'TEST' ? 'disabled' : ''}>Test on testers' phones</button>
        <button data-status="PUBLISHED" ${c.status === 'PUBLISHED' ? 'disabled' : ''}>Publish to every phone</button>
      </div>
      <p class="muted small">Testers: ${c.testers.length ? c.testers.map(h.esc).join(', ') : 'none yet'}</p>
    </div>
    ${
      c.status !== 'PUBLISHED'
        ? `<div class="card"><h3>Clear the results</h3><p class="muted small">Removes every play and score of this competition, so the rounds can be played again. Only for a draft or test.</p>
          <button class="danger" id="clear">Clear results</button> <span id="clear-note" class="muted"></span></div>`
        : ''
    }`;
  app.querySelectorAll<HTMLButtonElement>('[data-status]').forEach((b) => {
    b.onclick = async () => {
      const status = b.dataset.status as Status;
      if (status === 'PUBLISHED' && !confirm('Publish to every phone? Everyone will see it from the promotion day.')) return;
      try {
        await api('PUT', `/competitions/${encodeURIComponent(c.id)}/status`, { status });
        location.reload();
      } catch (e) {
        showFields(e, h);
      }
    };
  });
  const clear = document.getElementById('clear');
  if (clear) {
    clear.onclick = async () => {
      if (!confirm('Remove every play and score of this competition?')) return;
      try {
        const r = await api<{ plays: number; scores: number }>('DELETE', `/competitions/${encodeURIComponent(c.id)}/results`);
        document.getElementById('clear-note')!.textContent = `Removed ${r.plays} plays and ${r.scores} scores.`;
      } catch (e) {
        h.fail(e);
      }
    };
  }
}

async function live(app: HTMLElement, c: Competition, h: Helpers): Promise<void> {
  app.innerHTML = '<p class="muted">Counting…</p>';
  const l = await api<{ players: number; rounds: Array<{ n: number; day: string; title: string; played: number }>; flagged: Array<{ round: number; memberKey: string; points: number; timeMs: number }> }>(
    'GET',
    `/competitions/${encodeURIComponent(c.id)}/live`,
  );
  const max = Math.max(1, ...l.rounds.map((r) => r.played));
  app.innerHTML = `
    <div class="row" style="justify-content:space-between"><div class="figs" style="flex:1"><div class="card fig"><b>${l.players.toLocaleString('en-IN')}</b><span>Players so far</span></div></div><button class="quiet" id="refresh">Refresh</button></div>
    <div class="card"><h3>Played, round by round</h3>
      <table>${l.rounds.map((r) => `<tr><td>Round ${r.n}</td><td>${h.esc(r.day)}</td><td>${h.esc(r.title)}</td><td style="width:40%"><div style="background:var(--sage);height:10px;border-radius:5px;width:${(r.played / max) * 100}%"></div></td><td>${r.played}</td></tr>`).join('')}</table>
    </div>
    <div class="card"><h3>Too fast to have read the questions</h3>
      <p class="muted small">Rounds finished in under two seconds a question. Check them before giving a prize.</p>
      ${l.flagged.length === 0 ? '<p class="muted">None.</p>' : `<table><tr><th>Round</th><th>Player</th><th>Points</th><th>Time</th></tr>${l.flagged.map((f) => `<tr><td>${f.round}</td><td>${h.esc(f.memberKey)}</td><td>${f.points}</td><td>${secs(f.timeMs)}</td></tr>`).join('')}</table>`}
    </div>`;
  document.getElementById('refresh')!.onclick = () => void live(app, c, h).catch(h.fail);
}

async function results(app: HTMLElement, c: Competition, h: Helpers): Promise<void> {
  app.innerHTML = '<p class="muted">Reading…</p>';
  const r = await api<{ rows: Array<{ place: number; name: string; city: string; email: string | null; emailVerified: boolean; phone: string | null; points: number; timeMs: number; rounds: number }> }>(
    'GET',
    `/competitions/${encodeURIComponent(c.id)}/results`,
  );
  app.innerHTML = `
    <div class="card"><h3>Top twenty, overall</h3>
      <p class="muted small">${c.phase === 'live' ? 'Still running: these are not final until the day after the last round.' : 'Final.'}
        Write to the top three from support@hazri.me for their address; nothing about the prize is kept in the app.</p>
      ${r.rows.length === 0 ? '<p class="muted">Nobody has played yet.</p>' : `<table><tr><th>#</th><th>Name</th><th>City</th><th>Points</th><th>Time</th><th>Rounds</th><th>Email</th><th>Phone</th></tr>
      ${r.rows.map((x) => `<tr${x.place <= 3 ? ' style="background:#fff6e5"' : ''}><td>${x.place <= 3 ? ['🥇', '🥈', '🥉'][x.place - 1] : x.place}</td><td>${h.esc(x.name)}</td><td>${h.esc(x.city)}</td><td>${x.points}</td><td>${secs(x.timeMs)}</td><td>${x.rounds}</td>
        <td>${x.email ? `<a href="mailto:${h.esc(x.email)}">${h.esc(x.email)}</a>${x.emailVerified ? '' : ' <span class="pill">not confirmed</span>'}` : '<span class="muted">none</span>'}</td><td>${h.esc(x.phone ?? '')}</td></tr>`).join('')}</table>`}
    </div>
    <div class="card"><h3>Prizes</h3><p style="white-space:pre-line">${h.esc(c.prizes.en)}</p></div>`;
}
