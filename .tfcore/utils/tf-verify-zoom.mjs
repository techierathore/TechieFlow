// tf-verify-zoom.mjs — presses the OS zoom keys on a Blazor Hybrid head and measures what they did
// (coding-standards-dotnet.md §9b; Lekhak, 2026-10-11). Called by tf-verify-zoom.sh; see there.
//
// Mac (--appium): mac2 presses Cmd+= / Cmd+- / Cmd+0 as real keys, so they go through the menu bar the
// way a person's do; macOS takes the window alone after each. The accessibility tree does not follow a
// WKWebView's page zoom (its text heights stayed 13 px at 130% on BlogAdmin), so the level is measured
// from the pictures: the scale that best maps the actual-size picture onto the zoomed one, from the
// first row where the two differ (the web view's top edge; the title bar above it does not zoom).
// The text is measured as well (AstroLyfe TF-070): with CSS zoom (§9b) the accessibility tree follows the page,
// and each text run must grow with the level; boxes that grow round text that does not is a FAIL.
// Windows and any Chromium web view (--cdp): Playwright presses Ctrl+= / Ctrl+- / Ctrl+0 in the page
// and reads the zoom it paints at (CSS zoom on <html> times the device pixel ratio).

import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync, existsSync } from 'node:fs';
import { inflateSync } from 'node:zlib';
import { join } from 'node:path';
import { guardScreenshots } from './tf-secret-mask.mjs';   // no screenshot shows a secret (owner, 30 Nov 2026)

const args = process.argv.slice(2);
const opt = (k, d = '') => { const i = args.indexOf(k); return i >= 0 && i + 1 < args.length ? args[i + 1] : d; };
const flag = (k) => args.includes(k);
const OUT = opt('--out', 'tests/.artifacts/verify/zoom');
const LEAVE = parseInt(opt('--leave', '0'), 10) || 0;
const STEPS = [
  // what is pressed, how often, the level expected afterwards (1.0 = actual size)
  { key: 'reset', n: 1, want: 1.0, say: 'actual size' },
  { key: 'in', n: 3, want: 1.3, say: 'zoom in 3 times' },
  { key: 'out', n: 1, want: 1.2, say: 'zoom out once' },
  { key: 'reset', n: 1, want: 1.0, say: 'actual size again' },
];
const TOL = 0.05;

// ---- PNG, 8-bit RGB or RGBA, not interlaced: what screencapture and sips write -------------------
export function decodePng(buf) {
  let p = 8, w = 0, h = 0, ct = 0; const idat = [];
  while (p < buf.length) {
    const len = buf.readUInt32BE(p); const type = buf.toString('latin1', p + 4, p + 8);
    const data = buf.subarray(p + 8, p + 8 + len);
    if (type === 'IHDR') { w = data.readUInt32BE(0); h = data.readUInt32BE(4); ct = data[9]; if (data[8] !== 8 || data[12]) throw new Error('only 8-bit, non-interlaced PNG'); }
    if (type === 'IDAT') idat.push(data);
    if (type === 'IEND') break;
    p += 12 + len;
  }
  const bpp = ct === 6 ? 4 : ct === 2 ? 3 : ct === 0 ? 1 : ct === 4 ? 2 : 0;
  if (!bpp) throw new Error(`PNG colour type ${ct} not read`);
  const raw = inflateSync(Buffer.concat(idat)); const stride = w * bpp;
  const px = Buffer.alloc(h * stride); const gray = new Float32Array(w * h);
  for (let y = 0; y < h; y++) {
    const f = raw[y * (stride + 1)]; const src = y * (stride + 1) + 1; const row = y * stride;
    for (let x = 0; x < stride; x++) {
      const a = x >= bpp ? px[row + x - bpp] : 0; const b = y ? px[row - stride + x] : 0; const c = x >= bpp && y ? px[row - stride + x - bpp] : 0;
      let v = raw[src + x];
      if (f === 1) v += a; else if (f === 2) v += b; else if (f === 3) v += (a + b) >> 1;
      else if (f === 4) { const pp = a + b - c; const pa = Math.abs(pp - a), pb = Math.abs(pp - b), pc = Math.abs(pp - c); v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c; }
      px[row + x] = v & 255;
    }
    for (let x = 0; x < w; x++) { const o = row + x * bpp; gray[y * w + x] = bpp >= 3 ? 0.299 * px[o] + 0.587 * px[o + 1] + 0.114 * px[o + 2] : px[o]; }
  }
  return { w, h, gray };
}

