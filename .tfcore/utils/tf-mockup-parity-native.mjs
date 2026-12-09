// tf-mockup-parity-native.mjs — the mockup comparison for a Mac Catalyst head (AstroLyfe TF-072, 4 Dec 2026).
//
//   bash .tfcore/utils/tf-mockup-parity.sh --appium http://127.0.0.1:4723 --screen sign-in=/ \
//        [--list tests/.artifacts/verify/list.json] [--mockups docs/mockups] [--json-out tests/.artifacts/verify/parity.json]
//
// A Mac head has no page to open at a route, so the screen compared is the one the window shows now: the only
// --screen, or of several the one whose mockup text the window shows most (half at least). Any other --screen is
// NOT-MEASURED ("a Mac head shows one screen at a time"), never a pass. The window is read from the accessibility tree through mac2 (tf-appium.mjs, so the
// owner's-screen switch, the launch arguments and the owner's own copy are honoured as in every session); the
// mockup is drawn in Chromium at the window's width. What is compared, structure only, never pixels:
//   text    every run of text the mockup draws (not sample data: data-tf-sample, data-tf-value) is on the window
//   control every button the mockup draws is a button on the window, by its label; the window has as many fields
//   size    a matched button or field is as tall as the mockup's, once the window's zoom is taken out (the median
//           of the matched heights): outside 0.7 to 1.4 of that is a finding
// Fewer than three things to compare is UNGRADEABLE. Writes parity.json's shape (screens[].verdict, findings[],
// coverage), so tf-verify-verdict.py grades the row as it does a web comparison. Exit 0 PASS, 5 a FAIL, 6
// UNGRADEABLE or not measured, 3 bad arguments.
import { existsSync, readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
import { openSession, parseSource, descendants, bootRecord } from './tf-appium.mjs';

const argv = process.argv.slice(2);
const arg = (n) => { const i = argv.indexOf(n); return i >= 0 ? argv[i + 1] : ''; };
const all = (n) => argv.flatMap((a, i) => (a === n ? [argv[i + 1]] : []));
const URL_ = arg('--appium'), JSON_OUT = arg('--json-out'), MOCKS = arg('--mockups') || 'docs/mockups';
const screens = all('--screen').map((s) => { const [name, route = ''] = s.split('='); return { name, route }; });
if (!URL_ || !screens.length) { console.error('tf-mockup-parity --appium: give --appium <url> and --screen <name>[=<route>]'); process.exit(3); }

const listed = (() => { try { return JSON.parse(readFileSync(arg('--list'), 'utf8')); } catch { return null; } })();
function mockupOf(name) {
  const rows = listed ? (listed.rows || listed.screens || []) : [];
  const hit = rows.find((r) => (r.screen || '').toLowerCase() === name.toLowerCase() && r.mockup);
  for (const p of [hit && hit.mockup, join(MOCKS, `${name}.html`)]) if (p && existsSync(p)) return resolve(p);
  return '';
}
const norm = (s) => String(s || '').toLowerCase().replace(/[….:!?*]+$/g, '').replace(/\s+/g, ' ').trim();

// ---- the window --------------------------------------------------------------------------------------------------
const FIELD = new Set(['TextField', 'SecureTextField', 'TextView', 'ComboBox', 'PopUpButton', 'SearchField']);
const BUTTON = new Set(['Button', 'Link', 'MenuButton', 'RadioButton', 'CheckBox']);
const CHROME = new Set(['MenuBar', 'Menu', 'Toolbar', 'TabBar', 'NavigationBar']);
async function windowNow() {
  const rec = bootRecord();
  const s = await openSession(URL_, { bundleId: rec.bundle_id || '', appPath: rec.app_path || '' });
  try {
    const nodes = parseSource(await s.source());
    const win = nodes.filter((n) => n.type === 'Window').sort((a, b) => b.w * b.h - a.w * a.h)[0];
    if (!win) return { error: 'the app has no window on view' };
    const inChrome = (n) => { for (let p = n.parent; p >= 0; p = nodes[p].parent) if (CHROME.has(nodes[p].type)) return true; return n.parent === win.i; };
    const items = descendants(nodes, win.i).filter((n) => !inChrome(n));
    // every name the window gives an item: a web view puts a tooltip in title and the words in label (project A TF-090)
    const names = (n) => [...new Set([n.title, n.label, n.value].map(norm).filter(Boolean))];
    return {
      w: win.w, h: win.h,
      texts: items.flatMap(names),
      // a button that opens a menu is a PopUpButton on a Mac (project A TF-090: the theme switch)
      buttons: items.filter((n) => BUTTON.has(n.type) || n.type === 'PopUpButton').map((n) => ({ label: names(n)[0] || '', names: names(n), h: n.h })),
      fields: items.filter((n) => FIELD.has(n.type)).map((n) => ({ label: norm(n.label || n.title || n.value || ''), h: n.h })),
    };
  } finally { await s.close(); }
}

// ---- the mockup, drawn at the window's width -----------------------------------------------------------------------
async function mockupAt(file, width) {
  const { chromium } = await import('playwright');
  const b = await chromium.launch();
  try {
    const p = await b.newPage({ viewport: { width: Math.max(320, Math.round(width)), height: 900 } });
    await p.goto(pathToFileURL(file).href);
    return await p.evaluate(() => {
      // text drawn in a picture (svg) is no text the window can list (project A TF-090)
      const off = (e) => e.closest('[data-tf-state],[hidden],[aria-hidden="true"],script,style,template,svg,[data-tf-sample],[data-tf-value]')
        || getComputedStyle(e).display === 'none' || getComputedStyle(e).visibility === 'hidden' || !e.getClientRects().length;
      const texts = [], buttons = [], fields = [];
      for (const e of document.body.querySelectorAll('*')) {
        if (off(e)) continue;
        const own = [...e.childNodes].filter((c) => c.nodeType === 3).map((c) => c.textContent).join(' ').replace(/\s+/g, ' ').trim();
        if (own.length >= 2 && !/^[\d\s.,:/%+-]+$/.test(own)) texts.push(own);
        const r = e.getBoundingClientRect();
        if (e.matches('button,[role=button],a.btn,input[type=submit],input[type=button]'))
          buttons.push({ label: (e.getAttribute('aria-label') || e.innerText || e.value || '').trim(), h: r.height,
            names: [e.getAttribute('aria-label'), e.innerText, e.value, e.getAttribute('title')].map((x) => (x || '').trim()).filter(Boolean) });
        else if (e.matches('input:not([type=hidden]):not([type=checkbox]):not([type=radio]),select,textarea'))
          fields.push({ label: (e.getAttribute('aria-label') || e.placeholder || e.name || '').trim(), h: r.height });
      }
      return { texts, buttons, fields };
    });
  } finally { await b.close(); }
}

function compare(m, w) {
  const findings = [], has = (t) => w.texts.some((x) => x.includes(t) || (x.length >= 3 && t.includes(x) && x.length >= 0.8 * t.length));
  let compared = 0;
  for (const t of [...new Set(m.texts.map(norm))]) {
    compared++;
    if (!has(t)) findings.push({ class: 'text', key: t.slice(0, 60), detail: `"${t.slice(0, 60)}" is in the mockup and not on the window` });
  }
  const ratios = [];
  const pairs = [];
  for (const mb of m.buttons) {
    const l = norm(mb.label); if (!l) continue;
    compared++;
    const mn = [...new Set([l, ...(mb.names || []).map(norm)])].filter(Boolean);   // by any name on either side (TF-090)
    const wb = w.buttons.find((x) => (x.names || [x.label]).some((y) => mn.includes(y))) || w.buttons.find((x) => (x.names || [x.label]).some((y) => mn.some((z) => y.includes(z))));
    if (!wb) { findings.push({ class: 'control', key: l, detail: `the button "${l}" is in the mockup and not on the window` }); continue; }
    pairs.push([l, mb.h, wb.h]); ratios.push(wb.h / mb.h);
  }
  if (m.fields.length) {
    compared++;
    if (w.fields.length < m.fields.length)
      findings.push({ class: 'control', key: 'fields', detail: `the mockup draws ${m.fields.length} field(s), the window has ${w.fields.length}` });
    m.fields.forEach((f, i) => { if (w.fields[i]) { pairs.push([f.label || `field ${i + 1}`, f.h, w.fields[i].h]); ratios.push(w.fields[i].h / f.h); } });
  }
  const zoom = ratios.length ? ratios.sort((a, b) => a - b)[Math.floor(ratios.length / 2)] : 1;
  for (const [l, mh, wh] of pairs) {
    const r = wh / mh / zoom;
    if (mh > 0 && (r < 0.7 || r > 1.4))
      findings.push({ class: 'size', key: l, detail: `"${l}" is ${Math.round(wh)} pt tall on the window and ${Math.round(mh)} px in the mockup (zoom ${zoom.toFixed(2)})` });
  }
  return { findings, compared, zoom };
}

const results = [];
let win = null, winErr = '';
try { win = await windowNow(); if (win.error) winErr = win.error; } catch (e) { winErr = `Appium: ${e.message}`; }
// which screen is on view: the only one given, else the one whose mockup text the window shows most (a test profile
// that remembers its sign-in opens past Sign in: project A, 9 Dec 2026); under half of its text found: none is
const drawn = {};
let onView = 0;
if (!winErr && screens.length > 1) {
  const share = [];
  for (const [i, sc] of screens.entries()) {
    const f = mockupOf(sc.name); if (!f) { share.push(-1); continue; }
    drawn[i] = await mockupAt(f, win.w);
    const t = [...new Set(drawn[i].texts.map(norm))].filter(Boolean);
    share.push(t.length ? t.filter((x) => win.texts.some((y) => y.includes(x))).length / t.length : 0);
  }
  onView = share.indexOf(Math.max(...share));
  if (share[onView] < 0.5) onView = -1;
}
for (const [i, sc] of screens.entries()) {
  const file = mockupOf(sc.name);
  const base = { screen: sc.name, route: sc.route, mockup: file, head: 'maccatalyst', widths: [] };
  if (!file) { results.push({ ...base, verdict: 'NO-MOCKUP', findings: [] }); continue; }
  if (i !== onView || winErr) {
    const error = winErr || 'a Mac head shows one screen at a time; this one was not on view (compare it on the web or Windows head)';
    results.push({ ...base, verdict: 'NOT-MEASURED', findings: [], widths: [{ width: 0, error }] }); continue;
  }
  const m = drawn[i] || await mockupAt(file, win.w);
  const { findings, compared, zoom } = compare(m, win);
  const verdict = compared < 3 ? 'UNGRADEABLE' : findings.length ? 'FAIL' : 'PASS';
  findings.forEach((f) => { f.width = Math.round(win.w); });
  results.push({ ...base, verdict, findings, widths: [{ width: Math.round(win.w), findings }],
    coverage: { compared, mockup_texts: m.texts.length, mockup_buttons: m.buttons.length, mockup_fields: m.fields.length, window_items: win.texts.length, zoom: +zoom.toFixed(2) } });
}
for (const r of results) {
  const why = r.verdict === 'NOT-MEASURED' ? `: ${r.widths[0].error}` : r.coverage ? ` (${r.coverage.compared} compared at ${r.widths[0].width} pt)` : '';
  console.log(`${r.verdict.padEnd(12)} ${r.screen}${why}`);
  for (const f of r.findings) console.log(`  ${f.class}: ${f.detail}`);
}
if (JSON_OUT) { mkdirSync(dirname(JSON_OUT), { recursive: true }); writeFileSync(JSON_OUT, JSON.stringify({ head: 'maccatalyst', screens: results }, null, 2)); }
process.exit(results.some((r) => r.verdict === 'FAIL') ? 5 : results.every((r) => r.verdict === 'PASS') ? 0 : 6);
