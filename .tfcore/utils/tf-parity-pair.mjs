// tf-parity-pair.mjs — which app element a mockup element is compared with, where position alone pairs wrong.
// Used by tf-mockup-parity.mjs (project A, 9 Dec 2026). Node side: reads the two pages' signature indexes; and the
// words a finding is written in.

// Two boxes with no anchor and no text in common, one of them holding anchors, are not a pair: positions pair the wrong
// boxes where the app wraps one element more (a chart in a div, a card header drawn as a heading). The app's sibling
// holding the mockup's anchors, or its text, is the pair; with none the box is not compared. A named app element in an
// unnamed mockup element's place (row-group-1 in the mockup's td > span, TF-087) pairs only when the two agree too.
export function pairing(norm) {
  const anchorIds = (x) => new Set((x.nested || []).map((n) => n.id));
  const sameText = (x, y) => { const p = norm(x.full || x.text), q = norm(y.full || y.text); return !!p && !!q && (p.includes(q.slice(0, 24)) || q.includes(p.slice(0, 24))); };
  const together = (x, y) => { const xi = anchorIds(x), yi = anchorIds(y); return [...xi].some((i) => yi.has(i)) || sameText(x, y); };
  const apart = (x, y) => (anchorIds(x).size > 0 || anchorIds(y).size > 0) && !!norm(x.text) && !!norm(y.text) && !together(x, y);
  return { together, apart };
}

// the app's child of the same parent that is the pair, not yet used
export function sibling(index, key, used, fits) {
  const par = key.slice(0, key.lastIndexOf(' > '));
  return Object.keys(index).find((k) => k !== key && k.startsWith(par + ' > ') && !k.slice(par.length + 3).includes(' > ') && !used.has(k) && fits(index[k]));
}

// the icons of a trigger paired with a picker (a mockup's button.pick, a library's date button) are no box's
export const pickIcons = (x, y) => new Set(Object.keys(x.index).filter((k) => y.index[k]?.pick && !x.index[k].pick && x.index[k].trig).flatMap((k) => x.index[k].icon_ids || []));

// TF-085: the mockup's trigger icon (a magnifier inside its button.box) and the app's icon beside its picker input are
// one adornment: as many of the app's icons beside that picker join `gone` as the mockup's trigger has. Beside it means
// in a wrapper holding no other control (adorn_ids, measured in the page); the nearest named box was the whole page on
// Chatur's Appearance, so Reset's own icon was taken (Chatur TF-061, 10 Dec 2026).
export function adornment(mock, app, gone) {
  for (const k of Object.keys(mock.index)) {
    const mk = mock.index[k], ak = app.index[k];
    if (!ak?.pick || mk.pick || !mk.trig || !(mk.icon_ids || []).length) continue;
    (ak.adorn_ids || []).filter((i) => !(ak.icon_ids || []).includes(i)).slice(0, mk.icon_ids.length).forEach((i) => gone.add(i));
  }
}

// The same icon in another child. Pairing is by position, so a card header a library wraps in one
// more <div> pairs the mockup's description with the app's toolbar, while the header holds one icon on
// both sides. An icon finding is dropped when the parent or the grandparent is paired and carries the same
// number of icons on both sides: at most 4, so a coincidence across a page (one lost, one added) is reported.
export function movedIcon(mock, app, key) {
  let k = key;
  for (let up = 0; up < 2; up++) {
    if (!k.includes(' > ')) return false;
    k = k.slice(0, k.lastIndexOf(' > '));
    const pm = mock.index[k], pa = app.index[k];
    if (!pm || !pa) return false;
    const n = pm.icons ?? 0;
    if (n > 0 && n <= 4 && n === (pa.icons ?? 0)) return true;
  }
  return false;
}

// What a shape or colour finding was read from, on both sides, in its line (Lekhak TF-042): a reader
// compares numbers with the page's own computed style instead of guessing why the check disagrees.
export const lookOf = (l = {}, name) => (name === 'color' ? (l.color || 'no colour')
  : `${l.radius ?? 0}px corner on ${l.h ?? '?'}px, ${l.fill ? 'fill ' + l.fill : 'no fill'}, ${l.ring ? 'a ring' : 'no ring'}`);
export const measured = (name, m, a) => (name === 'badge' || name === 'color' ? ` (measured: mockup ${lookOf(m.look, name)}; app ${lookOf(a.look, name)})` : '');
// The app is drawn in the mockup's site theme (data-site-theme …), which may not be the one it shows:
// every shape and colour finding says so, with both values.
export const siteNote = (findings, theme) => {
  const site = theme ? Object.keys(theme.mockup).filter((k) => !k.endsWith('|class') && theme.mockup[k] !== theme.app_had[k] && !/^(light|dark)$/i.test(theme.mockup[k] || '')) : [];
  if (!site.length) return;
  const said = `the app was drawn in the mockup's ${site.map((k) => `${k.split('|')[1]}="${theme.mockup[k]}"`).join(', ')}, not the ${site.map((k) => `"${theme.app_had[k] ?? 'none'}"`).join(', ')} it showed`;
  for (const f of findings) if (['badge', 'color', 'stroke'].includes(f.class)) { f.drawn_in = said; f.detail += ` — ${said}`; }
};

