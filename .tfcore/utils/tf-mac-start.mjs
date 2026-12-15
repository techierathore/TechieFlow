// tf-mac-start.mjs — the Mac head is started, signed in, and then every listed screen is opened inside it by its address
// and compared there (owner, 12 Dec 2026). Used by tf-verify-native.mjs --start-check <the web run's screens.json>, and by
// tf-verify-screens.mjs (webControls). The Mac app is started (tf-verify-boot.sh) and signed in as the test user; the
// screen it opens on is one line of the report. Then tf-mac-open.mjs opens each screen of the list by its address (the
// app's Verify:OpenScreen) and the list of its controls with their labels, read from the window by mac2, must equal the
// list the web head gave for the same screen on the same data (its screens.json `controls`), apart from the signed-in
// user's name. A screen not opened fails its rows. An app that does not declare Verify:OpenScreen keeps 12 Dec's
// afternoon rule (owner, late that night: never fail an app nobody has touched): the screen on view is graded on the Mac,
// every other screen takes the web head's grade, and one plain line says so and names the lines to add (fromWeb).
// The click-path code (tf-native-reach.mjs) stays for menus only the Mac has; no screen's verdict depends on it.
import { existsSync, readFileSync, writeFileSync } from 'node:fs';

// a control's kind, the same words on both heads
const MAC_KIND = { Button: 'button', MenuButton: 'button', Link: 'link', TextField: 'field', SecureTextField: 'field', TextView: 'field',
  ComboBox: 'select', PopUpButton: 'select', CheckBox: 'check', Switch: 'check', RadioButton: 'radio', Tab: 'tab' };
export const norm = (t) => String(t || '').replace(/[​-‏⁠﻿]/g, '').replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N})]+$/gu, '').replace(/\s+/g, ' ').trim().toLowerCase();

// in the page (Playwright): every visible control with its label, as a screen reader names it
export async function webControls(page) {
  return page.evaluate(() => {
    const sel = 'button,a[href],input:not([type=hidden]),select,textarea,[role=button],[role=link],[role=tab],[role=checkbox],[role=radio],[role=switch],[role=combobox]';
    const seen = (e) => { const r = e.getBoundingClientRect(), cs = getComputedStyle(e); return r.width > 0 && r.height > 0 && cs.visibility !== 'hidden' && cs.display !== 'none'; };
    // a checkbox or switch drawn by its label, its own input hidden, is on view as the Mac reads it
    // a part a screen reader never reaches (inert, aria-hidden: a picture of controls) is not read on the Mac either
    const shown = (e) => !e.closest('[inert],[aria-hidden="true"]') && (seen(e) || (!!e.labels && !!e.labels[0] && e.matches('input[type=checkbox],input[type=radio]') && seen(e.labels[0])));
    const kind = (e) => { const r = e.getAttribute('role'), t = e.tagName.toLowerCase(), ty = (e.getAttribute('type') || '').toLowerCase();
      if (r) return { combobox: 'select', switch: 'check', checkbox: 'check' }[r] || r;
      if (t === 'a') return 'link'; if (t === 'select') return 'select'; if (t === 'textarea') return 'field';
      if (t === 'input') return ty === 'checkbox' ? 'check' : ty === 'radio' ? 'radio' : ['button', 'submit', 'reset'].includes(ty) ? 'button' : 'field';
      return 'button'; };
    const label = (e) => { const l = e.getAttribute('aria-labelledby'); const by = l ? l.split(/\s+/).map((i) => (document.getElementById(i) || {}).innerText || '').join(' ') : '';
      // a <label for> names any control, a role=checkbox button too, as the Mac reads it (Chatur's Feedback, 12 Dec, late)
      const lf = e.id ? document.querySelector(`label[for="${CSS.escape(e.id)}"]`) : null;
      const own = e.labels && e.labels[0] ? e.labels[0].innerText : lf ? lf.innerText : '';
      return (e.getAttribute('aria-label') || by || (['INPUT', 'TEXTAREA', 'SELECT'].includes(e.tagName) ? own || e.getAttribute('placeholder') : e.innerText) || e.getAttribute('title') || own || '').trim(); };
    // and a table's column headings (owner, 12 Dec 2026: a column removed on one head is caught)
    const cols = [...document.querySelectorAll('th,[role=columnheader]')].filter(shown).map((e) => ({ kind: 'column', label: e.innerText.trim().replace(/\s+/g, ' ') })).filter((x) => x.label);
    return [...document.querySelectorAll(sel)].filter(shown).filter((e) => !e.parentElement.closest(sel)).map((e) => ({ kind: kind(e), label: label(e).replace(/\s+/g, ' ') })).concat(cols);
  }).catch(() => null);
}

