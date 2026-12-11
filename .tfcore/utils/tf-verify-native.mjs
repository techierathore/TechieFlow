// tf-verify-native.mjs — the render and visual checks on a MAUI Mac Catalyst head, over Appium mac2.
// Run through tf-verify-screens.sh --appium <url>.
//
// The native twin of tf-verify-screens.mjs: the same list.json in, the same screens.json out (mode
// "appium"), graded by the verdict as a web one. The mockup's
// data-testid anchors are looked for as AutomationId (the accessibility identifier the Mac shows).
//   render  every anchored control is present and shows something (text, a value, or content
//           inside it); an anchored list has rows; the window is not blank; no error bar.
//   visual  no two visible controls overlap; no anchored control has zero size or sits outside
//           the window. (A native window has no stylesheet and no sideways page scroll to check.)
// A web view head (Blazor Hybrid; boot.json webview, or --no-names): no data-testid reaches mac2, so controls are not
// matched by name; blank window, error bar (--error-text), overlap and the shot are checked, and each screen records
// anchors_not_measured (owner decision A, 2026-10-07).
// A screen is reached by clicking the control whose AutomationId is nav-<screen name>, else the tab, button, link or
// list item labelled with its name, else the labels the list read from the code (list.json `nav`; --nav "<screen>=<a>><b>"
// gives them by hand); a tab of another screen opens its parent, then its tab (project A TF-088). Only a "/" screen
// may be the one the app opens on; any other nothing reached is UNREACHABLE, with a shot of where it stopped (Lekhak
// TF-027). Another project's screen is skipped. Each screen is measured at every --widths (default 1280,390), the
// window resized through macOS and shot alone by its window number.
// --from-source a.xml,b.xml grades saved page sources instead of a running app (one screen per
// file, no screenshot), for the self-tests.
// An opaque web view (Chatur TF-016, Sevak TF-014): mac2 may show a BlazorWebView as one empty element or unlabelled
// controls, so nothing inside can be clicked (typing by screen position is not allowed): a screen nothing reached there
// is NOT-MEASURED, never UNREACHABLE.
// Sign in: with --user and --password, or the test settings' Verify:Login:User / Password / TestUser, the first
// screen's user and password fields are found inside the app's window and typed into (s.type, the way a Blazor
// Hybrid form takes text, Lekhak TF-026), then its "Sign in" or "Log in" button is clicked. A first screen with no
// password field and no such button is a window already signed in (project A TF-074). screens.json `login` says
// whether that worked and why not. When it did not, every screen nothing reached is NOT-MEASURED with that reason.
// Chatur TF-063: else the usage guide's owner-role test user (tf-testsettings.mjs); the ways to a screen beyond the
// code's path, signing out and in, seeds and a restart are in tf-native-reach.mjs.
// Project A TF-074 also: a screen the code's labels do not reach is reached by the toolbar, tab or menu control
// named for it (label or title, which is where a web view puts a tooltip; "Home" for "Home (Grower)"), on view or
// inside a menu on view, opened in turn.

import { spawnSync } from 'node:child_process';
import { nativeReach } from './tf-native-reach.mjs';
import { existsSync, mkdirSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { basename, dirname, join, normalize, resolve } from 'node:path';
import { openSession, bootEnv, bootRecord, launchArgs, parseSource, descendants, appPid, resizeWindow, windowShot, macWindow } from './tf-appium.mjs';
import { grade as gradeWindow } from './tf-native-grade.mjs';
const { setting } = await import('./tf-testsettings.mjs').catch(() => ({ setting: () => '' }));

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
  nav: s.nav || null, project: s.project || '', key: s.key ?? keyOf(s.route), role: s.role || '', variant_of: s.variant_of || '', tab: s.tab || '', tab_of: s.tab_of || '', seed: s.seed || '' }));
