// The Hazri admin website (docs/features/11-admin.md). English only; one user.
import { initializeApp } from 'firebase/app';
import { getAuth, GoogleAuthProvider, onAuthStateChanged, signInWithPopup, signOut, User } from 'firebase/auth';
import { api, ApiError, apiUpload, Bani, Group, Template } from './api';
import { canLeave, captionsPage } from './captions';
import { competitionsPage } from './competitions';

initializeApp({
  apiKey: import.meta.env.VITE_FIREBASE_API_KEY as string,
  appId: import.meta.env.VITE_FIREBASE_APP_ID as string,
  authDomain: 'hazri-dfcc1.firebaseapp.com',
  projectId: 'hazri-dfcc1',
});
const auth = getAuth();

const app = document.getElementById('app')!;
const nav = document.getElementById('nav')!;
const who = document.getElementById('who')!;

/** 11-admin §6. */
const NOT_ALLOWED = 'This account cannot use Hazri admin.';

function esc(s: unknown): string {
  return String(s ?? '').replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!);
}

function html(s: string): void {
  app.innerHTML = s;
}

function fail(e: unknown): void {
  if (e instanceof ApiError && e.code === 'NOT_ADMIN') {
    html(`<div class="card"><p class="error">${NOT_ALLOWED}</p><button id="out" class="quiet">Sign out</button></div>`);
    document.getElementById('out')!.onclick = () => signOut(auth);
    return;
  }
  const msg = e instanceof ApiError ? `${e.code}: ${e.message} ${Object.values(e.fields).join(' ')}` : String(e);
  const box = document.createElement('p');
  box.className = 'error';
  box.textContent = msg;
  app.prepend(box);
}

function signedOut(): void {
  nav.hidden = true;
  who.textContent = '';
  html(`<div class="card"><p>Sign in with the admin Google account.</p><button id="in">Sign in with Google</button></div>`);
  document.getElementById('in')!.onclick = () => signInWithPopup(auth, new GoogleAuthProvider()).catch(fail);
}

// ---------------------------------------------------------------- dashboard

interface Dashboard {
  day: string;
  openedToday: number;
  totalProfiles: number;
  newProfilesPerDay: { day: string; count: number }[];
  activeCustomGroups: number;
  builtInGroups: Group[];
  sangatPaathToday: number;
  openReports: number;
}

async function dashboard(): Promise<void> {
  html('<p class="muted">Counting…</p>');
  const d = await api<Dashboard>('GET', '/dashboard');
  const max = Math.max(1, ...d.newProfilesPerDay.map((p) => p.count));
  html(`
    <div class="row" style="justify-content:space-between"><h2>Today, ${esc(d.day)} (IST)</h2><button id="refresh" class="quiet">Refresh</button></div>
    <div class="figs">
      ${fig(d.openedToday, 'Opened the app today')}
      ${fig(d.totalProfiles, 'Total profiles')}
      ${fig(d.activeCustomGroups, 'Active custom groups')}
      ${fig(d.sangatPaathToday, 'Sangat paath today')}
      ${fig(d.openReports, 'Open reports')}
    </div>
    <div class="card"><h3>New profiles per day, last 30 days</h3>
      <div class="bars">${d.newProfilesPerDay.map((p) => `<div title="${esc(p.day)}: ${p.count}" style="height:${(p.count / max) * 100}%"></div>`).join('')}</div>
    </div>
    <div class="card" id="count-base"><p class="muted">Reading the count base…</p></div>
    <div class="card"><h3>Built-in groups</h3>${groupTable(d.builtInGroups)}</div>`);
  document.getElementById('refresh')!.onclick = () => dashboard().catch(fail);
  await countBaseCard();
}

// 4.1a The count base (owner, 2026-12-08): added to every live group's
// "listening" and to the Simran tab's "here today" on the phones.
interface CountBase {
  liveBase: number;
  base: number;
  stored: boolean;
  updatedAt: string | null;
  updatedBy: string | null;
}

async function countBaseCard(): Promise<void> {
  const box = document.getElementById('count-base');
  if (!box) return;
  const c = await api<CountBase>('GET', '/count-base');
  box.innerHTML = `
    <h3>Count base</h3>
    <p class="muted">Added to the real counts the phones show. Phones show the new numbers within about two minutes.</p>
    <div class="row">
      <label><span>Live groups' “listening” and Simran's “here today”</span>
        <input id="cb-value" type="number" min="0" max="100000" step="1" value="${c.base}" style="width:8em"></label>
      <label><span>Simran's “live today”</span>
        <input id="cb-live" type="number" min="0" max="100000" step="1" value="${c.liveBase ?? 0}" style="width:8em"></label>
      <button id="cb-save">Save</button>
      <span id="cb-note" class="muted">${c.stored ? `Set${c.updatedAt ? ` ${esc(new Date(c.updatedAt).toLocaleString('en-IN'))}` : ''}${c.updatedBy ? ` by ${esc(c.updatedBy)}` : ''}` : 'Not set yet: the defaults are used'}</span>
    </div>`;
  document.getElementById('cb-save')!.onclick = async () => {
    const input = document.getElementById('cb-value') as HTMLInputElement;
    const base = Number(input.value);
    const liveBase = Number((document.getElementById('cb-live') as HTMLInputElement).value);
    const note = document.getElementById('cb-note')!;
    try {
      await api('PUT', '/count-base', { base, liveBase });
      note.textContent = `Saved: ${base.toLocaleString('en-IN')} and ${liveBase.toLocaleString('en-IN')}`;
    } catch (e) {
      fail(e);
    }
  };
}

const fig = (n: number, label: string) => `<div class="card fig"><b>${n.toLocaleString('en-IN')}</b><span>${esc(label)}</span></div>`;

function goalText(g: Group): string {
  const c = g.currentGoal;
  if (!c) return '<span class="muted">No goal running</span>';
  const what = c.type === 'SIMRAN' ? 'minutes of Naam Simran' : esc(banis.find((b) => b.id === c.baniId)?.nameEn ?? c.baniId);
  return `${c.total.toLocaleString('en-IN')} of ${c.target.toLocaleString('en-IN')} ${what} · ${c.pct}% · ${esc(c.startDay)} → ${esc(c.endDay)}`;
}

function groupTable(groups: Group[], actions = false): string {
  if (groups.length === 0) return '<p class="muted">None yet.</p>';
  return `<table><tr><th>Name</th><th>Status</th><th>Members</th><th>Current goal</th>${actions ? '<th></th>' : ''}</tr>
    ${groups
      .map(
        (g) => `<tr><td>${esc(g.names?.en ?? g.name)}</td><td>${esc(g.status)}</td><td>${g.memberCount}</td><td>${goalText(g)}</td>
        ${actions ? `<td><a href="#/groups/${esc(g.groupId)}">Open</a></td>` : ''}</tr>`,
      )
      .join('')}</table>`;
}

// ----------------------------------------------------------- built-in groups

let banis: Bani[] = [];

async function loadBanis(): Promise<Bani[]> {
  if (banis.length === 0) banis = (await api<{ banis: Bani[] }>('GET', '/banis')).banis;
  return banis;
}

/** The value of the Bani list that means a Naam Simran goal, counted in minutes (08-sangat SG-1). */
const SIMRAN = 'SIMRAN';

