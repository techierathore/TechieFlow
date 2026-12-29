// tf-mac-open.mjs — every listed screen is opened inside the Mac app by its address, and its controls compared with the
// web head's list for the same screen (owner, 12 Dec 2026: "inside the Mac app it compares only the first screen").
//
// The way to open a screen is the app's, declared in its settings: Verify:OpenScreen "file". tf-verify-boot.sh then
// writes Verify:OpenScreenFile (the request file) into the test settings it already writes for a verify
// (tests/verify/testsettings.Local.json, tf-verify-settings.py) and keeps it in the boot record as open_screen; the app
// reads that key from its settings file (never from the environment, owner 12 Dec 2026, late), deletes the file when one
// appears and shows the address it held as a fresh page. The app's lines: .tfcore/standards/open-screen.cs.txt.
// Nothing here knows the app's language or UI library: an address is written, the file is taken, the window is read.
// Per screen: its seed runs as on the web head (TF_HEAD=maccatalyst and the boot's --env, so both heads hold the same
// data), the address is written, the window's controls with their labels (mac2) must equal the web head's list for that
// screen, apart from the signed-in user's name. A screen the app did not open is "not opened on the Mac" with its reason
// and fails its rows. An app that does not declare it is not failed for it: tf-mac-start.mjs grades its other screens
// on the web head and says so in one plain line (owner, 12 Dec 2026, late: safe to put into an app nobody has touched).
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { existsSync, readFileSync, renameSync, unlinkSync, writeFileSync } from 'node:fs';
import { bootEnv } from './tf-appium.mjs';

// an address with its values filled in ('/processes/{id}/run' + id=9087), '' when one is still missing
export function addressOf(route, values) {
  const r = String(route || '').replace(/\{(\w+)[^}]*\}/g, (m, k) => (k in values ? values[k] : m));
  return r && !r.includes('{') ? r : '';
}
export const HOW_TO = '.tfcore/standards/open-screen.cs.txt';
// the request file the boot wrote into the app's test settings ('' when the app does not declare Verify:OpenScreen)
export function openFile(boot) {
  try { return String(JSON.parse(readFileSync(boot, 'utf8')).open_screen || ''); } catch { return ''; }
}
// the plain line for an app without it: information, never a failure (owner, 12 Dec 2026, late)
export const notDeclared = (n) => `this app cannot yet open a screen by its address on the Mac: ${n} screens graded on the web head; add the lines in ${HOW_TO} to compare them inside the Mac app`;
// the route values the command line gives (--route-value id=9087), as the web head took them
export function routeValues(argv) {
  return Object.fromEntries(argv.flatMap((a, i) => (a === '--route-value' && argv[i + 1] ? [argv[i + 1].split('=')] : [])).filter((x) => x.length > 1).map(([k, ...v]) => [k, v.join('=')]));
}
// the web head's lists by screen name: a screen's own run first, the list made fresh (before the tests) only when no
// other has it, so each screen is compared with the web head after the same seed
export function webLists(files) {
  const own = new Map(), fresh = new Map();
  for (const f of String(files || '').split(',').filter((x) => x && existsSync(x))) {
    let d = null; try { d = JSON.parse(readFileSync(f, 'utf8')); } catch { continue; }
    const into = /-fresh-screens\.json$/.test(f) ? fresh : own;
    for (const x of d.screens || []) { const c = x.controls || ((x.widths || [])[0] || {}).controls; if (c && !into.has(x.name)) into.set(x.name, c); }
  }
  for (const [k, v] of fresh) if (!own.has(k)) own.set(k, v);
  return own;
}

function runSeed(seed, boot, base) {
  if (!existsSync(seed)) return Promise.resolve({ ok: false, output: 'the seed script is not on disk at that path' });
  const guard = fileURLToPath(new URL('./tf-test-guard.sh', import.meta.url));
  return new Promise((res) => { let o = ''; const ch = spawn('bash', [guard, '--ceiling', process.cwd(), '--', 'bash', seed], { env: { ...process.env, ...bootEnv(boot), TF_BASE: base, TF_HEAD: 'maccatalyst' }, timeout: 120000 });
    for (const x of [ch.stdout, ch.stderr]) x.on('data', (b) => { o += b; });
    ch.on('error', (e) => res({ ok: false, output: e.message })); ch.on('close', (st) => res({ ok: st === 0, output: o.trim().split('\n').slice(-2).join(' | ').slice(0, 200) })); });
}

// the window's controls down the whole page: mac2 gives what the web view has laid out near the view, so the page is
// scrolled a window at a time and every control seen is kept (the web head's list covers the whole page)
async function wholePage(c, first, keep = '') {
  const { s, sleep, parseSource } = c, key = (x) => `${x.kind}|${x.label}`, seen = new Map();
  const add = (ns) => { let n = 0; for (const x of c.macControls(ns, c)) if (!seen.has(key(x))) { seen.set(key(x), x); n++; } return n; };
  add(first);
  const win = first.find((n) => n.type === 'Window' && n.w > 0);   // scrolled at its centre, by screen position
  if (!win) return [...seen.values()];
  const at = { x: Math.round(win.x + win.w / 2), y: Math.round(win.y + win.h / 2) };
  let quiet = 0, moved = 0;
  for (let k = 0; k < 10 && quiet < 2; k++) {
    await s.call('POST', '/execute/sync', { script: 'macos: scroll', args: [{ ...at, deltaX: 0, deltaY: -400 }] }).catch(() => {}); moved++;
    await sleep(350); const xml = await s.source(); if (keep) try { writeFileSync(`${keep}-${k + 1}.xml`, xml); } catch { /* an aid only */ }
    quiet = add(parseSource(xml)) ? 0 : quiet + 1;
  }
  if (moved) await s.call('POST', '/execute/sync', { script: 'macos: scroll', args: [{ ...at, deltaX: 0, deltaY: 400 * moved }] }).catch(() => {});
  return [...seen.values()];
}

