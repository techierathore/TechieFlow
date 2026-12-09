// TechieFlow — the seed run of the mockup check (tf-mockup-parity.mjs), Chatur TF-057 (30 Nov 2026).
//
// The screens check ran every screen's seed (tests/verify/seed/<mockup>.sh) before it began; the mockup check measured
// later, after other screens' seeds and the menu walk had changed the data, so All projects read "not opened" where its
// mockup drew six opened projects. Now the mockup check runs a screen's own seed just before it measures that screen,
// as the screens check does, under tf-test-guard.sh, given the app's address as TF_BASE. And a listed route that takes
// a value (/processes/{Id}/run) is driven when the list gives the value (route_values, at its top or on the screen).

import { spawn } from 'node:child_process';
import { existsSync, readFileSync } from 'node:fs';

// list.json -> { stem or slug: { seed, route } } with each route's {values} filled from the list where it can be
export function listedSeeds(listPath) {
  const out = {};
  let l;
  try { l = JSON.parse(readFileSync(listPath, 'utf8')); } catch { return out; }
  const top = l.route_values || {};
  for (const s of l.screens || []) {
    const vals = {};
    for (const src of [top, s.route_values || {}]) for (const [k, v] of Object.entries(src)) vals[k.toLowerCase()] = String(v);
    let need = false;
    const route = String(s.route || '').replace(/\{\*{0,2}([A-Za-z_]\w*)(?::[^}=?]*)?(?:=([^}?]*))?\??\}/g, (w, n, d) => {
      const v = vals[n.toLowerCase()] ?? d; if (v === undefined) { need = true; return w; } return encodeURIComponent(v);
    });
    // project A TF-077: a role's variant of a screen (Home (Grower)) is drawn for that role's user, and this check signs in as one user
    const rec = { seed: s.seed || '', route: need ? '' : route, role: s.role ? `not measured: ${s.name} is the ${s.role} role's variant of ${s.variant_of || 'its screen'}, and the mockup check signs in as one user; the screen check grades it signed in as that role's test user` : '' };
    const stem = String(s.mockup || '').split('/').pop().replace(/\.html$/, '');
    const slug = String(s.name || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
    if (stem) out[stem] ??= rec;
    if (slug) out[slug] ??= rec;
  }
  return out;
}

// project A TF-080: the screens reachability() (tf-menus.mjs) reads. A driven screen (--screen tv=/tv/4) is given the
// route the list names for it (/tv/{id}), so a menu click landing on /tv reaches it, as the screen check says; the
// other listed screens follow with no mockup, read only so that /tv is not taken when it is a screen of its own.
export function reachScreens(listPath, driven) {
  let listed = [];
  try { listed = JSON.parse(readFileSync(listPath, 'utf8')).screens || []; } catch { return driven; }
  const slug = (t) => String(t || '').toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
  const stem = (m) => String(m || '').split('/').pop().replace(/\.html$/, '');
  const re = (r) => new RegExp('^' + String(r).split('?')[0].replace(/[.*+?^$()|[\]\\]/g, '\\$&').replace(/\\?\{[^}]*\}/g, '[^/]+').replace(/\/$/, '') + '/?$', 'i');
  const used = new Set();
  const out = driven.map((d) => {
    const ls = listed.find((x) => x.mockup && stem(x.mockup) === d.name) || listed.find((x) => slug(x.name) === slug(d.name));
    if (!ls) return d;
    used.add(ls);
    return /\{/.test(ls.route || '') && re(ls.route).test(String(d.route).split(/[?#]/)[0]) ? { ...d, route_pattern: ls.route } : d;
  });
  return [...out, ...listed.filter((x) => !used.has(x) && x.route).map((x) => ({ name: `listed: ${x.name}`, route: x.route }))];
}

export async function runSeed(seed, base) {
  if (!existsSync(seed)) return { path: seed, ok: false, output: 'the seed script is not on disk at that path' };
  const guard = decodeURIComponent(new URL('./tf-test-guard.sh', import.meta.url).pathname);
  const r = await new Promise((res) => {
    let o = '';
    const c = spawn('bash', [guard, '--ceiling', process.cwd(), '--', 'bash', seed], { env: { ...process.env, TF_BASE: base }, timeout: 120000 });
    for (const x of [c.stdout, c.stderr]) x.on('data', (b) => { o += b; });
    c.on('error', (error) => res({ error })); c.on('close', (status) => res({ status, o }));
  });
  const output = (r.o || '').trim().split('\n').slice(-3).join(' | ').slice(0, 300);
  return { path: seed, ok: r.status === 0, exit: r.status, output: r.error ? String(r.error.message) : output };
}