function templateForm(t: Template | null, names: Group['names']): string {
  const opts = [
    ...banis.map((b) => `<option value="${esc(b.id)}" ${t?.type === 'BANI' && t.baniId === b.id ? 'selected' : ''}>${esc(b.nameEn)}</option>`),
    `<option value="${SIMRAN}" ${t?.type === 'SIMRAN' ? 'selected' : ''}>Naam Simran</option>`,
  ].join('');
  return `
    <div class="row">
      <label><span>Name (English)</span><input id="en" maxlength="64" value="${esc(names?.en)}"></label>
      <label><span>Name (Punjabi)</span><input id="pa" maxlength="64" value="${esc(names?.pa)}"></label>
      <label><span>Name (Hindi)</span><input id="hi" maxlength="64" value="${esc(names?.hi)}"></label>
    </div>
    <div class="row">
      <label><span>Bani</span><select id="bani">${opts}</select></label>
      <label><span>Target (1–1,000,000): paath, or minutes for Naam Simran</span><input id="target" type="number" min="1" max="1000000" value="${t?.target ?? 1000}"></label>
      <label><span>Length in days (1–365)</span><input id="length" type="number" min="1" max="365" value="${t?.lengthDays ?? 30}"></label>
    </div>`;
}

function readForm(): { names: { en: string; pa: string; hi: string }; goalTemplate: Template } {
  const v = (id: string) => (document.getElementById(id) as HTMLInputElement).value.trim();
  const simran = v('bani') === SIMRAN;
  return {
    names: { en: v('en'), pa: v('pa'), hi: v('hi') },
    goalTemplate: {
      type: simran ? 'SIMRAN' : 'BANI',
      baniId: simran ? null : v('bani'),
      simranMinutes: null,
      target: Number(v('target')),
      lengthDays: Number(v('length')),
    },
  };
}

async function groups(): Promise<void> {
  html('<p class="muted">Loading…</p>');
  await loadBanis();
  const [list, custom] = await Promise.all([
    api<{ groups: Group[] }>('GET', '/groups?kind=BUILT_IN').then((r) => r.groups),
    api<{ groups: Group[]; next: string | null }>('GET', '/groups?kind=CUSTOM'),
  ]);
  html(`<h2>Built-in groups</h2><div class="card">${groupTable(list, true)}</div>
    <div class="card"><h3>Create a built-in group</h3>${templateForm(null, null)}<button id="create">Create</button>
    <p class="muted">Creating does not start it: open it and press Start.</p></div>
    <h2>Custom groups</h2><div class="card" id="custom">${groupTable(custom.groups, true)}</div>`);
  document.getElementById('create')!.onclick = async () => {
    try {
      const r = await api<{ group: Group }>('POST', '/groups/built-in', readForm());
      location.hash = `#/groups/${r.group.groupId}`;
    } catch (e) {
      fail(e);
    }
  };
  // Custom groups, 50 a page, by id.
  let next = custom.next;
  const box = document.getElementById('custom')!;
  const more = () => {
    box.querySelector('#more-custom')?.remove();
    if (!next) return;
    const b = document.createElement('button');
    b.id = 'more-custom';
    b.className = 'quiet';
    b.textContent = 'Show more';
    b.onclick = async () => {
      try {
        const r = await api<{ groups: Group[]; next: string | null }>('GET', `/groups?kind=CUSTOM&cursor=${encodeURIComponent(next!)}`);
        next = r.next;
        const rows = document.createElement('tbody');
        rows.innerHTML = groupTable(r.groups, true).replace(/^<table>|<\/table>$/g, '').replace(/<tr><th>.*?<\/tr>/s, '');
        box.querySelector('table')?.append(...Array.from(rows.children));
        more();
      } catch (e) {
        fail(e);
      }
    };
    box.append(b);
  };
  more();
}

/** 11-admin 4.3a (owner, 2026-12-05): a group's members, Remove on each, and Add a person. */
interface AdminMember {
  memberKey: string;
  profileId: string | null;
  name: string | null;
  role: 'CREATOR' | 'MEMBER';
  status: 'ACTIVE' | 'LEFT' | 'REMOVED';
  joinedDay: string | null;
  contribution: number;
  contributionGoalId: string | null;
}

interface FoundPerson {
  profileId: string;
  name: string;
  city: string;
  email: string | null;
}

function membersCard(g: Group): string {
  const canAdd = g.status === 'ACTIVE';
  return `<div class="card"><h3>Members</h3>
    ${
      canAdd
        ? `<div class="row"><label style="flex:1"><span>Add a person: type a name or an email</span><input id="find" placeholder="Simran Kaur or name@example.com"></label><button id="search" class="quiet">Search</button></div>
           <div id="found"></div>`
        : `<p class="muted">People can be added only while the group is active.</p>`
    }
    <div id="members"><p class="muted">Loading…</p></div></div>`;
}

async function wireMembers(g: Group, reload: () => void): Promise<void> {
  const id = g.groupId;
  const box = document.getElementById('members')!;
  const rows: AdminMember[] = [];
  let next: string | null = null;
  const draw = () => {
    const goalId = g.currentGoal?.goalId ?? null;
    box.innerHTML = rows.length === 0
      ? '<p class="muted">No members.</p>'
      : `<table><tr><th>Name</th><th>Role</th><th>Status</th><th>Joined</th><th>This goal</th><th></th></tr>${rows
          .map((m) => {
            const name = m.name ? esc(m.name) : '<span class="muted">Sangat member (no profile)</span>';
            const mine = goalId !== null && m.contributionGoalId === goalId ? m.contribution : 0;
            const remove = m.status === 'ACTIVE' && m.role !== 'CREATOR'
              ? `<button class="danger" data-remove-member="${esc(m.memberKey)}" data-name="${esc(m.name ?? 'Sangat member')}">Remove</button>`
              : '';
            return `<tr><td>${name}</td><td>${m.role === 'CREATOR' ? 'Creator' : 'Member'}</td><td>${esc(m.status.toLowerCase())}</td><td>${esc(m.joinedDay ?? '')}</td><td>${mine.toLocaleString('en-IN')}</td><td>${remove}</td></tr>`;
          })
          .join('')}</table>${next ? '<button id="more-members" class="quiet">Show more</button>' : ''}`;
    box.querySelectorAll<HTMLButtonElement>('[data-remove-member]').forEach((b) => {
      b.onclick = async () => {
        if (!confirm(`Remove ${b.dataset.name} from this group?\n\nWhat they have read stays in the group's totals.`)) return;
        try {
          await api('DELETE', `/groups/${encodeURIComponent(id)}/members/${encodeURIComponent(b.dataset.removeMember!)}`);
          reload();
        } catch (e) {
          fail(e);
        }
      };
    });
    const more = document.getElementById('more-members');
    if (more) more.onclick = () => void page().catch(fail);
  };
  const page = async () => {
    const r = await api<{ members: AdminMember[]; next: string | null }>(
      'GET',
      `/groups/${encodeURIComponent(id)}/members${next ? `?after=${encodeURIComponent(next)}` : ''}`,
    );
    rows.push(...r.members);
    next = r.next;
    draw();
  };
  await page();

  const find = document.getElementById('find') as HTMLInputElement | null;
  if (!find) return;
  const found = document.getElementById('found')!;
  const search = async () => {
    const q = find.value.trim();
    if (q.length < 2) {
      found.innerHTML = '<p class="muted">Type at least two letters.</p>';
      return;
    }
    found.innerHTML = '<p class="muted">Searching…</p>';
    const people = (await api<{ people: FoundPerson[] }>('GET', `/people/search?q=${encodeURIComponent(q)}`)).people;
    const inGroup = new Set(rows.filter((m) => m.status === 'ACTIVE' && m.profileId).map((m) => m.profileId));
    found.innerHTML = people.length === 0
      ? '<p class="muted">Nobody with a profile matches. A person needs a profile to be added; add one on the People page.</p>'
      : `<table>${people
          .map(
            (p) => `<tr><td>${esc(p.name)}</td><td>${esc(p.city)}</td><td>${esc(p.email ?? '—')}</td>
            <td>${inGroup.has(p.profileId) ? '<span class="muted">In the group</span>' : `<button data-add="${esc(p.profileId)}">Add</button>`}</td></tr>`,
          )
          .join('')}</table>`;
    found.querySelectorAll<HTMLButtonElement>('[data-add]').forEach((b) => {
      b.onclick = async () => {
        b.disabled = true;
        try {
          await api('POST', `/groups/${encodeURIComponent(id)}/members`, { profileId: b.dataset.add });
          reload();
        } catch (e) {
          b.disabled = false;
          fail(e);
        }
      };
    });
  };
  document.getElementById('search')!.onclick = () => void search().catch(fail);
  find.onkeydown = (e) => {
    if (e.key === 'Enter') void search().catch(fail);
  };
}

