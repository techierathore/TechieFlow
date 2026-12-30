// tf-appium.mjs — the few WebDriver calls a native head needs, over Node's own fetch (no package).
// Used by tf-verify-native.mjs; an acceptance test of a native head may import it too:
//   import { openSession, parseSource } from '<repo>/.tfcore/utils/tf-appium.mjs';
//   const s = await openSession(process.env.APPIUM_URL, { bundleId: process.env.TF_BUNDLE_ID, appPath: process.env.TF_APP_PATH });
//   await s.click(await s.find('accessibility id', 'save'));  …  await s.close();
// Every control is found inside the app under test by its AutomationId (the accessibility
// identifier); nothing here types or clicks at a screen position. Type into a field with
// `await s.type(el, 'text')`, the one way a Blazor Hybrid form on a Mac took the text.

import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, realpathSync, statSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
// Is this module the program node was started with? Compared as real paths: through a linked folder, or one with a space
// in its name, the two differ as text, and the Mac screen check then did nothing and exited 0 (26 to 28 Dec 2026).
export const isMain = (url) => { try { return realpathSync(process.argv[1]) === realpathSync(fileURLToPath(url)); } catch { return false; } };
// the test settings reader, when it sits beside this file (a fixture or a test folder may copy this file alone)
const { setting } = await import('./tf-testsettings.mjs').catch(() => ({ setting: () => '' }));
// a native screen has no page to mask: a picture is withheld while a test-settings secret is on screen (owner, 30 Nov 2026)
const { secretValues } = await import('./tf-secret-mask.mjs').catch(() => ({ secretValues: () => [] }));

const W3C_EL = 'element-6066-11e4-a52e-4f735466cecf';

