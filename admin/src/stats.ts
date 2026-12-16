// The Statistics page (11-admin 4.9): People, Sangat, Quiz and Live, each
// counted by the server from what Hazri already stores when its tab opens
// or Refresh is pressed. Nothing polls, and nothing here comes from the
// diary backups.
import { api } from './api';

interface Helpers {
  esc: (s: unknown) => string;
  fail: (e: unknown) => void;
}

const TABS: [string, string][] = [
  ['people', 'People'],
  ['sangat', 'Sangat'],
  ['quiz', 'Quiz'],
  ['live', 'Live'],
];

// The quiz's questions and topic names, from the files the app's content is
// built from, so a question id reads as its question.
const quizFiles = import.meta.glob('../../content/source/quiz/*.json', { eager: true, import: 'default' }) as Record<string, unknown>;
const QUESTIONS = new Map<string, string>();
const TOPICS = new Map<string, string>();
for (const f of Object.values(quizFiles)) {
  const o = f as { questions?: { id: string; question: string }[]; topics?: { id: string; name: unknown }[] };
  for (const q of o.questions ?? []) QUESTIONS.set(q.id, q.question);
  for (const t of o.topics ?? []) TOPICS.set(t.id, typeof t.name === 'string' ? t.name : ((t.name as { en?: string })?.en ?? t.id));
}
const topicName = (id: string | null) => (id ? (TOPICS.get(id) ?? id) : '');

const LIVE_NAMES: Record<string, string> = { 'naam-simran': 'Naam Simran', 'mool-mantar': 'Mool Mantar', 'chaupai-sahib': 'Chaupai Sahib' };
const LOCALES: Record<string, string> = { pa: 'Punjabi', hi: 'Hindi', en: 'English' };

const n = (x: number) => x.toLocaleString('en-IN');
const pct = (a: number, b: number) => (b > 0 ? `${Math.round((a / b) * 100)}%` : '–');
const fig = (h: Helpers, v: number | string, label: string, sub = '') =>
  `<div class="card fig"><b>${typeof v === 'number' ? n(v) : h.esc(v)}</b><span>${h.esc(label)}</span>${sub ? `<span class="small">${h.esc(sub)}</span>` : ''}</div>`;