async function group(id: string): Promise<void> {
  html('<p class="muted">Loading…</p>');
  await loadBanis();
  const g = (await api<{ group: Group }>('GET', `/groups/${encodeURIComponent(id)}`)).group;
  const history = (await api<{ goals: Record<string, unknown>[] }>('GET', `/groups/${encodeURIComponent(id)}/history`)).goals;
  const builtIn = g.kind === 'BUILT_IN';
  html(`
    <p><a href="#/groups">← Back</a></p>
    <h2>${esc(g.names?.en ?? g.name)}</h2>
    <div class="card">
      <p>${esc(g.kind)} · ${esc(g.status)} · ${g.memberCount} members${g.creatorKey ? ` · creator ${esc(g.creatorKey)}` : ''}</p>
      <p>${goalText(g)}</p>
      <div class="row">
        ${builtIn && !g.currentGoal ? '<button id="start">Start</button>' : ''}
        ${g.status === 'DISABLED' ? '<button id="enable" class="quiet">Enable</button>' : '<button id="disable" class="quiet">Disable</button>'}
        <button id="delete" class="danger">Delete…</button>
      </div>
    </div>
    ${
      builtIn
        ? `<div class="card"><h3>Edit names and the goal template</h3>${templateForm(g.goalTemplate, g.names)}
           <button id="save">Save</button><p class="muted">Saving changes the running goal's target and length at once. A new bani starts with the next goal.</p></div>`
        : ''
    }
    <div class="card"><h3>History</h3>${
      history.length === 0
        ? '<p class="muted">No past goals.</p>'
        : `<table><tr><th>Dates</th><th>Total</th><th>Target</th><th>Status</th><th>Members</th></tr>${history
            .map((h) => `<tr><td>${esc(h.startDay)} → ${esc(h.endDay)}</td><td>${esc(h.total)}</td><td>${esc(h.target)}</td><td>${esc(h.status)}</td><td>${esc(h.memberCount ?? '')}</td></tr>`)
            .join('')}</table>`
    }</div>
    ${membersCard(g)}`);
  void wireMembers(g, () => void group(id).catch(fail)).catch(fail);
  const on = (bid: string, fn: () => Promise<unknown>) => {
    const b = document.getElementById(bid);
    if (b) b.onclick = () => fn().then(() => group(id)).catch(fail);
  };
  on('start', () => api('POST', `/groups/${id}/start`));
  on('enable', () => api('PATCH', `/groups/${id}`, { status: 'ACTIVE' }));
  on('disable', () => api('PATCH', `/groups/${id}`, { status: 'DISABLED' }));
  on('save', () => api('PATCH', `/groups/${id}`, readForm()));
  const del = document.getElementById('delete')!;
  del.onclick = async () => {
    const name = g.names?.en ?? g.name ?? '';
    const people = g.memberCount > 1 ? ` Its ${g.memberCount} members lose it.` : '';
    const typed = prompt(`Type the group's name to delete it and everything in it.${people}\n${name}`);
    if (typed === null) return;
    try {
      await api('DELETE', `/groups/${id}`, { confirmName: typed });
      location.hash = '#/groups';
    } catch (e) {
      fail(e);
    }
  };
}

// ------------------------------------------------------------------ reports

interface Report {
  reportId: string;
  groupId: string;
  groupName: string | null;
  groupKind: string | null;
  groupStatus: string | null;
  reportsForGroup: number;
  reason: string;
  note: string | null;
  status: string;
  createdAt: string | null;
}

async function reports(): Promise<void> {
  html('<p class="muted">Loading…</p>');
  const list = (await api<{ reports: Report[] }>('GET', '/reports')).reports;
  html(`<h2>Reports</h2><div class="card">${
    list.length === 0
      ? '<p class="muted">No reports.</p>'
      : `<table><tr><th>Group</th><th>Reason</th><th>Reports</th><th>When</th><th>Status</th><th></th></tr>${list
          .map(
            (r) => `<tr><td><a href="#/groups/${esc(r.groupId)}">${esc(r.groupName ?? r.groupId)}</a><br><span class="muted">${esc(r.groupKind)} · ${esc(r.groupStatus)} · ${esc(r.groupId)}</span></td>
            <td>${esc(r.reason)}${r.note ? `<br><span class="muted">${esc(r.note)}</span>` : ''}</td><td>${r.reportsForGroup}</td>
            <td>${esc(r.createdAt?.slice(0, 16).replace('T', ' '))}</td><td>${esc(r.status)}</td>
            <td>${r.status === 'OPEN' ? `<button class="quiet" data-dismiss="${esc(r.reportId)}">Dismiss</button>` : ''}</td></tr>`,
          )
          .join('')}</table>`
  }</div>`);
  app.querySelectorAll<HTMLButtonElement>('[data-dismiss]').forEach((b) => {
    b.onclick = () => api('PATCH', `/reports/${b.dataset.dismiss}`, { status: 'DISMISSED' }).then(reports).catch(fail);
  });
}

// ------------------------------------------------------------------- people

interface Person {
  profileId: string;
  name: string;
  cityId: string;
  /** The city in words: the typed name, else the list's (01-accounts §5.2). */
  city?: string;
  email: string | null;
  emailVerified: boolean;
  phone: string | null;
  createdAt: string | null;
  lastSeenDay: string | null;
  addedByAdmin?: boolean;
  groups: string[];
}

/** "new_delhi" -> "New Delhi": the app's city ids are its English names. */
const cityLabel = (id: string) => id.replace(/_/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase());

function personRow(p: Person): string {
  const email = p.email
    ? `${esc(p.email)} ${p.emailVerified ? '<span title="Confirmed">✓</span>' : '<span class="muted">(not confirmed)</span>'}`
    : '<span class="muted">—</span>';
  const added = p.addedByAdmin ? ' <span class="muted" title="Added on this website">· added here</span>' : '';
  return `<tr><td>${esc(p.name)}${added}</td><td>${esc(p.city ?? cityLabel(p.cityId))}</td><td>${email}</td><td>${esc(p.phone ?? '—')}</td>
    <td>${esc((p.createdAt ?? '').slice(0, 10))}</td><td>${esc(p.lastSeenDay ?? '—')}</td><td>${p.groups.map(esc).join(', ') || '<span class="muted">—</span>'}</td>
    <td><button class="danger" data-delete="${esc(p.profileId)}" data-name="${esc(p.name)}">Delete</button></td></tr>`;
}

/** 4.4 (owner, 2026-12-02): delete a person and everything held about them,
 *  after a confirmation that names them. True when it was deleted. */
async function deletePerson(profileId: string, name: string): Promise<boolean> {
  if (!confirm(`Delete ${name} and everything Hazri holds about them: profile, backups, groups, quiz scores, feedback?\n\nThis cannot be undone. Their diary on their own phone is not touched.`)) return false;
  try {
    const r = await api<{ removed: Record<string, number> }>('DELETE', `/people/${encodeURIComponent(profileId)}`);
    const what = Object.entries(r.removed).map(([k, n]) => `${k} ${n}`).join(', ');
    alert(`${name} was deleted.\n\nRemoved: ${what}`);
    return true;
  } catch (e) {
    fail(e);
    return false;
  }
}