async function call(base, method, path, body) {
  const r = await fetch(base + path, {
    method, headers: { 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(300000),
  });
  const j = await r.json().catch(() => ({ value: { message: `HTTP ${r.status}, not JSON` } }));
  if (!r.ok || (j.value && j.value.error)) throw new Error((j.value && j.value.message || `HTTP ${r.status}`).split('\n')[0]);
  return j.value;
}

// A session on the Mac Catalyst app (mac2), by its .app path when it is not running: by bundle id alone
// mac2 answered "could not be found" for a build outside /Applications that macOS had not registered
// (Lekhak TF-003; seen again 2026-10-07); a running app is registered. skipAppKill: the app is
// tf-verify-boot.sh's to stop, so ending the session leaves it running for the next check.
// Sevak TF-013: a mac2 session relaunches the app, so the variables `tf-verify-boot.sh start --env` gave
// `open` have to reach the session too, or the relaunched app opens the owner's real data. They come
// from the boot record's "env" (tests/.artifacts/verify/boot.json, or TF_BOOT_STATE) unless the caller
// passes `environment`; an empty record sends none.
const BOOT_STATE = () => process.env.TF_BOOT_STATE || 'tests/.artifacts/verify/boot.json';
export function bootRecord(path = BOOT_STATE()) { try { return JSON.parse(readFileSync(path, 'utf8')) || {}; } catch { return {}; } }
export function bootEnv(path = BOOT_STATE()) { const e = bootRecord(path).env; return e && typeof e === 'object' ? e : {}; }
// TrStudio TF-013 and TF-014, Sevak TF-013 (30 Nov 2026): the boot started the app with no arguments, and a screen
// check's session closed a running test copy and opened the app on the owner's own library: mac2 relaunches an app
// that is running unless the session names its bundle id with noReset. The project's launch arguments
// (Verify:Launch:Arguments, kept by tf-verify-boot.sh in the boot record as launch_args) go with every launch, and an
// app marked Verify:Launch:NeedsArguments is never launched without them. The record wins; the settings fill a gap.
export function launchArgs(rec = bootRecord()) {
  let args = Array.isArray(rec.launch_args) ? rec.launch_args.map(String) : null;
  if (!args) {
    const s = setting('Verify:Launch:Arguments').trim();
    args = !s ? [] : s.startsWith('[') ? JSON.parse(s).map(String) : (s.match(/"[^"]*"|'[^']*'|\S+/g) || []).map((t) => t.replace(/^(["'])(.*)\1$/, '$2'));
  }
  const needs = typeof rec.needs_args === 'boolean' ? rec.needs_args : /^(true|1|yes)$/i.test(setting('Verify:Launch:NeedsArguments'));
  return { args, needs };
}
// whether a copy of the app runs now: from this .app, or under this bundle id (System Events, which starts nothing)
export function macRunning(bundleId, appPath) {
  if (appPath && appPid(appPath)) return true;
  return !!bundleId && run('osascript', ['-e', `application id "${bundleId.replace(/"/g, '')}" is running`]) === 'true';
}
// The owner's own copy (owner, 1 Dec 2026). With launch arguments set, a copy of the app that runs without them is
// on the owner's own data, and a session by bundle id picks up whichever copy macOS hands it: with the installed app
// open on the owner's library, the check clicked through that library. strayCopies() names every running copy of
// the app (from this .app, or any .app with this bundle id) whose command line does not carry the arguments; a
// session is refused while one runs. Nothing is quit: the copy is the owner's.
export function strayCopies(bundleId, appPath, args) {
  if (!args || !args.length) return [];
  const own = (appPath || '').replace(/\/$/, ''), want = ` ${args.join(' ')} `;
  const idOf = (app) => run('plutil', ['-extract', 'CFBundleIdentifier', 'raw', '-o', '-', `${app}/Contents/Info.plist`]);
  const bid = bundleId || (own ? idOf(own) : ''), ids = new Map(), out = [];
  for (const line of run('ps', ['-A', '-ww', '-o', 'pid=,command=']).split('\n')) {
    const m = line.match(/^\s*(?:(\d+)\s+)?(\/.*?\.app)\/Contents\/MacOS\/(.*)$/);
    if (!m) continue;
    if (m[2] !== own) { if (!bid) continue; if (!ids.has(m[2])) ids.set(m[2], idOf(m[2])); if (ids.get(m[2]) !== bid) continue; }
    if (!`${m[3]} `.includes(want)) out.push({ pid: m[1] || '', app: m[2] });
  }
  return out;
}
// The owner's screen switch, as tf-screen.sh status reads it: `off` (owner-screen.off) wins over TF_OWNER_SCREEN=1
// (owner, 5 Dec 2026), then the variable or `on` (owner-screen.json) turns it on.
export function ownerScreen() {
  const dir = `${process.env.TF_PROJECT_DIR || process.cwd()}/.tfcore/.session`;
  if (existsSync(`${dir}/owner-screen.off`)) return false;
  return process.env.TF_OWNER_SCREEN === '1' || existsSync(`${dir}/owner-screen.json`);
}
// Typing into a field. A Blazor Hybrid form on a Mac kept its @bind empty or half filled when the value was set through
// Accessibility, mac2's "set value", or key events posted to the process (Lekhak TF-026). What reached it: a click, then
// W3C key actions, a key down and up per character. Those drop "@", "!" or "#" (TrStudio's sign-in form, 16 Nov 2026),
// so the field is read back and, when short, cleared and typed again with mac2's "macos: keys". TrStudio TF-026: a web
// view's box shows a long text late, so the value is read until it holds the text or stops changing (up to 8 s); after
// clear the box must read empty (select all and delete when not), else nothing is typed again: the text would stand
// twice. Never record the value, including when the driver fails.
export async function typeInto(s, el, text, wait = 400) {
  return (await typeIntoDetail(s,el,text,typeof wait==='number' ? {wait} : wait)).ok;
}
export async function typeIntoDetail(s, el, text, {masked=false,wait=400}={}) {
  let attempts=0;
  const result=why=>({ok:why==='read back exact',why,attempts});
  const t = String(text), sleep = (ms) => new Promise((ok) => setTimeout(ok, ms));
  const val = async () => { const v = await s.call('GET', `/element/${el}/attribute/value`).catch(() => null); return typeof v === 'string' ? v : null; };
  const settled = async () => {
    let last = await val();
    for (let i = 0, same = 0; i < 20 && last !== null && last !== t && same < 3; i++) { await sleep(wait); const v = await val(); same = v === last ? same + 1 : 0; last = v; }
    return last;
  };
  await s.click(el);
  if (masked) {
    attempts++;
    try {
      await s.call('POST','/execute/sync',{script:'macos: keys',args:[{elementId:el,keys:[...t]}]});
    } catch { throw new Error('the masked field could not be typed into'); }
    return result('masked: cannot be read back');
  }
  const actions = [...t].flatMap((c) => [{ type: 'keyDown', value: c }, { type: 'keyUp', value: c }]);
  attempts++;
  try { await s.call('POST', '/actions', { actions: [{ type: 'key', id: 'keyboard', actions }] }); }
  catch { throw new Error('the field could not be typed into'); }
  await s.call('DELETE', '/actions').catch(() => {});
  const first = await settled();
  if (first === null) return result('could not read the box');
  if (first === t) return result('read back exact');
  if (first.length>=t.length) return result('the box holds different text');
  await s.call('POST', `/element/${el}/clear`, {}).catch(() => {});
  let cleared=await val();
  if (cleared) {
    await s.click(el);
    await s.call('POST', '/execute/sync', { script: 'macos: keys', args: [{ elementId: el, keys: [{ key: 'a', modifierFlags: 1 << 4 }, 'XCUIKeyboardKeyDelete'] }] }).catch(() => {});
    cleared=await val();
  }
  if (cleared!== '') return result(cleared===null?'could not read the box':'the box would not empty');
  await s.click(el);
  attempts++;
  await s.call('POST', '/execute/sync', { script: 'macos: keys', args: [{ elementId: el, keys: [...t] }] }).catch(() => {});
  const again = await settled();
  return result(again===null?'could not read the box':again===t?'read back exact':'the box holds different text');
}

// Chatur TF-069 (29 Dec 2026): every Mac2 runner on the Mac listened on the driver's one default port, 10100, so two jobs
// ended each other's sessions. A project names its own: runtimeVerification.appium.maccatalyst.systemPort in
// .tfcore/core-config.yaml, else Verify:Mac:SystemPort in the test settings. With neither nothing is sent, as before.
export function systemPort() {
  let t = '';
  try { t = readFileSync(`${process.env.TF_PROJECT_DIR || process.cwd()}/.tfcore/core-config.yaml`, 'utf8'); } catch { t = ''; }
  const block = (t.match(/^[ \t]+maccatalyst:[ \t]*(\{[^}\n]*\}|\n(?:[ \t]{6,}.*\n?)*)/m) || [])[1] || '';   // the block, or { url: …, systemPort: … }
  const v = (block.replace(/#.*$/gm, '').match(/(?:^|[\s{,])systemPort:[ \t]*(\d+)/m) || [])[1] || String(setting('Verify:Mac:SystemPort') || '').trim();
  const n = parseInt(v, 10);
  return n > 1024 && n < 65536 ? n : 0;
}

// Chatur TF-069: a click landed under another job's window, or the owner's. Before a click the control's middle point is
// read against the windows on screen, front to back (CoreGraphics; bounds and owner only, so no screen-recording right is
// needed, global points as mac2 gives the control's rectangle): the first normal window there must be the app's own.
// While another app's window lies over it the click waits, up to timeLimits.macFront (minutes, default 2;
// TF_LIMIT_MACFRONT seconds), and then clicks nothing. When the windows cannot be read nothing is clicked either.
// TF_MAC_COVER_CMD <x> <y> <bundle id> stands in for the reading in the self-tests: it prints the covering app or nothing.
const COVER_JS = `ObjC.import('CoreGraphics'); ObjC.import('AppKit');
function run(argv) {
  const x = Number(argv[0]), y = Number(argv[1]), bid = argv[2], pid = Number(argv[3] || 0);
  if (!pid && !ObjC.unwrap($.NSRunningApplication.runningApplicationsWithBundleIdentifier(bid)).length) return 'free';   // not running: no window of its own
  const list = ObjC.deepUnwrap(ObjC.castRefToObject($.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly | $.kCGWindowListExcludeDesktopElements, $.kCGNullWindowID))) || [];
  for (const w of list) {
    if (w.kCGWindowLayer !== 0 || (w.kCGWindowAlpha !== undefined && w.kCGWindowAlpha < 0.05)) continue;
    const b = w.kCGWindowBounds;
    if (!(x >= b.X && x < b.X + b.Width && y >= b.Y && y < b.Y + b.Height)) continue;
    if (pid) return w.kCGWindowOwnerPID === pid ? 'free' : 'over ' + (w.kCGWindowOwnerName || 'process ' + w.kCGWindowOwnerPID);   // another copy of the same app too
    const app = $.NSRunningApplication.runningApplicationWithProcessIdentifier(w.kCGWindowOwnerPID);
    const id = app && !app.isNil() ? ObjC.unwrap(app.bundleIdentifier) : '';
    return id === bid ? 'free' : 'over ' + (w.kCGWindowOwnerName || id || 'process ' + w.kCGWindowOwnerPID);
  }
  return 'free';
}`;
function frontLimit() {
  const e = parseInt(process.env.TF_LIMIT_MACFRONT || '', 10);
  if (e > 0) return e * 1000;
  let t = '';
  try { t = readFileSync(`${process.env.TF_PROJECT_DIR || process.cwd()}/.tfcore/core-config.yaml`, 'utf8'); } catch { t = ''; }
  const m = t.match(/^timeLimits:[ \t]*\n(?:[ \t]+.*\n)*?[ \t]+macFront:[ \t]*(\d+)/m);
  return (m ? parseInt(m[1], 10) : 2) * 60000;
}
// -> '' when nothing lies over (x, y), the covering app's name, or null when the windows could not be read. With the
// pid of the copy under test, the window there must be that process's own.
function coverAt(x, y, bid, pid = 0) {
  const cmd = process.env.TF_MAC_COVER_CMD;
  try {
    if (cmd) return execFileSync(cmd, [String(x), String(y), bid], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], timeout: 5000 }).trim();
    const out = execFileSync('osascript', ['-l', 'JavaScript', '-e', COVER_JS, String(x), String(y), bid, String(pid || 0)], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], timeout: 5000 }).trim();
    return out === 'free' ? '' : out.startsWith('over ') ? out.slice(5) : null;
  } catch { return null; }
}
async function clearClick(s, el, bid, appPath = '') {
  if (!bid || (process.platform !== 'darwin' && !process.env.TF_MAC_COVER_CMD)) return;
  const sleep = (ms) => new Promise((ok) => setTimeout(ok, ms));
  const end = Date.now() + frontLimit();
  for (let said = ''; ;) {
    const r = await s.call('GET', `/element/${el}/rect`).catch(() => null);
    if (!r || !(r.width > 0)) {   // a stand-in gives no rectangle; the copy under test, running, must be measured first
      if (!said && !macRunning(bid, appPath)) return;
      throw new Error('not clicked: the control could not be measured, so nothing was clicked where another window could lie');
    }
    const who = coverAt(Math.round(r.x + r.width / 2), Math.round(r.y + r.height / 2), bid, appPath ? appPid(appPath) : 0);
    if (who === '') return;
    if (who === null) throw new Error('not clicked: the windows on screen could not be read, so nothing was clicked under one');
    if (Date.now() >= end)
      throw new Error(`not clicked: ${who}'s window lies over the control (another job's or the owner's); waited ${Math.round(frontLimit() / 1000)} s (timeLimits.macFront) and nothing was clicked under it`);
    if (who !== said) { process.stderr.write(`wait  ${who}'s window lies over the control; the click waits (Chatur TF-069)\n`); said = who; }
    await sleep(1000);
  }
}

