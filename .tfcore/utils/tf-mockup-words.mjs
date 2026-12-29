// tf-mockup-words.mjs — the words at each named control, the drawing against the app, in a browser (owner, 12 Dec 2026).
// Run: bash .tfcore/utils/tf-mockup-parity.sh --words --base <url> --list tests/.artifacts/verify/list.json
//        [--route-value k=v]… [--screen <name>]… [--login-path /sign-in] [--phase N] [--json-out <file>]
//
// The box-and-colour check never compares words: on Chatur it passed 21 real deviations (wrong button labels, missing
// and extra table columns, an extra button). Here every element a mockup names with data-testid (the shared name the
// app carries too) is paired with the app's element of the same name, by that name only, never by a guessed one, and:
//   missing   the drawing names it, the app has no element of that name (or has it and does not show it)
//   label     a control, heading or text reads otherwise (case and spacing aside)
//   kind      a control is another kind (a button drawn, a link built; a button drawn, plain text built)
//   icon      the drawing gives the control an icon, the app does not
//   columns   a table's column headings differ: missing ones, extra ones
// The drawing's own marks are honoured: inside data-tf-state, data-tf-sample, data-state-testid, a later phase's
// data-tf-phase, data-tf-later or another platform's data-tf-platform nothing is compared. Each screen's seed runs first,
// as in the screen check. A REPORT: it stops nothing (exit 0 when it ran), until its measured share of real differences
// lets it be a gate (owner, 12 Dec 2026).
import { chromium } from 'playwright';
import { existsSync, mkdirSync, readFileSync, realpathSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { signIn, reach, waitLoaded } from './tf-login.mjs';
import { runSeed } from './tf-mockup-seed.mjs';
import { gradedPhase, markLaterPhase } from './tf-theme.mjs';

const argv = process.argv.slice(2);
const arg = (n, d = null) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const args = (n) => argv.flatMap((a, i) => (a === n && i + 1 < argv.length ? [argv[i + 1]] : []));
const BASE = (arg('--base') || '').replace(/\/$/, ''), LIST = arg('--list'), OUT = arg('--json-out', 'tests/.artifacts/verify/words.json');
const TS = await import('./tf-testsettings.mjs').catch(() => null);
const fromSettings = (k) => (TS ? TS.setting(k) : '') || null;
const LOGIN_PATH = arg('--login-path') || fromSettings('Verify:Login:Path');
const USER = arg('--user') || fromSettings('Verify:Login:User'), PASS = arg('--password') || (arg('--user') ? null : fromSettings('Verify:Login:Password'));
const O = { base: BASE, loginPath: LOGIN_PATH, user: USER, password: PASS, settle: 1500, renderWait: parseInt(arg('--render-wait', '5000'), 10) || 5000 };
const MAIN = (() => { try { return realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url)); } catch { return false; } })();   // real paths: a linked folder or a space in its name
if (MAIN && (!BASE || !LIST || !existsSync(LIST))) { console.error('tf-mockup-words: --base <url> and --list <list.json> are required'); process.exit(3); }
const PHASE = MAIN ? gradedPhase(arg('--phase'), LIST) : 0, ONLY = new Set(args('--screen'));
const list = MAIN ? JSON.parse(readFileSync(LIST, 'utf8')) : {};
const values = { ...(list.route_values || {}), ...Object.fromEntries(args('--route-value').map((x) => x.split('=')).filter((x) => x.length > 1).map(([k, ...v]) => [k, v.join('=')])) };
const fill = (r) => { const t = String(r || '').replace(/\{\*{0,2}(\w+)[^}]*\}/g, (m, k) => (k in values ? encodeURIComponent(values[k]) : m)); return t && !t.includes('{') ? t : ''; };