/** Everyone who made a profile, newest first, 50 at a time (owner, 2026-11-19). */
async function everyone(): Promise<void> {
  const out = document.getElementById('everyone')!;
  let after: string | null = null;
  let shown = 0;
  const load = async () => {
    const page: { total: number; people: Person[]; next: string | null } = await api(
      'GET',
      `/people/all${after ? `?after=${encodeURIComponent(after)}` : ''}`,
    );
    shown += page.people.length;
    document.getElementById('count')!.textContent = `${shown.toLocaleString('en-IN')} of ${page.total.toLocaleString('en-IN')}`;
    document.getElementById('rows')!.insertAdjacentHTML('beforeend', page.people.map(personRow).join(''));
    after = page.next;
    const more = document.getElementById('more') as HTMLButtonElement;
    more.hidden = after === null;
  };
  out.innerHTML = `<div class="row" style="justify-content:space-between"><h3>Everyone registered</h3><span id="count" class="muted"></span></div>
    <table><thead><tr><th>Name</th><th>City</th><th>Email</th><th>Phone</th><th>Joined</th><th>Last opened</th><th>Groups</th><th></th></tr></thead><tbody id="rows"></tbody></table>
    <button id="more" class="quiet" hidden>Load 50 more</button>`;
  document.getElementById('more')!.onclick = () => load().catch(fail);
  document.getElementById('rows')!.onclick = async (e) => {
    const b = (e.target as HTMLElement).closest('button[data-delete]') as HTMLButtonElement | null;
    if (!b) return;
    b.disabled = true;
    if (await deletePerson(b.dataset.delete!, b.dataset.name ?? '')) {
      b.closest('tr')!.remove();
      shown -= 1;
    } else {
      b.disabled = false;
    }
  };
  await load();
}

/** 4.4a (owner, 2026-12-03): add a person. Name and city are required,
 *  email and phone optional; nothing is sent to them. The city is any of the
 *  app's (the 92 and every city of 15,000 people or more, searched as you
 *  type), or one typed by hand and placed at a time zone (01-accounts §5.2). */
async function addPersonForm(onAdded: () => void): Promise<void> {
  const out = document.getElementById('addperson')!;
  const { zones } = await api<{ zones: { id: string; country: string }[] }>('GET', '/cities');
  const zoneOptions = zones
    .map((z) => z.id.slice(3))
    .sort()
    .map((z) => `<option value="tz:${esc(z)}"${z === 'Asia/Kolkata' ? ' selected' : ''}>${esc(z)}</option>`)
    .join('');
  out.innerHTML = `<h3>Add a person</h3>
    <p class="muted">Name and city are required. Nothing is sent to them. With an email, they can bring this profile onto their phone later by setting Hazri up with the same email.</p>
    <div class="row" style="flex-wrap:wrap;align-items:flex-start">
      <label><span>Name *</span><input id="ap-name" size="24" maxlength="60"><small class="error" id="ap-name-err"></small></label>
      <label id="ap-listed"><span>City *</span><input id="ap-city" list="ap-city-list" size="28" placeholder="Type to search any city" autocomplete="off"><datalist id="ap-city-list"></datalist><small class="error" id="ap-cityId-err"></small></label>
      <label id="ap-typed-name" hidden><span>City's name *</span><input id="ap-cityName" size="22" maxlength="60"><small class="error" id="ap-cityName-err"></small></label>
      <label id="ap-typed-zone" hidden><span>Time zone (where it shows on the globe)</span><select id="ap-zone">${zoneOptions}</select></label>
      <label><span>Email</span><input id="ap-email" type="email" size="26"><small class="error" id="ap-email-err"></small></label>
      <label><span>Phone</span><input id="ap-phone" type="tel" size="16"></label>
      <button id="ap-add" style="align-self:flex-end">Add person</button>
    </div>
    <label class="small"><input type="checkbox" id="ap-typed"> The city is not in the list: type its name</label>`;
  const val = (id: string) => (document.getElementById(id) as HTMLInputElement).value.trim();
  // What the search showed, label -> id, so the chosen text names one city.
  const shown = new Map<string, string>();
  const labelOf = (c: { name: string; country: string }) => `${c.name}, ${c.country}`;
  let seq = 0;
  const cityInput = document.getElementById('ap-city') as HTMLInputElement;
  cityInput.oninput = async () => {
    const q = cityInput.value.trim();
    if (shown.has(q)) return;
    const mine = ++seq;
    const { cities } = await api<{ cities: { id: string; country: string; name: string }[] }>('GET', `/cities?q=${encodeURIComponent(q)}`);
    if (mine !== seq) return;
    shown.clear();
    for (const c of cities) shown.set(labelOf(c), c.id);
    document.getElementById('ap-city-list')!.innerHTML = [...shown.keys()].map((k) => `<option value="${esc(k)}"></option>`).join('');
  };
  const typedBox = document.getElementById('ap-typed') as HTMLInputElement;
  typedBox.onchange = () => {
    document.getElementById('ap-listed')!.hidden = typedBox.checked;
    document.getElementById('ap-typed-name')!.hidden = !typedBox.checked;
    document.getElementById('ap-typed-zone')!.hidden = !typedBox.checked;
  };
  const btn = document.getElementById('ap-add') as HTMLButtonElement;
  btn.onclick = async () => {
    for (const f of ['name', 'cityId', 'cityName', 'email']) document.getElementById(`ap-${f}-err`)!.textContent = '';
    const typed = typedBox.checked;
    const body = {
      name: val('ap-name'),
      cityId: typed ? val('ap-zone') : shown.get(val('ap-city')) ?? '',
      cityName: typed ? val('ap-cityName') : undefined,
      email: val('ap-email'),
      phone: val('ap-phone'),
    };
    const missing: Record<string, string> = {};
    if (!body.name) missing.name = 'Enter a name';
    if (typed && !body.cityName) missing.cityName = "Type the city's name";
    if (!typed && !body.cityId) missing.cityId = 'Choose a city from the list';
    if (Object.keys(missing).length) {
      for (const [k, m] of Object.entries(missing)) document.getElementById(`ap-${k}-err`)!.textContent = m;
      return;
    }
    btn.disabled = true;
    try {
      await api('POST', '/people', body);
      alert(`${body.name} was added.`);
      for (const id of ['ap-name', 'ap-email', 'ap-phone', 'ap-city', 'ap-cityName']) (document.getElementById(id) as HTMLInputElement).value = '';
      onAdded();
    } catch (e) {
      if (e instanceof ApiError && e.code === 'EMAIL_EXISTS') {
        document.getElementById('ap-email-err')!.textContent = 'Somebody already has a profile with this email';
      } else if (e instanceof ApiError && Object.keys(e.fields).length) {
        for (const [k, m] of Object.entries(e.fields)) {
          const el = document.getElementById(`ap-${k}-err`);
          if (el) el.textContent = String(m);
        }
      } else {
        fail(e);
      }
    } finally {
      btn.disabled = false;
    }
  };
}

/** 4.4b (owner, 2026-12-03): every city typed by hand, as typed, with how
 *  many people name it, so one typed often can be added to the list. */
async function typedCities(): Promise<void> {
  const out = document.getElementById('typedcities')!;
  const { cities } = await api<{ cities: { name: string; zone: string; country: string; people: number }[] }>('GET', '/people/typed-cities');
  out.innerHTML = `<h3>Typed cities</h3>
    <p class="muted">Cities people typed because the list did not have them. Each shows on the globe at its time zone's point.</p>
    ${cities.length === 0
      ? '<p class="muted">None yet.</p>'
      : `<table><thead><tr><th>City</th><th>Country</th><th>Time zone</th><th>People</th></tr></thead><tbody>${cities
          .map((c) => `<tr><td>${esc(c.name)}</td><td>${esc(c.country)}</td><td>${esc(c.zone)}</td><td>${c.people}</td></tr>`)
          .join('')}</tbody></table>`}`;
}

