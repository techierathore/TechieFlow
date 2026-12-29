#!/usr/bin/env node
// require-green-build.mjs — may this release tag be published? (owner, 29 Dec 2026: "make release refuse a red build")
//
//   node scripts/require-green-build.mjs <tag> [<commit>]
//
// The first job of .github/workflows/release.yml. It finds the commit the tag points at and asks GitHub for the runs of
// the Validate workflow (validate.yml) on exactly that commit. The publish job asks again with the commit it was given:
// GitHub can retry that job alone, days later, and a retry must not live on the first answer. The newest run decides:
//   finished and green      exit 0, and `sha=<commit>` goes to the job's output, so the later jobs take that commit
//                           even if the tag is moved meanwhile
//   still going             it waits: up to TF_BUILD_WAIT_MIN minutes (75), asking every TF_BUILD_POLL_S seconds (30)
//   red, stopped, none      exit 1 with what to do; none is believed only after TF_BUILD_APPEAR_MIN minutes (3)
// Only a run started by a push or by hand counts: a pull request's run tests the merge, not the commit it is listed under.
// GitHub not answering is never a yes: after five failed asks in a row it refuses.
//
// GitHub sets GITHUB_API_URL, GITHUB_REPOSITORY and GITHUB_OUTPUT; the workflow passes GITHUB_TOKEN (read only).
import { appendFileSync } from 'node:fs';

const tag = process.argv[2] || '';
const given = process.argv[3] || '';
const env = process.env;
const api = (env.GITHUB_API_URL || 'https://api.github.com').replace(/\/$/, '');
const repo = env.GITHUB_REPOSITORY || '';
const number = (name, fallback) => {
  const n = Number(env[name] ?? fallback);
  return Number.isFinite(n) && n >= 0 ? n : fallback;
};
const waitMs = number('TF_BUILD_WAIT_MIN', 75) * 60000;
const appearMs = number('TF_BUILD_APPEAR_MIN', 3) * 60000;
const pollMs = number('TF_BUILD_POLL_S', 30) * 1000;
const sleep = (ms) => new Promise((done) => setTimeout(done, ms));

function refuse(why, todo) {
  console.error(`NOT PUBLISHED: ${why}`);
  if (todo) console.error(todo);
  if (env.GITHUB_ACTIONS) console.log(`::error title=Not published::${why}`);
  process.exit(1);
}

if (!tag || !/^[\w.-]+\/[\w.-]+$/.test(repo) || (process.argv.length > 3 && !/^[0-9a-f]{40}$/.test(given))) {
  console.error('usage: GITHUB_REPOSITORY=<owner>/<name> node scripts/require-green-build.mjs <tag> [<commit, 40 characters>]');
  process.exit(2);
}

// An answer that will not change by asking again (no such tag, no permission) comes back at once with its status.
async function ask(path) {
  let last = '';
  for (let attempt = 1; attempt <= 5; attempt += 1) {
    try {
      const headers = { accept: 'application/vnd.github+json', 'user-agent': 'release-build-check' };
      if (env.GITHUB_TOKEN) headers.authorization = `Bearer ${env.GITHUB_TOKEN}`;
      const reply = await fetch(`${api}/repos/${repo}/${path}`, { headers, signal: AbortSignal.timeout(20000) });
      if (reply.ok) return { status: reply.status, body: await reply.json() };
      last = `HTTP ${reply.status}`;
      if ([401, 404, 422].includes(reply.status)) return { status: reply.status, body: null };
    } catch (e) {
      last = e.message;
    }
    if (attempt < 5) await sleep(Math.min(pollMs, 10000));
  }
  return refuse(`GitHub did not say how the build went (${last}, asked five times).`, 'Run this workflow again from the Actions tab.');
}

const byHand = `Open Actions, choose Validate, Run workflow, pick the tag ${tag} and start it. When it is green, choose Publish npm package, Run workflow, and enter ${tag}.`;

// Every run of the commit, all pages: a second attempt of an old run stays at the old run's place in GitHub's list.
async function runsOf(sha) {
  const all = [];
  for (let page = 1; ; page += 1) {
    const reply = await ask(`actions/workflows/validate.yml/runs?head_sha=${sha}&per_page=100&page=${page}`);
    const some = reply.body?.workflow_runs;
    if (!Array.isArray(some)) refuse(`GitHub would not list the Validate runs (HTTP ${reply.status}).`, 'The job needs `actions: read`.');
    all.push(...some);
    if (some.length < 100) return all;
  }
}

const found = given ? { status: 200, body: { sha: given } } : await ask(`commits/tags/${encodeURIComponent(tag)}`);
const sha = found.body?.sha || '';
if (!/^[0-9a-f]{40}$/.test(sha)) refuse(`there is no tag ${tag} to be read (HTTP ${found.status}).`, 'Check the tag on the Releases page.');
console.log(`${tag} is commit ${sha}`);

const started = Date.now();
let said = '';
for (;;) {
  const runs = (await runsOf(sha))
    .filter((r) => r.head_sha === sha && ['push', 'workflow_dispatch'].includes(r.event))
    .sort((a, b) => Date.parse(b.run_started_at || b.created_at) - Date.parse(a.run_started_at || a.created_at));
  const run = runs[0];
  const waited = Date.now() - started;

  if (run && run.status === 'completed') {
    if (run.conclusion !== 'success') refuse(`the build of ${tag} ended "${run.conclusion}", not green: ${run.html_url}`, `Fix it, and publish the fix under the next tag. If the build only broke off: ${byHand}`);
    console.log(`The build is green: ${run.html_url}`);
    if (env.GITHUB_OUTPUT) appendFileSync(env.GITHUB_OUTPUT, `sha=${sha}\n`);
    process.exit(0);
  }
  if (!run && waited >= appearMs) refuse(`the build never ran on ${tag} (${sha.slice(0, 7)}).`, byHand);
  if (waited >= waitMs) refuse(`the build of ${tag} was still going after ${Math.round(waited / 60000)} minutes: ${run?.html_url}`, 'Run this workflow again when it has finished.');

  const now = run ? `The build is still going (${run.status}): ${run.html_url}` : 'No build of this commit is listed yet';
  if (now !== said) console.log(`${now}. Waiting.`);
  said = now;
  await sleep(pollMs);
}
