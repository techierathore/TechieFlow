// tf-verify-native.mjs — the render and visual checks on a MAUI Mac Catalyst head, over Appium mac2.
// Run through tf-verify-screens.sh --appium <url>, not directly.
//
// The native twin of tf-verify-screens.mjs: the same list.json in, the same screens.json out (mode
// "appium"), so tf-verify-verdict.sh grades a Mac screen exactly as a web one. The mockup's
// data-testid anchors are looked for as AutomationId (the accessibility identifier the Mac shows).
//   render  every anchored control is present and shows something (text, a value, or content
//           inside it); an anchored list has rows; the window is not blank; no error bar.
//   visual  no two visible controls overlap; no anchored control has zero size or sits outside
//           the window. (A native window has no stylesheet and no sideways page scroll to check.)
// A web view head (Blazor Hybrid; boot.json webview, or --no-names): on a Mac neither data-testid
// nor an HTML id reaches mac2, so controls are not matched by name. Everything else runs: blank
// window, error bar (--error-text, repeatable; the defaults are the stock Blazor messages), overlap,
// and the screenshot. Each screen records anchors_not_measured, and the verdict says the name check
// was not measured (owner decision A, 2026-10-07).
// A screen is reached by clicking, inside the app, the control whose AutomationId is
// nav-<screen name> or, failing that, the tab, button, link or list item labelled with the screen's
// name, or by clicking in turn the labels the list read from the code for it (list.json `nav`, from
// tf-verify-list.sh: "Images", or "Users" then "+ Add New User"). Only a screen whose route is "/" may be
// the one the app opens on; any other screen nothing reached is UNREACHABLE and is never graded on
// whatever was on view (Lekhak TF-027: Search results passed on BlogAdmin's Dashboard). A screen the
// list says another project serves (a website page, when the Mac head is the desktop app) is skipped
// as another head's. The session opens the app by its .app path (boot.json app_path, or --app-path)
// when known, else by bundle id. Each screen is measured at every --widths (default 1280,390): the
// window is resized through macOS, the width it really took is recorded (an app's minimum size holds),
// and the screenshot is that window alone, taken by macOS by its window number.
// --from-source a.xml,b.xml grades saved page sources instead of a running app (one screen per
// file, no screenshot): how the self-tests check the grading where there is no Mac.
// An opaque web view (Chatur TF-016, Sevak TF-014): mac2 can show a BlazorWebView's content as one
// empty element, or as controls with no label, so nothing inside it can be found or clicked and the
// head cannot sign in. Typing by screen position would be global input, which is not allowed. A screen
// nothing reached there is NOT-MEASURED, never UNREACHABLE: the verdict grades its rows as not driven.
// Sign in: with --user and --password, the first screen's user and password fields are found inside the
// app's window and typed into (s.type, the way a Blazor Hybrid form takes text, Lekhak TF-026), then its
// "Sign in" or "Log in" button is clicked. screens.json `login` says whether that worked and why not.
// When it did not, every screen nothing reached is NOT-MEASURED with that reason.

import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, normalize, resolve } from 'node:path';
import { openSession, bootEnv, bootRecord, launchArgs, parseSource, descendants, appPid, resizeWindow, windowShot, macWindow } from './tf-appium.mjs';