async function people(): Promise<void> {
  html(`<h2>People</h2><div class="card"><div class="row"><label><span>Email</span><input id="email" type="email" size="32"></label><button id="find">Look up</button></div><div id="person"></div></div>
    <div class="card" id="addperson"><p class="muted">Loading…</p></div>
    <div class="card" id="everyone"><p class="muted">Loading…</p></div>
    <div class="card" id="typedcities"><p class="muted">Loading…</p></div>`);
  void everyone().catch(fail);
  void typedCities().catch(fail);
  void addPersonForm(() => void everyone().catch(fail)).catch(fail);
  document.getElementById('find')!.onclick = async () => {
    const email = (document.getElementById('email') as HTMLInputElement).value.trim();
    const out = document.getElementById('person')!;
    try {
      const p = (await api<{ person: Record<string, unknown> }>('GET', `/people?email=${encodeURIComponent(email)}`)).person;
      out.innerHTML = `<table>${['name', 'email', 'city', 'emailVerified', 'createdAt', 'lastSeenDay', 'activeCustomGroups', 'groupLimit']
        .map((k) => `<tr><th>${k}</th><td>${esc(p[k])}</td></tr>`)
        .join('')}</table>
        <div class="row"><label><span>Set group limit (5–100)</span><input id="limit" type="number" min="5" max="100" value="${esc(p.groupLimit)}"></label><button id="setlimit">Set</button>
        <button id="deleteperson" class="danger" style="margin-left:auto">Delete this person</button></div>`;
      document.getElementById('deleteperson')!.onclick = async () => {
        if (await deletePerson(String(p.profileId), String(p.name ?? ''))) {
          out.innerHTML = '<p class="muted">Deleted.</p>';
          void everyone().catch(fail);
        }
      };
      document.getElementById('setlimit')!.onclick = async () => {
        const limit = Number((document.getElementById('limit') as HTMLInputElement).value);
        try {
          await api('PUT', `/people/${encodeURIComponent(String(p.profileId))}/group-limit`, { limit });
          document.getElementById('find')!.click();
        } catch (e) {
          fail(e);
        }
      };
    } catch (e) {
      out.innerHTML = '';
      fail(e);
    }
  };
}

// ----------------------------------------------------------------- feedback

/** 11-admin.md 4.6, 20-feedback.md FB9 (owner, 2026-12-02): every message
 *  sent from the app, newest first; no status. The kind filter and the
 *  search run on what is loaded, 100 at a time. */
interface FeedbackMessage {
  id: string;
  kind: 'idea' | 'problem' | 'message' | null;
  message: string;
  contact: string | null;
  name: string | null;
  cityId: string | null;
  appVersion: string | null;
  device: string | null;
  language: string | null;
  createdAt: string | null;
}

const KIND_LABEL: Record<string, string> = { idea: 'An idea', problem: 'Not working', message: 'A message' };

function feedbackRow(m: FeedbackMessage): string {
  const sentAt = m.createdAt ? new Date(m.createdAt).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }) : '—';
  const from = m.name
    ? `<b>${esc(m.name)}</b><div class="small muted">${esc(cityLabel(m.cityId ?? ''))}</div>`
    : '<span class="muted">No profile</span>';
  const meta = [m.appVersion, m.device, m.language].filter(Boolean).map(esc).join(' · ');
  return `<tr><td class="small" style="white-space:nowrap">${esc(sentAt)}</td><td>${from}</td>
    <td class="small">${m.contact ? esc(m.contact) : '<span class="muted">—</span>'}</td>
    <td><span class="pill">${esc(KIND_LABEL[m.kind ?? ''] ?? m.kind ?? '')}</span><div style="margin-top:4px;white-space:pre-wrap">${esc(m.message)}</div>
    ${meta ? `<div class="small muted" style="margin-top:4px">${meta}</div>` : ''}</td></tr>`;
}

async function feedback(): Promise<void> {
  html(`<h2>Feedback</h2><p class="muted">Messages sent from the app's Send feedback screen, newest first. Name and city come from the sender's profile.</p>
    <div class="row" style="justify-content:space-between;align-items:center;margin:12px 0"><span id="count" class="muted">Loading…</span>
      <div class="row" style="align-items:center"><select id="kind"><option value="">Every kind</option><option value="idea">An idea</option><option value="problem">Not working</option><option value="message">A message</option></select>
      <input id="q" placeholder="Search messages" size="24"></div></div>
    <div class="card"><table><thead><tr><th>Sent</th><th>From</th><th>Email or phone</th><th>Message</th></tr></thead><tbody id="rows"></tbody></table>
    <button id="more" class="quiet" hidden>Load 100 more</button></div>`);
  const all: FeedbackMessage[] = [];
  let total = 0;
  let after: string | null = null;
  const show = () => {
    const kind = (document.getElementById('kind') as HTMLSelectElement).value;
    const q = (document.getElementById('q') as HTMLInputElement).value.trim().toLowerCase();
    const list = all.filter(
      (m) =>
        (!kind || m.kind === kind) &&
        (!q || [m.message, m.name, m.contact, cityLabel(m.cityId ?? ''), m.device].some((v) => (v ?? '').toLowerCase().includes(q))),
    );
    document.getElementById('rows')!.innerHTML = list.length
      ? list.map(feedbackRow).join('')
      : `<tr><td colspan="4" class="muted">${all.length ? 'No message matches.' : 'No messages yet.'}</td></tr>`;
    const loaded = all.length < total ? ` (${all.length.toLocaleString('en-IN')} loaded)` : '';
    document.getElementById('count')!.textContent =
      `${total.toLocaleString('en-IN')} ${total === 1 ? 'message' : 'messages'}${loaded}${list.length !== all.length ? ` · ${list.length} shown` : ''}`;
  };
  const load = async () => {
    const page = await api<{ total: number; messages: FeedbackMessage[]; next: string | null }>(
      'GET',
      `/feedback${after ? `?after=${encodeURIComponent(after)}` : ''}`,
    );
    all.push(...page.messages);
    total = page.total;
    after = page.next;
    (document.getElementById('more') as HTMLButtonElement).hidden = after === null;
    show();
  };
  document.getElementById('kind')!.onchange = show;
  document.getElementById('q')!.oninput = show;
  document.getElementById('more')!.onclick = () => load().catch(fail);
  await load();
}

// ------------------------------------------------------------ announcements

/** 02-notifications AN1-AN8 (owner, 2026-11-19): a message to every profile. */
const LANGS = [
  ['pa', 'Punjabi'],
  ['hi', 'Hindi'],
  ['en', 'English'],
] as const;
type Lang = (typeof LANGS)[number][0];
type Texts = Record<Lang, string>;
const MAX = { title: 65, body: 180, message: 5000 } as const;

interface Announcement {
  id: string;
  title: Texts;
  body: Texts;
  message: Texts;
  createdAt: string;
  sent: number;
  failed: number;
  optedOut: number;
  opened: number;
  byLang: Record<Lang, number>;
  testTo: string | null;
}

/** The app's formatting (AnnouncementText): **bold**, *italic*, [text](https://...), "- " bullets. */
function inline(s: string): string {
  return esc(s)
    .replace(/\[([^\]]+)\]\((https?:\/\/[^)\s]+)\)/g, (_m, t, u) => `<a href="${u}" target="_blank" rel="noopener">${t}</a>`)
    .replace(/\*\*([^*]+)\*\*/g, '<b>$1</b>')
    .replace(/\*([^*]+)\*/g, '<i>$1</i>');
}