export async function openSession(url, { bundleId, appPath = '', automationName = 'Mac2', platformName = 'mac', environment = null, launch = null, extra = {} } = {}) {
  // the owner's screen switch (tf-screen.sh): a desktop session brings the app's window up, so none opens while it is on
  if (ownerScreen())
    throw new Error('skipped: the owner is using this screen (bash .tfcore/utils/tf-screen.sh status); no desktop session opens');
  const base = url.replace(/\/$/, '');
  const { args, needs } = launch || launchArgs();
  const running = macRunning(bundleId, appPath);
  const bid = bundleId || (appPath ? run('plutil', ['-extract', 'CFBundleIdentifier', 'raw', '-o', '-', `${appPath.replace(/\/$/, '')}/Contents/Info.plist`]) : '');
  const stray = strayCopies(bid, appPath, args);
  if (stray.length)
    throw new Error(`not attached: ${stray.map((c) => `${c.app}${c.pid ? ` (pid ${c.pid})` : ''}`).join(', ')} is running without the project's launch arguments (${args.join(' ')}), so it is on the owner's own data, and a session could pick it up instead of the test copy. Nothing was started or clicked. Quit that copy, then run this again`);
  if (!running && needs && !args.length)
    throw new Error(`not launched: the project marks the app as needing launch arguments (Verify:Launch:NeedsArguments) and Verify:Launch:Arguments is empty, and no running copy${bid ? ` of ${bid}` : ''} was found to attach to; start the test copy with its arguments, or set Verify:Launch:Arguments`);
  // The copy under test is named by its .app, running or not (TF-073, owner, 5 Dec 2026). By bundle id alone the
  // driver asks macOS for the app, and with a second copy of the same id installed in /Applications macOS hands it
  // that one: "Application does not have a process ID", then a 240 s timeout, while the built copy the boot opened
  // ran untouched. mac2 (5.2.2, FBSessionCommands.m) makes the app from appPath and, with noReset, activates a
  // running copy without relaunching it; the bundle id goes beside it, and the driver refuses a .app whose id differs.
  // Only with no .app given is a copy picked up by bundle id. showServerLogs puts the driver's runner lines (the
  // xcodebuild helper's own words) into the Appium log, so a session that does not open is read there, not guessed.
  const which = appPath ? { 'appium:appPath': appPath, ...(bid ? { 'appium:bundleId': bid } : {}) } : { 'appium:bundleId': bid };
  const env = environment || bootEnv();
  const v = await call(base, 'POST', '/session', { capabilities: { alwaysMatch: {
    platformName, 'appium:automationName': automationName, ...which,
    ...(Object.keys(env).length ? { 'appium:environment': env } : {}),
    ...(args.length ? { 'appium:arguments': args } : {}),
    ...(systemPort() ? { 'appium:systemPort': systemPort() } : {}),
    'appium:skipAppKill': true, 'appium:noReset': true, 'appium:newCommandTimeout': 300, 'appium:showServerLogs': true, ...extra } } });
  const sp = `/session/${v.sessionId}`;
  const s = {
    id: v.sessionId,
    call: (m, p, b) => call(base, m, sp + p, b),
    source: () => s.call('GET', '/source'),
    find: async (using, value, from = null) => Object.values(await s.call('POST', from ? `/element/${from}/element` : '/element', { using, value }))[0],
    findAll: async (using, value, from = null) => (await s.call('POST', from ? `/element/${from}/elements` : '/elements', { using, value })).map((e) => e[W3C_EL] || Object.values(e)[0]),
    click: async (el) => { await clearClick(s, el, bid, appPath); return s.call('POST', `/element/${el}/click`, {}); },
    type: (el, text, options) => typeInto(s, el, text, options),
    shot: async (el) => {
      const vals = secretValues(), src = vals.length ? String(await s.call('GET', '/source').catch(() => '')) : '';
      if (vals.some((v) => src.includes(v))) throw new Error('screenshot withheld: a secret from the test settings is on the screen');
      return s.call('GET', el ? `/element/${el}/screenshot` : '/screenshot');
    },
    close: () => call(base, 'DELETE', sp).catch(() => {}),
  };
  return s;
}

