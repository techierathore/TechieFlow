// tf-text-fit.mjs — the screen check's text checks and window sizes (Sevak TF-046, 2026-11-28).
// Imported by tf-verify-screens.mjs; not run on its own.
//
// textFit(page, opts) reads the opened page and returns visual findings of two kinds, which the
// control overlap check cannot see because it compares controls only:
//   clipped  a line of text runs more than 2 px past the edge of a box that paints (a background, a border
//            or a shadow: a card, a badge, a bar), below the first positioned layer (a badge set past its
//            card's corner on purpose); or a box that hides what overflows cuts it part-way. A scroller, an
//            ellipsis and a 1 px reader-only box are not findings. The box is named.
//   overlap  two runs of text paint over each other: two text pieces of different nodes share more than
//            3 px across and 40% of the shorter one's line height, and nothing opaque covers either at
//            that point (a dialog over the page, a sticky bar over a list are not findings).
// Hidden text (display none, visibility hidden, opacity 0, aria-hidden, zero size) is left out, and so
// is text inside a control the mockup marks data-tf-overlay (drawn over its neighbour by design).
//
// sizesOf(cli, setting, widths, scale) is the list of windows a screen is measured in: the --widths
// (default 1280,390) at --scale (default 1), and the project's own sizes, from --sizes or the test
// setting Verify:Screens:Sizes, each "WIDTHxHEIGHT@RATIO" (height and ratio optional), for example
// "950x546@1.5,1611x856@1.5" for a Windows text size of 150%. Width and height are CSS pixels; the
// ratio is the device pixel ratio the page sees. A width named twice is measured once.

import { existsSync, readFileSync } from 'node:fs';

// A control drawn over its neighbour on purpose, such as a grab handle centred on a sidebar's edge.
// The mockup says so: data-tf-overlay on the control. Such a control is left out of the overlap
// check and graded on everything else. Read from the control's own tag, so it needs no browser.
export function overlayOf(mockup, anchors, ATTR) {
  if (!mockup || !existsSync(mockup) || !anchors || !anchors.length) return [];
  const html = readFileSync(mockup, 'utf8').replace(/<!--[\s\S]*?-->/g, '').replace(/<(style|script)\b[\s\S]*?<\/\1\s*>/gi, '');
  return anchors.filter((id) => {
    const m = html.match(new RegExp(`<[^>]*\\b${ATTR}\\s*=\\s*["']${id.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}["'][^>]*>`));
    return !!m && /\bdata-tf-overlay\b/.test(m[0]);
  });
}

export function sizesOf(cli, setting, widths, scale) {
  const ratio = parseFloat(scale) > 0 ? parseFloat(scale) : 1;
  const out = widths.map((w) => ({ w, h: w < 600 ? 844 : 800, dpr: ratio, own: false }));
  let list = cli || setting || '';
  if (typeof list === 'string' && list.trim().startsWith('[')) { try { list = JSON.parse(list); } catch { list = ''; } }
  const items = Array.isArray(list) ? list.map(String) : String(list).split(',');
  for (const raw of items) {
    const m = /^\s*(\d+)(?:\s*x\s*(\d+))?(?:\s*@\s*([\d.]+))?\s*$/i.exec(raw);
    if (!m) { if (raw.trim()) process.stderr.write(`tf-verify-screens: size "${raw.trim()}" is not WIDTHxHEIGHT@RATIO; left out\n`); continue; }
    const w = parseInt(m[1], 10), h = m[2] ? parseInt(m[2], 10) : (w < 600 ? 844 : 800), dpr = m[3] ? parseFloat(m[3]) : 1;
    if (!w || out.some((s) => s.w === w)) continue;
    out.push({ w, h, dpr: dpr > 0 ? dpr : 1, own: true });
  }
  return out;
}