function formatted(text: string): string {
  return text
    .split(/\n\s*\n/)
    .filter((p) => p.trim())
    .map((p) => {
      const lines = p.split('\n');
      if (lines.every((l) => /^\s*- /.test(l))) return `<ul>${lines.map((l) => `<li>${inline(l.replace(/^\s*- /, ''))}</li>`).join('')}</ul>`;
      return `<p>${lines.map(inline).join('<br>')}</p>`;
    })
    .join('');
}

const firstOf = (t: Texts) => t.en || t.pa || t.hi;

async function announcements(): Promise<void> {
  const draft: Record<'title' | 'body' | 'message', Texts> = {
    title: { pa: '', hi: '', en: '' },
    body: { pa: '', hi: '', en: '' },
    message: { pa: '', hi: '', en: '' },
  };
  let lang: Lang = 'pa';
  html(`<h2>Announcements</h2>
    <div class="card">
      <p class="muted" style="margin-top:0">Sent at once to everyone with a profile who has Announcements on, each in their app's language.
        A language left empty gets the English, or whichever one is written.</p>
      <div id="audience" class="muted">Counting who it reaches…</div>
      <div class="tabs" id="tabs">${LANGS.map(([k, n]) => `<button data-lang="${k}" class="tab">${n}</button>`).join('')}</div>
      <div class="editor">
        <div>
          <label><span>Title <em id="c-title"></em></span><input id="f-title" maxlength="${MAX.title}" style="width:100%"></label>
          <label><span>Notification text — what shows in the notification <em id="c-body"></em></span>
            <textarea id="f-body" rows="3" maxlength="${MAX.body}"></textarea></label>
          <label><span>Full message — opens in the app when tapped (optional) <em id="c-message"></em></span></label>
          <div class="toolbar">
            <button type="button" class="quiet" data-fmt="bold" title="Bold"><b>B</b></button>
            <button type="button" class="quiet" data-fmt="italic" title="Italic"><i>I</i></button>
            <button type="button" class="quiet" data-fmt="bullet" title="Bullet list">• List</button>
            <button type="button" class="quiet" data-fmt="link" title="Link">Link</button>
          </div>
          <textarea id="f-message" rows="12" maxlength="${MAX.message}"></textarea>
          <p class="muted small">A blank line starts a new paragraph. Lines starting "- " are a list.</p>
        </div>
        <div>
          <span class="muted small">Notification</span>
          <div class="notif"><div class="notif-app">Hazri · now</div><b id="p-title"></b><div id="p-body"></div></div>
          <span class="muted small">In the app</span>
          <div class="phone"><h3 id="p-mtitle"></h3><div id="p-message"></div></div>
        </div>
      </div>
      <div class="testbox">
        <b>Send a test first</b>
        <p class="muted small" style="margin:2px 0 8px">Only to the profile with this email, in the language of the open tab, even if its Announcements switch is off.
          The phone needs the new app, opened once with that profile.</p>
        <div class="row"><label style="margin:0"><span>Email of the profile</span><input id="testemail" type="email" size="30"></label>
          <button id="sendtest" class="quiet">Send test in <span id="testlang">Punjabi</span></button><span id="testnote" class="muted"></span></div>
      </div>
      <div class="row" style="margin-top:12px"><button id="send">Send to everyone</button><span id="sendnote" class="muted"></span></div>
    </div>
    <div class="card"><h3>Sent</h3><div id="history"><p class="muted">Loading…</p></div></div>`);

  const field = (k: 'title' | 'body' | 'message') => document.getElementById(`f-${k}`) as HTMLInputElement | HTMLTextAreaElement;
  let reach = 0;

  const preview = () => {
    for (const k of ['title', 'body', 'message'] as const) {
      const n = draft[k][lang].length;
      document.getElementById(`c-${k}`)!.textContent = `${n} / ${MAX[k]}`;
    }
    const pick = (t: Texts) => t[lang].trim() || t.en.trim() || t.pa.trim() || t.hi.trim();
    document.getElementById('p-title')!.textContent = pick(draft.title) || 'Title';
    document.getElementById('p-body')!.textContent = pick(draft.body) || 'Notification text';
    document.getElementById('p-mtitle')!.textContent = pick(draft.title) || 'Title';
    document.getElementById('p-message')!.innerHTML = formatted(pick(draft.message) || pick(draft.body));
    document.getElementById('testlang')!.textContent = LANGS.find(([k]) => k === lang)![1];
    LANGS.forEach(([k]) => {
      const b = document.querySelector(`[data-lang="${k}"]`)!;
      b.classList.toggle('on', k === lang);
      b.classList.toggle('filled', !!(draft.title[k] || draft.body[k]));
    });
  };

  const show = (l: Lang) => {
    lang = l;
    for (const k of ['title', 'body', 'message'] as const) field(k).value = draft[k][lang];
    preview();
  };
  for (const k of ['title', 'body', 'message'] as const) {
    field(k).addEventListener('input', () => {
      draft[k][lang] = field(k).value;
      preview();
    });
  }
  document.getElementById('tabs')!.onclick = (e) => {
    const l = (e.target as HTMLElement).closest('[data-lang]')?.getAttribute('data-lang') as Lang | undefined;
    if (l) show(l);
  };

  const ta = field('message') as HTMLTextAreaElement;
  document.querySelector('.toolbar')!.addEventListener('click', (e) => {
    const fmt = (e.target as HTMLElement).closest('[data-fmt]')?.getAttribute('data-fmt');
    if (!fmt) return;
    const [a, b] = [ta.selectionStart, ta.selectionEnd];
    const sel = ta.value.slice(a, b);
    let out: string;
    let caret: [number, number];
    if (fmt === 'bold' || fmt === 'italic') {
      const m = fmt === 'bold' ? '**' : '*';
      const t = sel || (fmt === 'bold' ? 'bold text' : 'italic text');
      out = `${m}${t}${m}`;
      caret = [a + m.length, a + m.length + t.length];
    } else if (fmt === 'bullet') {
      const lines = (sel || 'item').split('\n').map((l) => (l.startsWith('- ') ? l : `- ${l}`));
      const lead = a > 0 && ta.value[a - 1] !== '\n' ? '\n' : '';
      out = lead + lines.join('\n');
      caret = [a + out.length, a + out.length];
    } else {
      const url = prompt('Link address (https://…)', 'https://');
      if (!url || !/^https?:\/\/\S+$/.test(url)) return;
      const t = sel || 'link text';
      out = `[${t}](${url})`;
      caret = [a + 1, a + 1 + t.length];
    }
    ta.setRangeText(out, a, b, 'end');
    ta.setSelectionRange(caret[0], caret[1]);
    ta.focus();
    draft.message[lang] = ta.value;
    preview();
  });

  show('pa');

  const loadAudience = async () => {
    const a: { reach: number; optedOut: number; byLang: Record<Lang, number> } = await api('GET', '/announcements/audience');
    reach = a.reach;
    document.getElementById('audience')!.innerHTML = `Reaches <b>${a.reach.toLocaleString('en-IN')}</b> people now —
      Punjabi ${a.byLang.pa}, Hindi ${a.byLang.hi}, English ${a.byLang.en}. ${a.optedOut} have turned announcements off.`;
  };

  const loadHistory = async () => {
    const { announcements: list }: { announcements: Announcement[] } = await api('GET', '/announcements');
    const out = document.getElementById('history')!;
    if (!list.length) {
      out.innerHTML = '<p class="muted">Nothing sent yet.</p>';
      return;
    }
    out.innerHTML = `<table><thead><tr><th>Sent</th><th>Title</th><th>Delivered</th><th>Failed</th><th>Opened</th><th></th></tr></thead><tbody>${list
      .map(
        (a) => `<tr><td>${esc(new Date(a.createdAt).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }))}</td>
        <td>${a.testTo ? `<span class="pill">Test to ${esc(a.testTo)}</span> ` : ''}<b>${esc(firstOf(a.title))}</b><div class="muted small">${esc(firstOf(a.body))}</div></td>
        <td>${a.sent}</td><td>${a.failed}</td><td>${a.opened}${a.sent ? ` <span class="muted">(${Math.round((a.opened / a.sent) * 100)}%)</span>` : ''}</td>
        <td><button class="quiet" data-opens="${esc(a.id)}">Who opened</button></td></tr>
        <tr hidden id="opens-${esc(a.id)}"><td colspan="6"></td></tr>`,
      )
      .join('')}</tbody></table>`;
    out.querySelectorAll<HTMLButtonElement>('[data-opens]').forEach((btn) => {
      btn.onclick = async () => {
        const id = btn.dataset.opens!;
        const row = document.getElementById(`opens-${id}`)!;
        if (!row.hidden) return void (row.hidden = true);
        row.hidden = false;
        const cell = row.firstElementChild!;
        cell.innerHTML = '<span class="muted">Loading…</span>';
        try {
          const { opens }: { opens: { name: string; cityId: string | null; at: string }[] } = await api('GET', `/announcements/${encodeURIComponent(id)}/opens`);
          cell.innerHTML = opens.length
            ? `<table><thead><tr><th>Name</th><th>City</th><th>Opened</th></tr></thead><tbody>${opens
                .map((o) => `<tr><td>${esc(o.name)}</td><td>${esc(o.cityId ? cityLabel(o.cityId) : '—')}</td>
                  <td>${esc(new Date(o.at).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }))}</td></tr>`)
                .join('')}</tbody></table>`
            : '<span class="muted">Nobody has opened it yet.</span>';
        } catch (e) {
          cell.innerHTML = '';
          fail(e);
        }
      };
    });
  };

  const testEmail = document.getElementById('testemail') as HTMLInputElement;
  try {
    testEmail.value = localStorage.getItem('announceTestEmail') ?? '';
  } catch {
    /* no storage: type it each time */
  }
  document.getElementById('sendtest')!.onclick = async () => {
    const email = testEmail.value.trim();
    const pick = (t: Texts) => t[lang].trim() || t.en.trim() || t.pa.trim() || t.hi.trim();
    if (!email) return alert('Enter the email of the profile to send the test to.');
    if (!pick(draft.title) || !pick(draft.body)) return alert('Write a title and the notification text first.');
    try {
      localStorage.setItem('announceTestEmail', email);
    } catch {
      /* not kept */
    }
    const btn = document.getElementById('sendtest') as HTMLButtonElement;
    const note = document.getElementById('testnote')!;
    btn.disabled = true;
    note.textContent = 'Sending…';
    try {
      const { announcement: a }: { announcement: Announcement } = await api('POST', '/announcements', { ...draft, testEmail: email, testLang: lang });
      note.textContent = a.sent ? `Sent to ${a.sent} phone${a.sent > 1 ? 's' : ''}. The message stays in the editor.` : 'FCM refused it: that phone no longer has the app.';
      await loadHistory();
    } catch (e) {
      note.textContent = e instanceof ApiError ? e.message : String(e);
    } finally {
      btn.disabled = false;
    }
  };

  document.getElementById('send')!.onclick = async () => {
    const empty = (t: Texts) => LANGS.every(([k]) => !t[k].trim());
    if (empty(draft.title) || empty(draft.body)) return alert('Write a title and the notification text in at least one language.');
    const missing = LANGS.filter(([k]) => !draft.title[k].trim() || !draft.body[k].trim()).map(([, n]) => n);
    const note = missing.length ? `\n\n${missing.join(' and ')} is not written; those phones get the English (or the other language).` : '';
    if (!confirm(`Send "${firstOf(draft.title)}" to ${reach.toLocaleString('en-IN')} people now? It cannot be taken back.${note}`)) return;
    const btn = document.getElementById('send') as HTMLButtonElement;
    btn.disabled = true;
    document.getElementById('sendnote')!.textContent = 'Sending…';
    try {
      const { announcement: a }: { announcement: Announcement } = await api('POST', '/announcements', draft);
      document.getElementById('sendnote')!.textContent = `Sent to ${a.sent}${a.failed ? `, ${a.failed} failed (uninstalled phones, now removed)` : ''}.`;
      for (const k of ['title', 'body', 'message'] as const) draft[k] = { pa: '', hi: '', en: '' };
      show(lang);
      await Promise.all([loadHistory(), loadAudience()]);
    } catch (e) {
      document.getElementById('sendnote')!.textContent = '';
      fail(e);
    } finally {
      btn.disabled = false;
    }
  };

  await Promise.all([loadAudience(), loadHistory()]);
}

