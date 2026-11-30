// tf-secret-mask.mjs — no screenshot the framework takes shows a secret (owner, 30 Nov 2026: a screenshot in AstroLyfe's
// run caught a password). Every page screenshot goes through a mask: any text or field on the page that holds a value
// from the test settings file whose key names a password, key, token, secret or connection is covered (Playwright's own
// `mask`, so the page itself is not changed) before the picture is taken. A password field's dots are left as they are.
//
//   import { guardScreenshots, secretValues } from './tf-secret-mask.mjs';
//   guardScreenshots(page);   // once per page; tf-login.mjs does it for every page that signs in, opens or navigates
//
// The values come from tests/verify/testsettings.json with the owner's testsettings.Local.json over it (TF_TESTSETTINGS_DIR
// in the self-tests). They are read here and never printed.
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const KEY = /pass|secret|token|key|conn|credential/i;
let cached = null;

function leaves(tree, out) {
  for (const [k, v] of Object.entries(tree || {})) {
    if (v && typeof v === 'object') leaves(v, out);
    else if (v !== null && v !== undefined && KEY.test(k) && String(v).length >= 4) out.push(String(v));
  }
  return out;
}

export function secretValues() {
  if (cached) return cached;
  const dir = process.env.TF_TESTSETTINGS_DIR || join(process.env.TF_PROJECT_DIR || process.cwd(), 'tests', 'verify');
  const vals = [];
  for (const f of ['testsettings.json', 'testsettings.Local.json']) {
    const p = join(dir, f);
    try { if (existsSync(p)) leaves(JSON.parse(readFileSync(p, 'utf8').replace(/^﻿/, '')), vals); } catch { /* unreadable: nothing to mask from it */ }
  }
  cached = [...new Set(vals)];
  return cached;
}

// the locators that cover every place a secret shows: text that contains it, and a field (not a password field) holding it
export async function secretMasks(page) {
  const vals = secretValues();
  if (!vals.length) return [];
  const masks = vals.map((v) => page.getByText(v, { exact: false }));
  const idx = await page.evaluate((vs) => [...document.querySelectorAll('input, textarea')]
    .map((e, i) => (e.type !== 'password' && vs.some((v) => String(e.value || '').includes(v)) ? i : -1)).filter((i) => i >= 0), vals).catch(() => []);
  for (const i of idx) masks.push(page.locator('input, textarea').nth(i));
  return masks;
}

// wrap page.screenshot on this page's class once, so every page made the same way is covered
export function guardScreenshots(page) {
  const proto = page && Object.getPrototypeOf(page);
  if (!proto || proto.__tfMasked || typeof proto.screenshot !== 'function') return page;
  const orig = proto.screenshot;
  proto.screenshot = async function (opts = {}) {
    const masks = await secretMasks(this).catch(() => []);
    return orig.call(this, masks.length ? { ...opts, mask: [...(opts.mask || []), ...masks], maskColor: opts.maskColor || '#000' } : opts);
  };
  proto.__tfMasked = true;
  return page;
}