// a picture shrunk to 640 px wide by sips (macOS), so the search stays quick
function load(file) {
  const small = file.replace(/\.png$/, '.small.png');
  try { execFileSync('sips', ['-Z', '1000', file, '--out', small], { stdio: 'ignore' }); } catch { /* not macOS: read it whole */ }
  return decodePng(readFileSync(existsSync(small) ? small : file));
}

// The page zoom that turns picture `base` (actual size) into picture `zoomed`. Page zoom scales every
// horizontal position from the web view's left edge, but not always vertical ones: a header or sidebar
// sized to the window height keeps its height (BlogAdmin's did), so a 2-D match read 121% for 130%.
// So the two pictures are compared across the window only: for each column, how much vertical edge
// (a border, a box side, the strokes of text) it holds below the title bar, and the scale that best
// lines the actual-size profile up with the zoomed one. The title bar is the rows the two share.
export function scaleBetween(zoomed, base) {
  const { w, h } = base; if (zoomed.w !== w || zoomed.h !== h) return { scale: 0, why: 'the two pictures differ in size' };
  let top = 0;
  for (; top < h; top++) { let d = 0; for (let x = 0; x < w; x++) d += Math.abs(zoomed.gray[top * w + x] - base.gray[top * w + x]); if (d / w > 2) break; }
  if (top >= h - 10) return { scale: 1, top, why: 'the pictures are the same' };
  const profile = (img) => {
    const p = new Float64Array(w);
    for (let y = top; y < h; y++) for (let x = 0; x + 1 < w; x++) p[x] += Math.abs(img.gray[y * w + x + 1] - img.gray[y * w + x]);
    return p;
  };
  const pz = profile(zoomed), pb = profile(base);
  let best = { scale: 0, r: -2 };
  for (let s = 0.5; s <= 3.0001; s += 0.01) {
    let n = 0, sa = 0, sb = 0, saa = 0, sbb = 0, sab = 0;
    for (let x = 0; x < w; x++) {
      const bx = x / s; const i = Math.floor(bx); if (i + 1 >= w) break;
      const a = pz[x], b = pb[i] + (pb[i + 1] - pb[i]) * (bx - i);
      n++; sa += a; sb += b; saa += a * a; sbb += b * b; sab += a * b;
    }
    if (n < w / 4) continue;
    const r = (sab - (sa * sb) / n) / Math.sqrt(Math.max(1e-9, (saa - (sa * sa) / n) * (sbb - (sb * sb) / n)));
    if (r > best.r) best = { scale: Math.round(s * 100) / 100, r };
  }
  return { scale: best.scale, top };
}

const RESULT = { checks: [], kept_checked: false, head: '', evidence: '' };
const line = (ok, text) => { console.log(`${ok ? 'OK  ' : 'FAIL'} ${text}`); RESULT.checks.push({ ok, text }); return ok; };