const argv = process.argv.slice(2);
const arg = (n, d = null) => { const i = argv.indexOf(n); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
const args = (n) => argv.flatMap((a, i) => (a === n && i + 1 < argv.length ? [argv[i + 1]] : []));
const APPIUM = (arg('--appium') || '').replace(/\/$/, '');
// a route as tf_nav.py keys it: '/admin/x/{Id:long}' -> 'admin/x/*'
const keyOf = (r) => String(r || '').split(/[?#]/)[0].replace(/^\/+|\/+$/g, '').toLowerCase().split('/').filter(Boolean).map((g) => (/[{@]/.test(g) ? '*' : g)).join('/');
const BOOT = arg('--boot', 'tests/.artifacts/verify/boot.json');
const boot = existsSync(BOOT) ? JSON.parse(readFileSync(BOOT, 'utf8')) : {};
const BUNDLE = arg('--bundle') || boot.bundle_id || '';
const APP_PATH = arg('--app-path') || boot.app_path || '';
const LIST = arg('--list');
const MOCKUPS = arg('--mockups', 'docs/mockups');
const OUT = arg('--json-out', 'tests/.artifacts/verify/screens.json');
const SHOTS = arg('--shots-dir', 'tests/.artifacts/verify/screens');
const RENDER_WAIT = parseInt(arg('--render-wait', '5000'), 10);
const SETTLE = parseInt(arg('--wait', '1500'), 10);   // after a click, before the first look
const ATTR = arg('--testid-attr', 'data-testid');
const FROM_SOURCE = (arg('--from-source') || '').split(',').filter(Boolean);
const NO_NAMES = argv.includes('--no-names') || boot.webview === true;
const ERROR_TEXTS = [...args('--error-text'), 'An unhandled error has occurred', 'An error has occurred. This application may no longer respond']
  .map((t) => t.toLowerCase());
if (!FROM_SOURCE.length && (!APPIUM || !(BUNDLE || APP_PATH))) { console.error('tf-verify-native: --appium URL and the app (boot.json from tf-verify-boot.sh, --bundle or --app-path) are required'); process.exit(3); }

let screens = [], LINKS = [];
if (LIST && !existsSync(LIST)) { console.error(`tf-verify-native: ${LIST} does not exist; make it first with bash .tfcore/utils/tf-verify-list.sh <App> ui`); process.exit(3); }
if (LIST) screens = (JSON.parse(readFileSync(LIST, 'utf8')).screens || []).map((s) => ({ name: s.name, route: s.route, mockup: s.mockup || '', rows: s.rows || [],
  nav: s.nav || null, project: s.project || '', key: s.key ?? keyOf(s.route) }));
if (LIST) LINKS = JSON.parse(readFileSync(LIST, 'utf8')).links || [];
for (const s of args('--screen')) {
  const m = s.match(/^([^=]+)=(.*)$/);
  if (m) screens.push({ name: m[1], route: m[2], key: keyOf(m[2]), mockup: `${MOCKUPS}/${m[1].toLowerCase().replace(/[^a-z0-9]+/g, '-')}.html`, rows: [] });
}
if (FROM_SOURCE.length && !screens.length) screens = FROM_SOURCE.map((f) => ({ name: basename(f).replace(/\.xml$/, ''), route: '', mockup: '', rows: [] }));
if (!screens.length) { console.error('tf-verify-native: no screens (--list <json> or --screen name=route)'); process.exit(3); }

const WIDTHS = String(arg('--widths', '1280,390')).split(',').map((x) => parseInt(x, 10)).filter((x) => x > 0);
// The booted project and every project it references: a screen another project serves is another head's.
const heads = (() => {
  const out = new Set(); const todo = boot.project ? [dirname(boot.project)] : [];
  while (todo.length) {
    const d = todo.pop().replace(/\/$/, '');
    if (out.has(d)) continue; out.add(d);
    try {
      const proj = readdirSync(d).find((f) => f.endsWith('.csproj'));
      for (const m of readFileSync(`${d}/${proj}`, 'utf8').matchAll(/<ProjectReference\s+Include="([^"]+)"/g))
        todo.push(normalize(join(d, dirname(m[1].replace(/\\/g, '/')))));
    } catch { /* not a project folder */ }
  }
  return out;
})();
const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
const anchorsOf = (mockup) => {   // as tf-verify-screens.mjs: an attribute on an element, not in a style or script
  if (!mockup || !existsSync(mockup)) return null;
  const html = readFileSync(mockup, 'utf8').replace(/<!--[\s\S]*?-->/g, '').replace(/<(style|script)\b[\s\S]*?<\/\1\s*>/gi, '');
  const re = new RegExp(`<[^>]*?\\b${ATTR}\\s*=\\s*["']([^"']+)["']`, 'g');
  const out = new Set(); let m;
  while ((m = re.exec(html))) out.add(m[1]);
  return [...out];
};

const LISTS = new Set(['CollectionView', 'Table', 'Outline']);
const CHROME = new Set(['TabBar', 'Toolbar', 'NavigationBar', 'MenuBar', 'Menu']);
const LEAF = new Set(['Button', 'StaticText', 'TextField', 'SecureTextField', 'TextView', 'Image', 'CheckBox', 'Switch', 'Slider',
  'PopUpButton', 'ComboBox', 'Link', 'RadioButton', 'SegmentedControl', 'Stepper', 'DatePicker', 'ProgressIndicator', 'Cell']);
const WEB_CONTROLS = new Set(['Button', 'Link', 'TextField', 'SecureTextField', 'TextView', 'CheckBox', 'RadioButton', 'PopUpButton', 'ComboBox', 'Heading']);
const shows = (n) => [n.label, n.value, n.title].some((t) => (t || '').trim().length > 0);

function windowOf(nodes) { return nodes.find((n) => n.type === 'Window'); }
// chrome: bars, menus, and what sits directly on the window (its title, its three buttons)
function inChrome(nodes, n) {
  if (n.parent >= 0 && nodes[n.parent].type === 'Window') return true;
  for (let p = n.parent; p >= 0; p = nodes[p].parent) if (CHROME.has(nodes[p].type)) return true;
  return CHROME.has(n.type);
}

// the app has drawn something: text or a control in its content, the window's own title not counted
function hasContent(nodes) {
  const win = windowOf(nodes);
  return !!win && descendants(nodes, win.i).some((n) => !inChrome(nodes, n) && ((n.type === 'StaticText' && shows(n)) || (LEAF.has(n.type) && n.type !== 'StaticText')));
}

function grade(nodes, anchors) {
  const findings = [];
  const win = windowOf(nodes);
  const inside = win ? descendants(nodes, win.i) : [];
  const content = inside.filter((n) => !inChrome(nodes, n));
  const out = { anchors: [] };
  for (const id of NO_NAMES ? [] : anchors || []) {
    const n = inside.find((x) => x.id === id);
    if (!n) { out.anchors.push({ id, present: false }); findings.push({ check: 'render', class: 'blank-data', detail: `anchored control "${id}" is not on the screen (no AutomationId="${id}")` }); continue; }
    const sub = descendants(nodes, n.i);
    const lists = [n, ...sub].filter((x) => LISTS.has(x.type));
    const cells = sub.filter((x) => x.type === 'Cell').length;
    const filled = shows(n) || sub.some((x) => shows(x) || x.type === 'Cell' || x.type === 'Image' || x.type === 'TextField');
    out.anchors.push({ id, present: true, type: n.type, filled, x: n.x, y: n.y, w: n.w, h: n.h, rows: lists.length ? cells : undefined });
    if (lists.length && cells === 0) findings.push({ check: 'render', class: 'zero-rows', detail: `list "${id}" (${lists[0].type}) has no rows` });
    else if (!filled) findings.push({ check: 'render', class: 'blank-data', detail: `anchored control "${id}" (${n.type}) is empty` });
    if (n.w === 0 || n.h === 0) findings.push({ check: 'visual', class: 'clipped', detail: `anchored control "${id}" has zero ${n.w === 0 ? 'width' : 'height'}` });
    else if (win && (n.x < win.x - 2 || n.y < win.y - 2 || n.x + n.w > win.x + win.w + 2 || n.y + n.h > win.y + win.h + 2)) findings.push({ check: 'visual', class: 'offscreen', detail: `anchored control "${id}" sits outside the window` });
  }
  // the error bar: shown text naming the app's own crash (a hidden bar is not in the tree at all)
  const bar = content.find((n) => n.w > 0 && n.h > 0 && ERROR_TEXTS.some((t) => [n.label, n.value].some((v) => (v || '').toLowerCase().includes(t))));
  if (bar) findings.push({ check: 'render', class: 'exception', detail: `the application's error bar is showing ("${(bar.label || bar.value).slice(0, 80)}")` });
  if (!win) findings.push({ check: 'render', class: 'blank-data', detail: 'the app has no window open' });
  else if (!content.some((n) => (n.type === 'StaticText' && shows(n)) || (LEAF.has(n.type) && n.type !== 'StaticText'))) findings.push({ check: 'render', class: 'blank-data', detail: 'the window is blank (no text, no control)' });
  // overlap: visible leaf controls, never a control and one inside it; the same thresholds as the web
  // check, on the rectangle each one PAINTS in. The tree gives a text its full size even where its box
  // cuts it off: a table cell's comment, drawn as "Seeded approved…" in a 50 pt row, reported 170 pt
  // and "overlapped" the button under the table (Lekhak Comments, 2026-10-07). So each rectangle is
  // cut to every container's; the tree says nothing of overflow, so text that truly spills out of its
  // box is not seen here.
  const clip = (n) => {
    let x1 = n.x, y1 = n.y, x2 = n.x + n.w, y2 = n.y + n.h;
    for (let p = n.parent; p >= 0 && nodes[p].type !== 'Window'; p = nodes[p].parent) {
      const a = nodes[p]; if (a.w <= 0 || a.h <= 0) continue;
      x1 = Math.max(x1, a.x); y1 = Math.max(y1, a.y); x2 = Math.min(x2, a.x + a.w); y2 = Math.min(y2, a.y + a.h);
    }
    return { ...n, x: x1, y: y1, w: Math.max(0, x2 - x1), h: Math.max(0, y2 - y1) };
  };
  // In a web view plain text is not compared, as the web check compares controls only (links,
  // buttons, fields, headings): the tree does not say a box scrolls, so the lines of a scrolled log
  // report places under the next card (Lekhak AI Story Studio, 2026-10-07).
  const kinds = NO_NAMES ? WEB_CONTROLS : LEAF;
  const boxes = content.filter((n) => kinds.has(n.type) && n.w > 0 && n.h > 0).map(clip).filter((n) => n.w > 0 && n.h > 0);
  const anc = (a, b) => { for (let p = b.parent; p >= 0; p = nodes[p].parent) if (p === a.i) return true; return false; };
  let overlaps = 0;
  for (let i = 0; i < boxes.length && overlaps < 5; i++) for (let j = i + 1; j < boxes.length && overlaps < 5; j++) {
    const a = boxes[i], b = boxes[j];
    if (anc(a, b) || anc(b, a)) continue;
    const ix = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), iy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
    if (ix <= 4 || iy <= 4) continue;
    const r = (ix * iy) / Math.min(a.w * a.h, b.w * b.h);
    if (r > 0.9 || r < 0.25) continue;
    overlaps++;
    const nm = (e) => e.id || `${e.type} "${(e.label || e.value || '').slice(0, 40)}"`;
    findings.push({ check: 'visual', class: 'overlap', detail: `${nm(a)} overlaps ${nm(b)}` });
  }
  const render = findings.some((f) => f.class === 'exception') ? 'ERROR' : findings.some((f) => f.check === 'render') ? 'EMPTY' : 'OK';
  const visual = findings.some((f) => f.check === 'visual') ? 'FAIL' : 'OK';
  return { render, visual, findings, anchors_present: out.anchors.filter((a) => a.present).length, window: win ? { w: win.w, h: win.h } : null };
}

// no labelled control inside the window's content: a web view mac2 cannot see into
function opaque(nodes) {
  const win = windowOf(nodes);
  return !!win && !descendants(nodes, win.i).some((n) => !inChrome(nodes, n) && WEB_CONTROLS.has(n.type) && shows(n));
}
const LOGIN_ASKED = ['--user', '--password', '--login-path'].some((f) => argv.includes(f));
const USER = arg('--user', ''), PASSWORD = arg('--password', '');
const OPAQUE_WHY = 'Appium sees the web view as one empty element, so no field, link or button inside it can be found';
let login = LOGIN_ASKED ? { driven: false, reason: 'not tried' } : null;
let blockedWhy = '';   // set once the head is known unable to go past the first screen

const skipped = [];
function writeOut(results, extra = {}, width = 0) {
  const summary = {
    mode: 'appium', base: APPIUM, bundle_id: BUNDLE, widths: width ? [width] : [],
    login, screens: results, skipped,
    anchors_not_measured: NO_NAMES,
    summary: {
      screens: results.length, skipped: skipped.length,
      render_ok: results.filter((r) => r.render === 'OK').length,
      render_fail: results.filter((r) => r.render === 'EMPTY' || r.render === 'ERROR').length,
      unreachable: results.filter((r) => r.render === 'UNREACHABLE').length,
      not_measured: results.filter((r) => r.render === 'NOT-MEASURED').length,
      visual_ok: results.filter((r) => r.visual === 'OK').length,
      visual_fail: results.filter((r) => r.visual === 'FAIL').length,
    },
    ...extra,
  };
  mkdirSync(dirname(resolve(OUT)), { recursive: true });
  writeFileSync(OUT, JSON.stringify(summary, null, 2));
  return summary;
}

let s = null;
if (!FROM_SOURCE.length) {
  try { s = await openSession(APPIUM, { bundleId: BUNDLE, appPath: APP_PATH, environment: bootEnv(BOOT), launch: launchArgs(bootRecord(BOOT)) }); }   // Sevak TF-013, TrStudio TF-013
  catch (e) {
    console.log(`UNREACHABLE appium ${APPIUM} (${APP_PATH || BUNDLE}): ${e.message}`);
    console.log('  a mac2 session that cannot start is usually a permission: System Settings > Privacy & Security > Accessibility (the terminal, and WebDriverAgentRunner-Runner)');
    writeOut(screens.map((x) => ({ ...x, anchors: anchorsOf(x.mockup), render: 'UNREACHABLE', visual: 'n/a', widths: [{ width: 0, render: 'UNREACHABLE', visual: 'n/a', findings: [{ check: 'render', class: 'other', detail: `no Appium session: ${e.message}` }] }] })), { unreachable: true, error: e.message });
    process.exit(2);
  }
}

const sleep = (ms) => new Promise((ok) => setTimeout(ok, ms));
const q = (t) => t.replace(/\\/g, '\\\\').replace(/'/g, "\\'");
// Button 9, RadioButton 10, Link 42 (a web view's menu), Cell 75: the control labelled `text`, else the one
// whose label is that text with only icons or punctuation around it (a menu link reads "📷 Images" for the
// code's "Images", a link "Forgot password?"). Never one that holds the text as a word of a longer label:
// "Account" is not "Create an account" (TrStudio, 16 Nov: the Register screen was graded as Account).
const bare = (t) => String(t || '').toLowerCase().replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$/gu, '').replace(/\s+/g, ' ');
const CLICKABLE = new Set(['Button', 'RadioButton', 'Link', 'Cell']);
async function control(win, text) {
  const by = (t) => s.find('-ios predicate string', `elementType IN {9, 10, 42, 75} AND (label ==[c] '${q(t)}' OR title ==[c] '${q(t)}')`, win).catch(() => null);
  const el = await by(text);
  if (el) return el;
  const n = parseSource(await s.source()).find((x) => CLICKABLE.has(x.type) && [x.label, x.title].some((t) => t && bare(t) === bare(text)));
  return n ? by(n.label || n.title) : null;
}
// the sign-in step: fields found in the app's own window, never typed by screen position
async function signIn() {
  const nodes = parseSource(await s.source());
  if (NO_NAMES && opaque(nodes)) return { driven: false, reason: `the Mac head cannot sign in: ${OPAQUE_WHY}` };
  if (!USER || !PASSWORD) return { driven: false, reason: 'the Mac head signs in only with both --user and --password' };
  const win = await s.find('-ios predicate string', 'elementType == 4').catch(() => null);
  const user = await s.find('-ios predicate string', 'elementType == 49', win).catch(() => null);   // TextField
  const pw = await s.find('-ios predicate string', 'elementType == 50', win).catch(() => null);     // SecureTextField
  if (!user || !pw) return { driven: false, reason: `the first screen has no ${user ? 'password' : 'user'} field the Mac head can see` };
  await s.type(user, USER); await s.type(pw, PASSWORD);
  const btn = await control(win, 'Sign in') || await control(win, 'Log in');
  if (!btn) return { driven: false, reason: 'no "Sign in" or "Log in" button on the first screen' };
  await s.click(btn);
  const t0 = Date.now();
  while (Date.now() - t0 < Math.max(RENDER_WAIT, 10000)) {
    await sleep(500);
    if (!parseSource(await s.source()).some((n) => n.type === 'SecureTextField')) return { driven: true, reason: `signed in as ${USER} in the app's window` };
  }
  return { driven: false, reason: `still on the sign-in screen ${Math.round((Date.now() - t0) / 1000)} s after "Sign in" was clicked` };
}
// --- reaching a screen (TrStudio TF-004, TF-006, TF-007) ---------------------------------------------
// Which screen is on view: the page whose own links (list.json `links`, from tf_nav.py) are all on view,
// the one with the most of them; none when no page's links all show. The path is planned from there over
// the links: a page's own links from that page, a menu's from any screen. Each control is scrolled into
// the window before it is clicked, and a click that changes nothing in the window is no step: the screen
// is not reached, with that reason. A label not on view is looked for again after a "Switch to …" control
// (a surface switch) is pressed.
const sameKey = (a, b) => { const x = a.split('/'), y = b.split('/'); return x.length === y.length && x.every((g, i) => g === y[i] || g === '*' || y[i] === '*'); };
const scopeOk = (l) => !l.project || !heads.size || heads.has(normalize(l.project));
const onView = (nodes) => nodes.filter((n) => n.type !== 'Window').map((n) => `${n.type}|${n.label}|${n.title}|${n.value}`).join('\n');
const showsLabel = (nodes, lab) => { const t = lab.toLowerCase(); return nodes.some((n) => [n.label, n.title].some((x) => (x || '').toLowerCase().includes(t))); };
// A label the menu also carries says nothing about the screen (TrStudio, 16 Nov: Model Sources' own links are
// two menu items, so every management screen read as Model Sources): only a page's other labels count.
function whereAmI(nodes) {
  const own = {}, menu = new Set(LINKS.filter((l) => !l.from).map((l) => l.label));
  for (const l of LINKS) if (l.from && scopeOk(l) && !menu.has(l.label)) (own[l.from] = own[l.from] || new Set()).add(l.label);
  const all = Object.entries(own).filter(([, labs]) => [...labs].every((x) => showsLabel(nodes, x))).sort((a, b) => b[1].size - a[1].size);
  return all.length && (all.length === 1 || all[0][1].size > all[1][1].size) ? all[0][0] : null;
}
function plan(from, to) {
  if (from !== null && sameKey(from, to)) return [];
  const usable = LINKS.filter(scopeOk), seen = new Map([[from ?? '', []]]), todo = [from ?? ''];
  while (todo.length) {
    const cur = todo.shift();
    for (const l of usable) {
      if (l.from && !(cur && sameKey(l.from, cur))) continue;
      if ([...seen.keys()].some((k) => k && sameKey(k, l.to))) continue;
      const p = [...seen.get(cur), l.label];
      if (sameKey(l.to, to)) return p;
      seen.set(l.to, p); todo.push(l.to);
    }
  }
  return null;
}
// scrolls the window's content until the control's centre is inside it; `again` finds the control anew,
// because a handle kept across a scroll can go on reporting the old rectangle; returns the handle, or null.
// mac2's scroll delta is in points (a negative one shows what is below) and goes to the element it is aimed
// at: the web view, else a scroll view, else the window (aimed at the window, TrStudio's page did not move).
async function intoView(win, el, again = null) {
  let dir = -1, last = Infinity, pane = null;
  for (let k = 0; k < 8; k++) {
    if (k && again) el = (await again()) || el;
    const r = await s.call('GET', `/element/${el}/rect`).catch(() => null), w = win && await s.call('GET', `/element/${win}/rect`).catch(() => null);
    if (!r || !w) return el;   // no rectangle to go by: clicked as before
    const cy = r.y + r.height / 2, below = cy > w.y + w.height - 4, off = cy < w.y + 28 ? w.y + 28 - cy : below ? cy - (w.y + w.height - 4) : 0;
    if (!off) return el;
    if (off >= last) dir = -dir; else dir = below ? -1 : 1;   // the way that brings it closer; the other once it does not
    last = off;
    pane = pane || await s.find('-ios predicate string', 'elementType == 58', win).catch(() => null) || await s.find('-ios predicate string', 'elementType == 46', win).catch(() => null) || win;
    await s.call('POST', '/execute/sync', { script: 'macos: scroll', args: [{ elementId: pane, deltaX: 0, deltaY: dir * Math.ceil(off + 60) }] }).catch(() => {});
    await sleep(500);
  }
  return null;
}
async function press(win, label) {   // -> { ok, via, why }
  let el = await control(win, label), via = '';
  if (!el) {
    const sw = await s.find('-ios predicate string', "elementType IN {9, 10, 42, 75} AND (label BEGINSWITH[c] 'Switch to' OR title BEGINSWITH[c] 'Switch to')", win).catch(() => null);
    if (sw) {
      via = (await s.call('GET', `/element/${sw}/attribute/label`).catch(() => '')) || (await s.call('GET', `/element/${sw}/attribute/title`).catch(() => '')) || 'Switch to';
      const b = onView(parseSource(await s.source()));
      const swIn = await intoView(win, sw, () => s.find('-ios predicate string', `elementType IN {9, 10, 42, 75} AND label ==[c] '${q(via)}'`, win).catch(() => null));
      if (!swIn) return { ok: false, why: `"${via}" could not be scrolled into the window` };
      await s.click(swIn); await sleep(SETTLE);
      if (onView(parseSource(await s.source())) === b) return { ok: false, why: `the click on "${via}" changed nothing in the window` };
      el = await control(win, label);
    }
  }
  if (!el) return { ok: false, via, why: `no "${label}" control was on view${via ? ` after "${via}"` : ''}` };
  el = await intoView(win, el, () => control(win, label));
  if (!el) return { ok: false, via, why: `"${label}" sits outside the window and could not be scrolled into it` };
  const before = onView(parseSource(await s.source()));
  await s.click(el); await sleep(SETTLE);
  let after = onView(parseSource(await s.source()));
  for (const t0 = Date.now(); after === before && Date.now() - t0 < 3000; after = onView(parseSource(await s.source()))) await sleep(300);
  return after === before ? { ok: false, via, same: true, why: `the click on "${label}" changed nothing in the window` } : { ok: true, via };
}
let here = null;   // the screen the checker last reached, when the window does not say
async function reach(sc, first) {
  const name = sc.name;
  const win = await s.find('-ios predicate string', 'elementType == 4').catch(() => null);
  const at = LINKS.length ? whereAmI(parseSource(await s.source())) ?? here : null;
  const target = sc.key ?? keyOf(sc.route);
  // a click that changes nothing is no step, unless the window already shows the screen: the first one
  // looked at (its own tab or link, clicked on the screen the app opens on), or the one last reached
  // when it has the same route
  const there = first || (here !== null && sameKey(here, target));
  const path = LINKS.length ? plan(at, target) : null;
  if (path && !path.length) return { how: `already on view (its own links show)`, win, at: target };
  const steps = path || (sc.nav && sc.nav.length ? sc.nav : null);   // the path the code gives (Lekhak TF-027)
  if (steps) {
    const done = [];
    for (const [i, label] of steps.entries()) {
      const p = await press(win, label);
      if (p.via) done.push(p.via);
      if (!p.ok && p.same && there && i === steps.length - 1) { done.push(label); break; }
      if (!p.ok) return { how: '', win, why: `the code links "${label}" to it${i ? ` (after ${done.map((x) => `"${x}"`).join(', ')})` : ''}${at ? ` from /${at}` : ''}, and ${p.why}` };
      done.push(label);
    }
    const now = whereAmI(parseSource(await s.source()));
    if (now && !sameKey(now, target)) return { how: '', win, why: `clicked ${done.map((x) => `"${x}"`).join(' > ')}, and the window shows /${now}, not ${sc.route}` };
    return { how: `clicked ${done.map((x) => `"${x}"`).join(' > ')}`, win, at: target };
  }
  const el = await s.find('accessibility id', `nav-${slug(name)}`, win).catch(() => null);
  if (el || await control(win, name)) {
    const p = el ? await (async () => { const b = onView(parseSource(await s.source())); await s.click((await intoView(win, el)) || el); await sleep(SETTLE); const ok = onView(parseSource(await s.source())) !== b; return { ok, same: !ok, why: `the click on "nav-${slug(name)}" changed nothing in the window` }; })() : await press(win, name);
    return p.ok || (p.same && there) ? { how: `clicked the control for "${name}"`, win, at: target } : { how: '', win, why: p.why };
  }
  // only the start screen may be the one on view without a click; any other was never shown
  if (first && ['', '/'].includes(String(sc.route || '').trim())) return { how: 'the screen the app opens on', win, at: target };
  return { how: '', win };
}

mkdirSync(SHOTS, { recursive: true });
const results = []; let width = 0;
const PID = !FROM_SOURCE.length && APP_PATH ? appPid(APP_PATH) : 0;
const before = PID ? macWindow(PID) : null;            // put back at the end
let firstDrawn = false;
for (const [i, sc] of screens.entries()) {
  // another head's screen: the list says a project the booted one does not include serves it
  if (sc.project && heads.size && !heads.has(normalize(sc.project))) {
    skipped.push({ name: sc.name, route: sc.route, rows: sc.rows, reason: `it is served by ${sc.project}, not by the booted head (${boot.project})` });
    console.log(`SKIP ${sc.name} (${sc.route}) — another head's screen: served by ${sc.project}`);
    continue;
  }
  if (/\{/.test(sc.route || '') && !(sc.nav && sc.nav.length)) {
    skipped.push({ name: sc.name, route: sc.route, rows: sc.rows, reason: `its route ${sc.route} takes a value and no link in the code reaches it` });
    console.log(`SKIP ${sc.name} (${sc.route}) — its route takes a value and no link in the code reaches it`);
    continue;
  }
  const r = { name: sc.name, route: sc.route, mockup: sc.mockup, rows: sc.rows, anchors: anchorsOf(sc.mockup), widths: [] };
  if (NO_NAMES) r.anchors_not_measured = true;
  results.push(r);
  const want = NO_NAMES ? [] : r.anchors || [];
  let nav;
  try {
    // the first look: opening the session starts the app again, and a web view took about eight
    // seconds to draw its first page, menu included (2026-10-07). Wait for it before looking for the menu.
    if (s && !firstDrawn) {
      const t1 = Date.now(); while (Date.now() - t1 < Math.max(RENDER_WAIT, 20000) && !hasContent(parseSource(await s.source()))) await sleep(300); firstDrawn = true;
      if (LOGIN_ASKED) {
        login = await signIn().catch((e) => ({ driven: false, reason: `the sign-in step failed: Appium: ${e.message}` }));
        console.log(login.driven ? `LOGIN ${login.reason}` : `LOGIN not driven — ${login.reason}; every screen behind Sign in is not measured (grade it on the web or Windows head)`);
        if (!login.driven) blockedWhy = login.reason;
      }
    }
    nav = FROM_SOURCE.length ? { how: `saved source ${FROM_SOURCE[i]}` } : await reach(sc, results.length === 1);
    here = nav.how ? nav.at ?? null : null;   // not reached: where the window is, is not known
  } catch (e) { nav = { how: '', why: `Appium: ${e.message}` }; here = null; }
  if (!nav.how && !blockedWhy && NO_NAMES && s) {
    try { if (opaque(parseSource(await s.source()))) blockedWhy = `the Mac head cannot go past the first screen: ${OPAQUE_WHY}`; } catch { /* left as unreachable */ }
  }
  if (!nav.how && blockedWhy) {
    const detail = `${sc.name} not measured: ${blockedWhy.startsWith('the Mac head') ? blockedWhy : `on the Mac head ${blockedWhy}`}, so no screen past the first is reached`;
    r.widths.push({ width, url: '', status: 0, screenshot: '', render: 'NOT-MEASURED', visual: 'n/a', findings: [{ check: 'render', class: 'not-measured', detail }] });
  } else if (!nav.how) {
    const detail = nav.why ? `${sc.name} was not reached: ${nav.why}`
      : `no control reaches ${sc.name}: no link to ${sc.route} was found in the code${NO_NAMES ? '' : `; give its tab, flyout item, link or button AutomationId="nav-${slug(sc.name)}"`}, or the label "${sc.name}"`;
    r.widths.push({ width, url: '', status: 0, screenshot: '', render: 'UNREACHABLE', visual: 'n/a', findings: [{ check: 'render', class: 'other', detail }] });
  } else {
    for (const w of PID ? WIDTHS : [0]) {
      const shot = `${SHOTS}/${slug(sc.name)}${w ? `-${w}` : ''}-mac.png`;
      let entry;
      try {
        const size = w ? resizeWindow(PID, w, w < 700 ? 844 : 800) : null;
        if (w) await sleep(SETTLE);
        const t0 = Date.now();
        const src = async () => parseSource(FROM_SOURCE.length ? readFileSync(FROM_SOURCE[i], 'utf8') : await s.source());
        let nodes = await src();
        while (!FROM_SOURCE.length && Date.now() - t0 < RENDER_WAIT && !(want.length ? nodes.some((n) => want.includes(n.id)) : hasContent(nodes))) {
          await sleep(300); nodes = await src();
        }
        const g = grade(nodes, want);
        if (g.window) width = g.window.w;
        entry = { width: g.window ? g.window.w : 0, height: g.window ? g.window.h : 0, url: '', status: 200, reached: nav.how, render_wait_ms: Date.now() - t0,
          screenshot: FROM_SOURCE.length ? '' : shot, render: g.render, visual: g.visual, findings: g.findings, anchors_present: g.anchors_present, console_errors: [] };
        if (w) { entry.requested_width = w; if (!size || Math.abs(size.w - w) > 8) entry.width_note = size ? `the window stayed ${size.w} px wide (the app's minimum)` : 'macOS did not resize the window (Accessibility for the terminal)'; }
        if (NO_NAMES) entry.anchors_not_measured = true;
        if (s) {
          if (!(PID && windowShot(PID, shot))) {
            try { writeFileSync(shot, Buffer.from(await s.shot(nav.win), 'base64')); } catch (e) { entry.screenshot = ''; }
          }
        }
      } catch (e) {
        entry = { width, url: '', status: 0, screenshot: '', render: 'UNREACHABLE', visual: 'n/a', findings: [{ check: 'render', class: 'other', detail: `Appium: ${e.message}` }] };
      }
      r.widths.push(entry);
    }
  }
  const worst = r.widths.find((e) => e.render !== 'OK') || r.widths[0];
  r.render = worst.render; r.visual = r.widths.some((e) => e.visual === 'FAIL') ? 'FAIL' : worst.visual; r.anchors_n = (r.anchors || []).length;
  const notes = [...new Set(r.widths.flatMap((e) => (e.findings || []).map((f) => f.detail + (e.requested_width ? ` @${e.width}` : ''))))].slice(0, 4);
  const sizes = r.widths.filter((e) => e.requested_width).map((e) => `${e.width}${e.width_note ? ` (asked ${e.requested_width})` : ''}`);
  const names = NO_NAMES ? 'names not measured (web view)' : `${r.anchors_n} anchors${r.mockup && !existsSync(r.mockup) ? ' (no mockup file)' : ''}`;
  console.log(`${r.render === 'OK' && r.visual === 'OK' ? 'OK  ' : r.render === 'NOT-MEASURED' ? 'NOT ' : 'FAIL'} ${r.name} (${r.route}) — render ${r.render}, visual ${r.visual}, ${names}${sizes.length ? `, @${sizes.join('/')}` : ''}${r.widths[0].reached ? ` — ${r.widths[0].reached}` : ''}${notes.length ? ' — ' + notes.join('; ') : ''}`);
}
if (PID && before) resizeWindow(PID, before.w, before.h);
if (s) await s.close();
const out = writeOut(results, {}, width);
console.log(`screens ${out.summary.screens}${skipped.length ? ` (+${skipped.length} skipped)` : ''}: render ${out.summary.render_ok} OK / ${out.summary.render_fail} failed / ${out.summary.unreachable} unreachable / ${out.summary.not_measured} not measured; visual ${out.summary.visual_ok} OK / ${out.summary.visual_fail} failed${NO_NAMES ? '; control names not measured (web view)' : ''}; screenshots ${SHOTS}; JSON ${OUT}`);
process.exit(out.summary.screens && out.summary.unreachable + out.summary.not_measured === out.summary.screens ? 2 : (out.summary.render_fail + out.summary.visual_fail + out.summary.unreachable) ? 5 : 0);