// On an attached page (--cdp) only: the window the page is measured in, and what the page itself shows.
// Sevak TF-062 (29 Nov 2026): on Sevak's Windows head "950x546@1.5" was sent on a DevTools session of its own and
// written "size and ratio"; the page kept the 390 px size Playwright had set just before, and the 390 layout was
// graded as 950 ("nav-today is not on the page" on every shell screen). So the size now goes through Playwright
// first, whose setting is the one the page keeps; the ratio after it, on a fresh session (the last size's session
// is let go first, so its ratio does not linger); then the page's own innerWidth, innerHeight and devicePixelRatio
// are read back into size.page. A size the page did not take is "not applied: ..." with size.taken false, and the
// screen check measures nothing at it. A ratio-1 size is checked on width and height only: its ratio was never set.
export async function applySize(page, size) {
  if (page._tfRatio) { await page._tfRatio.detach().catch(() => {}); page._tfRatio = null; }
  await page.setViewportSize({ width: size.w, height: size.h }).catch(() => {});
  let why = '';
  if (size.dpr !== 1) {
    try {
      page._tfRatio = await page.context().newCDPSession(page);
      await page._tfRatio.send('Emulation.setDeviceMetricsOverride', { width: size.w, height: size.h, deviceScaleFactor: size.dpr, mobile: false });
    } catch (e) { why = `; the ratio call failed: ${String(e.message || e).slice(0, 60)}`; }
  }
  const got = await page.evaluate(() => ({ w: innerWidth, h: innerHeight, dpr: devicePixelRatio })).catch(() => null);
  size.page = got;
  size.taken = !!got && Math.abs(got.w - size.w) <= 1 && Math.abs(got.h - size.h) <= 1 && (size.dpr === 1 || Math.abs(got.dpr - size.dpr) < 0.01);
  if (size.taken) return size.dpr === 1 ? 'size' : 'size and ratio';
  return `not applied: the page shows ${got ? `${got.w}x${got.h} at ratio ${got.dpr}` : 'nothing it could read'}, not ${size.w}x${size.h} at ratio ${size.dpr}${why}; no screen is measured at this size`;
}