// AstroLyfe TF-070 (2 Dec 2026): the pictures grew 20% while every label kept its size (WKWebView.PageZoom, and
// Mac WebKit's text-size-adjust), and the check passed, because it measured boxes. Now the text runs themselves are
// measured, in screen points from the accessibility tree, at actual size and at the zoomed level: a run that grew
// by less than half of what the level grew fails, and so does one under 13 pt at actual size (§9b). At least five
// runs are needed; fewer is a FAIL too, never a pass. Exported for the offline case in tests/maccatalyst.
export function textRuns(nodes) {
  const win = nodes.filter((n) => n.type === 'Window').sort((a, b) => b.w * b.h - a.w * a.h)[0];
  if (!win) return [];
  const bar = (n) => { for (let p = n.parent; p >= 0; p = nodes[p].parent) if (/^(MenuBar|Menu|Toolbar|TitleBar)$/.test(nodes[p].type)) return true; return n.parent === win.i; };
  const inWin = (n) => { for (let p = n.parent; p >= 0; p = nodes[p].parent) if (p === win.i) return true; return false; };
  const seen = new Set(), out = [];
  for (const n of nodes) {
    const t = (n.value || n.label || '').trim();
    if (n.type !== 'StaticText' || !t || t.length < 2 || n.w <= 0 || n.h <= 0 || !inWin(n) || bar(n) || seen.has(t)) continue;
    seen.add(t); out.push({ text: t.slice(0, 40), w: n.w, h: n.h });
  }
  return out;
}
export function textGrowth(before, after, level) {
  const runs = [], grew = level - 1;
  for (const b of before) {
    const a = after.find((x) => x.text === b.text);
    if (!a) continue;
    const r = Math.max(a.h / b.h, a.w / b.w);
    runs.push({ text: b.text, before: `${Math.round(b.w)}x${Math.round(b.h)}`, after: `${Math.round(a.w)}x${Math.round(a.h)}`,
      grew: +(r - 1).toFixed(2), ok: r - 1 >= grew / 2, small: b.h < 13 });
  }
  const flat = runs.filter((r) => !r.ok), small = runs.filter((r) => r.small);
  const ok = runs.length >= 5 && !flat.length && !small.length;
  const why = runs.length < 5 ? `only ${runs.length} text run(s) found on both sides; at least 5 are measured`
    : flat.length ? `${flat.length} of ${runs.length} text runs did not grow with the zoom (${flat.slice(0, 4).map((r) => `"${r.text}" ${r.before} → ${r.after}`).join('; ')}); the level grew ${Math.round(grew * 100)}%`
      : small.length ? `${small.length} text run(s) under 13 pt at actual size (${small.slice(0, 4).map((r) => `"${r.text}" ${r.before}`).join('; ')})`
        : `${runs.length} text runs grew with the zoom (each by at least half of the level's ${Math.round(grew * 100)}%) and none is under 13 pt`;
  return { ok, why, runs };
}

// AstroLyfe TF-089 (9 Dec 2026): the level read from the window picture said 226% where the text showed 130%: a page
// in a web view reflows as it zooms, so its boxes do not follow the level. The level is the median growth of the text
// runs' heights (at least five on both sides); the picture is the fallback, and both are said when they disagree.
export function textLevel(before, after) {
  // a run's height is whole points (16 -> 20 reads 125% at 130%); a run still on one line grows in width exactly, so its
  // width is taken when the two agree within a fifth; a run that reflowed keeps its height
  const grow = (b, a) => { const h = a.h / b.h, w = b.w > 0 ? a.w / b.w : 0; return w && h >= w * 0.8 && h <= w * 1.2 ? w : h; };
  const r = before.map((b) => { const a = after.find((x) => x.text === b.text); return a && b.h > 0 ? grow(b, a) : null; })
    .filter((x) => x !== null).sort((x, y) => x - y);
  return r.length >= 5 ? r[Math.floor(r.length / 2)] : null;
}

