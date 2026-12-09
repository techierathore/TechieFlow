// tf-native-grade.mjs — the Mac screen check's grading of one window (moved out of tf-verify-native.mjs, 9 Dec 2026,
// for its size limit): render (anchored controls drawn and filled, the error bar, a blank window) and visual (a
// control outside the window or of no size, two controls overlapping). Used only by tf-verify-native.mjs.
import { descendants } from './tf-appium.mjs';

export function grade(nodes, anchors, k) {
  const { windowOf, inChrome, shows, LISTS, LEAF, ERROR_TEXTS, WEB_CONTROLS, NO_NAMES } = k;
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
  // and "overlapped" the button under the table (a Lekhak screen, 2026-10-07). So each rectangle is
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
  // report places under the next card (a Lekhak screen, 2026-10-07).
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