export async function textFit(page, { width, attr = 'data-testid', overlay = [] } = {}) {
  const got = await page.evaluate(({ attr, overlay }) => {
    const vis = (el) => {
      for (let p = el; p; p = p.parentElement) {
        const cs = getComputedStyle(p);
        if (cs.display === 'none' || cs.visibility === 'hidden' || cs.opacity === '0' || p.getAttribute('aria-hidden') === 'true') return false;
      }
      return true;
    };
    const overlaid = (el) => overlay.some((id) => el.closest(`[${attr}="${CSS.escape(id)}"]`));
    const name = (el) => el.getAttribute(attr) || `${el.tagName.toLowerCase()}${el.classList[0] ? '.' + el.classList[0] : ''}`;
    const clip = (el, r) => {   // the part of r every clipping ancestor lets through
      let x1 = r.left, y1 = r.top, x2 = r.right, y2 = r.bottom;
      for (let p = el; p; p = p.parentElement) {
        const cs = getComputedStyle(p);
        if (cs.overflowX !== 'visible') { const b = p.getBoundingClientRect(); x1 = Math.max(x1, b.left); x2 = Math.min(x2, b.right); }
        if (cs.overflowY !== 'visible') { const b = p.getBoundingClientRect(); y1 = Math.max(y1, b.top); y2 = Math.min(y2, b.bottom); }
      }
      return { x: x1, y: y1, w: x2 - x1, h: y2 - y1 };
    };
    const alpha = (c) => { const m = /rgba?\(([^)]+)\)/.exec(c || ''); if (!m) return c && c !== 'transparent' ? 1 : 0; const q = m[1].split(/[,/ ]+/).filter(Boolean); return q.length > 3 ? parseFloat(q[3]) : 1; };
    const paints = (cs) => alpha(cs.backgroundColor) > 0.05 || cs.backgroundImage !== 'none' || cs.boxShadow !== 'none'
      || ['Top', 'Right', 'Bottom', 'Left'].some((k) => parseFloat(cs[`border${k}Width`]) > 0 && cs[`border${k}Style`] !== 'none' && alpha(cs[`border${k}Color`]) > 0.05);
    const runs = [], out = [], seenOut = new Set();
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    for (let n = walker.nextNode(); n && runs.length < 4000; n = walker.nextNode()) {
      const text = n.textContent.replace(/\s+/g, ' ').trim();
      const el = n.parentElement;
      if (!text || !el || ['SCRIPT', 'STYLE', 'NOSCRIPT', 'TEMPLATE', 'OPTION'].includes(el.tagName) || !vis(el) || overlaid(el)) continue;
      const range = document.createRange(); range.selectNodeContents(n);
      const rects = [...range.getClientRects()].filter((r) => r.width > 0.5 && r.height > 0.5);
      if (!rects.length) continue;
      // (1) out of its box, as a reader sees it: past the edge of a box that paints (a background, a border or a
      // shadow: a card, a badge, a bar), below the first positioned layer (a badge set past a corner on purpose);
      // or cut part-way by a box that hides what overflows (not a scroller, an ellipsis or a 1 px reader-only box)
      const L = Math.min(...rects.map((r) => r.left)), R = Math.max(...rects.map((r) => r.right));
      for (let p = el; p && p !== document.body && p !== document.documentElement; p = p.parentElement) {
        const cs = getComputedStyle(p), b = p.getBoundingClientRect();
        const by = Math.round(Math.max(R - b.right, b.left - L));
        if (cs.overflowX !== 'visible') {
          const cut = ['hidden', 'clip'].includes(cs.overflowX) && b.width > 2 && b.height > 2 && by > 2 && L < b.right && R > b.left
            && !(cs.textOverflow === 'ellipsis' && p.contains(n));
          if (cut && !seenOut.has(p)) { seenOut.add(p); out.push({ text: text.slice(0, 40), box: name(p), by, cut: true }); }
          break;
        }
        if (!cs.display.startsWith('inline') && cs.display !== 'contents' && b.width > 0 && by > 2 && paints(cs)) {
          if (!seenOut.has(p)) { seenOut.add(p); out.push({ text: text.slice(0, 40), box: name(p), by }); }
          break;
        }
        if (cs.position === 'absolute' || cs.position === 'fixed') break;
      }
      // (2) the pieces it paints, for the text-over-text check
      for (const r of rects) { const c = clip(el, r); if (c.w > 0.5 && c.h > 0.5) runs.push({ n: runs.length, node: n, el, text: text.slice(0, 40), ...c }); }
    }
    // Is `lower`'s text hidden at (x, y) under an opaque layer: a positioned box or one with its own
    // stacking (a dialog, a sticky bar, a popup)? A plain block's background never covers text that
    // flows out of the box before it, since every block background is painted before any text.
    const covered = (lower, x, y) => {
      const stack = document.elementsFromPoint(x, y);
      let il = stack.indexOf(lower.el);
      if (il < 0) il = stack.length;   // not hit-tested (pointer-events: none): every layer at the point counts
      for (let k = 0; k < il; k++) {
        const e = stack[k], cs = getComputedStyle(e);
        if (e.contains(lower.el)) continue;
        if (cs.position === 'static' && cs.transform === 'none' && cs.zIndex === 'auto') continue;
        const m = /rgba?\(([^)]+)\)/.exec(cs.backgroundColor), parts = m ? m[1].split(',') : [];
        const alpha = m ? (parts[3] === undefined ? 1 : parseFloat(parts[3])) : 0;
        if (alpha >= 0.9 || cs.backgroundImage !== 'none') return true;
      }
      return false;
    };
    const over = [];
    runs.sort((a, b) => a.x - b.x);
    for (let i = 0; i < runs.length && over.length < 50; i++) for (let j = i + 1; j < runs.length && runs[j].x < runs[i].x + runs[i].w; j++) {
      const a = runs[i], b = runs[j];
      if (a.node === b.node) continue;
      const ix = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x), iy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
      if (ix <= 3 || iy <= 0.4 * Math.min(a.h, b.h)) continue;
      const x = Math.max(a.x, b.x) + ix / 2, y = Math.max(a.y, b.y) + iy / 2;
      if (x < 0 || y < 0 || x >= innerWidth || y >= innerHeight) {
        // off the window: elementsFromPoint cannot see it; counted only when neither sits in a positioned layer
        const layered = (e) => { for (let p = e; p; p = p.parentElement) if (['fixed', 'sticky', 'absolute'].includes(getComputedStyle(p).position)) return true; return false; };
        if (layered(a.el) || layered(b.el)) continue;
      } else if (covered(a, x, y) || covered(b, x, y)) continue;
      if (over.some((o) => (o.a === a.text && o.b === b.text) || (o.a === b.text && o.b === a.text))) continue;
      over.push({ a: a.text, b: b.text, ix: Math.round(ix) });
    }
    return { out, over };
  }, { attr, overlay });
  const f = [];
  for (const o of got.out.slice(0, 5)) f.push({ check: 'visual', class: 'clipped', detail: o.cut ? `text "${o.text}" is cut off ${o.by} px by its box (${o.box}) at ${width}px` : `text "${o.text}" runs ${o.by} px out of its box (${o.box}) at ${width}px` });
  if (got.out.length > 5) f.push({ check: 'visual', class: 'clipped', detail: `${got.out.length - 5} more text box(es) overflow at ${width}px` });
  for (const o of got.over.slice(0, 5)) f.push({ check: 'visual', class: 'overlap', detail: `text "${o.a}" prints over text "${o.b}" at ${width}px` });
  if (got.over.length > 5) f.push({ check: 'visual', class: 'overlap', detail: `${got.over.length - 5} more text runs print over each other at ${width}px` });
  return f;
}