async function mac() {
  const { openSession, parseSource, appPid, windowShot } = await import('./tf-appium.mjs');
  let boot = {}; try { boot = JSON.parse(readFileSync('tests/.artifacts/verify/boot.json', 'utf8')); } catch { /* flags only */ }
  const appPath = opt('--app', boot.app_path || ''); const bundleId = opt('--bundle', boot.bundle || '');
  let s;
  try { s = await openSession(opt('--appium'), { bundleId, appPath }); }
  catch (e) { line(false, `no session on the app at ${opt('--appium')}: ${e.message} (boot it with bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst)`); return 2; }
  const pid = appPid(appPath);
  let ok = true; let k = 0;
  const shot = (name, same = false) => { const f = join(OUT, `${String(same ? k : k++).padStart(2, '0')}-${name}-mac.png`); return windowShot(pid, f) ? f : ''; };
  const press = async (key) => {
    await s.call('POST', '/execute/sync', { script: 'macos: keys', args: [{ keys: [{ key: { in: '=', out: '-', reset: '0' }[key], modifierFlags: 1 << 4 }] }] });
    await new Promise((r) => setTimeout(r, 700));
  };
  // the View menu names the three commands
  const nodes = parseSource(await s.source());
  const view = nodes.find((n) => n.type === 'MenuBarItem' && /^view$/i.test(n.title || n.label));
  const items = []; if (view) { const todo = [...view.kids]; while (todo.length) { const n = nodes[todo.shift()]; if (n.type === 'MenuItem') items.push(n.title || n.label); todo.push(...n.kids); } }
  const missing = ['Zoom In', 'Zoom Out', 'Actual Size'].filter((t) => !items.includes(t));
  ok = line(!missing.length, missing.length ? `the View menu has no ${missing.join(', ')} (it has: ${items.filter(Boolean).join(', ') || 'no View menu'})` : 'View › Zoom In, Zoom Out, Actual Size are in the menu bar') && ok;
  // A mac2 session starts the app again: wait for a drawn page that holds still for two pictures
  // (the first ones on BlogAdmin were the bare window while Blazor started)
  const ink = (f) => { const g = load(f); let e = 0; for (let i = 1; i < g.gray.length; i++) e += Math.abs(g.gray[i] - g.gray[i - 1]); return e / g.gray.length; };
  let opened = ''; let last = -1;
  for (let t = Date.now(); Date.now() - t < 60000;) {
    const f = shot('as-opened', true); const e = f ? ink(f) : 0;   // a bare window reads 0.04, a drawn page 0.96
    if (e > 0.2 && last > 0 && Math.abs(e - last) / last < 0.02) { opened = f; break; }
    last = e; await new Promise((r) => setTimeout(r, 1500));
  }
  k++;
  if (!opened) { await s.close(); line(false, 'the app showed no drawn page within 60 s'); return 2; }
  const openedRuns = textRuns(parseSource(await s.source()));
  await press('reset'); const actual = shot('actual-size');
  if (!opened || !actual) { await s.close(); return line(false, 'could not take the window (the terminal needs Screen Recording)') ? 0 : 5; }
  RESULT.head = 'maccatalyst'; RESULT.evidence = actual;
  const base = load(actual);
  const before = textRuns(parseSource(await s.source()));
  const levelOf = (f, runs) => {   // the text's level, else the picture's (TF-089)
    const pic = f ? scaleBetween(load(f), base).scale : 0, txt = textLevel(before, runs);
    if (txt !== null && pic && Math.abs(txt - pic) > TOL) console.log(`INFO the picture reads ${Math.round(pic * 100)}% (its boxes reflow), the text ${Math.round(txt * 100)}%: the text's level is taken`);
    return txt ?? pic;
  };
  const restored = levelOf(opened, openedRuns);
  console.log(`INFO opened at ${Math.round(restored * 100)}% (the level the last run left; run again after a restart with --leave 3 before it to check the level is kept)`);
  if (flag('--expect-restored')) RESULT.kept_checked = true;
  if (flag('--expect-restored')) ok = line(Math.abs(restored - parseFloat(opt('--expect-restored'))) <= TOL, `opened at ${Math.round(restored * 100)}%, expected ${Math.round(parseFloat(opt('--expect-restored')) * 100)}% from the last run`) && ok;
  for (const st of STEPS.slice(1)) {
    for (let i = 0; i < st.n; i++) await press(st.key);
    const f = shot(st.key); const got = levelOf(f, textRuns(parseSource(await s.source())));
    ok = line(Math.abs(got - st.want) <= TOL, `${st.say} (Cmd+${{ in: '=', out: '-', reset: '0' }[st.key]}): ${Math.round(got * 100)}%, expected ${Math.round(st.want * 100)}%`) && ok;
    if (st.key === 'in') {   // the text, not the boxes (AstroLyfe TF-070)
      const g = textGrowth(before, textRuns(parseSource(await s.source())), st.want);
      RESULT.text_runs = g.runs;
      ok = line(g.ok, `text at ${Math.round(st.want * 100)}%: ${g.why}`) && ok;
    }
  }
  for (let i = 0; i < LEAVE; i++) await press('in');
  if (LEAVE) console.log(`INFO left at ${100 + LEAVE * 10}% for the restart check`);
  await s.close();
  return ok ? 0 : 5;
}