// in the page: every element named by data-testid, with its kind, label, icon and a table's columns. skipMarks: the
// drawing's side, where a box marked as a state, sample data, a later phase or another platform is left out
const COLLECT = (skipMarks) => {
  const CTL = 'button,a[href],input:not([type=hidden]),select,textarea,[role=button],[role=link],[role=tab],[role=checkbox],[role=radio],[role=switch],[role=combobox],[role=menuitem]';
  const MARKS = '[data-tf-state],[data-tf-sample],[data-state-testid],[data-tf-later],[data-tf-platform]:not([data-tf-platform~="web"])';
  const sq = (t) => String(t || '').replace(/[​-‏⁠﻿]/g, '').replace(/\s+/g, ' ').trim();
  const shown = (e) => { const r = e.getBoundingClientRect(), cs = getComputedStyle(e); return r.width > 0 && r.height > 0 && cs.visibility !== 'hidden' && cs.display !== 'none'; };
  const ctlKind = (e) => { const r = e.getAttribute('role'), t = e.tagName.toLowerCase(), ty = (e.getAttribute('type') || '').toLowerCase();
    if (r) return { combobox: 'select', switch: 'check', checkbox: 'check', menuitem: 'button' }[r] || r;
    if (t === 'a') return 'link'; if (t === 'select') return 'select'; if (t === 'textarea') return 'field';
    if (t === 'input') return ty === 'checkbox' ? 'check' : ty === 'radio' ? 'radio' : ['button', 'submit', 'reset'].includes(ty) ? 'button' : 'field';
    return 'button'; };
  const kindOf = (e) => {
    if (e.matches(CTL)) return ctlKind(e);
    const inner = e.querySelectorAll(CTL);
    if (inner.length === 1 && !e.querySelector('[data-testid]') && inner[0].innerText.trim() === e.innerText.trim()) return ctlKind(inner[0]);   // a named wrapper round one control
    if (e.matches('table,[role=table],[role=grid]') || (e.querySelector('table,[role=table],[role=grid]') && !e.querySelector('[data-testid] table, [data-testid] [role=grid]'))) return 'table';
    if (/^h[1-6]$/i.test(e.tagName)) return 'heading';
    return inner.length || e.querySelector('[data-testid]') ? 'box' : 'text';
  };
  const labelOf = (e, kind) => {
    const c = e.matches(CTL) ? e : e.querySelector(CTL) || e;
    const by = (c.getAttribute('aria-labelledby') || '').split(/\s+/).filter(Boolean).map((i) => (document.getElementById(i) || {}).innerText || '').join(' ');
    if (kind === 'field' || kind === 'select') return sq(c.getAttribute('aria-label') || by || (c.labels && c.labels[0] ? c.labels[0].innerText : '') || c.getAttribute('placeholder') || '');
    return sq(c.getAttribute('aria-label') || by || e.innerText || c.getAttribute('title') || c.getAttribute('value') || '');
  };
  const icon = (e) => e.matches('svg,img,[data-icon]') || !!e.querySelector('svg,img,[data-icon],i[class*="icon"],span[class*="icon"]');
  const columns = (e) => { const t = e.matches('table,[role=table],[role=grid]') ? e : e.querySelector('table,[role=table],[role=grid]');
    if (!t) return null;
    let hs = [...t.querySelectorAll('thead th, [role=columnheader]')];
    if (!hs.length) { const tr = t.querySelector('tr'); hs = tr ? [...tr.querySelectorAll('th')] : []; }
    return hs.filter((h) => !(skipMarks && h.closest(MARKS))).map((h) => sq(h.innerText)); };
  const out = {};
  for (const e of document.querySelectorAll('[data-testid]')) {
    if (skipMarks && e.closest(MARKS)) continue;
    const id = e.getAttribute('data-testid'), vis = shown(e);
    if (out[id] && (out[id].shown || !vis)) continue;   // the first one shown, else the first
    const kind = kindOf(e), x = { kind, shown: vis };
    if (kind !== 'box' && kind !== 'table') { x.label = labelOf(e, kind); x.icon = icon(e); }
    if (kind === 'table') x.columns = columns(e);
    if (kind === 'text' && x.label.length > 160) x.label = `${x.label.slice(0, 157)}...`;
    out[id] = x;
  }
  return out;
};

