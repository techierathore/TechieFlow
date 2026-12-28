// tf-close.mjs — close a browser context or browser that may already be gone (AstroLyfe TF-AL-2026-12-22-a).
// A context the browser already disposed throws "Protocol error (Target.disposeBrowserContext)" on close; that
// ended tf-verify-screens.mjs before it wrote screens.json, and every row read NOT-DRIVEN. Closing is tidying:
// a failure is said on stderr and never ends the run. Returns null when closed, else the first line of the error.
export async function closeQuietly(x, what = 'context') {
  if (!x) return null;
  try { await x.close(); return null; } catch (e) {
    const m = String((e && e.message) || e).split('\n')[0].slice(0, 160);
    process.stderr.write(`note: the browser ${what} was already gone when closed (${m}); the results are kept\n`);
    return m;
  }
}