// What the app shows first, for tf-verify-boot.sh: BOOTED only when a mac2 session opens and the app
// has a window of its own that is not a system dialog (Lekhak TF-026: BOOTED was printed while no
// session could open, and once while the app's only window was macOS's "quit unexpectedly while
// reopening windows" dialog). That dialog is answered Don't Reopen, which only skips restoring old
// windows, and the answer is reported. The window alone is saved to `shot`. Never throws.
export async function firstScreen(url, { bundleId = '', appPath = '', shot = '', wait = 30000 } = {}) {
  let s;
  try { s = await openSession(url, { bundleId, appPath }); }
  catch (e) { return { ok: false, stage: 'session', reason: e.message }; }
  const sleep = (ms) => new Promise((ok) => setTimeout(ok, ms));
  const DIALOG = new Set(['Dialog', 'Sheet', 'SystemDialog']);
  const LEAF = new Set(['Button', 'TextField', 'SecureTextField', 'TextView', 'Image', 'CheckBox', 'Switch', 'Slider', 'PopUpButton',
    'ComboBox', 'Link', 'RadioButton', 'SegmentedControl', 'Stepper', 'DatePicker', 'ProgressIndicator', 'Cell']);
  const out = { ok: false, stage: 'window', dismissed: '' };
  try {
    for (const t0 = Date.now(); Date.now() - t0 < wait; await sleep(500)) {
      const nodes = parseSource(await s.source());
      const label = (n) => n.title || n.label || '';
      const reopen = nodes.find((n) => n.type === 'Button' && /^don.t reopen$/i.test(label(n)));
      if (reopen && !out.dismissed) {
        const el = await s.find('-ios predicate string', `elementType == 9 AND (title BEGINSWITH[c] 'Don' OR label BEGINSWITH[c] 'Don')`).catch(() => null);
        if (el) { await s.click(el); out.dismissed = 'macOS asked to reopen the windows of a run that did not quit; answered Don\'t Reopen'; continue; }
      }
      const dialog = nodes.find((n) => DIALOG.has(n.type)) || reopen;
      const win = nodes.find((n) => n.type === 'Window' && n.w >= 200 && n.h >= 150 && !descendants(nodes, n.i).some((d) => DIALOG.has(d.type)));
      // drawn: text or a control in the window's content, as tf-verify-native counts it: what sits
      // directly on the window (its title, its three buttons) and the bars are not content. A web view
      // took about eight seconds to draw its first page; until then the window is blank.
      const chrome = (n) => n.parent === win.i || ['TabBar', 'Toolbar', 'NavigationBar', 'MenuBar', 'Menu'].some((t) => {
        for (let p = n.i; p >= 0; p = nodes[p].parent) if (nodes[p].type === t) return true;
        return false; });
      const drawn = win && descendants(nodes, win.i).some((n) => !chrome(n) && (n.type === 'StaticText' ? !!label(n).trim() || !!(n.value || '').trim() : LEAF.has(n.type)));
      if (win && !dialog && drawn) {
        out.ok = true; out.window = { w: win.w, h: win.h };
        if (shot) {
          await sleep(500);   // the first frame of a web view fades in
          // the window alone (TF-027: mac2's element shot is a crop of the display, banners included)
          if (appPath && windowShot(appPid(appPath), shot)) out.shot = shot;
          else {
            const el = await s.find('-ios predicate string', 'elementType == 4').catch(() => null);
            if (el) { const { writeFileSync } = await import('node:fs'); writeFileSync(shot, Buffer.from(await s.shot(el), 'base64')); out.shot = shot; }
          }
        }
        return out;
      }
      out.reason = dialog ? `the app shows a dialog, not its first screen: "${(label(dialog) || dialog.type).slice(0, 80)}"`
        : win ? 'the app\'s window is on view but blank (no text, no control)' : 'the app has no window of its own on view';
    }
    out.reason = `${out.reason || 'no window'} after ${Math.round(wait / 1000)} s`;
    return out;
  } catch (e) { return { ...out, reason: `Appium: ${e.message}` }; }
  finally { await s.close(); }
}