const CONTROLS = new Set(['button', 'link', 'field', 'select', 'check', 'radio', 'tab']);
const same = (a, b) => String(a || '').replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N})]+$/gu, '').toLowerCase() === String(b || '').replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N})]+$/gu, '').toLowerCase();
// -> the differences of one screen: [{control, what, drawing, app}]
export function compare(mock, app) {
  const out = [];
  for (const [id, m] of Object.entries(mock)) {
    if (!m.shown) continue;   // drawn but not on view at this width (a narrow screen's own control)
    const a = app[id];
    if (!a) { out.push({ control: id, what: 'missing', drawing: `${m.kind}${m.label ? ` "${m.label}"` : ''}`, app: 'no element of that name' }); continue; }
    if (!a.shown) { out.push({ control: id, what: 'missing', drawing: `${m.kind}${m.label ? ` "${m.label}"` : ''}`, app: 'there, but not shown' }); continue; }
    if (m.kind !== a.kind && (CONTROLS.has(m.kind) || CONTROLS.has(a.kind) || m.kind === 'table' || a.kind === 'table')) out.push({ control: id, what: 'kind', drawing: m.kind, app: a.kind });
    if (m.label !== undefined && a.label !== undefined && (m.label || a.label) && !same(m.label, a.label) && m.kind !== 'box') out.push({ control: id, what: 'label', drawing: m.label, app: a.label });
    if (m.icon && a.icon === false && CONTROLS.has(m.kind)) out.push({ control: id, what: 'icon', drawing: 'an icon', app: 'no icon' });
    if (m.columns && a.columns) {
      const miss = m.columns.filter((c) => c && !a.columns.some((x) => same(x, c))), extra = a.columns.filter((c) => c && !m.columns.some((x) => same(x, c)));
      if (miss.length || extra.length) out.push({ control: id, what: 'columns', drawing: m.columns.join(' | '), app: a.columns.join(' | '),
        detail: [miss.length ? `missing ${miss.map((c) => `"${c}"`).join(', ')}` : '', extra.length ? `extra ${extra.map((c) => `"${c}"`).join(', ')}` : ''].filter(Boolean).join('; ') });
    }
  }
  return out;
}

if (MAIN) {
  const browser = await chromium.launch(), ctx = await browser.newContext({ viewport: { width: 1280, height: 800 } });
  const app = await ctx.newPage(), mock = await ctx.newPage();
  const login = LOGIN_PATH && USER ? await signIn(app, O) : null;
  if (login && login.attempted && !login.ok) console.error(`tf-mockup-words: sign-in failed at ${BASE}${LOGIN_PATH}: ${login.error || 'still on the sign-in page'}`);
  const screens = [], seen = new Set();
  for (const s of list.screens || []) {
    if (!s.mockup || seen.has(s.name) || (ONLY.size && !ONLY.has(s.name))) continue; seen.add(s.name);
    const r = { screen: s.name, route: s.route, mockup: s.mockup, differences: [] }; screens.push(r);
    const to = fill(s.route);
    if (!to) { r.not_compared = `its address ${s.route} takes a value no --route-value gives`; continue; }
    if (!existsSync(s.mockup)) { r.not_compared = `no mockup at ${s.mockup}`; continue; }
    if (s.role) { r.not_compared = `the ${s.role} role's variant; this check signs in as one user`; continue; }
    if (s.seed) r.seed = await runSeed(s.seed, BASE);
    await mock.goto(pathToFileURL(resolve(s.mockup)).href, { waitUntil: 'load' });
    await markLaterPhase(mock, PHASE);
    const m = await mock.evaluate(COLLECT, true);
    const nav = await reach(app, O, to);
    if (nav.status === 0 || nav.status >= 400 || nav.signedOut) { r.not_compared = `the app did not open ${to}: ${nav.error || `HTTP ${nav.status}`}`; continue; }
    if (s.tab) await app.getByRole('tab', { name: s.tab }).first().click({ timeout: 5000 }).catch(() => {});
    await waitLoaded(app, O, Object.keys(m));
    const a = await app.evaluate(COLLECT, false);
    r.compared = Object.values(m).filter((x) => x.shown).length;
    r.differences = compare(m, a);
  }
  await browser.close();
  const all = screens.flatMap((s) => s.differences.map((d) => ({ screen: s.screen, ...d })));
  mkdirSync(dirname(resolve(OUT)), { recursive: true });
  writeFileSync(OUT, JSON.stringify({ base: BASE, report_only: true, screens, differences: all }, null, 1));
  for (const s of screens) {
    console.log(`${s.not_compared ? 'NOT ' : s.differences.length ? 'DIFF' : 'OK  '} ${s.screen} — ${s.not_compared || `${s.compared} named controls, ${s.differences.length} difference(s)`}`);
    for (const d of s.differences) console.log(`     ${d.control}: ${d.what} — drawing: ${d.drawing} · app: ${d.app}${d.detail ? ` (${d.detail})` : ''}`);
  }
  console.log(`words: ${screens.filter((s) => !s.not_compared).length} of ${screens.length} screens compared, ${all.length} difference(s); a report, it stops nothing; ${OUT}`);
}
