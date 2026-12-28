// tf-chooser.mjs — reach a screen that opens only from a chooser page (AstroLyfe TF-099).
// Reading desk opens from Charts › Read on the chosen person's row: no menu click lands on /Reading/4, so the screen
// was called unreachable. A project names the chooser in its test settings:
//   "Verify": { "Screens": { "Choosers": { "<screen name>": { "from": "/Astrology/Charts", "action": "Read" } } } }
// For a screen no menu click reached, the chooser page is opened and its row action clicked: the link to the screen's
// own route when the page has one, else the one control named `action` in the row that shows the route value (or the
// only such control). The screen is reached when the click lands on its route. Never a guess between rows.

export function choosersOf(raw) {
  if (!raw) return {};
  try { const v = typeof raw === 'string' ? JSON.parse(raw) : raw; return v && typeof v === 'object' && !Array.isArray(v) ? v : {}; }
  catch { return {}; }
}

const routeRe = (r) => new RegExp('^' + String(r || '').split('?')[0].replace(/[.*+?^$()|[\]\\]/g, '\\$&').replace(/\\?\{[^}]*\}/g, '[^/]+').replace(/\/$/, '') + '/?$', 'i');
const pathOf = (u) => { try { return new URL(u).pathname; } catch { return ''; } };

// follow(screen, chooser, page, go) -> { reached, by, why }. `go(route)` opens a route in the app.
export async function follow(s, c, page, go, settle = 1500) {
  const target = String(s.route || '').split('?')[0], want = routeRe(s.route_pattern || s.route);
  const pat = String(s.route_pattern || '').split('?')[0].split('/'), got = target.split('/');
  const parts = pat.flatMap((p,i) => p.startsWith('{') ? [{ name:p.slice(1,-1).split(':')[0], value:got[i] }] : []);
  const key = c.key ? parts.find(p => p.name === c.key) : parts.length === 1 && parts[0];
  if (parts.length && !key?.value) return { reached:false, why:'name the key part' };
  const value = key ? decodeURIComponent(key.value) : '';
  await go(c.from);
  await page.waitForTimeout(300);
  const pick = await page.evaluate(({ target, action, value, keyCell }) => {
    const path = (h) => { try { return new URL(h, location.href).pathname.replace(/\/$/, ''); } catch { return ''; } };
    const ctl = [...document.querySelectorAll('a[href],button,[role=button],[role=link]')].filter((e) => e.offsetParent !== null || e.getClientRects().length);
    const t = target.replace(/\/$/, '');
    document.querySelectorAll('[data-tf-chooser]').forEach(e=>e.removeAttribute('data-tf-chooser'));
    const selector='tr,li,[role=row],[data-key],[data-row-key],article';
    const row=e=>e.closest(selector) || e;
    const link=e=>e.hasAttribute('href') && e.origin===location.origin && path(e.href)===t;
    const matches=[];
    let known=false;
    for (const r of new Set([...document.querySelectorAll(selector),...ctl.filter(link).map(row)])) {
      const keys=[r.dataset.key,r.dataset.rowKey].filter(x=>x!=null);
      if (keyCell) {
        const headers=[...r.closest('table,[role=grid]')?.querySelectorAll('th,[role=columnheader]') || []];
        const index=headers.findIndex(h=>h.textContent.trim()===keyCell);
        const cell=r.querySelector(`[data-testid="${CSS.escape(keyCell)}"]`) || r.querySelectorAll('td,[role=cell],[role=gridcell]')[index];
        if (cell) keys.push(cell.textContent.trim());
      }
      const controls=ctl.filter(e=>row(e)===r);
      const links=controls.filter(link);
      known ||= keys.length>0;
      if (!links.length && (!value || !keys.includes(value))) continue;
      if (keys.some(k=>k!==value)) return {why:"the row's keys disagree"};
      matches.push(controls.filter(e=>link(e) || (action && !e.hasAttribute('href') &&
        (e.getAttribute('aria-label') || e.textContent).trim().toLowerCase()===action.toLowerCase())));
    }
    if (!matches.length) return {why:known ? `no row's key is ${value}` : 'no row key: set data-key or keyCell'};
    if (matches.length!==1) return {why:`${matches.length} rows have the key ${value}`};
    if (matches[0].length!==1) return {why:`the row has ${matches[0].length} controls named ${action}`};
    const [el]=matches[0];
    el.setAttribute('data-tf-chooser', '1');
    return { ok: true };
  }, { target, action: c.action || '', value, keyCell:c.keyCell });
  if (!pick.ok) return { reached: false, why: pick.why };
  await page.locator('[data-tf-chooser="1"]').first().click({ timeout: 3000 }).catch(() => {});
  const hit = (u) => (s.route_pattern ? u.replace(/\/$/, '') === target.replace(/\/$/, '') : want.test(u));   // its own row, never another's
  for (let t = 0; t < settle; t += 150) { await page.waitForTimeout(150); if (hit(pathOf(page.url()))) break; }
  const at = pathOf(page.url());
  return hit(at) ? { reached: true, by: `${c.from} › ${c.action || 'its link'}` } : { reached: false, why: `the chooser's action landed on ${at}` };
}

// For every unreached screen with a chooser: open a context, follow it, and mark the reach.
export async function followChoosers(reach, screens, choosers, withPage) {
  const todo = screens.filter((s) => choosers[s.name] && reach[s.name] && !reach[s.name].reached);
  if (!todo.length) return;
  await withPage(async (page, go) => {
    for (const s of todo) {
      const r = await follow(s, choosers[s.name], page, go).catch((e) => ({ reached: false, why: String(e.message || e).split('\n')[0] }));
      if (r.reached) reach[s.name] = { reached: true, by: r.by };
      else reach[s.name].tried = [...(reach[s.name].tried || []), `chooser ${choosers[s.name].from} (${r.why})`];
    }
  });
}