// c: the start check's context (tf-mac-start.mjs startCheck), with macControls, sameControls and differ
export async function openEvery(c, files, signedIn, why0) {
  const { s, sleep, parseSource } = c, lists = webLists(files);
  const file = openFile(c.BOOT || 'tests/.artifacts/verify/boot.json'), values = routeValues(c.argv || process.argv.slice(2)), out = [], lines = [], WAIT = c.OPEN_WAIT || 10000;
  const sig = async () => c.ctlSig(parseSource(await s.source()));
  let opened = 0, matched = 0;
  for (const sc of c.screens) {
    const base = { name: sc.name, route: sc.route, mockup: sc.mockup, rows: sc.rows, graded_on: 'mac', note: 'opened inside the Mac app by its address', anchors: [], anchors_not_measured: c.NO_NAMES };
    const t0 = Date.now(), to = addressOf(sc.route, values);
    const fail = (why) => { out.push({ ...base, render: 'ERROR', visual: 'n/a', widths: [{ width: 0, url: to, status: 0, screenshot: '', render: 'ERROR', visual: 'n/a', reached: `not opened on the Mac: ${why}`, findings: [{ check: 'render', class: 'mac-not-opened', detail: `not opened on the Mac: ${why}` }] }] });
      lines.push(`FAIL ${sc.name} (${sc.route}) — not opened on the Mac: ${why}`); };
    if (!signedIn) { fail(why0); continue; }
    if (!file) { fail(`the boot record names no request file (Verify:OpenScreen "file" in tests/verify/testsettings.json, read by tf-verify-boot.sh)`); continue; }
    if (!to) { fail(`its address ${sc.route} takes a value no --route-value gives`); continue; }
    if (sc.tab) { fail(`it is the "${sc.tab}" tab of ${sc.route}; an address opens the page, not the tab`); continue; }
    let seed = null;
    if (sc.seed) seed = await runSeed(sc.seed, c.BOOT || 'tests/.artifacts/verify/boot.json', (c.argv || process.argv.slice(2)).find((a, i, x) => x[i - 1] === '--appium') || '');
    try { writeFileSync(`${file}.tmp`, to); renameSync(`${file}.tmp`, file); } catch (e) { fail(`the address could not be written to ${file}: ${e.message}`); continue; }
    let taken = false;
    for (const t = Date.now(); Date.now() - t < WAIT;) { if (!existsSync(file)) { taken = true; break; } await sleep(150); }
    if (!taken) { try { unlinkSync(file); } catch { /* gone meanwhile */ } fail(`the app did not take the address from ${file} within ${WAIT / 1000} s (is the app's side of Verify:OpenScreen built in? ${HOW_TO})`); continue; }
    try {
      await sleep(c.SETTLE);
      for (const t = Date.now(); Date.now() - t < Math.max(c.RENDER_WAIT, 8000);) { const a = await sig(); await sleep(c.SETTLE); if (a && a === await sig()) break; }
      const xml = await s.source(), shot = `${c.SHOTS}/${c.slug(sc.name)}-mac.png`;
      try { writeFileSync(`${c.SHOTS}/${c.slug(sc.name)}-mac.xml`, xml); } catch { /* an aid only */ }
      const nodes = parseSource(xml), g = c.grade(nodes, []), web = lists.get(sc.name);
      opened++;
      let detail = g.render !== 'OK' ? `render ${g.render} on the Mac` : '';
      const cmp = web ? c.sameControls(await wholePage(c, nodes, `${c.SHOTS}/${c.slug(sc.name)}-mac`), web, c.USER, { strict: true }) : null;
      if (!detail && !web) detail = `opened on the Mac, but the web head gave no list of controls for ${sc.name} to compare with`;
      if (!detail && !cmp.equal) detail = c.differ(cmp, sc.name);
      if (!detail) matched++;
      if (!(c.PID && c.windowShot(c.PID, shot))) try { writeFileSync(shot, Buffer.from(await s.shot(), 'base64')); } catch { /* no shot */ }
      const reached = `opened on the Mac by its address ${to}${seed ? ` after its seed (${seed.ok ? 'ran' : `failed: ${seed.output}`})` : ''}`;
      const ok = !detail;
      out.push({ ...base, render: ok ? 'OK' : g.render === 'OK' ? 'ERROR' : g.render, visual: g.visual, mac_opened: true, controls_compared: cmp,
        widths: [{ width: g.window ? g.window.w : 0, url: to, status: 200, screenshot: shot, reached, render: ok ? 'OK' : g.render === 'OK' ? 'ERROR' : g.render, visual: g.visual,
          findings: ok ? [] : [{ check: 'render', class: 'mac-controls', detail }], controls_compared: cmp, secs: Math.round((Date.now() - t0) / 100) / 10 }] });
      lines.push(`${ok ? 'OK  ' : 'FAIL'} ${sc.name} (${to}) — opened on the Mac${ok ? `, its ${cmp.compared} controls the same as on the web head` : ` — ${detail}`}`);
    } catch (e) { fail(`Appium: ${e.message}`); }
  }
  lines.push(`opened inside the Mac app by its address: ${opened} of ${c.screens.length} screens; the same controls as the web head: ${matched}`);
  return { results: out, lines, opened, matched, ok: matched === c.screens.length };
}