// in the Mac window: the controls of its content (bars, menus and the window's own buttons left out)
export function macControls(nodes, { windowOf, inChrome, descendants }) {
  const win = windowOf(nodes);
  if (!win) return [];
  const all = descendants(nodes, win.i).filter((n) => !inChrome(nodes, n));
  // a web view's combobox reaches mac2 as an Other whose value starts with its label ("Dark", "Period" holding
  // "Period All history"): the select the web head reads
  // or whose own text is its value (a status picker labelled "Status of REQ-UI-001" showing "Verified"; 12 Dec, late)
  const shows = (n) => n.kids.length > 0 && n.kids.every((k) => nodes[k].type === 'StaticText') && (nodes[n.kids[0]].value || nodes[n.kids[0]].label) === n.value;
  const isCtl = (n) => !!MAC_KIND[n.type] || (n.type === 'Other' && !!n.label && !!n.value && !/^\d+$/.test(n.value) && (n.value.startsWith(n.label) || shows(n)));
  // a control inside another is not one of its own: WebKit gives a link's pieces as links, the web head counts the outer one
  const inner = (n) => { for (let p = n.parent; p >= 0 && p !== win.i; p = nodes[p].parent) if (isCtl(nodes[p])) return true; return false; };
  const ctl = all.filter((n) => isCtl(n) && !inner(n))
    .map((n) => ({ kind: MAC_KIND[n.type] || 'select', label: (n.label || n.title || (n.type.endsWith('Field') ? n.placeholder || '' : '') || '').trim() }));
  // a table is a Grid whose first row's cells hold the column headings (12 Dec 2026, read from Chatur's Mac window)
  const text = (i) => descendants(nodes, i).filter((x) => x.type === 'StaticText').map((x) => x.value || x.label).join(' ').replace(/\s+/g, ' ').trim();
  const cols = all.filter((n) => n.type === 'Grid' && n.kids.length).flatMap((g) => nodes[g.kids[0]].kids.map((c) => ({ kind: 'column', label: text(c) })).filter((x) => x.label));
  return ctl.concat(cols);
}

// the signed-in user's name, in either list: a label holding the user's address, or two or more words of it (the
// account button, "CO Chatur Owner"), is left out of both
export function userWords(user) {
  const u = String(user || '').toLowerCase();
  return { address: u, words: new Set(u.split('@')[0].split(/[^a-z0-9]+/).filter((w) => w.length > 1)) };
}
const isUser = (label, uw) => { const l = norm(label); return !!l && ((uw.address && l.includes(uw.address)) || l.split(/[^\p{L}\p{N}]+/u).filter((w) => uw.words.has(w)).length >= 2); };

// -> {equal, missing: [web labels the window lacks], extra: [window labels the web head lacks], compared}
// strict (every screen opened by its address, both heads on one data folder): a label's data counts as a difference
export function sameControls(mac, web, user, { strict = false } = {}) {
  const uw = userWords(user);
  // a label that carries data, "Project: DefaultApp", is its name ("project:") on both heads; its value is the app's data
  // (each head opens its own test data), said in `data`, never a difference of controls
  // a clock time in a label is the moment each head's seed ran ("Opened 12 Dec, 19:00" and "19:10"), never a control
  const keyed = (xs) => { const m = new Map(); for (const x of xs || []) { const l = norm(x.label).replace(/\b\d{1,2}:\d{2}(?::\d{2})?\b/g, '#:#'); if (!l || isUser(x.label, uw)) continue;
    if (x.kind === 'column') { m.set(`column ${l}`, ''); continue; }   // a table's column heading
    const d = l.match(/^([^:]{1,30}):\s+(.+)$/); m.set(d ? `${d[1]}:` : l, d ? d[2] : ''); } return m; };
  const a = keyed(web), b = keyed(mac), missing = [], extra = [], data = [];
  for (const [k, v] of a) if (!b.has(k)) missing.push(k); else if (v !== b.get(k)) data.push(`${k} "${v}" on the web, "${b.get(k)}" on the Mac`);
  for (const [k] of b) if (!a.has(k)) extra.push(k);
  // a picker showing a value ("WbaFilesApp · Release" on one head, "Mac Catalyst · Debug" on the other: each head keeps
  // the choice in its own store) is one control with two data: a label missing and one extra of the same shape, a
  // separator between words, pair up and are said as data, not as a difference (owner's Chatur run, 12 Dec 2026)
  const shape = (l) => l.replace(/[\p{L}\p{N}\s]+/gu, 'x');
  for (let i = missing.length - 1; i >= 0; i--) {
    const sh = shape(missing[i]), j = /[^x]/.test(sh) ? extra.findIndex((e) => shape(e) === sh) : -1;
    if (j >= 0) { data.push(`"${missing[i]}" on the web, "${extra[j]}" on the Mac`); extra.splice(j, 1); missing.splice(i, 1); }
  }
  return { equal: !missing.length && !extra.length && !(strict && data.length), missing, extra, data, strict, compared: a.size };
}