// clicks to a screen (or a tab's parent) the code gives none for: --nav "<screen>=<a>><b>", Verify:Nav:<screen>
const navs = Object.fromEntries(args('--nav').map((n) => n.split('=')).filter((x) => x.length > 1).map(([k, ...v]) => [k.trim(), v.join('=')]));
for (const sc of screens) { const v = navs[sc.name] || setting(`Verify:Nav:${sc.name}`) || (sc.tab_of && setting(`Verify:Nav:${sc.tab_of}`)); if (v) { sc.nav = String(v).split('>').map((x) => x.trim()).filter(Boolean); sc.nav_given = true; } }
if (LIST) LINKS = JSON.parse(readFileSync(LIST, 'utf8')).links || [];
const AFTER_SIGNIN = LIST ? JSON.parse(readFileSync(LIST, 'utf8')).after_sign_in || '' : '';
const TRIGGERS = LIST ? JSON.parse(readFileSync(LIST, 'utf8')).menu_triggers || [] : [];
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

const grade = (nodes, anchors) => gradeWindow(nodes, anchors, { windowOf, inChrome, shows, LISTS, LEAF, ERROR_TEXTS, WEB_CONTROLS, NO_NAMES });

// no labelled control inside the window's content: a web view mac2 cannot see into
function opaque(nodes) {
  const win = windowOf(nodes);
  return !!win && !descendants(nodes, win.i).some((n) => !inChrome(nodes, n) && WEB_CONTROLS.has(n.type) && shows(n));
}
const USER = arg('--user', '') || setting('Verify:Login:User'), PASSWORD = arg('--password', '') || (arg('--user') ? '' : setting('Verify:Login:Password'));
const LOGIN_PATH = arg('--login-path', '') || setting('Verify:Login:Path');
const SIGN_OUT = String(arg('--sign-out') || setting('Verify:SignOut') || '').split('>').map((x) => x.trim()).filter(Boolean);
let SIGNIN_SEEN = null, OPENING = '';
const ctlSig = (nodes) => nodes.filter((n) => CLICKABLE.has(n.type) || /TextField/.test(n.type)).map((n) => `${n.type}|${n.label}|${n.title}`).join('\n');
const isLogin = (sc) => !sc.role && (/^(sign in|log in|login)$/i.test(sc.name || '') || (!!LOGIN_PATH && keyOf(sc.route) === keyOf(LOGIN_PATH)));
const LOGIN_ASKED = ['--user', '--password', '--login-path'].some((f) => argv.includes(f)) || !!(USER && PASSWORD);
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
    // the fix the runner's own output calls for, never a guessed permission (TF-073, owner, 5 Dec 2026)
    const alog = `${dirname(BOOT)}/appium-${(APPIUM.match(/:(\d+)/) || [])[1] || ''}.log`;
    const fix = spawnSync('bash', [new URL('./tf-mac-host-check.sh', import.meta.url).pathname, '--session', e.message, 'session', alog], { encoding: 'utf8' }).stdout.trim();
    if (fix) console.log(`  ${fix.replace(/^;\s*/, '')}`);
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
// and MenuButton 16, ToolbarButton 17, MenuItem 54, MenuBarItem 56, Tab 74: a toolbar or menu control (project A TF-074)
const CLICKABLE = new Set(['Button', 'RadioButton', 'Link', 'Cell', 'MenuButton', 'PopUpButton', 'ToolbarButton', 'MenuItem', 'MenuBarItem', 'Tab']);
async function control(win, text) {
  const by = (t) => s.find('-ios predicate string', `elementType IN {9, 10, 14, 16, 17, 42, 54, 56, 74, 75, 80} AND (label ==[c] '${q(t)}' OR title ==[c] '${q(t)}')`, win).catch(() => null);
  const el = await by(text);
  if (el) return el;
  const n = parseSource(await s.source()).find((x) => CLICKABLE.has(x.type) && [x.label, x.title].some((t) => t && bare(t) === bare(text)));
  return n ? by(n.label || n.title) : null;
}
// the sign-in step: fields found in the app's own window, never typed by screen position
async function signIn() {
  const nodes = parseSource(await s.source());
  if (NO_NAMES && opaque(nodes)) return { driven: false, reason: `the Mac head cannot sign in: ${OPAQUE_WHY}` };
  // no password field and no Sign in button, looked at twice: the window is past Sign in already
  const form = (ns) => ns.some((n) => n.type === 'SecureTextField' || (CLICKABLE.has(n.type) && /^(sign in|log in|login)$/.test(bare(n.label || n.title))));
  if (!form(nodes) && hasContent(nodes) && (await sleep(SETTLE), !form(parseSource(await s.source()))))
    return { driven: true, already: true, reason: 'the app was already signed in (its first screen has no sign-in form)' };
  if (!USER || !PASSWORD) return { driven: false, reason: 'no test user: give --user and --password, Verify:Login:TestUser, or a Test users table in the usage guide' };
  const win = await s.find('-ios predicate string', 'elementType == 4').catch(() => null);
  const user = await s.find('-ios predicate string', 'elementType == 49', win).catch(() => null);   // TextField
  const pw = await s.find('-ios predicate string', 'elementType == 50', win).catch(() => null);     // SecureTextField
  if (!user || !pw) return { driven: false, reason: `the first screen has no ${user ? 'password' : 'user'} field the Mac head can see` };
  SIGNIN_SEEN = { nodes: parseSource(await s.source()), png: await s.shot(win).catch(() => '') };   // graded as the sign-in screen (9 Dec)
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
  const usable = LINKS.filter((l) => scopeOk(l) && !NO_OPEN.test(bare(l.label))), seen = new Map([[from ?? '', []]]), todo = [from ?? ''];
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
// The control named for the screen: AutomationId nav-<name>, else its name on a button, link, tab, toolbar or menu
// control ("Home" for "Home (Grower)", "Harvest log" for "Harvest log form"), on view or inside a menu on view:
// each menu is opened in turn, and one that does not hold the name is clicked shut. A menu item that ends the
// session or deletes is never opened. -> a reach() answer, or null when there is no such control.
const NO_OPEN = /^(exit|quit|sign out|log out|logout|close|delete|remove|uninstall)\b/;
const namesOf = (n) => { const a = n.replace(/\s*\([^)]*\)\s*$/, ''); return [...new Set([n, a, a.replace(/\s+(form|screen|page)$/i, '')].filter(Boolean))]; };
async function byName(win, sc, there, target) {
  const name = sc.name, el = await s.find('accessibility id', `nav-${slug(name)}`, win).catch(() => null);
  if (el) {
    const b = onView(parseSource(await s.source())); await s.click((await intoView(win, el)) || el); await sleep(SETTLE);
    return onView(parseSource(await s.source())) !== b || there ? { how: `clicked the control for "${name}"`, win, at: target } : { how: '', win, why: `the click on "nav-${slug(name)}" changed nothing in the window` };
  }
  for (const n of namesOf(name)) if (await control(win, n)) {
    const p = await press(win, n);
    return p.ok ? { how: `clicked the control for "${n}"`, win, at: target } : p.same && there ? { how: `already on view (its control "${n}" keeps it there)`, win, at: target } : { how: '', win, why: p.why };
  }
  const nodes = parseSource(await s.source());
  const inBar = (x) => { for (let p = x.parent; p >= 0; p = nodes[p].parent) if (nodes[p].type === 'MenuBar') return true; return false; };
  const menus = [...new Set(nodes.filter((x) => x.type === 'MenuBarItem' || R.isMenu(x) || (x.type === 'MenuItem' && inBar(x))).map((x) => x.label || x.title).filter((t) => t && !NO_OPEN.test(bare(t))))];
  for (const m of menus.slice(0, 12)) {
    if (!(await press(win, m)).ok) continue;
    for (const n of namesOf(name)) if (await control(win, n)) { const p = await press(win, n); if (p.ok) return { how: `clicked "${m}" > "${n}"`, win, at: target }; }
    await press(win, m);
  }
  return null;
}
// project A TF-088: a tab screen's tab, clicked once its parent draws it
async function openTabMac(win, tab) {
  for (const t0 = Date.now(); Date.now() - t0 < Math.max(RENDER_WAIT, 10000); await sleep(500)) {
    if (await control(win, tab)) return press(win, tab);
  }
  return { ok: false, why: `no "${tab}" tab was drawn in time` };
}
let here = null;   // the screen the checker last reached, when the window does not say
async function reach1(sc, first) {
  const name = sc.name;
  const win = await s.find('-ios predicate string', 'elementType == 4').catch(() => null);
  const at = LINKS.length ? whereAmI(parseSource(await s.source())) ?? here : null;
  const target = sc.key ?? keyOf(sc.route);
  // a click that changes nothing is no step, unless the window already shows the screen: the first one
  // looked at (its own tab or link, clicked on the screen the app opens on), or the one last reached
  // when it has the same route
  // or the screen the app showed once signed in, while the window still shows just that (OPENING): its own control,
  // clicked there, changes nothing (project A's Home, 9 Dec)
  const there = first || (here !== null && sameKey(here, target)) || (!!OPENING && ctlSig(parseSource(await s.source())) === OPENING);
  const path = LINKS.length ? plan(at, target) : null;
  if (path && !path.length) return { how: `already on view (its own links show)`, win, at: target };
  // the clicks the owner gave (--nav, Verify:Nav) first, else the path the code gives (Lekhak TF-027)
  const steps = sc.nav_given ? sc.nav : path || (sc.nav && sc.nav.length ? sc.nav : null);
  if (steps) {
    const done = [];
    for (const [i, label] of steps.entries()) {
      const p = await press(win, label);
      if (p.via) done.push(p.via);
      if (!p.ok && p.same && there && i === steps.length - 1) { done.push(label); break; }
      if (!p.ok && !p.same && !R.ambiguous(label)) {   // inside a menu on view (TF-063)
        const m = await R.inMenu(win, label);
        if (m) { done.push(m, label); continue; }
      }
      if (!p.ok) {   // the code's label is not on view: the control named for the screen, when there is one
        const alt = await byName(win, sc, there, target).catch(() => null);
        if (alt && alt.how) return alt;
        return { how: '', win, why: `the code links "${label}" to it${i ? ` (after ${done.map((x) => `"${x}"`).join(', ')})` : ''}${at ? ` from /${at}` : ''}, and ${p.why}; no control named "${name}" reached it either` };
      }
      done.push(label);
    }
    const now = whereAmI(parseSource(await s.source()));
    if (now && !sameKey(now, target)) return { how: '', win, why: `clicked ${done.map((x) => `"${x}"`).join(' > ')}, and the window shows /${now}, not ${sc.route}` };
    return { how: `clicked ${done.map((x) => `"${x}"`).join(' > ')}`, win, at: target };
  }
  const alt = await byName(win, sc, there, target);
  if (alt) return alt;
  // only the start screen may be the one on view without a click; any other was never shown
  if (first && ['', '/'].includes(String(sc.route || '').trim())) return { how: 'the screen the app opens on', win, at: target };
  return { how: '', win };
}

