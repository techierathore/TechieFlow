// tf-native-reach.mjs — the Mac screen check's ways to a screen beyond the code's own path (tf-verify-native.mjs):
// pop-up and menu-trigger menus, signing out and in again, the other links to a screen and the screens that open
// them, a second window closed, a screen's seed run and the app started again (Chatur TF-063, 10 Dec 2026).
// Moved out of tf-verify-native.mjs whole; it reaches the checker's own functions through `c`. Node stdlib only.
import { existsSync } from 'node:fs';
import { spawn } from 'node:child_process';
import { fileURLToPath } from 'node:url';

export function nativeReach(c) {
  const S = () => c.s();
  const SEEDED = new Map(), RESTARTED = new Set();
  // a label the code gives two screens ("Measurements": Project > Measurements and the settings side bar) is clicked
  // only where it is on view, never picked out of a menu: the menu's may be the other screen's (Chatur, 10 Dec)
  const ambiguous = (label) => new Set(LINKS.filter((x) => bare(x.label) === bare(label)).map((x) => x.to)).size > 1;
  // the code's menu triggers (tf_nav.menu_triggers): a web view's MenubarTrigger is a plain button on a Mac
  const TRIG = new Set((c.TRIGGERS || []).map((x) => String(x).toLowerCase()));
  const isMenu = (x) => ['PopUpButton', 'MenuButton'].includes(x.type) || (x.type === 'Button' && TRIG.has(bare(x.label || x.title)));
  const { press, control, parseSource, bare, NO_OPEN, CLICKABLE, sleep, LINKS, scopeOk, sameKey, reach1, signIn, hasContent, SETTLE, RENDER_WAIT, BUNDLE, APP_PATH, APPIUM, BOOT, bootEnv, launchArgs, bootRecord, appPid } = c;
  // Chatur TF-063: a second window of the app left open by an earlier run (Chatur's Settings window) stands in front of
  // the main one, and the check read it as the app's first screen (and keeping the largest closed the main one at 390)
  async function closeExtraWindows() {   // more than one window: the app is started again, so only its main one is open
    const ws = await S().call('POST', '/elements', { using: '-ios predicate string', value: 'elementType == 4' }).catch(() => []);
    let n = 0;
    for (const w of Array.isArray(ws) ? ws : []) if (await S().find('-ios predicate string', "elementType == 9 AND identifier == '_XCUI:CloseWindow'", Object.values(w)[0]).catch(() => null)) n++;
    if (n < 2) return;
    const id = BUNDLE ? { bundleId: BUNDLE } : { path: APP_PATH };
    await S().call('POST', '/execute/sync', { script: 'macos: terminateApp', args: [id] }).catch(() => {});
    await sleep(2500);
    await S().call('POST', '/execute/sync', { script: 'macos: launchApp', args: [{ ...id, ...(APP_PATH ? { path: APP_PATH } : {}), environment: bootEnv(BOOT), arguments: launchArgs(bootRecord(BOOT)) }] });
    const t1 = Date.now(); while (Date.now() - t1 < Math.max(RENDER_WAIT, 20000) && !hasContent(parseSource(await S().source()))) await sleep(300);
    if (APP_PATH) c.setPid(appPid(APP_PATH));
  }

  // Chatur TF-063: the control `label` inside a menu or pop-up button on view, each opened in turn and shut again when
  // it does not hold it. -> the menu's name once `label` in it was clicked, else null
  async function inMenu(win, label) {
    const nodes = parseSource(await S().source());
    const menus = [...new Set(nodes.filter(isMenu).map((x) => x.label || x.title).filter((t) => t && !NO_OPEN.test(bare(t))))];
    for (const m of menus.slice(0, 8)) {
      if (!(await press(win, m)).ok) continue;
      if (await control(win, label) && (await press(win, label)).ok) return m;
      // one submenu down: triggers the open menu shows that were not on view before (Chatur's File > Recent projects)
      for (const sub of [...new Set(parseSource(await S().source()).filter(isMenu).map((x) => x.label || x.title))].filter((x) => x && !menus.includes(x)).slice(0, 4)) {
        if (!(await press(win, sub)).ok) continue;
        if (await control(win, label) && (await press(win, label)).ok) return `${m}" > "${sub}`;
      }
      await press(win, m);
    }
    return null;
  }
  // Chatur TF-063: a window that opens signed in is signed out before the sign-in screens are graded: the control
  // "Sign out" (or "Log out", "Log off") on view, else inside a menu or pop-up button on view, each opened in turn.
  // -> the clicks made, [] when there is none
  const SIGN_OUT_NAMES = ['Sign out', 'Log out', 'Log off', 'Sign off'];
  async function signOutAny(win) {
    for (const n of SIGN_OUT_NAMES) if (await control(win, n)) return (await press(win, n)).ok ? [n] : [];
    const nodes = parseSource(await S().source());
    const menus = [...new Set(nodes.filter((x) => ['PopUpButton', 'MenuButton', 'MenuBarItem'].includes(x.type)).map((x) => x.label || x.title).filter((t) => t && !/^apple$/i.test(t)))];
    for (const m of menus.slice(0, 10)) {
      if (!(await press(win, m)).ok) continue;
      for (const n of SIGN_OUT_NAMES) if (await control(win, n)) return (await press(win, n)).ok ? [m, n] : [];
      await press(win, m);
    }
    return [];
  }
  // Chatur TF-063: when the path the code gives fails, every other control the code links to the screen, on view or
  // inside a pop-up menu; then the same after each control on every screen that opens another screen first (Chatur's
  // account menu "Settings" opens the settings window, whose side bar holds Prerequisites and Routing)
  async function reach(sc, first) {
    const r = await reach1(sc, first);
    if (r.how || sc.nav_given) return r;
    const target = sc.key ?? keyOf(sc.route), win = r.win, tried = new Set();
    const labels = () => [...new Set(LINKS.filter((l) => scopeOk(l) && sameKey(l.to, target) && !NO_OPEN.test(bare(l.label))).map((l) => l.label))];
    // each window of the app, the front one first: a link may sit in the main window behind a settings window (TF-063)
    const direct = async () => {
      const ws = await S().call('POST', '/elements', { using: '-ios predicate string', value: 'elementType == 4' }).catch(() => []);
      for (const win of (Array.isArray(ws) ? ws : []).map((w) => Object.values(w)[0]).slice(0, 3)) {
        for (const l of labels()) {
          if (await control(win, l)) { if ((await press(win, l)).ok) return [l]; continue; }
          const m = ambiguous(l) ? null : await inMenu(win, l); if (m) return [m, l];
        }
      }
      return null;
    };
    // hubs: links on view or in a menu to another screen, a sibling of the target first (settings/routing before
    // settings/measurements: its side bar names the target); 2 minutes at most, each menu opened costs seconds
    const top = (k) => String(k || '').split('/')[0];
    const hubs = async (w) => {
      const t0 = Date.now(), seen = await reachable(w);
      const hs = [...new Set(LINKS.filter((l) => !l.from && scopeOk(l) && !sameKey(l.to, target) && !NO_OPEN.test(bare(l.label)) && seen.has(bare(l.label)))
        .sort((a, b) => (top(b.to) === top(target)) - (top(a.to) === top(target))).map((l) => l.label))];
      for (const h of hs) {
        if (tried.size >= 6 || Date.now() - t0 > 120000) break;
        let via = null;
        if (await control(w, h)) via = (await press(w, h)).ok ? [h] : null; else { const m = await inMenu(w, h); via = m ? [m, h] : null; }
        if (!via) continue; tried.add(h);
        await sleep(SETTLE); const d = await direct(); if (d) return [...via, ...d];
      }
      return null;
    };
    // a page opened in place with no menu bar (Chatur's settings on the Mac) is left by its own Close or Back control
    const back = async () => {
      const w = await S().find('-ios predicate string', 'elementType == 4').catch(() => null);
      for (const b of ['Close', 'Back']) if (await control(w, b) && (await press(w, b)).ok) { await sleep(SETTLE); return true; }
      return false;
    };
    let got = await direct(), again = '';
    if (!got && labels().length) got = await hubs(win);
    if (!got && labels().length && await back()) { again = 'left the page by its Close, then '; got = await direct(); if (!got) got = await hubs(win); }
    // nothing on view leads there (a settings page has no menu bar): from the screen the app opens on, once (TF-063)
    if (!got && labels().length && !RESTARTED.has(`reach:${target}`)) {
      RESTARTED.add(`reach:${target}`); tried.clear();
      await restartApp(); again = 'started the app again, then ';
      const w = await S().find('-ios predicate string', 'elementType == 4').catch(() => null);
      got = await direct(); if (!got) got = await hubs(w);
    }
    if (!got && tried.size) await back();   // never leave the window on a page the search opened (the sign-out needs the menu)
    // after a restart the window of before is gone: the one on view now is handed on
    const now = again.startsWith('started') ? await S().find('-ios predicate string', 'elementType == 4').catch(() => null) : win;
    return got ? { how: `${again}clicked ${got.map((x) => `"${x}"`).join(' > ')}`, win: now, at: target } : { ...r, win: now };
  }
  // the names of the controls on view and inside each pop-up menu on view (each opened, read, shut)
  async function reachable(win) {
    const names = (ns) => ns.filter((x) => CLICKABLE.has(x.type)).map((x) => bare(x.label || x.title)).filter(Boolean);
    const nodes = parseSource(await S().source()), seen = new Set(names(nodes));
    for (const m of [...new Set(nodes.filter(isMenu).map((x) => x.label || x.title).filter((t) => t && !NO_OPEN.test(bare(t))))].slice(0, 6)) {
      if (!(await press(win, m)).ok) continue;
      for (const n of names(parseSource(await S().source()))) seen.add(n);
      await press(win, m);
    }
    return seen;
  }
  // Chatur TF-063: the web check reloads a page after its seed; a Mac app reads what the seed wrote when it starts
  // (Chatur opens the project its data names on the Workbench), so a screen its seed fed and no click reached is looked
  // for once more in the app started again, signed in again when it opens on a sign-in form
  async function restartApp() {
    const id = BUNDLE ? { bundleId: BUNDLE } : { path: APP_PATH };
    await S().call('POST', '/execute/sync', { script: 'macos: terminateApp', args: [id] }).catch(() => {});
    await sleep(2500);
    await S().call('POST', '/execute/sync', { script: 'macos: launchApp', args: [{ ...id, ...(APP_PATH ? { path: APP_PATH } : {}), environment: bootEnv(BOOT), arguments: launchArgs(bootRecord(BOOT)) }] });
    const t1 = Date.now(); while (Date.now() - t1 < Math.max(RENDER_WAIT, 20000) && !hasContent(parseSource(await S().source()))) await sleep(300);
    if (APP_PATH) c.setPid(appPid(APP_PATH));
    await closeExtraWindows();
    const l = await signIn().catch((e) => ({ driven: false, reason: `Appium: ${e.message}` }));
    c.setHere(null);
    return l;
  }

  async function runSeedMac(seed) {
    if (!existsSync(seed)) return { ok: false, exit: -1, output: 'the seed script is not on disk at that path' };
    const guard = fileURLToPath(new URL('./tf-test-guard.sh', import.meta.url));
    const r = await new Promise((res) => { let o = ''; const ch = spawn('bash', [guard, '--ceiling', process.cwd(), '--', 'bash', seed], { env: { ...process.env, ...bootEnv(BOOT), TF_BASE: APPIUM, TF_HEAD: 'maccatalyst' }, timeout: 120000 });
      for (const x of [ch.stdout, ch.stderr]) x.on('data', (b) => { o += b; }); ch.on('error', (error) => res({ error })); ch.on('close', (status) => res({ status, o })); });
    return { ok: r.status === 0, exit: r.status, output: r.error ? String(r.error.message) : (r.o || '').trim().split('\n').slice(-2).join(' | ').slice(0, 240) };
  }
  // a screen's seed (tests/verify/seed/<mockup>.sh) runs as on the web head, once a run, with TF_HEAD=maccatalyst and
  // the boot's own --env (the app's data folder), so the screen holds what its mockup draws
  async function seedFor(sc) {
    if (SEEDED.has(sc.seed)) return;
    const sd = await runSeedMac(sc.seed); SEEDED.set(sc.seed, sd);
    console.log(`SEED ${sc.seed}: ${sd.ok ? 'ran' : `failed (exit ${sd.exit})`}${sd.output ? ` — ${sd.output}` : ''}`);
    if (sd.ok) await sleep(SETTLE);
  }
  // not reached after its seed: the app started again, once a seed; the root screen counts as the one the app opens on
  // only when the window shows another screen than before. -> { nav, blocked }
  async function afterSeed(sc, nav) {
    if (!(SEEDED.get(sc.seed) || {}).ok || RESTARTED.has(sc.seed)) return { nav };
    RESTARTED.add(sc.seed);
    const sigBefore = c.ctlSig(parseSource(await S().source()));
    const l = await restartApp();
    if (!l.driven) return { nav, blocked: `signing in again after the app was started again failed: ${l.reason}` };
    if (c.pid() && c.WIDTHS.length) { c.resizeWindow(c.pid(), c.WIDTHS[0], c.WIDTHS[0] < 700 ? 844 : 800); await sleep(SETTLE); }
    const root = ['', '/'].includes(String(sc.route || '').trim()), same = c.ctlSig(parseSource(await S().source())) === sigBefore;
    const again = root ? (same ? { how: '' } : { how: 'the screen the app opens on', win: null, at: '' }) : await reach(sc, true);
    return { nav: again.how ? { ...again, how: `started the app again after its seed, then ${again.how}` } : nav };
  }
  // Chatur TF-063: a page the code links only from the sign-in page (Register) is reached signed out; the next screen
  // first goes back to the sign-in page by the code's links from there ("Sign in"), and signs in again
  let resign = '';
  async function viaSignOut(sc, nav, loginKey, setHere) {
    if (!LINKS.some((l) => l.from && sameKey(l.from, loginKey) && sameKey(l.to, sc.key ?? c.keyOf(sc.route)))) return nav;
    // the window found now: the reach before may have started the app again, and a window from before is gone (TF-063)
    const out = await signOutAny(await S().find('-ios predicate string', 'elementType == 4').catch(() => null));
    if (!out.length) return nav;
    await sleep(SETTLE); setHere(loginKey); resign = sc.name;
    const again = await reach(sc, false);
    return again.how ? { ...again, how: `signed out (${out.map((x) => `"${x}"`).join(' > ')}), then ${again.how}` } : nav;
  }
  async function signInAgain(here, loginKey) {   // -> null when not due, else { driven, why }
    if (!resign) return null;
    const after = resign; resign = '';
    const win = await S().find('-ios predicate string', 'elementType == 4').catch(() => null);
    const back = [...new Set(LINKS.filter((l) => l.from && here && sameKey(l.from, here) && sameKey(l.to, loginKey)).map((l) => l.label))];
    for (const l of back) if ((await press(win, l)).ok) break;
    const l2 = await signIn().catch((e) => ({ driven: false, reason: `Appium: ${e.message}` }));
    return { driven: !!l2.driven, why: `signing in again after ${after} failed: ${l2.reason}` };
  }
  // a window that opens signed in: the clicks the owner gave (--sign-out, Verify:SignOut), else "Sign out" found
  async function signOutFirst(given) {
    const win = await S().find('-ios predicate string', 'elementType == 4').catch(() => null); const done = [];
    if (!given.length) return signOutAny(win);
    for (const l of given) { if (!(await press(win, l)).ok) return []; done.push(l); }
    return done;
  }
  // with no user named anywhere, a first screen that is a sign-in form still makes every screen behind it "not
  // measured: not signed in", never unreachable; an app with no form is left as it was (null)
  async function formWithoutUser() {   // a form is a password field on view; a "Sign in" link alone is not (Register)
    if (!parseSource(await S().source()).some((n) => n.type === 'SecureTextField')) return null;
    const l = await signIn().catch(() => ({ already: true }));
    if (l.already) return null;
    const login = { ...l, reason: `not signed in: ${l.reason}` };
    console.log(`LOGIN not driven — ${login.reason}; every screen behind Sign in is not measured`);
    return login;
  }
  return { ambiguous, isMenu, signOutFirst, formWithoutUser, viaSignOut, signInAgain, seedFor, afterSeed, closeExtraWindows, inMenu, signOutAny, reach, reachable, restartApp, runSeedMac, SEEDED, RESTARTED };
}