// The page source (XCUIElementType… XML) as a flat list of nodes with their parent index, so a
// caller can walk a subtree without an XML package.
export function parseSource(xml) {
  const un = (s) => s.replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&#10;/g, '\n').replace(/&amp;/g, '&');
  const nodes = []; const stack = [];
  const re = /<(\/?)(XCUIElementType\w+)([^>]*?)(\/?)>/g; let m;
  while ((m = re.exec(xml))) {
    if (m[1]) { stack.pop(); continue; }
    const a = {}; let am; const are = /(\w+)="([^"]*)"/g;
    while ((am = are.exec(m[3]))) a[am[1]] = un(am[2]);
    const n = { i: nodes.length, type: m[2].replace('XCUIElementType', ''), id: a.identifier || '', label: a.label || '', value: a.value || '',
      title: a.title || '', x: +a.x || 0, y: +a.y || 0, w: +a.width || 0, h: +a.height || 0, parent: stack.length ? stack[stack.length - 1] : -1, kids: [] };
    if (n.parent >= 0) nodes[n.parent].kids.push(n.i);
    nodes.push(n);
    if (!m[4]) stack.push(n.i);
  }
  return nodes;
}

export function descendants(nodes, i) {
  const out = []; const todo = [...nodes[i].kids];
  while (todo.length) { const k = todo.shift(); out.push(nodes[k]); todo.push(...nodes[k].kids); }
  return out;
}