export const differ = (cmp, name) => cmp.equal ? '' : `${name}'s controls differ from the web head's: `
  + [cmp.missing.length ? `missing on the Mac ${cmp.missing.slice(0, 6).map((x) => `"${x}"`).join(', ')}` : '',
    cmp.extra.length ? `only on the Mac ${cmp.extra.slice(0, 6).map((x) => `"${x}"`).join(', ')}` : '',
    cmp.strict && cmp.data.length ? `data differs: ${cmp.data.slice(0, 4).join('; ')}` : ''].filter(Boolean).join('; ');

// the web head's screens.json: the screen and its controls at the first width; a role's variant is not the user's
// several files, comma-separated (this phase's first): a screen is taken from the first file that has it
export function webScreens(files) {
  const screens = [], seen = new Set();
  for (const f of String(files || '').split(',').filter((x) => x && existsSync(x))) {
    let d = null; try { d = JSON.parse(readFileSync(f, 'utf8')); } catch { continue; }
    for (const x of d.screens || []) if (!seen.has(x.name)) { seen.add(x.name); screens.push({ ...x, from: f }); }
  }
  return screens.length ? { screens } : null;
}
// the rows of a screen of an app that cannot open one by its address: the web head's grade, said as such
export function fromWeb(sc, web, passed, why) {
  const w = (web && (web.screens || []).find((x) => x.name === sc.name)) || null;
  const note = passed ? 'graded on the web head; Mac start check passed' : `graded on the web head; Mac start check failed: ${why}`;
  if (!passed) return { ...sc, graded_on: 'web', note, render: 'ERROR', visual: 'n/a',
    widths: [{ width: 0, url: '', status: 0, screenshot: '', render: 'ERROR', visual: 'n/a', findings: [{ check: 'render', class: 'mac-start', detail: note }] }] };
  if (!w) return { ...sc, graded_on: 'web', note: `${note}; the web run did not list ${sc.name}`, render: 'NOT-MEASURED', visual: 'n/a',
    widths: [{ width: 0, url: '', status: 0, screenshot: '', render: 'NOT-MEASURED', visual: 'n/a', findings: [{ check: 'render', class: 'not-measured', detail: `${sc.name} was not in the web head's screen check` }] }] };
  return { ...sc, graded_on: 'web', note, render: w.render, visual: w.visual, anchors_n: w.anchors_n,
    widths: (w.widths || []).map((e) => ({ ...e, reached: note })) };
}

// the web screen whose controls the window shows: the most labels in common, at least half of the window's
function onView(mac, web, user) {
  let best = null;
  for (const w of (web && web.screens) || []) {
    const wc = w.controls || ((w.widths || [])[0] || {}).controls;
    if (!wc) continue;
    const c = sameControls(mac, wc, user), hit = c.compared - c.missing.length, score = hit / Math.max(1, c.compared + c.extra.length);
    if (!best || score > best.score) best = { w, c, score };
  }
  return best && best.score >= 0.5 ? best : null;
}

// the web list to compare with, or '' for the old click paths: --start-check [<file>], else screens-web.json when the
// web check wrote one (and no --click-through)
export function wanted(argv) {
  const i = argv.indexOf('--start-check'), v = i >= 0 ? argv[i + 1] : '', dflt = 'tests/.artifacts/verify/screens-web.json';
  if (i >= 0) return v && !v.startsWith('--') ? v : dflt;
  return existsSync(dflt) && !argv.includes('--click-through') ? dflt : '';
}