// ---------------------------------------------------------------- live audio

/** 21-live-audio.md LA13, LA14. */
interface LiveVersion {
  version: number;
  state: 'converting' | 'failed' | 'draft' | 'published' | 'retired';
  failure: 'UNREADABLE' | 'TOO_SHORT' | 'TOO_LONG' | null;
  fileName: string;
  uploadedBy: string;
  uploadedAt: string;
  publishedAt: string | null;
  retiredAt: string | null;
  seconds: number | null;
  size: number | null;
  url: string | null;
  downloaded: number;
  days: { day: string; count: number }[];
  /** 23-live-captions.md. */
  captionLines: number;
  captionsRev: number | null;
  captionsDirty: boolean;
}

interface LiveAudioGroup {
  groupId: string;
  current: number | null;
  versions: LiveVersion[];
}

const LIVE_NAMES: Record<string, string> = { 'naam-simran': 'Naam Simran', 'mool-mantar': 'Mool Mantar', 'chaupai-sahib': 'Chaupai Sahib' };
const FAILURES: Record<string, string> = {
  UNREADABLE: 'The file could not be read as audio.',
  TOO_SHORT: 'The recording is shorter than 20 seconds.',
  TOO_LONG: 'The recording is longer than 15 minutes.',
};
const MAX_UPLOAD = 10 * 1024 * 1024;

const when = (iso: string | null) => (iso ? new Date(iso).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }) : '');
const length = (s: number | null) => (s == null ? '' : `${Math.floor(s / 60)}:${String(Math.round(s % 60)).padStart(2, '0')}`);
const megabytes = (b: number | null) => (b == null ? '' : `${(b / 1024 / 1024).toFixed(1)} MB`);

function versionRow(g: LiveAudioGroup, v: LiveVersion): string {
  const state =
    v.state === 'published'
      ? '<b>Playing on phones</b>'
      : v.state === 'draft'
        ? 'Draft: listen, then publish'
        : v.state === 'converting'
          ? 'Converting…'
          : v.state === 'failed'
            ? `<span class="error">${esc(FAILURES[v.failure ?? 'UNREADABLE'])}</span>`
            : `Replaced ${esc(when(v.retiredAt))}`;
  const player = v.url && (v.state === 'draft' || v.state === 'published' || v.state === 'retired')
    ? `<audio controls loop preload="none" src="${esc(v.url)}" style="width:100%;max-width:320px"></audio>`
    : '';
  const counted = v.state === 'published' || v.state === 'retired'
    ? `<b>Downloaded: ${v.downloaded.toLocaleString('en-IN')}</b>${v.days.length ? `<br><span class="muted small">${v.days.map((d) => `${esc(d.day.slice(5))}: ${d.count}`).join(' · ')}</span>` : ''}`
    : '';
  const actions = [
    v.state === 'draft' || (v.state === 'retired' && v.url)
      ? `<button data-publish="${g.groupId}/${v.version}">${v.state === 'draft' ? 'Publish' : 'Publish again'}</button>`
      : '',
    v.state === 'draft' || v.state === 'failed' ? `<button class="quiet" data-delete="${g.groupId}/${v.version}">Delete</button>` : '',
  ].join(' ');
  // 23-live-captions: the words over the live page, timed to this recording.
  const captions = v.url && (v.state === 'draft' || v.state === 'published' || v.state === 'retired')
    ? `<br><a href="#/live-audio/${g.groupId}/${v.version}/captions">Captions</a> <span class="muted small">${
        v.captionLines === 0
          ? 'none'
          : `${v.captionLines} lines${v.state === 'published' ? (v.captionsDirty ? ' · not on phones yet' : v.captionsRev ? ' · on phones' : '') : ''}`
      }</span>`
    : '';
  return `<tr><td>${v.version}</td>
    <td>${esc(v.fileName)}<br><span class="muted small">${esc(when(v.uploadedAt))} · ${esc(length(v.seconds))} ${esc(megabytes(v.size))}</span>${player ? `<br>${player}` : ''}</td>
    <td>${state}${v.publishedAt ? `<br><span class="muted small">Published ${esc(when(v.publishedAt))}</span>` : ''}${captions}</td>
    <td>${counted}</td><td>${actions}</td></tr>`;
}

