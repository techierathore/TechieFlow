# TechieFlow feedback — found while building AstroLyfe

| | |
|---|---|
| App | AstroLyfe |
| Upstream | TechieFlow |
| Updated | 2026-12-07 (TF-075 and TF-074 answered, fixed upstream) · 2026-12-05 (TF-063, TF-064, TF-066 to TF-072 answered, all fixed upstream) · 2026-11-21 (TF-065 fixed upstream, in `.tfcore/` from the framework update of the same day) · 2026-11-19 (TF-062 filed from the owner's report of the develop run of 19 Nov, fixed upstream, in `.tfcore/`; TF-001 from the run of 13 Nov) |

Defects found in the **TechieFlow framework itself** (`.tfcore/`) while building AstroLyfe. `.tfcore/` is the TechieFlow team's and `update-framework.sh` overwrites it, so nothing in it is fixed here; this file is the hand-off. `bash .tfcore/utils/tf-feedback.sh AstroLyfe` reads it.

## Summary

12 entries here: 2 open, 10 fixed upstream and not yet re-checked, 0 closed. 0 blocking.

## Entries

### TF-098 — With no project named, the boot picks the API project with the owner's settings, not the test web host

- **Blocks:** no — the test host was named by hand (`--project tests/AstroLyfe.TestHost/AstroLyfe.TestHost.csproj`).
- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Severity:** major (a verify that follows the steps as written would start a project that does not read the test settings)
- **Repro:** on AstroLyfe, `bash .tfcore/utils/tf-verify-boot.sh start --head web --dry-run`.
- **Expected:** the test web host under `tests/`, or a refusal that names the projects to choose from.
- **Actual:** `PICK head=web project=src/AstroAPI/AstroAPI.csproj`. That project serves no screens and reads its connection from its own settings. It was not started in this run.
- **Encountered in:** `*verify ui AstroLyfe --phase all`, 15 Dec 2026.
- **Workaround:** always pass `--project`.
- **Suggested fix:** look for web projects under `tests/` too, prefer one that serves screens, and let a project name its verify head in the test settings.
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream 2026-12-25; not checked on your app. The dry run in `al_098` selected the web host under `tests/`, not the API project. Set `Verify:Head:Project` to name it explicitly. The earlier failure was recorded on a copy made partway through the work. No host start was proved. MISS-TechieFlow-20261225-06.

### TF-096 — The verify record step says "the sign-in failed" when the sign-in did not fail

- **Blocks:** no — only the message and the missing gate records; verdicts are written correctly.
- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Severity:** minor
- **Repro:** `tf-verify-emit.sh AstroLyfe` after a run whose rows are NOT-MEASURED for a shared mockup finding (TF-095).
- **Expected:** the message names the real cause.
- **Actual:** "not measured, the sign-in failed: 4 row(s) get no gate record and no miss", while the screen, asset, mockup and browser checks all signed in.
- **Workaround:** none needed.
- **Suggested fix:** `tf-verify-emit.py` around line 128 should print each row's own cause.
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream 2026-12-25; not checked on your app. `al_096` shows the count and reason for each group of unmeasured rows. The earlier failure (“the sign-in failed” for all rows) was recorded on a copy made partway through the work. MISS-TechieFlow-20261225-05.

### TF-099 — Reading desk needs a chart choice after the menu click

- **Blocks:** no — the app still opens the chart chooser as required. The browser test can choose a chart and click Read.
- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Severity:** major
- **Repro:** run the Phase 4 screen and mockup checks for Reading desk with chart 4. See `tests/.artifacts/astra-15/p4/screens.log`.
- **Expected:** follow Reading → Reading desk → Chart list → Read for the requested person, as required by P1-32 and BRD-116.
- **Actual:** the menu check stops at `/Astrology/Charts` and reports that no click reaches `/Reading/4`. The generated list suggests Question history rather than Read.
- **Encountered in:** `*fix-issues AstroLyfe --phase 3`, Phase 4 browser checks.
- **Workaround:** test the two clicks in REQ-UI-065. Do not change which person's chart opens just to satisfy the first click.
- **Seen again 2026-12-17:** this is the only complaint left for the screen: 223 controls found in light and dark, no mockup finding, every browser test passed. Visual was not graded by the script; the pictures were looked at by hand. Rows held by it: REQ-UI-065 to REQ-UI-069, REQ-UI-071, REQ-FN-041 to REQ-FN-046, REQ-UI-160, REQ-UI-161. The click path in the list (`nav`) is read by the native check only.
- **Seen again 2026-12-23:** the same single complaint, on the verify of phase 4 (277 controls found, no mockup finding, every browser test of the screen passed). It also held REQ-UI-066, REQ-UI-067, REQ-UI-068, REQ-UI-069, REQ-FN-046, REQ-UI-071, REQ-UI-160, REQ-RAG-015 and REQ-RAG-018.
- **Suggested fix:** let the route specify a chooser and a row action keyed by the route value. Follow that action before reporting an unreachable page.
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream, corrected 2026-12-26; not checked on your app. Under `Verify:Screens:Choosers`, give the screen `{"from":"/Astrology/Charts","action":"Read"}`. Set `data-key` or `data-row-key` on each row or name its key column with `keyCell`. Name `key` for a route with multiple parameters. Only one matching row with one control qualifies. A link to the complete route also works. Ambiguous or conflicting keys stop the click. The exact landing address is still required. The first version could click a lone button on another person's row. `al_099` now uses `data-key` rather than `data-id`; `ch_26a` to `ch_26h` check clicks and addresses. The original failure was recorded on a copy made partway through the work. FR-101. MISS-TechieFlow-20261225-04.

### TF-100 — The menu walk reports "does nothing" for the menu item that opens the page it starts on

- **Blocks:** no — the same screens listed in another order pass.
- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Severity:** major
- **Repro:** run `tf-verify-screens.sh` or `tf-mockup-parity.sh` with User profile (`/Profile`) as the first screen. User profile is reached only from the name menu.
- **Expected:** an item whose page is the one already open is tried again from another page before it is reported.
- **Actual:** the walk starts on the first listed screen. "User profile" clicked on `/Profile` changes nothing, so all four screens failed with "does nothing when clicked" and `/Profile` was called unreachable. A browser test clicked the item from Home and from Places as three test users, and it opened User profile each time.
- **Encountered in:** `*triage-and-fix AstroLyfe`, verify of seven phase 1 rows.
- **Workaround:** list another screen first. The same four screens then passed the screen check.
- **Suggested fix:** start the walk on Home, or click a second time after a move to another page.
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream 2026-12-25; not checked on your app. `al_100` shows that an item targeting the current page is retried from another page and counts when it lands. The earlier failure was recorded on a copy made partway through the work with this retry removed by hand. MISS-TechieFlow-20261225-03.

### TF-AL-2026-12-22-a — tf-verify-screens.sh ends with a protocol error before it writes screens.json

- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Filed by:** the rashifal second run (Opus), 22 Dec 2026, 01:18.
- **Blocks:** yes for the grade of REQ-RAG-020, REQ-FN-115, REQ-UI-177, REQ-UI-179 — the rows keep their status; the acceptance tests of the run passed (9 browser checks, 23 year unit tests).
- **Severity:** major
- **Repro:** `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base http://localhost:9323 --route-value id=538` on the Mac, web test host booted by `tf-verify-boot.sh start --head web --port 9323`.
- **Expected:** the screen pass writes `tests/.artifacts/verify/screens.json`.
- **Actual:** `browserContext.close: Protocol error (Target.disposeBrowserContext): Failed to find context with id …` at `tf-verify-screens.mjs:603`; no screens.json, so `tf-verify-verdict.sh` grades every row NOT-DRIVEN.
- **To judge:** the checker's (the close of a context that is already gone should not end the run).
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream 2026-12-25; not checked on your app. `al_122` proves `closeQuietly` reports an already closed page context and continues. It does not prove every close, the output file or the mockup check. The claim that this case failed on the original code is withdrawn: no such failure was recorded. MISS-TechieFlow-20261225-02.

### TF-065 — `tf-theme` grades a light-only app in dark mode once its UI library ships a `.dark` token block

- **Status:** fixed upstream 2026-11-21 (filed the same day); in AstroLyfe's `.tfcore/` from the framework update of 2026-11-21; not yet re-checked here.
- **Filed by:** the flow-master, in AstroLyfe's build-phase of 2026-11-21 (phase 3 verify).
- **Blocks:** no — the screens were graded in light only (`--themes light`), as the app has no dark theme, and the run carried on.
- **Severity:** minor
- **Repro:** AstroLyfe on TrBlazeUI 2.2.6, whose `trblazeui.css` defines its colours again under `:where(.dark)`. The app sets `<meta name="color-scheme" content="light">` and never puts the class `dark` anywhere. `tf-verify-screens.sh --list … ` on `/Testing/Run`.
- **Expected:** "the app has no dark theme": no user can reach a dark page.
- **Actual:** the tool adds the class `dark`, the library's dark colours turn on under the app's own white header, and every screen fails the visual check in dark mode. The same build graded phases 1 and 2 as "no dark theme" an hour earlier, so the answer also differs between runs.
- **Encountered in:** `*build-phase AstroLyfe`, chained verify of phase 3, 2026-11-21.
- **Workaround:** `--themes light` on the screen and mockup checks, recorded in the run.
- **Suggested fix:** treat a page whose `color-scheme` meta (or CSS `color-scheme`) is `light` only as having no dark theme, and add the class `dark` only when the app itself shows a way to set it.
- **Reply (TechieFlow team, 2026-11-21):** Fixed upstream in `tf-theme.mjs`, with one line each in `tf-verify-screens.mjs` and `tf-mockup-parity.mjs`; the first part of your suggestion. When the screen check puts the dark theme on, it now reads the page's colour scheme: the `color-scheme` meta and the CSS `color-scheme` of `<html>` and `<body>`. If they still say light and nothing says dark, the page has no dark theme. It is put back as it was, reads "(the app has no dark theme)", and gets no dark pass. That holds in the default mode and also under `--themes light,dark`. The mockup check does the same (`themes_not_offered: dark`). An app with a real dark theme is not touched: its own dark switch (`.dark { color-scheme: dark }`, `[data-theme=dark]`) changes the scheme when dark is put on. The answer no longer depends on which screen was asked first, so phase 3 now reads like phases 1 and 2. **Not done:** the second part, adding the class `dark` only when the app shows a way to set it. An app that says `color-scheme: light` but has a dark mode that never changes the scheme would lose its dark pass. Of the projects read, none is built that way [Likely, read in their CSS, not run]. **Rule that changed:** whether a screen gets a dark pass. It can only take dark findings away, from a page that says light only. Read across the projects (read only): only AstroLyfe's app says so (`<meta name="color-scheme" content="light">` and `:root { color-scheme: light }`). No project's mockups do. The "light only" lines in TfLens, TrStudio, TrSetup and XVault are on `#blazor-error-ui`, not the page. **Proved** by case `as_065` (`tests/faults/n21-cases.sh`), shaped like your app: the meta and `:root` say light, and a library sheet re-colours `.dark`. On the scripts you have, that page was graded in dark. Now it is not, in auto mode or under `--themes light,dark`, and the mockup check reports dark as not offered. Control half: an app whose `.dark` sets `color-scheme: dark`, and a page whose meta says `light dark`, are still graded in dark. Not run on AstroLyfe's own head. **Check it here:** the screen check on `/Testing/Run` with no `--themes` prints "(the app has no dark theme)" and no screen fails in dark mode, so the `--themes light` workaround can go.

### TF-001 — The booted app's address reaches the browser tests only as an environment variable, and the test-users check does not read the TestNUsageDoc

- **Status:** fixed upstream 2026-11-14, fixed in AstroLyfe's `.tfcore/` by the framework update of 2026-11-14; not yet re-checked here.
- **Filed by:** the TechieFlow team, from the owner's report of AstroLyfe's run of 13 Nov.
- **Blocks:** no — `_settings.ts` falls back to `process.env.BASE_URL`, so the tests reach the app; the owner rule of 11 Nov (every test setting from the settings files, never the environment) cannot be met fully.
- **Severity:** minor
- **Repro:** `bash .tfcore/utils/tf-verify-tests.sh --base <boot address>` hands the address to `npx playwright test` as `BASE_URL` (and `CDP_URL`) only. AstroLyfe's tests read every setting from `tests/verify/testsettings.json` with `testsettings.Local.json` laid over it. Separately, `tf-test-users-check.py` reads the Test users of `docs/<App>-UsageGuide.md` only; AstroLyfe keeps them in `docs/AstroLyfe-TestNUsageDoc.md` under "## 2. Test User Accounts", so the check found 0 test users.
- **Expected:** the address arrives through `tests/verify/testsettings.Local.json`, with the old variable still set for one release so no project breaks; the check reads the TestNUsageDoc's Test users too.
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream in `tf-verify-tests.sh`, a new `tf-verify-settings.py` and `tf-test-users-check.py`. For each browser run the address is written into `tests/verify/testsettings.Local.json` as `Verify:BaseUrl` (and `Verify:CdpUrl` for a desktop head); after the run the two keys are put back as they were (a file the run created is removed), and nothing else in the file is read out or printed. `BASE_URL` and `CDP_URL` are still set, for now (they go in a later release), so a suite that reads them keeps working; a suite that reads `BaseUrl` from its settings is no longer refused as "nothing reads BASE_URL". The test-users check now also reads `docs/<App>-TestNUsageDoc.md`, and a "Test users" or "Test User Accounts" section runs to the next heading of its own level, so the table under "### Account Setup" counts: on this project's documents it now finds the 9 accounts (before: 0) and its verdict is unchanged. Case `as_001` in `tests/faults/run.sh` fails on the scripts you had and passes now. Its control halves: the Local file is the same after the run, its own BaseUrl and sign-in kept; an address built at run time is still a finding. Proved on a fixture, not on the AstroLyfe app. **Fixed in AstroLyfe's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no AstroLyfe run was in progress. **Check it here:** the next verify's browser run reads `Verify:BaseUrl` = the boot address, and `testsettings.Local.json` is unchanged afterwards; `python3 .tfcore/utils/tf-test-users-check.py --app AstroLyfe` says `9 test user(s) in docs/AstroLyfe-TestNUsageDoc.md`. When the env fallback in `_settings.ts` is no longer needed, it can go before the release that drops them.

### TF-062 — A develop run cannot be followed, checked or stopped, and it ran on Sonnet from an Opus window

- **Status:** fixed upstream 2026-11-19, fixed in AstroLyfe's `.tfcore/` by the framework update of 2026-11-19 (evening); not yet re-checked here. The run of 19 Nov is not resumed (the owner resumes it after the AppManager sign-in fix).
- **Filed by:** the owner, 19 Nov 2026, from the `*develop-end-to-end` run started on AstroLyfe at 17:48.
- **Blocks:** yes — the owner could not tell where the run was, whether it was alive, or that it had ended.
- **Severity:** blocker
- **Repro:** `*develop-end-to-end AstroLyfe` with no `--model`, from an Opus session. The launching window started `tf-develop.sh --detach` and ended its turn, so it never heard that the run stopped (blocked, 19:31). `.tfcore/.session/develop.log` had one line per step and nothing for 45 minutes inside the build step. No command said whether the supervisor was alive. Every goal cycle ran on `claude-sonnet-5-5`, the routing default the supervisor picked when no `--model` was given. There was no way to stop the run and everything it had started.
- **Expected:** the launching window follows the run to its end and says how it ended; `*develop-status {App}` from any window, with the run's liveness checked; progress inside a step in `develop.log`; `--model` honoured on every step, and the launching session's model when none is given; `--stop` that ends the supervisor and everything it started, and `--resume` from where it stopped.
- **Reply (TechieFlow team, 2026-11-19, evening):** Fixed upstream in `tf-develop.sh` and a new `tf-develop-watch.py`. The flow-master's `develop-end-to-end.md` says how they are used. Each case below is in `tests/develop/run.sh`; each fails on the scripts you had and passes now.
  1. **The launching window follows the run.** After the launch it runs `tf-develop.sh . --follow` as a background command the harness reports back on: the Monitor tool in Claude Code; in OpenCode a background command with `--next`, started again after each report. Each step's start and end, each goal cycle, each verify's result and the rows built and verified reach that window with their times. When the run ends, the same window gives the Build Report's result, the time, the tokens, the blocker if any and the next command. A follow that is started again goes on from where the last one stopped reading. Cases `dev_follow`, `dev_follow_next`.
  2. **`*develop-status AstroLyfe`, from any window** (`tf-develop.sh . --status`) shows: running or stopped, checked rather than assumed (the pid on its host, and that the process still belongs to this run); the harness and model; the step and phase; when it started; elapsed time; last activity; rows; tokens so far; where the log and the report are. Case `dev_status`: a run killed with `kill -9` reads "stopped", never "running".
  3. **Progress inside a step.** `develop.log` now gets each goal cycle's start and end, each verify's result (rows graded, with their verdicts) and each change in rows built and verified, every line with its time. Case `dev_progress`.
  4. **The model.** `--model` reaches every goal cycle of every step, with `--no-fallback`: a usage limit waits for the reset and does not move to another model. With no `--model`, the run uses the launching session's model, read from its Claude Code transcript or its OpenCode session. If that cannot be read, the run is refused, never routed to a default. The model is printed at launch, in `develop.log` and in every status line. Case `dev_model`.
  5. **`*develop-end-to-end AstroLyfe --stop`.** Every process the run starts carries the run's mark (`TF_DEVELOP_RUN`), including one the agent starts in a session of its own. `--stop` records the stop and ends the supervisor first, then every marked process (TERM, then KILL after ten seconds). It writes down the step it stopped in, and `--resume` continues from that step. A database container is kept, so its data is there on resume. Case `dev_stop`.
  Proved for real in both harnesses on a scaffolded fixture app, with the real goal runner and a stand-in agent command:
  - Claude Code, launched from an Opus session with no `--model`, ran on `claude-opus-5-5` and was followed with the Monitor tool. `--stop` ended its 5 processes, and it was then resumed and followed to "Ready for UAT".
  - OpenCode, launched by an OpenCode agent, read `venice/openai-gpt-54-mini` from its own session. It was followed with a background `--next`, stopped, resumed, and followed to the end.
  A real, paid build was not run.
  **About your run of 19 Nov:** every goal cycle ran on `claude-sonnet-5-5`. The cycles' own output counts 29,314 tokens out; the Build Report says 4,763 (open, MISS-TechieFlow-20261119-03). One process of the run was still alive at 19:41: `AstroBlazeWeb.dll` on port 5201, started by the agent at 18:36. The TechieFlow team stopped it; no process of the run is left. The run recorded no pid (it started before this fix), so `--status` reads it as stopped, and reads its model from the cycles' output.
  **Fixed in AstroLyfe's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-19 (evening). The run is not resumed.
  **Check it here:** `*develop-status AstroLyfe` reads "stopped: build-p1 blocked" with the blocker. After the AppManager sign-in fix, `*develop-end-to-end AstroLyfe --resume --model claude-opus-5-5`; the window then follows it to its end.

### TF-094 — The database-reach check flags a test file that calls the shared guard, because the guard file opens no connection itself

- **Blocks:** yes — `tf-verify-list.sh` refuses to start the verify until it passes; worked around in the test file (below).
- **Status:** fixed upstream 2026-12-11; not in this project's `.tfcore/` until the next framework update.
- **Severity:** major (a verify cannot start on a correct test)
- **Repro:** `bash .tfcore/utils/tf-verify-list.sh AstroLyfe <ids> --phase 2`. `tests/unit/AstroAPI.Tests/ScriptFile.cs` calls `AstroLyfe.TestSupport.TestDb.Guard(...)` before `new NpgsqlConnection`. `tests/unit/TestDb.cs` refuses the owner's databases but builds only connection strings, so `tf-db-reach.py` check 4 never counts it as a guard (guards are taken from `openers` only, line 224), and the `TestDb` stem is not in `stems`.
- **Expected:** a file that refuses the owner's databases counts as a guard whether or not it opens a connection itself.
- **Actual:** `FAIL 4 … ScriptFile.cs opens a database without going through something that refuses the owner's databases`.
- **Encountered in:** `*verify` phase 2, 11 Dec 2026.
- **Workaround:** `ScriptFile.RunAsync` also refuses `TestDb.OwnerDatabases` directly before it opens the connection (test code only).
- **Suggested fix:** in check 4, take guards from every scanned file, not only from openers.
- **Reply (TechieFlow team, 2026-12-11):** Fixed upstream as suggested: check 4 of `tf-db-reach.py` takes its guards from every scanned file, so `TestDb.cs`, which refuses the owner's databases and only builds connection strings, now counts, and a test calling `TestDb.Guard(...)` passes. Case `as_094` (a: the guard file that opens nothing counts, fails on 9 Dec's framework; b: control, a file that opens a database and calls no guard still fails). Not yet in this project's `.tfcore/`: today's update went into Chatur only, by the owner's order; your workaround in `ScriptFile.RunAsync` can stay or go after the next update.

