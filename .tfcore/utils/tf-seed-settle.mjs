// tf-seed-settle.mjs — on an attached desktop head (--cdp), wait for the page to stop moving after a seed
// (AstroLyfe TF-066, 2026-11-30). Imported by tf-verify-screens.mjs; not run on its own.
//
// WHY. A seed that signs in through the app's one page (one of AstroLyfe's screens) moves that page while the screen
// check is attached to it: a sign-in page, then the app's own redirects to Home, some of them after the seed has
// ended. The check ran the seed with spawnSync, so it read none of the page's events while the seed ran, then
// opened the next screen while the page was still moving: "could not open /Reading/15: page.evaluate: Execution
// context was destroyed", and the screen was graded UNREACHABLE. The seed now runs while the check keeps reading
// (tf-verify-screens.mjs runSeed), and this module says when the page has come to rest:
//
//   const w = watchMoves(page);   // before the seed starts
//   ...seed...
//   const s = await w.settle();   // { settled_ms, moves, still_moving }
//
// At rest means no address load of the page's own frame in flight and none started or finished for `quiet` ms
// (800 ms after a seed that moved the page, 300 ms after one that did not), then the page's load event, then one
// call that runs in the page. Bounded by `max` (20 s): a page still moving then is measured as it stands, and
// still_moving says so. It never grades anything. An app that moves the page on a timer longer than `quiet` after
// the seed is not seen here; the screen check opens a screen once more when its context is destroyed (destroyed()).

export function watchMoves(page) {
  const t0 = Date.now();
  let last = t0, moves = 0;
  const inFlight = new Set();
  const own = (r) => { try { return r.isNavigationRequest() && r.frame() === page.mainFrame(); } catch { return false; } };
  const onRequest = (r) => { if (!own(r)) return; if (r.redirectedFrom()) inFlight.delete(r.redirectedFrom()); inFlight.add(r); last = Date.now(); };
  const onDone = (r) => { if (inFlight.delete(r)) last = Date.now(); };
  const onNav = (f) => { if (f === page.mainFrame()) { moves++; inFlight.clear(); last = Date.now(); } };
  page.on('request', onRequest); page.on('requestfinished', onDone); page.on('requestfailed', onDone); page.on('framenavigated', onNav);
  return {
    async settle({ quiet, max = 20000 } = {}) {
      const q = () => quiet ?? (moves ? 800 : 300), start = Date.now();
      try {
        while (Date.now() - start < max) {
          if (!inFlight.size && Date.now() - last >= q()) break;
          await new Promise((r) => setTimeout(r, 100));
        }
        const still = inFlight.size > 0;
        await page.waitForLoadState('load', { timeout: Math.max(1000, max - (Date.now() - start)) }).catch(() => {});
        for (let k = 0; k < 3; k++) if (await page.evaluate(() => document.readyState).then(() => true, () => false)) break;
        return { settled_ms: Date.now() - start, moves, ...(still ? { still_moving: true } : {}) };
      } finally {
        page.off('request', onRequest); page.off('requestfinished', onDone); page.off('requestfailed', onDone); page.off('framenavigated', onNav);
      }
    },
  };
}

// The error a call on the page meets when a navigation replaced the document under it. Playwright words it
// "Execution context was destroyed, most likely because of a navigation"; the protocol's own words are the others.
export const destroyed = (e) => /Execution context was destroyed|Cannot find context with specified id|Inspected target navigated or closed/i.test(String((e && e.message) || e));