// --- the app's own window, through macOS rather than mac2 (Lekhak TF-027) ---------------------------
// mac2 cannot resize a window, and its element screenshot is a crop of the display, so a notification
// banner over the window landed in every picture. macOS itself does both: System Events resizes the
// window (the app's minimum size still holds, and the size it really took is returned), and
// screencapture -l takes the window alone by its window number.
const run = (cmd, args) => { try { return execFileSync(cmd, args, { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], timeout: 20000 }).trim(); } catch { return ''; } };

// the pid of the app running from this .app (a mac2 session starts it again under a new pid)
export function appPid(appPath) {
  const out = run('pgrep', ['-f', `${appPath.replace(/\/$/, '')}/Contents/MacOS/`]);
  return parseInt(out.split('\n')[0], 10) || 0;
}

// { id, x, y, w, h } of the app's largest normal window on view, or null
export function macWindow(pid) {
  if (!pid) return null;
  const js = `ObjC.import('CoreGraphics');
    const l = ObjC.deepUnwrap(ObjC.castRefToObject($.CGWindowListCopyWindowInfo($.kCGWindowListOptionOnScreenOnly | $.kCGWindowListExcludeDesktopElements, 0)));
    JSON.stringify(l.filter((w) => w.kCGWindowOwnerPID == ${pid} && w.kCGWindowLayer == 0)
      .map((w) => ({ id: w.kCGWindowNumber, x: w.kCGWindowBounds.X, y: w.kCGWindowBounds.Y, w: w.kCGWindowBounds.Width, h: w.kCGWindowBounds.Height })))`;
  try { return JSON.parse(run('osascript', ['-l', 'JavaScript', '-e', js]) || '[]').sort((a, b) => b.w * b.h - a.w * a.h)[0] || null; }
  catch { return null; }
}

// sets the front window's size; returns the size it took ({ w, h }), or null when macOS refused
// (the terminal needs Accessibility, as mac2 does)
export function resizeWindow(pid, w, h) {
  if (!pid) return null;
  const tell = `tell application "System Events" to tell (first process whose unix id is ${pid})`;
  run('osascript', ['-e', `${tell} to set size of window 1 to {${w}, ${h}}`]);
  const got = run('osascript', ['-e', `${tell} to get size of window 1`]).split(/,\s*/).map(Number);
  return got.length === 2 && got.every((n) => n > 0) ? { w: got[0], h: got[1] } : null;
}

// the window alone, by its window number; true when the file was written
export function windowShot(pid, file) {
  const win = macWindow(pid);
  if (!win) return false;
  run('screencapture', ['-x', '-o', '-l', String(win.id), file]);
  try { return statSync(file).size > 0; } catch { return false; }
}