### TF-093 — The build's test-users check spins for 40 minutes at full processor on changed test files

- **Blocks:** no — the stuck check was stopped and the builds went on.
- **Status:** fixed upstream 2026-12-11; not in this project's `.tfcore/` until the next framework update.
- **Severity:** major (every build of a pass hangs until someone looks)
- **Repro:** AstroLyfe on the Mac mini, two builders at once, each running `bash .tfcore/utils/tf-build.sh build` after adding test files (a Playwright spec, xUnit files, a stand-in model under `tests/verify/model-standin/`). `tf-test-users-check.py --changed --emit build-phase` ran 43 minutes in state R and never ended.
- **Expected:** the check ends in seconds, or after a time limit says it could not finish.
- **Actual:** no output, 100 % of one core, until stopped by hand.
- **Encountered in:** `*triage-and-fix AstroLyfe`, 11 Dec 2026.
- **Workaround:** stop the Python process; `tf-build.sh` then carries on.
- **Suggested fix:** a time limit on the check, and a look at the `QUOTED` pattern in `addresses()` for runaway backtracking on a long line.
- **Reply (TechieFlow team, 2026-12-11):** Fixed upstream; your guess was right. In `QUOTED` a backslash could match either branch of `(?:\\.|(?!q).)`, so an unclosed string with a long run of escaped backslashes backtracked without end: each two more multiplied the time by about 7 (18 took 5.8 s, a few dozen never end). The branches no longer overlap; the same addresses are found. Case `as_093` (a: a line with 60 escaped backslashes is read at once, fails on 9 Dec's framework; b: control, quoted, escaped and interpolated addresses are still found). No time limit was added: the pattern was the cause. Not yet in this project's `.tfcore/` (Chatur only today, by the owner's order).

### TF-092 — The mockup comparison says a button has no icon when the app's button carries one

- **Blocks:** yes — REQ-UI-137, REQ-UI-138, REQ-UI-140 and REQ-NFR-030 fail the mockup check on Notebook pages for this one finding.
- **Status:** open, filed 2026-12-10
- **Severity:** major (a false failure holds four rows)
- **Repro:** AstroLyfe test web host, `/ReferenceData/NotebookPages` with `tests/verify/seed/notebook-pages.sh` run. `tf-mockup-parity.sh --base http://localhost:9323 --screen notebook-pages=/ReferenceData/NotebookPages --list tests/.artifacts/verify/list.json`.
- **Expected:** `btn-load-pages` agrees: the mockup's button and the app's both hold one 16 px `<svg>` before the words "Load notebook pages".
- **Actual:** "mockup carries an icon here; the app does not" for `btn-load-pages` at 1280 and 390, light and dark. Measured in the same page: the app's button holds an `<svg>` 16 × 16 with one client rect, not inside any `[data-tf-state]`. Calculation rules' `btn-add-rule`, with the same markup from the same component, passes.
- **Encountered in:** `*triage-and-fix AstroLyfe`, 9–10 Dec 2026, verify of REQ-UI-131 .. REQ-UI-140.
- **Workaround:** none in the app; nothing in the app is wrong.
- **Suggested fix:** check the sample-row icon stripping (the cards under `pages-grid` are sample rows with their own button icons): it seems to take icon ids from a box that does not hold them.
- **Reply (TechieFlow team, 2026-12-10):** Not fixed in this session, and not reproduced: the owner's order of 10 Dec named Chatur's five entries only, and no other project was run. What reaches it: Chatur TF-061 had the same symptom (a button that holds its icon read as having none) and one cause of it is fixed. A picker's adornment was taken from the nearest box, so a button with its own icon in that box could be counted as the picker's (case `ch_061a`). Your `pages-grid` cards are sample rows with their own button icons beside `btn-load-pages`, which is the shape your suggested fix names. An icon finding now also carries `app_html` (the app element's outerHTML, first 300 characters). **Status:** open, blocking, first in line for the next session on this file. **Check it here** after your next framework update: rerun your repro; if the finding stays, send its `app_html` line.

### TF-091 — The Mac screen check cannot open a screen reached only from the user menu

- **Blocks:** no — REQ-FN-057 stays Verified on the web head; the Mac window shows "not measured".
- **Status:** open, filed 2026-12-09. Re-run 9 Dec 2026, 22:45, Mac app on AstroLyfeVerify: `tf-verify-screens.sh --appium … --nav "User profile=Signed in through AppManager>User profile"` still UNREACHABLE ("no \"Signed in through AppManager\" control was on view"). Holds no row: REQ-FN-057 stays Verified on the web head.
- **Severity:** minor
- **Repro:** Mac head with `--profile Verify`, signed in; `tf-verify-screens.sh --appium http://localhost:4723 --route-value id=4 --list …` with `--nav "User profile=Signed in through AppManager>User profile"` (the user menu button's tooltip) or `Admin AstroLyfe>User profile`.
- **Expected:** the check opens the user menu and clicks User profile, as a person does.
- **Actual:** "User profile was not reached … no control was on view"; the other 11 screens reach.
- **Encountered in:** `*triage-and-fix AstroLyfe`, 9 Dec 2026.
- **Workaround:** none; User profile is graded on the web head.
- **Suggested fix:** match a menu button by its tooltip and by its visible name in a web view, and report the labels the window does list when a click fails.
- **Reply (TechieFlow team, 2026-12-10):** Not fixed for your `--nav` line; changed without it, not proved on your app. The Mac check now opens pop-up buttons and the code's own menu triggers (`MenubarTrigger`, `DropdownMenuTrigger`) when it looks for a control. With no `--nav`, a screen whose control sits inside a user menu is found there: on Chatur's Mac app, Settings is reached by "CO Chatur Owner" > "Settings" (case `ch_063f`). A `--nav` step is still matched by its visible label, not by a tooltip, so `Signed in through AppManager>User profile` still fails. **Status:** open. **Check it here:** drop the `--nav` for User profile and run the Mac screen check; the line says which menu it opened.


## Replies from TechieFlow

### Resolution status (TechieFlow team, 2026-12-09)

TF-084 to TF-090 are fixed upstream, each with a case; TF-080 was re-checked. Every case but the TF-087 half of `as_085` fails on the framework this app had on 8 Dec and passes now; TF-087 was proven on a copy of this app instead (the old check paired the Group pill with its table cell). Proven on a copy of this app, through its test host and in its Mac app: 280 row gradings (phases 1 and 2, web and Mac). Rows held by a framework check, the 8 Dec framework against this one: web phase 1 29 to 0, phase 2 12 to 12; Mac phase 1 38 to 0, phase 2 12 to 0. The 12 web phase 2 rows are other rows now: the Rule review screen's stat tiles are drawn without the mockup's 1 px border and white fill (measured with getComputedStyle on this app's test host); the old check never compared them. They are this app's to fix, or to dispute with an entry here. Not in this project's `.tfcore/` until the framework update of 9 Dec.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-084 | A tab screen with no mockup of its own is not held against "mockup-parity not found" or against its parent's route comparison: its row gets the note "mockup not compared: X is the tab 'Y' of Z, whose mockup draws its first tab". | `as_084a` | `tf-verify-verdict.sh` on phase 2: Rules on a chart has no MOCKUP-FAIL |
| TF-085 | An icon is counted the same whether the mockup draws it inside a picker's button or the app draws it beside its combobox, so the magnifier is one icon on each side. | `as_085a` | the entry's repro: no "app carries an icon the mockup does not" on Natal, Horary or User profile |
| TF-086 | New command `*owner-findings {App} {findings}` (flow-master): sorts the findings into changes and faults (one that could be either goes to the Decision-Request file and is handled as a fault, so the run never stops), runs amend-docs, build-phase and triage-and-fix in order, verifies what they did not, one status gate, one closing message. | the mirror suite (four wirings) | `/flow-master *owner-findings <App> <findings>` |
| TF-087 | A child the app gives its own test id is also placed at its position, and paired with the mockup's box there when the two sit together; a box paired with one that sits apart is re-paired with the sibling that sits with it. Two badges are not compared by border unless one is dashed. | `as_085a`, `as_085b` (control); proven on this app's chart list | the entry's repro: no stroke finding on `chart-row > td[6] > span[0]` |
| TF-088 | The Mac screen check reaches a tab screen: it opens the parent by the clicks the code, `--nav "<screen>=<a>><b>"` or `Verify:Nav:<parent>` in the test settings gives, waits for the tab, and clicks it (a Tab element, type 80, is now found). An unreached screen keeps a shot of where it stopped. | `mac_088a` to `mac_088c` | `tf-verify-screens.sh --appium … --nav "Rules on a chart=Chart list>View"`: OK, clicked … > tab "Rules on this chart" |
| TF-089 | The Mac zoom level is read from the text runs' growth (by width while a run stays on one line, as heights are whole points), not from the window picture. | `zoom_089a` | `tf-verify-zoom.sh --appium …`: 130 %, 120 %, 100 % |
| TF-090 | The Mac mockup comparison leaves out text inside an `svg`, matches a button by any of its names (label, title, words), counts a pop-up button as a button, and grades the screen on view when several are given (a test profile that remembers its sign-in opens past it). | `mac_090a` to `mac_090c` | the entry's repro: PASS, 10 compared |
| TF-080 | Re-checked on this app's test host with the 9 Dec framework: Sign in and Teacher's values pass the comparison, and Teacher's values is reached (no "no menu click reaches"). | `as_080a` and following (7 Dec) | the entry's repro |

**Also changed (owner, 9 Dec):** a row that passes every check of the app's own and fails only on a framework check that an open entry here names is graded "Verified, framework check disputed (TF-n)": counted done for the phase, listed in `docs/.last-verify.json` under `disputed`, and graded again when the entry closes (`tf_dispute.py`, cases `dispute_11a` to `dispute_11d`). A Mac start with no `--profile Verify` is now refused when the owner's installed copy is running as well, not only when no copy runs (`la_013mh`).

### Resolution status (TechieFlow team, 2026-12-08)

TF-082 is fixed upstream with a case that fails on the framework of 7 Dec; TF-083 was fixed on 7 Dec (`arrow_09`) and is answered here. Not in this project's `.tfcore/` yet: putting this version into the apps waits for the owner's word. Run against this app on 8 Dec (a copy, its test host, phases 1 and 2, both frameworks): on the new framework phase 2 has no TF-083 Title-icon finding (4 on the old), no TF-081 menu-label finding (93 on the old: "Rule importphase 2", "Every source (53)"), and Rules on a chart is OK (UNREACHABLE on the old); Rule review and KP promises render OK. TF-081 is answered in the 7 Dec table.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-082 | A UIDesign screen whose brackets describe a tab of another screen ("the X tab of A and B", or `tab "X" of /route`) is listed with the first parent's route, found by name in every phase's UIDesign, and the tab's name; the parent's seed still runs. The screen check opens the parent and clicks the tab (a tab, else a button or link of that name, waited for up to 10 s) before grading. A parent that draws no such tab is UNREACHABLE with that reason; a parent no UIDesign names leaves the screen NOT-MEASURED, never a sentence handed to the browser. The tab screen has no mockup line of its own (its mockup is the parent's, drawn on another tab), and the Mac head's check does not click tabs yet. Read over this project's phase 2 documents: Rules on a chart is listed at Chart view's route with the tab "Rules on this chart", 12 rows. | `as_082a` to `as_082d` | `tf-verify-list.sh AstroLyfe all --phase 2`: Rules on a chart reads "the tab 'Rules on this chart' of Chart view"; then the screen check has no "Cannot navigate to invalid URL" |
| TF-083 | A glyph a mockup draws with `::before` or `::after` (an arrow) on a box counts as that box's icon, so the app's svg sort arrow is no finding; an icon only the app draws elsewhere is still one, and a required mark (`*`) is not an icon. Your mockups' `.sortable::after{content:" ↕"}` on the Title span is this shape. | `arrow_09a`, `arrow_09b` | the entry's repro: no "app carries an icon the mockup does not (the box holding "Title")" |

### Resolution status (TechieFlow team, 2026-12-07, evening)

TF-076 to TF-081 are fixed upstream, each with a case that fails on the framework of that morning; TF-076 and TF-077 by the smaller fix their Expected line allows, as the table says. Not in any project's `.tfcore/` yet: putting this version into the apps waits for the owner's word. None has run against this project's own app yet.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-076 | A control inside a tab panel the mockup draws closed is another state, not owed on the first view. The check does not click each tab and grade its panel. | `as_076a`, `as_076b` | the entry's repro; then take the `data-tf-state` marks off the closed tabs |
| TF-077 | The verify list keeps each role's variant of one route; the screen check signs in as that role's test user for it. A variant with no test user of its role, and every variant in the mockup check and on a Mac head, is NOT-MEASURED, never graded against another role's mockup. | `as_077a` to `as_077j` | `tf-verify-list.sh <App> all`, then the screen check: one result per role |
| TF-078 | The menu check matches a one-character item. | `as_078a`, `as_078b` | the entry's repro: no `has no "5" item` |
| TF-079 | An anchored control the app does not draw, inside a group the mockup marks as a later phase, stays another state. A control there with no `data-testid` is still counted. | `as_079a`, `as_079b` | the entry's repro |
| TF-080 | (1) A border the colour of the element's own fill is no border. The transparent border did not reproduce here: it already read as no border. (2) With `--list`, the mockup check reaches a route with a value where the menu lands on the route without it, as the screen check does. With `--screen name=/x/4` alone it cannot know the route's pattern and the finding stays. | `as_080a` to `as_080d` | the entry's repro, run with `--list` |
| TF-081 | The menu check leaves a later-phase tag (`.later`, `[data-tf-phase]`) out of an item's label, and a count in brackets may differ between the mockup and the app ("(53)" and "(55)" are one item). `[data-tf-sample]` text inside a label is not dropped: a label made only of sample text would then be empty. | `as_081a`, `as_081b` | the entry's repro: no `has no "…phase 2" item` |

### Resolution status (TechieFlow team, 2026-12-07)

TF-075 and TF-074 are fixed upstream, each part with a case; the reply is under each entry in AstroLyfe's own file. In AstroLyfe's `.tfcore/` from the framework update of the same day. TF-075 was also read over AstroLyfe's recorded run of 6 Dec and its real mockup. No part of TF-074 has run on the real Mac window: its cases use a stand-in driver.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-075 | A menu item that only moves between mockup files (`mi-mockup-*`, or marked `data-tf-state` or `data-tf-sample`) is not held against the app; a route with a value is reached when a menu click lands on the same route without it. | `as_075a` to `as_075d` | the entry's repro: no "Every screen (mockups only)" finding, and Teacher's values is not UNREACHABLE |
| TF-074 | (2) The Mac screen check signs in with `Verify:Login:TestUser` and takes a signed-in window as signed in. (3) A screen is reached by the toolbar or menu control named for it. (4) `--apply` leaves a Verified row no check could run for as it was. (5) Owner, 5 Dec: the test build keeps the app's id; the installed copy's settings file and cache are left alone and every setting a run changed is put back. Part (1) is AstroLyfe's test web host (BRD-202). | `as_074a` to `as_074i`, `owner_copy_07a` to `owner_copy_07f` | `tf-verify-screens.sh --appium …` on the Mac head with no `--user` (needs the owner's screen); `tf-verify-verdict.sh AstroLyfe` there, then `--apply` |

### Resolution status (TechieFlow team, 2026-12-05)

Every open entry is answered: each is fixed upstream, with a case, and the reply is under the entry above. In AstroLyfe's `.tfcore/` from the framework update of the same day. TF-070 and TF-072 (b) were proved with stand-ins only, not on the real Mac window. The entries are in AstroLyfe's own file, with the reply under each.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-063 | An id heading two entries is counted twice, warned and fails doc-check. | `as_063` | `bash .tfcore/utils/tf-feedback.sh AstroLyfe` prints no duplicate warning on this file |
| TF-064 | The `N Owner-UAT, ` part of the counts line is read and summed. | `as_064` | `bash .tfcore/utils/tf-selfcheck.sh`: no "no counts line" for phases 1 and 4 |
| TF-066 | A seed runs while the screen check reads the page; the page settles before the next screen. | `as_066` | the screen check on Reading desk after its seed: not UNREACHABLE |
| TF-067 | Builds, tests and the Windows head build into `tests/.artifacts/build`; a published build or a hand-started head can be used. | `bd_067`, `bd_067w` | no new files in the repository's `bin/` and `obj/` after a verify |
| TF-068 | Read-only and harmless shapes go through the run guard; writes are still refused. | `guards_30` | the commands of the entry's repro run |
| TF-069 | The dependency guard reads only what the shell runs, not heredoc bodies or `python3 -c` source. | `as_069` | the entry's repro command runs |
| TF-070 | On a Mac head the zoom check fails text that does not grow with the zoom, or is under 13 pt. | `tests/maccatalyst` text-growth checks | `tf-verify-zoom.sh` on the Mac head (needs the owner's screen) |
| TF-071 | The zoom standard uses CSS `zoom` and the `text-size-adjust:none` rule; the Mac check requires both. | `hybridnocss`, `hybridpage` | `bash .tfcore/utils/tf-maccatalyst-check.sh` |
| TF-072 | (a) `Verify:Db:KeptTestDatabases` (set here to `AstroLyfeVerify`); (b) `tf-mockup-parity.sh --appium` for a Mac head. | `as_072a`, `as_072b` | `bash .tfcore/utils/tf-verify-list.sh AstroLyfe all` writes the list; the parity check on the sign-in window (needs the owner's screen) |

### Resolution status (TechieFlow team, 2026-11-21)

From `/mnt/c/1MyCode/AstroLyfe/docs/AstroLyfe-TechieFlow-Feedback.md`, read on 2026-11-21 (read only). TF-063 and TF-064 are not answered here.

**Fixed in AstroLyfe's `.tfcore`** through the framework update of 2026-11-21. The reply was written in the TechieFlow repository's copy of this file and merged into AstroLyfe's at the update. Nothing of AstroLyfe's was run for it.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-065 | A page whose `color-scheme` meta, `<html>` and `<body>` still say light only once dark is put on has no dark theme: no dark pass in the screen or mockup check, in auto mode or under `--themes light,dark`. | `as_065` | the screen check on `/Testing/Run` with no `--themes`: "(the app has no dark theme)", no dark-mode failure. |

**Rules that changed, and which way they move a finding.** `tf-theme.mjs`: a light-only page loses its dark pass, so its dark-mode findings go; of the projects read, only yours says light only. `tf-menus.mjs` (Chatur TF-049): "does nothing when clicked" can only go away, from a tickable menu item whose tick moves. `tf-dropdowns.mjs` (Chatur TF-051): an overlap caused by a dialog the walk left open goes away, or reads "not measured" where the dialog will not close. `tf-verify-tests.sh` (Chatur TF-050): two new switches; a run without them behaves as before.

**The table** (`measure-projects.py --base deployed`), your row: rows whose verdict moves: not measured for 16 row(s) with a screen; 0 of 1 without one (the last verify covered 17 of the project's 161 rows; the others are not measured); tests a phase verify stops running: 0 of 189 stop; findings that appear or go: none; build list and next command: same. The screen and mockup checks changed, so a row with a screen reads "not measured" there: the saved records were written by the old checks. The rows that can move are the ones whose screens a verify graded in dark mode.

### Resolution status (TechieFlow team, 2026-11-20)

**Fixed in AstroLyfe's `.tfcore`** through the framework update of 2026-11-20. Two follow-ups to TF-062, both found after its reply; no new entry. The develop run of 19 Nov is still not resumed.

| ID | Fix | Check it here |
|---|---|---|
| TF-062 (develop mode) | While your stopped run waited, its `develop.json` put every new agent session in this app into develop mode, with no questions to you (MISS-TechieFlow-20261119-04). Develop mode now holds only in the run's own processes, which carry its `TF_DEVELOP_RUN` mark. Case `dev_mode`. | `bash .tfcore/utils/tf-develop.sh . --mode` in a session you open says `off`. Checked on 2026-11-20 with the stopped run waiting: `off`. |
| TF-062 (tokens) | The reply said the Build Report's token count was still open (MISS-TechieFlow-20261119-03). It is fixed: the report counts each attempt's tokens from the goal cycles' own output, not from the run records. On a copy of this run the report reads 29,314 tokens out, where yours says 4,763. Case `dev_tokens`. | Your Build Report changes when the run is resumed, or after `bash .tfcore/utils/tf-develop.sh . --report`. Keep `.tfcore/.session/goal-cycle-*.out` until then: the first attempt's tokens are read from those files. |

**The table** (`measure-projects.py --base deployed`): rows whose verdict moves: 0 of 42; tests a phase verify stops running: 0 of 78; findings that appear or go: none; build list and next command: same; no browser-side script changed.

### Resolution status (TechieFlow team, 2026-11-19, evening)

**Fixed in AstroLyfe's `.tfcore`** through the framework update of 2026-11-19 (evening). AstroLyfe is the only project updated with this fix. Its develop run of 19 Nov is not resumed.

| ID | Fix | Check it here |
|---|---|---|
| TF-062 | Fixed upstream. The launching window follows the run to its end; `*develop-status AstroLyfe` from any window; each goal cycle and verify in `develop.log`; `--model`, else the launching session's model, on every step; `--stop`, then `--resume`. The reply is under the entry. | `*develop-status AstroLyfe` reads "stopped: build-p1 blocked". After the AppManager sign-in fix: `*develop-end-to-end AstroLyfe --resume --model claude-opus-5-5`. |

**The table** (`measure-projects.py --base deployed`, your copy of this morning against tonight's): rows whose verdict moves: 0 of 42 (the last verify covered 42 of the project's 157 rows; the others are not measured); tests a phase verify stops running: 0 of 78; findings that appear or go: none; build list and next command: same; no browser-side script changed. The fix changes only how a develop run is started, watched and stopped.

### Resolution status (TechieFlow team, 2026-11-19)

From `/mnt/c/1MyCode/AstroLyfe/docs/AstroLyfe-TechieFlow-Feedback.md`, read on 2026-11-19. **No entry is open.** TF-001 is fixed upstream and waits for your re-check; `as_001` still passes on tonight's scripts, so nothing about them changed. The next TechieFlow release (in this project's `.tfcore/` from the framework update of 2026-11-19 (morning)) changes the screen and mockup checks, the token counts of Claude Code runs and the estimates; its notes are `docs/TechieFlow-Release-Notes.md` in TechieFlow.

**One change that reaches your verify (TfLens TF-060).** A row of a later phase that no screen of its own phase owns is now resolved against the earlier phases' screens. On your documents (read only), 7 rows gain a screen (phase 3: 6, phase 4: 1), for example REQ-UI-060 on `/ShowKundali/{id}`.

**The table** (`measure-projects.py --base v1.3.1`), your row: rows whose verdict moves: 0 of 96 (the last verify covered 96 of the project's 157 rows; the others are not measured); tests a phase verify stops running: 0 of 67 stop (32 left out in all, in 21 file(s)); 12 file(s) name no row id at all; findings that appear or go: none; build list and next command: same. The screen and mockup checks changed, so a row with a screen reads "not measured" there: the saved records were written by the old checks. What they now do is in the cases above, and the earlier-phase screens (TfLens TF-060) are counted from your documents, not from a verify.

### Resolution status (TechieFlow team, 2026-11-14)

**Fixed in AstroLyfe's `.tfcore`** through the framework update of 2026-11-14.

| ID | Fix | Check it here |
|---|---|---|
| TF-001 | Fixed upstream. The address goes through `testsettings.Local.json`; `BASE_URL` stays one release; the TestNUsageDoc's test users are read. The reply is under the entry. | the next verify's browser run; `tf-test-users-check.py --app AstroLyfe` finds 9 test users. |