async function cdp() {
  const { chromium } = await import('playwright');
  let browser;
  try { browser = await chromium.connectOverCDP(opt('--cdp')); }
  catch (e) { line(false, `nothing answers at ${opt('--cdp')}: ${e.message.split('\n')[0]}`); return 2; }
  const page = browser.contexts().flatMap((c) => c.pages()).find((p) => !p.url().startsWith('devtools:')) || null;
  if (!page) { line(false, 'no page to drive at ' + opt('--cdp')); return 2; }
  const level = () => page.evaluate(() => (parseFloat(getComputedStyle(document.documentElement).zoom) || 1) * window.devicePixelRatio);
  let ok = true; let k = 0;
  const press = async (key) => { await page.keyboard.press({ in: 'Control+Equal', out: 'Control+Minus', reset: 'Control+Digit0' }[key]); await page.waitForTimeout(400); };
  RESULT.head = 'cdp';
  const opened = await level(); await press('reset'); const base = await level();
  console.log(`INFO opened at ${Math.round((opened / base) * 100)}% (the level the last run left)`);
  if (flag('--expect-restored')) RESULT.kept_checked = true;
  if (flag('--expect-restored')) ok = line(Math.abs(opened / base - parseFloat(opt('--expect-restored'))) <= TOL, `opened at ${Math.round((opened / base) * 100)}%, expected ${Math.round(parseFloat(opt('--expect-restored')) * 100)}%`) && ok;
  for (const st of STEPS.slice(1)) {
    for (let i = 0; i < st.n; i++) await press(st.key);
    guardScreenshots(page);
    await page.screenshot({ path: join(OUT, `${String(k++).padStart(2, '0')}-${st.key}-cdp.png`) }).catch(() => {});
    const got = (await level()) / base;
    ok = line(Math.abs(got - st.want) <= TOL, `${st.say} (Ctrl+${{ in: '=', out: '-', reset: '0' }[st.key]}): ${Math.round(got * 100)}%, expected ${Math.round(st.want * 100)}%`) && ok;
  }
  // Ctrl+wheel up is one step in
  await page.mouse.move(200, 200); await page.keyboard.down('Control'); await page.mouse.wheel(0, -100); await page.keyboard.up('Control'); await page.waitForTimeout(400);
  const wheel = (await level()) / base;
  ok = line(Math.abs(wheel - 1.1) <= TOL, `Ctrl+wheel up: ${Math.round(wheel * 100)}%, expected 110%`) && ok;
  await press('reset');
  for (let i = 0; i < LEAVE; i++) await press('in');
  if (LEAVE) console.log(`INFO left at ${100 + LEAVE * 10}% for the restart check`);
  await browser.close().catch(() => {});
  return ok ? 0 : 5;
}

if (process.argv[1] && process.argv[1].endsWith('tf-verify-zoom.mjs')) {
  if (flag('--scale')) {           // tf-verify-zoom.mjs --scale <zoomed.png> <actual.png>: the measure alone
    console.log(scaleBetween(load(args[args.indexOf('--scale') + 1]), load(args[args.indexOf('--scale') + 2])).scale);
    process.exit(0);
  }
  mkdirSync(OUT, { recursive: true });
  const rc = flag('--appium') ? await mac() : flag('--cdp') ? await cdp() : (console.error('tf-verify-zoom: --appium <url> or --cdp <url>'), 3);
  if (opt('--json-out')) writeFileSync(opt('--json-out'), JSON.stringify({ ...RESULT, verdict: rc === 0 ? 'PASS' : 'FAIL' }, null, 1));
  process.exit(rc);
}