mkdirSync(SHOTS, { recursive: true });
const results = []; let width = 0;
let PID = !FROM_SOURCE.length && APP_PATH ? appPid(APP_PATH) : 0;
const before = PID ? macWindow(PID) : null;            // put back at the end
let firstDrawn = false;
const R = nativeReach({ s: () => s, keyOf, TRIGGERS, pid: () => PID, setPid: (v) => { PID = v; }, setHere: (v) => { here = v; }, ctlSig, resizeWindow, WIDTHS, press, control, parseSource, bare, NO_OPEN, CLICKABLE, sleep, LINKS, scopeOk, sameKey, reach1, signIn, hasContent, SETTLE, RENDER_WAIT, BUNDLE, APP_PATH, APPIUM, BOOT, bootEnv, launchArgs, bootRecord, appPid });
const LOGIN_KEY = LOGIN_PATH ? keyOf(LOGIN_PATH) : ((screens.find(isLogin) || {}).key ?? keyOf((screens.find(isLogin) || {}).route || '')) || '';
for (const [i, sc] of screens.entries()) {
  // another head's screen: the list says a project the booted one does not include serves it
  if (sc.project && heads.size && !heads.has(normalize(sc.project))) {
    skipped.push({ name: sc.name, route: sc.route, rows: sc.rows, reason: `it is served by ${sc.project}, not by the booted head (${boot.project})` });
    console.log(`SKIP ${sc.name} (${sc.route}) — another head's screen: served by ${sc.project}`);
    continue;
  }
  // project A TF-077: a role's variant of a screen (Home (Grower)) is drawn for that role's user, and this window is
  // signed in as one user: not measured here, never graded against another role's mockup
  if (sc.role) {
    const detail = `not measured: ${sc.name} is the ${sc.role} role's variant of ${sc.variant_of || 'its screen'}, and the Mac window is signed in as one user; grade it on the web head`;
    results.push({ name: sc.name, route: sc.route, mockup: sc.mockup, rows: sc.rows, anchors: anchorsOf(sc.mockup), render: 'NOT-MEASURED', visual: 'n/a',
      widths: [{ width, url: '', status: 0, screenshot: '', render: 'NOT-MEASURED', visual: 'n/a', findings: [{ check: 'render', class: 'not-measured', detail }] }] });
    console.log(`NOT  ${sc.name} (${sc.route}) — render NOT-MEASURED, visual n/a — ${detail}`);
    continue;
  }
  const valued = /\{/.test(sc.route || '') && !(sc.nav && sc.nav.length);   // skipped below, unless a control named for it reaches it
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
      await R.closeExtraWindows();
      if (!LOGIN_ASKED && s) { const l = await R.formWithoutUser(); if (l) { login = l; blockedWhy = l.reason; } }
      if (LOGIN_ASKED) {
        login = await signIn().catch((e) => ({ driven: false, reason: `the sign-in step failed: Appium: ${e.message}` }));
        // a test profile that remembers its sign-in opens past Sign in: with --sign-out (Verify:SignOut) the window
        // is signed out first, so the sign-in screen is graded as drawn (owner, 9 Dec 2026)
        if (login.already && screens.some(isLogin)) {
          const done = await R.signOutFirst(SIGN_OUT);
          if (done.length && (!SIGN_OUT.length || done.length === SIGN_OUT.length)) { await sleep(SETTLE); login = await signIn().catch((e) => ({ driven: false, reason: `the sign-in step failed: Appium: ${e.message}` })); login.reason = `signed out (clicked ${done.map((x) => `"${x}"`).join(' > ')}), then ${login.reason}`; }
        }
        // the screen the app shows once signed in, by its controls, once they stop changing (a page still drawing
        // never matched again: project A's Home, 9 Dec)
        for (const t2 = Date.now(); Date.now() - t2 < Math.max(RENDER_WAIT, 10000);) {
          const a = ctlSig(parseSource(await s.source())); await sleep(SETTLE); OPENING = ctlSig(parseSource(await s.source()));
          if (a === OPENING && OPENING) break;
        }
        console.log(login.driven ? `LOGIN ${login.reason}` : `LOGIN not driven — ${login.reason}; every screen behind Sign in is not measured (grade it on the web or Windows head)`);
        if (!login.driven) blockedWhy = login.reason;
        else if (!login.already && AFTER_SIGNIN && !FROM_SOURCE.length) here = keyOf(AFTER_SIGNIN);
      }
    }
    if (PID && WIDTHS.length && !FROM_SOURCE.length) { resizeWindow(PID, WIDTHS[0], WIDTHS[0] < 700 ? 844 : 800); await sleep(SETTLE); }   // reached at the first width (9 Dec)
    if (!FROM_SOURCE.length) { const b = await R.signInAgain(here, LOGIN_KEY); if (b && !b.driven) blockedWhy = b.why; else if (b && AFTER_SIGNIN) here = keyOf(AFTER_SIGNIN); }
    if (sc.seed && !FROM_SOURCE.length && !blockedWhy) await R.seedFor(sc);
    nav = FROM_SOURCE.length ? { how: `saved source ${FROM_SOURCE[i]}` } : isLogin(sc) && SIGNIN_SEEN ? { how: 'graded as drawn, before the sign-in it took', signin: SIGNIN_SEEN }
      : await R.reach(sc, results.length === 1);
    if (!nav.how && !FROM_SOURCE.length && sc.seed) { const a = await R.afterSeed(sc, nav); nav = a.nav; if (a.blocked) blockedWhy = a.blocked; }
    if (!nav.how && !FROM_SOURCE.length && login && login.driven && !isLogin(sc) && LOGIN_KEY) nav = await R.viaSignOut(sc, nav, LOGIN_KEY, (k) => { here = k; });
    if (sc.tab && nav.how && !FROM_SOURCE.length) {
      const t = await openTabMac(nav.win, sc.tab);
      nav = t.ok ? { ...nav, how: `${nav.how} > tab "${sc.tab}"` } : { how: '', win: nav.win, why: `${sc.tab_of} was opened (${nav.how}), and ${t.why}` };
    }
    here = nav.how ? nav.at ?? null : null;   // not reached: where the window is, is not known
  } catch (e) { nav = { how: '', why: `Appium: ${e.message}` }; here = null; }
  if (valued && !nav.how) {
    results.pop();
    skipped.push({ name: sc.name, route: sc.route, rows: sc.rows, reason: `its route ${sc.route} takes a value and no link in the code reaches it` });
    console.log(`SKIP ${sc.name} (${sc.route}) — its route takes a value and no link in the code reaches it`);
    continue;
  }
  if (!nav.how && !blockedWhy && NO_NAMES && s) {
    try { if (opaque(parseSource(await s.source()))) blockedWhy = `the Mac head cannot go past the first screen: ${OPAQUE_WHY}`; } catch { /* left as unreachable */ }
  }
  if (!nav.how && blockedWhy) {
    const detail = `${sc.name} not measured: ${blockedWhy.startsWith('the Mac head') ? blockedWhy : `on the Mac head ${blockedWhy}`}, so no screen past the first is reached`;
    r.widths.push({ width, url: '', status: 0, screenshot: '', render: 'NOT-MEASURED', visual: 'n/a', findings: [{ check: 'render', class: 'not-measured', detail }] });
  } else if (!nav.how) {
    const detail = nav.why ? `${sc.name} was not reached: ${nav.why}`
      : `no control reaches ${sc.name}: no link to ${sc.route} was found in the code${NO_NAMES ? '' : `; give its tab, flyout item, link or button AutomationId="nav-${slug(sc.name)}"`}, or the label "${sc.name}"`;
    let shot = '';   // TF-088: where it stopped
    if (s && nav.win) { shot = `${SHOTS}/${slug(sc.name)}-unreached-mac.png`; if (!(PID && windowShot(PID, shot))) try { writeFileSync(shot, Buffer.from(await s.shot(nav.win), 'base64')); } catch { shot = ''; } }
    r.widths.push({ width, url: '', status: 0, screenshot: shot, render: 'UNREACHABLE', visual: 'n/a', findings: [{ check: 'render', class: 'other', detail }] });
  } else {
    for (const w of PID && !nav.signin ? WIDTHS : [0]) {
      const shot = `${SHOTS}/${slug(sc.name)}${w ? `-${w}` : ''}-mac.png`;
      let entry;
      try {
        const size = w ? resizeWindow(PID, w, w < 700 ? 844 : 800) : null;
        if (w) await sleep(SETTLE);
        const t0 = Date.now();
        const src = async () => parseSource(FROM_SOURCE.length ? readFileSync(FROM_SOURCE[i], 'utf8') : await s.source());
        let nodes = nav.signin ? nav.signin.nodes : await src();
        while (!FROM_SOURCE.length && !nav.signin && Date.now() - t0 < RENDER_WAIT && !(want.length ? nodes.some((n) => want.includes(n.id)) : hasContent(nodes))) {
          await sleep(300); nodes = await src();
        }
        const g = grade(nodes, want);
        if (g.window) width = g.window.w;
        entry = { width: g.window ? g.window.w : 0, height: g.window ? g.window.h : 0, url: '', status: 200, reached: nav.how, render_wait_ms: Date.now() - t0,
          screenshot: FROM_SOURCE.length ? '' : shot, render: g.render, visual: g.visual, findings: g.findings, anchors_present: g.anchors_present, console_errors: [] };
        if (w) { entry.requested_width = w; if (!size || Math.abs(size.w - w) > 8) entry.width_note = size ? `the window stayed ${size.w} px wide (the app's minimum)` : 'macOS did not resize the window (Accessibility for the terminal)'; }
        if (NO_NAMES) entry.anchors_not_measured = true;
        if (nav.signin) { if (nav.signin.png) writeFileSync(shot, Buffer.from(nav.signin.png, 'base64')); else entry.screenshot = ''; entry.width_note = 'as drawn before signing in'; }
        else if (s) {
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