const shortDay = (d: string) => new Date(`${d}T00:00:00Z`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', timeZone: 'UTC' });

/** One series over days or months: bars, a hover title on each, the first and last label under them. */
function bars(h: Helpers, points: { label: string; value: number }[], unit = '', sum = true): string {
  if (points.length === 0) return '<p class="muted">Nothing yet.</p>';
  const max = Math.max(1, ...points.map((p) => p.value));
  const total = points.reduce((s, p) => s + p.value, 0);
  return `<div class="bars">${points
    .map((p) => `<div title="${h.esc(p.label)}: ${n(p.value)}${unit}" style="height:${(p.value / max) * 100}%"></div>`)
    .join('')}</div>
    <div class="axis"><span>${h.esc(points[0].label)}</span><span>Highest ${n(max)}${unit}${sum ? ` · total ${n(total)}${unit}` : ''}</span><span>${h.esc(points[points.length - 1].label)}</span></div>`;
}

/** Rows with a bar each, largest first, for a share of a whole. */
function rows(h: Helpers, items: { label: string; value: number; note?: string }[], head: [string, string], of?: number): string {
  if (items.length === 0) return '<p class="muted">Nothing yet.</p>';
  const max = Math.max(1, ...items.map((i) => i.value));
  const total = of ?? items.reduce((s, i) => s + i.value, 0);
  return `<table class="hbars"><tr><th>${h.esc(head[0])}</th><th></th><th>${h.esc(head[1])}</th></tr>${items
    .map(
      (i) => `<tr><td>${h.esc(i.label)}${i.note ? ` <span class="muted small">${h.esc(i.note)}</span>` : ''}</td>
      <td class="track"><div style="width:${(i.value / max) * 100}%"></div></td><td class="num">${n(i.value)} <span class="muted small">${pct(i.value, total)}</span></td></tr>`,
    )
    .join('')}</table>`;
}

export async function statsPage(app: HTMLElement, tab: string, h: Helpers): Promise<void> {
  const t = TABS.some(([k]) => k === tab) ? tab : 'people';
  app.innerHTML = `
    <div class="row" style="justify-content:space-between"><h2>Statistics</h2><button id="refresh" class="quiet">Refresh</button></div>
    <div class="tabs">${TABS.map(([k, label]) => `<a href="#/stats/${k}"><button class="tab${k === t ? ' on' : ''}">${label}</button></a>`).join('')}</div>
    <div id="body"><p class="muted">Counting…</p></div>`;
  const body = document.getElementById('body')!;
  const load = async () => {
    body.innerHTML = '<p class="muted">Counting…</p>';
    if (t === 'people') await people(body, h);
    else if (t === 'sangat') await sangat(body, h);
    else if (t === 'quiz') await quiz(body, h, null);
    else await live(body, h);
  };
  document.getElementById('refresh')!.onclick = () => load().catch(h.fail);
  await load();
}

// --------------------------------------------------------------------- people

interface PeopleStats {
  day: string;
  installs:
    | { available: false }
    | { available: true; total: number; withProfile: number; withoutProfile: number; activeToday: number; active7: number; active30: number; newPerDay: { day: string; count: number }[] };
  profiles: {
    total: number;
    seenToday: number;
    active7: number;
    active30: number;
    quiet: number;
    neverSeen: number;
    email: number;
    emailVerified: number;
    phone: number;
    addedByAdmin: number;
    outsideIndia: number;
    cohorts: { week: string; joined: number; seenLast7: number }[];
    countries: { country: string; people: number }[];
    cities: { name: string; country: string; people: number }[];
  };
  languages: { locale: string; phones: number }[];
  phones: number;
  announcementsOff: number;
  timeZones: { tz: string; phones: number }[];
  history: { day: string; opened: number; profiles: number; newProfiles: number; paath: number; quizPlays: number; liveMinutes: number; installsActive?: number }[];
}

async function people(body: HTMLElement, h: Helpers): Promise<void> {
  const s = await api<PeopleStats>('GET', '/stats/people');
  const p = s.profiles;
  const i = s.installs;
  const hist = s.history;
  const series = (key: keyof PeopleStats['history'][number]) => hist.map((r) => ({ label: shortDay(r.day), value: Number(r[key] ?? 0) }));
  body.innerHTML = `
    <h3>Installs</h3>
    ${
      i.available
        ? `<p class="muted">Every phone that opened Hazri with a connection, from its anonymous sign-in. An uninstalled phone stays counted.</p>
      <div class="figs">
        ${fig(h, i.total, 'Installs')}
        ${fig(h, i.withProfile, 'With a profile', pct(i.withProfile, i.total) + ' of installs')}
        ${fig(h, i.withoutProfile, 'Without a profile')}
        ${fig(h, i.activeToday, 'Used Hazri today')}
        ${fig(h, i.active7, 'Used it in the last 7 days')}
        ${fig(h, i.active30, 'Used it in the last 30 days')}
      </div>
      <div class="card"><h3>New installs per day, last 30 days</h3>${bars(h, i.newPerDay.map((d) => ({ label: shortDay(d.day), value: d.count })))}</div>`
        : '<p class="muted">Not available here.</p>'
    }
    <h3>Profiles</h3>
    <div class="figs">
      ${fig(h, p.total, 'Profiles')}
      ${fig(h, p.seenToday, 'Opened the app today')}
      ${fig(h, p.active7, 'Active in the last 7 days', pct(p.active7, p.total))}
      ${fig(h, p.active30, 'Active in the last 30 days', pct(p.active30, p.total))}
      ${fig(h, p.quiet, 'Gone quiet', 'Last seen over 30 days ago')}
      ${fig(h, p.neverSeen, 'Never seen', 'No day of attendance yet')}
    </div>
    <div class="figs">
      ${fig(h, p.email, 'Gave an email', pct(p.email, p.total))}
      ${fig(h, p.emailVerified, 'Confirmed it', pct(p.emailVerified, p.email) + ' of those')}
      ${fig(h, p.phone, 'Gave a phone number', pct(p.phone, p.total))}
      ${fig(h, p.addedByAdmin, 'Added here by hand')}
    </div>
    <div class="card"><h3>Do people come back?</h3>
      <p class="muted">People who made a profile in each week, and how many of them opened Hazri in the last 7 days.</p>
      <table><tr><th>Week from</th><th>Joined</th><th>Seen in the last 7 days</th><th></th><th></th></tr>${p.cohorts
        .map(
          (c) => `<tr><td>${h.esc(shortDay(c.week))}</td><td>${n(c.joined)}</td><td>${n(c.seenLast7)}</td>
          <td class="track"><div style="width:${c.joined ? (c.seenLast7 / c.joined) * 100 : 0}%"></div></td><td class="num">${pct(c.seenLast7, c.joined)}</td></tr>`,
        )
        .join('')}</table></div>
    <div class="card"><h3>Opened the app, day by day</h3>
      ${
        hist.length
          ? `${bars(h, series('opened'), '', false)}<p class="muted small">Saved each night at 23:55 IST since this page was added; earlier days were never kept.</p>`
          : '<p class="muted">The first day is saved tonight at 23:55 IST. Earlier days were never kept, so this starts from now.</p>'
      }</div>
    ${
      hist.length
        ? `<div class="card"><h3>Each day</h3><table><tr><th>Day</th><th>Opened</th><th>Installs used</th><th>Profiles</th><th>New</th><th>Sangat paath</th><th>Quizzes</th><th>Live minutes</th></tr>${[...hist]
            .reverse()
            .map(
              (r) =>
                `<tr><td>${h.esc(shortDay(r.day))}</td><td>${n(r.opened)}</td><td>${r.installsActive == null ? '–' : n(r.installsActive)}</td><td>${n(r.profiles)}</td><td>${n(r.newProfiles)}</td><td>${n(r.paath)}</td><td>${n(r.quizPlays)}</td><td>${n(r.liveMinutes)}</td></tr>`,
            )
            .join('')}</table></div>`
        : ''
    }
    <h3>Where people are</h3>
    <div class="figs">${fig(h, p.outsideIndia, 'Outside India', pct(p.outsideIndia, p.total) + ' of profiles')}</div>
    <div class="cols">
      <div class="card"><h3>Countries</h3>${rows(h, p.countries.map((c) => ({ label: c.country === '?' ? 'Not known' : c.country, value: c.people })), ['Country', 'People'], p.total)}</div>
      <div class="card"><h3>Cities</h3>${rows(h, p.cities.map((c) => ({ label: c.name, note: c.country, value: c.people })), ['City', 'People'], p.total)}</div>
    </div>
    <h3>Phones</h3>
    <p class="muted">From the ${n(s.phones)} phones with a profile that can receive notifications.</p>
    <div class="cols">
      <div class="card"><h3>App language</h3>${rows(h, s.languages.map((l) => ({ label: LOCALES[l.locale] ?? l.locale, value: l.phones })), ['Language', 'Phones'])}
        <p class="muted small">${n(s.announcementsOff)} switched announcements off.</p></div>
      <div class="card"><h3>Time zones</h3>${rows(h, s.timeZones.map((z) => ({ label: z.tz, value: z.phones })), ['Zone', 'Phones'], s.phones)}</div>
    </div>`;
}

// --------------------------------------------------------------------- sangat

interface SangatStats {
  from: string;
  to: string;
  perDay: { day: string; paath: number; simranMinutes: number }[];
  paath: number;
  simranMinutes: number;
  senders: number;
  banis: { baniId: string; name: string; paath: number }[];
  sources: { source: string; count: number }[];
  hours: number[];
  customGroups: {
    total: number;
    active: number;
    createdPerDay: { day: string; count: number }[];
    sizes: { label: string; groups: number }[];
    goals: { completed: number; expired: number; running: number };
  };
  groupCities: { groupId: string; kind: string; name: string; members: number; cities: { name: string; country: string; members: number }[] }[];
}

const SOURCES: Record<string, string> = {
  READER: 'Read in the app',
  AUDIO: 'Listened in the app',
  DIARY: 'Added in the Diary',
  TIMER: 'Simran timer',
  RESTORED: 'Restored',
  MIGRATED: 'From an older version',
};

async function sangat(body: HTMLElement, h: Helpers): Promise<void> {
  const s = await api<SangatStats>('GET', '/stats/sangat');
  const g = s.customGroups;
  const ended = g.goals.completed + g.goals.expired;
  body.innerHTML = `
    <p class="muted">The last 30 days, ${h.esc(shortDay(s.from))} to ${h.esc(shortDay(s.to))}. Only paath that group members send is here: what somebody reads outside the Sangat stays on their phone.</p>
    <div class="figs">
      ${fig(h, s.paath, 'Paath')}
      ${fig(h, s.simranMinutes, 'Naam Simran minutes')}
      ${fig(h, s.senders, 'Members who sent paath')}
    </div>
    <div class="card"><h3>Paath per day</h3>${bars(h, s.perDay.map((d) => ({ label: shortDay(d.day), value: d.paath })))}</div>
    <div class="card"><h3>Naam Simran minutes per day</h3>${bars(h, s.perDay.map((d) => ({ label: shortDay(d.day), value: d.simranMinutes })), ' min')}</div>
    <div class="card"><h3>What time of day</h3>
      <p class="muted">Each paath and sitting by the hour on the member's own phone (IST when the phone's zone is not known).</p>
      ${bars(h, s.hours.map((v, i) => ({ label: `${String(i).padStart(2, '0')}:00`, value: v })))}</div>
    <div class="cols">
      <div class="card"><h3>By bani</h3>${rows(h, s.banis.map((b) => ({ label: b.name, value: b.paath })), ['Bani', 'Paath'])}</div>
      <div class="card"><h3>How it was done</h3>${rows(h, s.sources.map((x) => ({ label: SOURCES[x.source] ?? x.source, value: x.count })), ['Way', 'Count'])}</div>
    </div>
    <h3>Custom groups</h3>
    <div class="figs">
      ${fig(h, g.total, 'Custom groups made')}
      ${fig(h, g.active, 'Active now')}
      ${fig(h, g.goals.completed, 'Goals that reached the target', ended ? `${pct(g.goals.completed, ended)} of goals that ended` : '')}
      ${fig(h, g.goals.expired, 'Goals that ran out of days')}
      ${fig(h, g.goals.running, 'Goals running')}
    </div>
    <div class="cols">
      <div class="card"><h3>Made per day, last 30 days</h3>${bars(h, g.createdPerDay.map((d) => ({ label: shortDay(d.day), value: d.count })))}</div>
      <div class="card"><h3>Size of active groups</h3>${rows(h, g.sizes.map((x) => ({ label: x.label === '1' ? '1 member' : `${x.label} members`, value: x.groups })), ['Size', 'Groups'])}</div>
    </div>
    <h3>Busiest cities in each group</h3>
    <p class="muted">Active members by their profile's city: the built-in groups, then the ten largest active custom groups.</p>
    <div class="cols">${s.groupCities
      .map(
        (x) => `<div class="card"><h3>${h.esc(x.name)} <span class="pill">${x.kind === 'BUILT_IN' ? 'Built-in' : 'Custom'}</span></h3>
        <p class="muted small">${n(x.members)} active members</p>
        ${rows(h, x.cities.map((c) => ({ label: c.name, note: c.country, value: c.members })), ['City', 'Members'], x.members)}</div>`,
      )
      .join('')}</div>`;
}

// ----------------------------------------------------------------------- quiz

interface QuizStats {
  from: string;
  to: string;
  perDay: { day: string; plays: number; players: number }[];
  plays: number;
  players: number;
  topics: { topicId: string; plays: number; avgPoints: number }[];
  questions: { id: string; topicId: string | null; asked: number; right: number }[];
  returning: { label: string; players: number }[];
  allTime: { players: number; attempts: number; points: number };
  competitions: { id: string; title: string; status: string }[];
  competition: null | {
    id: string;
    title: string;
    status: string;
    players: number;
    withProfile: number;
    rounds: {
      n: number;
      day: string;
      title: string;
      players: number;
      withProfile: number;
      finished: number;
      fromFirstRound: number;
      questions: { q: string; answered: number; right: number; avgMs: number | null }[];
    }[];
    roundsPlayed: { rounds: number; players: number }[];
  };
}

/** A question asked at least this often is ranked as hard or easy. */
const MIN_ASKED = 5;

async function quiz(body: HTMLElement, h: Helpers, competition: string | null): Promise<void> {
  const s = await api<QuizStats>('GET', `/stats/quiz${competition ? `?competition=${encodeURIComponent(competition)}` : ''}`);
  const ranked = s.questions.filter((q) => q.asked >= MIN_ASKED);
  const qRow = (q: QuizStats['questions'][number]) =>
    `<tr><td>${h.esc(QUESTIONS.get(q.id) ?? q.id)} <span class="muted small">${h.esc(q.id)} · ${h.esc(topicName(q.topicId))}</span></td><td class="num">${pct(q.right, q.asked)}</td><td class="num">${n(q.asked)}</td></tr>`;
  const qTable = (list: QuizStats['questions']) =>
    list.length ? `<table><tr><th>Question</th><th>Right</th><th>Asked</th></tr>${list.map(qRow).join('')}</table>` : `<p class="muted">No question asked ${MIN_ASKED} times yet.</p>`;
  const c = s.competition;
  body.innerHTML = `
    <h3>Gurmat Quiz</h3>
    <p class="muted">The last 30 days, ${h.esc(shortDay(s.from))} to ${h.esc(shortDay(s.to))}: quizzes played with a profile. A quiz played without one never leaves the phone, and sessions are kept 30 days.</p>
    <div class="figs">
      ${fig(h, s.plays, 'Quizzes played')}
      ${fig(h, s.players, 'Players')}
      ${fig(h, s.allTime.players, 'Players of all time')}
      ${fig(h, s.allTime.attempts, 'Quizzes of all time')}
      ${fig(h, s.allTime.points, 'Points of all time')}
    </div>
    <div class="cols">
      <div class="card"><h3>Quizzes per day</h3>${bars(h, s.perDay.map((d) => ({ label: shortDay(d.day), value: d.plays })))}</div>
      <div class="card"><h3>Players per day</h3>${bars(h, s.perDay.map((d) => ({ label: shortDay(d.day), value: d.players })), '', false)}</div>
    </div>
    <div class="cols">
      <div class="card"><h3>Do players come back?</h3><p class="muted small">How many days each player played in the 30.</p>${rows(h, s.returning.map((r) => ({ label: r.label, value: r.players })), ['Played on', 'Players'])}</div>
      <div class="card"><h3>Topics</h3>${rows(h, s.topics.map((t) => ({ label: topicName(t.topicId), note: `avg ${t.avgPoints} pts`, value: t.plays })), ['Topic', 'Played'])}</div>
    </div>
    <div class="card"><h3>Hardest questions</h3><p class="muted small">Fewest right answers, of questions asked ${MIN_ASKED} times or more.</p>${qTable(ranked.slice(0, 10))}</div>
    <div class="card"><h3>Easiest questions</h3>${qTable([...ranked].reverse().slice(0, 10).filter((q) => !ranked.slice(0, 10).includes(q)))}</div>
    <h3>Competition</h3>
    ${
      s.competitions.length > 1
        ? `<div class="row"><label><span>Competition</span><select id="comp">${s.competitions
            .map((x) => `<option value="${h.esc(x.id)}"${c && x.id === c.id ? ' selected' : ''}>${h.esc(x.title)} (${h.esc(x.status)})</option>`)
            .join('')}</select></label></div>`
        : ''
    }
    ${
      c
        ? `<div class="figs">
        ${fig(h, c.players, 'Players', c.title)}
        ${fig(h, c.withProfile, 'With a profile', pct(c.withProfile, c.players))}
        ${fig(h, c.players - c.withProfile, 'Without a profile', 'Play, but are on no board')}
      </div>
      <div class="card"><h3>Round by round</h3>
        <p class="muted small">Came from round 1: of a round's players, how many had played the first round.</p>
        <table><tr><th>Round</th><th>Day</th><th>Players</th><th>With a profile</th><th>Finished</th><th>Came from round 1</th></tr>${c.rounds
          .map(
            (r) =>
              `<tr><td>${r.n}. ${h.esc(r.title)}</td><td>${h.esc(shortDay(r.day))}</td><td>${n(r.players)}</td><td>${n(r.withProfile)}</td><td>${n(r.finished)}</td><td>${n(r.fromFirstRound)} <span class="muted small">${pct(r.fromFirstRound, r.players)}</span></td></tr>`,
          )
          .join('')}</table></div>
      <div class="card"><h3>How many rounds each player played</h3>${rows(h, c.roundsPlayed.map((r) => ({ label: `${r.rounds} round${r.rounds > 1 ? 's' : ''}`, value: r.players })), ['Rounds', 'Players'])}</div>
      <div class="card"><h3>Each question</h3>
        <table><tr><th>Round</th><th>Question</th><th>Right</th><th>Answered</th><th>Average time</th></tr>${c.rounds
          .flatMap((r) =>
            r.questions.map(
              (q, i) =>
                `<tr><td>${r.n}.${i + 1}</td><td>${h.esc(q.q)}</td><td class="num">${pct(q.right, q.answered)}</td><td class="num">${n(q.answered)}</td><td class="num">${q.avgMs == null ? '–' : `${(q.avgMs / 1000).toFixed(1)} s`}</td></tr>`,
            ),
          )
          .join('')}</table></div>`
        : '<p class="muted">No competition yet.</p>'
    }`;
  const sel = document.getElementById('comp') as HTMLSelectElement | null;
  if (sel) sel.onchange = () => quiz(body, h, sel.value).catch(h.fail);
}

// ----------------------------------------------------------------------- live

interface LiveStats {
  from: string;
  to: string;
  groups: {
    id: string;
    members: number;
    listening24h: number;
    perDay: { day: string; minutes: number }[];
    perMonth: { month: string; minutes: number }[];
    cities: { name: string; country: string; listeners: number }[];
    joinsPerDay: { day: string; count: number }[];
  }[];
}

async function live(body: HTMLElement, h: Helpers): Promise<void> {
  const s = await api<LiveStats>('GET', '/stats/live');
  const month = (m: string) => new Date(`${m}-01T00:00:00Z`).toLocaleDateString('en-IN', { month: 'short', year: 'numeric', timeZone: 'UTC' });
  body.innerHTML = `
    <p class="muted">Real counts, without the count base. Minutes are counted five at a time while somebody with a profile listens.</p>
    ${s.groups
      .map(
        (g) => `<h3>${h.esc(LIVE_NAMES[g.id] ?? g.id)}</h3>
      <div class="figs">
        ${fig(h, g.listening24h, 'Listened in the last 24 hours')}
        ${fig(h, g.members, 'Members')}
        ${fig(h, g.perDay[g.perDay.length - 1]?.minutes ?? 0, 'Minutes today')}
        ${fig(h, g.perMonth[g.perMonth.length - 1]?.minutes ?? 0, 'Minutes this month')}
      </div>
      <div class="cols">
        <div class="card"><h3>Minutes per day</h3>${bars(h, g.perDay.map((d) => ({ label: shortDay(d.day), value: d.minutes })), ' min')}</div>
        <div class="card"><h3>Minutes per month</h3>${bars(h, g.perMonth.map((d) => ({ label: month(d.month), value: d.minutes })), ' min')}</div>
      </div>
      <div class="cols">
        <div class="card"><h3>Listeners of the last 24 hours, by city</h3>${rows(h, g.cities.map((c) => ({ label: c.name, note: c.country, value: c.listeners })), ['City', 'Listeners'], g.listening24h)}</div>
        <div class="card"><h3>Joins per day</h3>${bars(h, g.joinsPerDay.map((d) => ({ label: shortDay(d.day), value: d.count })))}</div>
      </div>`,
      )
      .join('')}`;
}
