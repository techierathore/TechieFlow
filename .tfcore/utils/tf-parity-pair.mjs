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

// TF-085: the mockup's trigger icon (a magnifier inside its button.box) and the app's icon beside its picker input are
// one adornment: as many of the app's icons in the nearest box around that picker join `gone` as the mockup's trigger has
export function adornment(mock, app, gone) {
  for (const k of Object.keys(mock.index)) {
    const mk = mock.index[k], ak = app.index[k];
    if (!ak?.pick || mk.pick || !mk.trig || !(mk.icon_ids || []).length) continue;
    const box = Object.keys(app.index).filter((b) => b !== k && (app.index[b].nested || []).some((n) => n.id === k))
      .sort((x, y) => (app.index[y].depth ?? 0) - (app.index[x].depth ?? 0))[0];
    if (box) (app.index[box].icon_ids || []).filter((i) => !(ak.icon_ids || []).includes(i)).slice(0, mk.icon_ids.length).forEach((i) => gone.add(i));
  }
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