// the start check itself: c carries the Mac screen check's session, helpers and settings (tf-verify-native.mjs)
export async function startCheck(c) {
  const { s, screens, keyOf, sameKey, sleep, parseSource, R } = c, web = webScreens(c.webFile);
  let start = screens.find((x) => c.AFTER_SIGNIN && sameKey(x.key ?? keyOf(x.route), keyOf(c.AFTER_SIGNIN))) || screens.find((x) => !c.isLogin(x)) || screens[0];
  let ok = false, why = '', entry = null, cmp = null, login = null, shown = start.name;
  let fresh = '';   // which web list the screen on view matched: the web head fresh (before its tests) is said
  const sig = async () => c.ctlSig(parseSource(await s.source()));
  try {
    for (const t1 = Date.now(); Date.now() - t1 < Math.max(c.RENDER_WAIT, 20000) && !c.hasContent(parseSource(await s.source()));) await sleep(300);
    await R.closeExtraWindows();
    login = await c.signIn().catch((e) => ({ driven: false, reason: `the sign-in step failed: Appium: ${e.message}` }));
    if (login.already) {   // a window that opened signed in is signed out first, so the test user's sign-in is what is checked
      const done = await R.signOutFirst(c.SIGN_OUT);
      if (done.length) { await sleep(c.SETTLE); login = await c.signIn().catch((e) => ({ driven: false, reason: `Appium: ${e.message}` })); login.reason = `signed out (${done.join(' > ')}), then ${login.reason}`; }
    }
    for (const t2 = Date.now(); Date.now() - t2 < Math.max(c.RENDER_WAIT, 10000);) { const a = await sig(); await sleep(c.SETTLE); if (a && a === await sig()) break; }
    if (!login.driven) why = `the test user was not signed in: ${login.reason}`;
    else {
      if (c.PID) { c.resizeWindow(c.PID, c.WIDTHS[0] || 1280, 800); await sleep(c.SETTLE); }
      const xml = await s.source(); saveSource(xml, `${c.SHOTS}/start-mac-window.xml`);
      const nodes = parseSource(xml), g = c.grade(nodes, []), hit = onView(macControls(nodes, c), web, c.USER);
      // the screen the app opens on is the one on view (an app may reopen its last project: Chatur opens Workbench)
      if (hit) { cmp = hit.c; shown = hit.w.name; start = screens.find((x) => x.name === shown) || null; fresh = /-fresh-screens\.json$/.test(hit.w.from || '') ? ', fresh, before its tests' : ''; }
      why = g.render !== 'OK' ? `the first screen on the Mac: render ${g.render}` : g.visual === 'FAIL' ? 'the first screen on the Mac: visual FAIL'
        : !web ? `the web head gave no list of controls (${c.webFile || 'no --start-check file'})`
        : !hit ? 'the window shows no screen the web head drew (fewer than half its controls match any)' : differ(cmp, shown);
      ok = !why;
      const shot = `${c.SHOTS}/${c.slug(shown)}-start-mac.png`;
      if (!(c.PID && c.windowShot(c.PID, shot))) try { writeFileSync(shot, Buffer.from(await s.shot(), 'base64')); } catch { /* no shot */ }
      entry = { width: g.window ? g.window.w : 0, url: '', status: 200, reached: `the screen the app opens on (${shown}), signed in (${login.reason})`, screenshot: shot,
        render: ok ? 'OK' : g.render === 'OK' ? 'ERROR' : g.render, visual: g.visual, findings: ok ? [] : [{ check: 'render', class: 'mac-start', detail: why }], controls_compared: cmp };
    }
  } catch (e) { why = `Appium: ${e.message}`; }
  const O = await import('./tf-mac-open.mjs'), signedIn = !!(login && login.driven);
  const head = `${ok ? 'OK  ' : signedIn ? 'NOTE' : 'FAIL'} Mac start check: ${signedIn ? login.reason : 'not signed in'}; ${shown} ${ok ? `drawn, its ${cmp.compared} controls the same as on the web head${fresh}${cmp.data.length ? ` (data: ${cmp.data.join('; ')})` : ''}` : `— ${why}`}`;
  // an app that does not declare Verify:OpenScreen: 12 Dec's afternoon rule, and one plain line that stops nothing
  if (!O.openFile(c.BOOT || 'tests/.artifacts/verify/boot.json')) {
    const results = screens.map((sc) => { const base = { name: sc.name, route: sc.route, mockup: sc.mockup, rows: sc.rows };
      return sc === start && entry ? { ...base, anchors: [], anchors_not_measured: c.NO_NAMES, render: entry.render, visual: entry.visual, widths: [entry], start_check: true }
        : fromWeb(base, web, ok, why || 'the Mac app did not start'); });
    const n = results.filter((x) => x.graded_on === 'web').length, info = O.notDeclared(n);
    return { ok, login, results, lines: [head.replace(/^NOTE/, 'FAIL'), info],
      summary: { screen: shown, passed: ok, why, controls: cmp, open_screen: false, web_graded: n, info, screens: screens.length } };
  }
  // every listed screen is then opened inside the Mac app by its address and compared there (owner, 12 Dec 2026); the
  // screen the app opened on is one line of the report, and no screen takes the web head's grade
  const o = await O.openEvery({ ...c, macControls, sameControls, differ }, c.webFile, signedIn, why || 'the Mac app did not start');
  return { ok: o.ok, login, results: o.results, lines: [head, ...o.lines], summary: { screen: shown, passed: ok, why, controls: cmp, open_screen: true, opened: o.opened, matched: o.matched, screens: screens.length } };
}

// the window's controls as mac2 read them, kept beside the shot: a failed start check is read from it, not guessed
export function saveSource(xml, beside) { for (const f of [process.env.TF_MAC_SOURCE_OUT, beside]) if (f) try { writeFileSync(f, xml); } catch { /* an aid only */ } }