async function liveAudio(): Promise<void> {
  html('<p class="muted">Loading…</p>');
  let timer: number | undefined;
  const load = async () => {
    window.clearTimeout(timer);
    const { groups } = await api<{ groups: LiveAudioGroup[] }>('GET', '/live-audio');
    if (!location.hash.startsWith('#/live-audio')) return;
    html(`<h2>Live audio</h2>
      <p class="muted">Replace a live group's recording. Every phone downloads the published one and plays it on repeat; a phone that cannot download it keeps what it has, and the recording in the app is always there underneath. Downloaded counts phones with a profile only.</p>
      <p class="muted small">Upload only a recording you have the right to share. Nothing is generated or changed but its loudness and the fade at the repeat.</p>
      ${groups
        .map(
          (g) => `<div class="card"><div class="row" style="justify-content:space-between;align-items:center">
            <h3 style="margin:0">${esc(LIVE_NAMES[g.groupId] ?? g.groupId)}</h3>
            <span class="muted">${g.current === null ? 'Playing: the recording in the app' : `Playing: version ${g.current}`}</span></div>
            <div class="row" style="align-items:center;margin:12px 0">
              <input type="file" accept=".mp3,.wav,audio/mpeg,audio/wav" data-file="${g.groupId}">
              <button data-upload="${g.groupId}">Upload</button>
              ${g.current !== null ? `<button class="quiet" data-remove="${g.groupId}">Remove: back to the app's recording</button>` : ''}
              <span class="muted small" data-note="${g.groupId}">MP3 or WAV, 10 MB at most, 20 seconds to 15 minutes.</span></div>
            ${g.versions.length
              ? `<table><thead><tr><th>#</th><th>File</th><th>State</th><th>Phones</th><th></th></tr></thead><tbody>${g.versions.map((v) => versionRow(g, v)).join('')}</tbody></table>`
              : '<p class="muted">Nothing uploaded yet.</p>'}
          </div>`,
        )
        .join('')}`);
    const act = (attr: string, ask: (group: string, n: number) => string, fn: (group: string, n: number) => Promise<void>) =>
      app.querySelectorAll<HTMLButtonElement>(`[${attr}]`).forEach((b) => {
        b.onclick = async () => {
          const [group, n] = b.getAttribute(attr)!.split('/');
          if (!confirm(ask(group, Number(n)))) return;
          b.disabled = true;
          try {
            await fn(group, Number(n));
            await load();
          } catch (e) {
            fail(e);
            b.disabled = false;
          }
        };
      });
    act(
      'data-publish',
      (group, n) => `Publish version ${n} of ${LIVE_NAMES[group]}? Every phone downloads it and plays it from then on.`,
      async (group, n) => void (await api('POST', `/live-audio/${group}/versions/${n}/publish`)),
    );
    act(
      'data-delete',
      (_group, n) => `Delete version ${n}? It was never published.`,
      async (group, n) => void (await api('DELETE', `/live-audio/${group}/versions/${n}`)),
    );
    app.querySelectorAll<HTMLButtonElement>('[data-remove]').forEach((b) => {
      b.onclick = async () => {
        const group = b.getAttribute('data-remove')!;
        if (!confirm(`Go back to the recording in the app for ${LIVE_NAMES[group]}? Phones delete the uploaded one at their next check.`)) return;
        b.disabled = true;
        try {
          await api('POST', `/live-audio/${group}/remove`);
          await load();
        } catch (e) {
          fail(e);
          b.disabled = false;
        }
      };
    });
    app.querySelectorAll<HTMLButtonElement>('[data-upload]').forEach((b) => {
      b.onclick = async () => {
        const group = b.getAttribute('data-upload')!;
        const input = app.querySelector<HTMLInputElement>(`[data-file="${group}"]`)!;
        const note = app.querySelector<HTMLElement>(`[data-note="${group}"]`)!;
        const file = input.files?.[0];
        if (!file) return void (note.textContent = 'Choose a file first.');
        if (file.size > MAX_UPLOAD) return void (note.textContent = 'The file must be 10 MB or less.');
        b.disabled = true;
        note.textContent = 'Uploading…';
        try {
          await apiUpload(`/live-audio/${group}/upload?name=${encodeURIComponent(file.name)}`, file);
          await load();
        } catch (e) {
          note.textContent = e instanceof ApiError ? e.message : String(e);
          b.disabled = false;
        }
      };
    });
    // A version converting is looked at again every few seconds until it is done.
    if (groups.some((g) => g.versions.some((v) => v.state === 'converting'))) {
      timer = window.setTimeout(() => void load().catch(fail), 4000);
    }
  };
  await load();
}

// ------------------------------------------------------------------- routing

let lastHash = location.hash;

async function route(): Promise<void> {
  // A Captions page with unsaved changes asks first (23-live-captions LC9).
  if (location.hash !== lastHash && !canLeave()) {
    history.replaceState(null, '', lastHash);
    return;
  }
  lastHash = location.hash;
  const hash = location.hash || '#/dashboard';
  nav.querySelectorAll('a').forEach((a) => a.classList.toggle('on', hash.startsWith(a.getAttribute('href')!)));
  const m = hash.match(/^#\/groups\/(.+)$/);
  const cap = hash.match(/^#\/live-audio\/([a-z-]+)\/(\d+)\/captions$/);
  const comp = hash.match(/^#\/competitions(?:\/([^/]+)(?:\/([a-z]+))?)?$/);
  try {
    if (cap) await captionsPage(app, cap[1], Number(cap[2]), { esc, fail });
    else if (comp) await competitionsPage(app, comp[1] ? decodeURIComponent(comp[1]) : null, comp[2] ?? 'details', { esc, fail });
    else if (m) await group(decodeURIComponent(m[1]));
    else if (hash.startsWith('#/groups')) await groups();
    else if (hash.startsWith('#/reports')) await reports();
    else if (hash.startsWith('#/people')) await people();
    else if (hash.startsWith('#/announcements')) await announcements();
    else if (hash.startsWith('#/feedback')) await feedback();
    else if (hash.startsWith('#/live-audio')) await liveAudio();
    else if (hash.startsWith('#/stats')) await (await import('./stats')).statsPage(app, hash.split('/')[2] ?? 'people', { esc, fail });
    else await dashboard();
  } catch (e) {
    fail(e);
  }
}

onAuthStateChanged(auth, (user: User | null) => {
  if (!user) return signedOut();
  nav.hidden = false;
  who.innerHTML = `${esc(user.email)} · <a href="#" id="signout">Sign out</a>`;
  document.getElementById('signout')!.onclick = (e) => {
    e.preventDefault();
    void signOut(auth);
  };
  void route();
});
window.addEventListener('hashchange', () => void route());
