# TechieFlow feedback — found while building Chatur

| | |
|---|---|
| App | Chatur |
| Upstream | TechieFlow |
| Updated | 2026-11-28 (TF-052 and TF-053 (1) fixed upstream, TF-053 (2) named but not re-created, in this project's `.tfcore/` from the framework update of 2026-11-29) · 2026-11-21 (TF-049, TF-050 and TF-051 fixed upstream, in `.tfcore/` from the framework update of the same day) · 2026-11-20 (TF-049 and TF-050 filed) · 2026-11-14 (TF-026 and TF-028 re-checked and closed; TF-027 reopened for the Board; TF-029 to TF-031 filed) · 2026-11-10, later (TF-023, TF-024 and TF-025 fixed upstream, in `.tfcore/` from the framework update of the same day) · 2026-11-10 (TF-023 to TF-025 filed; TF-022 re-checked and closed) · 2026-11-10 (five stale `Status: open` lines corrected: TF-008, TF-009, TF-018, TF-019, TF-021; no new fix) · 2026-11-05 (TF-022 fixed upstream, ships in TechieFlow v1.3.0) |

## Summary

49 entries: 2 open and not blocking (TF-053 part (2), TF-054), 19 fixed upstream and not yet re-checked here (TF-008, TF-010, TF-013 to TF-019, TF-021, TF-024, TF-025, TF-037 to TF-039, TF-046 to TF-048, and TF-052 on 2026-11-28 in this project's `.tfcore/` from the framework update of 2026-11-29), 28 closed.

Nothing is blocked. TF-052 (21 Nov 2026): late in a long verify the menu walk reads three chat-panel menus as "opens nothing"; they open by hand. TF-053 (23 Nov 2026): the walk clicks a trigger hidden at 390 px, and the mockup check counts icons of sample rows it dropped; REQ-FN-313 waits on the second. TF-054 (27 Nov 2026): TfLens has no gate value for a person's own right-or-wrong mark; Chatur writes `owner-mark`.

## Entries

### TF-001 — A control marked as another screen state is still counted against the box around it

> ✅ **Closed 2026-10-02** — re-checked here: Ran tf-mockup-parity.sh on prerequisites=/prerequisites (no newer release, web head, 2026-10-02 14:5x): the 'icon on this-chatur > div[1]' finding is gone at 1280 and 390, and the Workbench 'icon on editor' finding is gone too. A side effect is filed as TF-005.

- **Severity:** major
- **Blocks:** yes — REQ-FN-011, 013, REQ-UI-017, 018 (Prerequisites) and the 34 Workbench rows cannot reach Verified
- **Repro:** `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen prerequisites=/prerequisites` against an app with no newer release
- **Expected:** the download icon inside the banner row marked `data-tf-state="newer-build"` is left out, as the tool's own help says
- **Actual:** the icon is reported on the parent box: `icon on this-chatur > div[1]: mockup carries an icon here; the app does not`. The same happens for `editor` on the Workbench, whose note is marked `data-tf-state="change-proposed"`
- **Encountered in:** `*build-phase Chatur`, chained verify, 2026-10-02
- **Workaround:** none; rows left Implemented with a `⚠ parity-state:` Remark
- **Suggested fix:** when counting icons for a box, skip every descendant inside an element carrying `data-tf-state`

### TF-002 — The mockup comparison grades an empty first view against a mockup full of sample data

> ✅ **Closed 2026-10-03** — re-checked here: 2026-10-03: tf-verify-list found tests/verify/seed/repository.sh and tf-verify-screens ran it before /repository (render OK, 136 anchors). Parity listed the mockup's data-tf-sample rows the app has no data for (commit-row-6, process-branch-row-3) under coverage.not_measured instead of as missing.

- **Severity:** major
- **Blocks:** yes — REQ-UI-042, 043, 044, REQ-FN-047, 048 (Repository) and the Workbench conversation rows cannot reach Verified
- **Repro:** boot a fresh web head, run `tf-mockup-parity.sh --screen repository=/repository` and `--screen main=/`
- **Expected:** a way to put the screen in the state the mockup draws before it is compared (a seed step per screen), or the sample-only parts graded as "not measured"
- **Actual:** icons that exist only on sample rows (process-branch rows, message avatars) are reported missing; with a run-branch commit seeded by hand the same Repository screen gives 0 findings
- **Encountered in:** `*build-phase Chatur`, chained verify, 2026-10-02
- **Workaround:** none; rows left Implemented with a `⚠ parity-state:` Remark
- **Suggested fix:** a per-screen `seed:` command in the UIDesign that the verifier runs before the comparison, and a "not measured" outcome when a finding sits only on sample data

### TF-003 — A screen whose route takes a value is never driven, so its rows are Verified without a screen check

> ✅ **Closed 2026-10-02** — re-checked here: Ran tf-verify-list.sh Chatur ui: Settings / providers, agents, corrections, measurements and appearance listed as separate screens with their own routes and mockups, a Mockup parity: line printed, no SKIP Settings. tf-verify-screens drove all five tabs; the verdict demoted the 10 Settings rows whose tab lacks mockup controls.

- **Severity:** major
- **Blocks:** no — six misses were logged (MISS-Chatur-20261002-03 to -08) and the run carried on
- **Repro:** `tf-verify-screens.sh --list tests/.artifacts/verify/list.json` prints `SKIP Settings (/settings/{tab}) — not driven`; with `--route-value tab=measurements` the one screen is checked against every Settings tab's controls at once
- **Expected:** each tab of `/settings/{tab}` is its own screen with its own mockup (`settings-agents.html` and so on), and a row whose screen was not driven is never Verified
- **Actual:** the Settings rows were Verified on their tests alone; driven per tab, six of seven tabs are missing controls their mockups draw
- **Encountered in:** `*build-phase Chatur`, chained verify, 2026-10-02
- **Workaround:** each tab driven by hand as `--screen settings-<tab>=/settings/<tab>`, results in `tests/.artifacts/verify/screens-settings-tabs.json`
- **Suggested fix:** split a parameterised route into one screen per mockup file in `tf-verify-list.sh`, and grade "screen not driven" as not verified

### TF-004 — The build list gives one screen's defect to two builders at once

> ✅ **Closed 2026-10-03** — re-checked here: 2026-10-03: tf-build-list.sh Chatur --prompts printed 'One builder for Settings (/settings/{page}): it carries a defect, so its UI and backend rows go to trblazeui together' and gave Settings one cluster.

- **Severity:** minor
- **Blocks:** no — the fix cycle used one builder per screen instead, and the run carried on
- **Repro:** `bash .tfcore/utils/tf-build-list.sh Chatur --prompts` with a mockup defect on the Workbench: clusters for the backend rows and the UI rows both carry the same defect line
- **Expected:** a defect on a screen goes to one builder
- **Actual:** both builders edited the same files in parallel, one left `EditorArea.razor` half-written, and every other builder's boot failed for about an hour
- **Encountered in:** `*build-phase Chatur`, 2026-10-02
- **Workaround:** fix cycle 1 used one builder per screen
- **Suggested fix:** when backend and UI clusters share a screen and a defect, merge them into one cluster

### TF-005 — Since the TF-001 fix, a list the app fills with real rows fails as "app carries an icon the mockup does not"

> ✅ **Closed 2026-10-03** — re-checked here: 2026-10-03: on a fresh web head, opened the Repository fixture, ran tests/verify/seed/repository.sh, then tf-mockup-parity.sh --screen repository=/repository: no 'app carries an icon the mockup does not' finding on history-table at 1280 or 390. The app's rows had to carry the mockup's commit-row-N anchors first (added to Repository.razor).

- **Severity:** major
- **Blocks:** yes — 29 screen rows on Register, Start, Workbench, Prerequisites and Repository cannot reach Verified
- **Repro:** `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen repository=/repository` after `tests/verify/seed/repository.sh` ran (a real run-branch check-in exists)
- **Expected:** the app's real rows are graded against the mockup's sample rows, as TF-002 says: "when the app does draw it, it is graded as before"
- **Actual:** `icon on history-table: app carries an icon the mockup does not`, with mockup text empty. The same on `recent-list`, `file-tree`, `files-panel`, `tools-table`, `process-branches-table`, `field-password`. Every sample row in these mockups is marked `data-tf-state="sample-data"`, and the TF-001 change now drops everything inside a `data-tf-state` box from the mockup's count
- **Encountered in:** `*verify ui Chatur`, 2026-10-02, after the TF-001 to TF-004 update
- **Workaround:** none; the rows stay Needs re-verify
- **Suggested fix:** leave a `data-tf-state="sample-data"` box out only when the app draws nothing in its place, the same rule as `data-tf-sample`, or treat `sample-data` as `data-tf-sample`

#### Detail

This also keeps TF-002 from being confirmed: with the seed in place the Repository screen draws the process row, and that row's icon is now the finding. Six mockups carry `data-tf-state="sample-data"` rows: main (16), repository (16), start (6), settings-providers (5), prerequisites (1), settings-corrections (1). The Register finding is the rules box marked `data-tf-state="password-typed"`, which the app shows before typing.

### TF-006 — A table still counts the app's row icons against a mockup count that has lost its sample-row icons

> ✅ **Closed 2026-10-03** — re-checked here: 2026-10-03 11:3x: fresh web head, Repository fixture opened by repository.spec.ts, tests/verify/seed/repository.sh seeded run/BRD-96-101 and run/BRD-88-95, then tf-mockup-parity.sh --screen repository=/repository: no finding on history-table or process-branches-table at 1280 or 390 (tests/.artifacts/verify/parity-tf006.json). Left: three commit-row-N > td[4] findings per width from row order, tracked upstream as MISS-TechieFlow-20261003-02.

- **Severity:** minor
- **Blocks:** yes — REQ-UI-042, 043, 044 (Repository) cannot reach Verified on mockup parity alone; every other check passes
- **Repro:** run `tests/verify/seed/repository.sh` (two run-branch check-ins), then `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen repository=/repository`
- **Expected:** with the app's rows anchored like the mockup's sample rows (`commit-row-N`, `process-branch-row-N`), the icons are graded row by row and the table box around them adds no finding of its own
- **Actual:** the rows are compared one by one, and `history-table` and `process-branches-table` still report `app carries an icon the mockup does not` at 1280 and 390. The finding's mockup text holds only part of the sample rows
- **Encountered in:** `*verify ui Chatur` and the fix cycle, 2026-10-03, after the TF-005 update
- **Workaround:** none; rows left with a `⚠ parity-state:` Remark
- **Suggested fix:** when a box's children are sample rows that were matched to app rows, leave their icons out of the box's own count on both sides, or count them on both sides

#### Detail

On a fresh fixture with one seeded check-in the `history-table` box finding did not appear (this is what closed TF-005). It comes back once the app draws more rows than the mockup's first sample rows hold, or a different mix of process and owner rows. Evidence: `tests/.artifacts/verify/parity-fix-repo.json`.

### TF-007 — Since the TF-006 fix, a list whose sample rows are named after sample data fails as "app carries an icon the mockup does not"

> ✅ **Closed 2026-10-03** — re-checked here: 2026-10-03 15:2x, *verify ui Chatur on a fresh web head (App Manager restarted on 32769 after it went down mid-run): tf-mockup-parity.sh with the verify list's 11 screens gave no 'app carries an icon the mockup does not' finding on recent-list (start), file-tree (main), tools-table (prerequisites), providers-table (settings-providers) or corrections-table (settings-corrections) at 1280 or 390. Start, Prerequisites, Providers and Corrections now pass parity with 0 findings (tests/.artifacts/verify/parity.json).

- **Severity:** major
- **Blocks:** yes — 55 screen rows on Start, Workbench, Prerequisites, Providers and Corrections cannot reach Verified; every other check passes
- **Repro:** `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen start=/start?all=1` with any real projects listed
- **Expected:** the app's real rows stand in for the mockup's sample rows; when they cannot be paired, both sides' row icons are left out of the list box, as on 2026-10-03 at 04:42 and 06:38, when Start passed with 0 findings
- **Actual:** `recent-list: app carries an icon the mockup does not` at 1280 and 390. The mockup's rows (`recent-tflens`, `recent-astrolyfe` …) are listed as not measured and their icons dropped, while the app's rows, named after real projects, keep theirs. The same on `file-tree`, `tools-table`, `providers-table`, `corrections-table`
- **Encountered in:** `*verify all Chatur`, 2026-10-03 11:28, after the TF-006 update; Start's code did not change in between
- **Workaround:** none; the rows stay Needs re-verify
- **Suggested fix:** when a list box's sample rows are not measured, leave out the app's rows in their place from the box's count too, the way TF-006 does for anchored rows

### TF-008 — A screen whose route takes a value is graded Verified with its mockup comparison silently left out

- **Status:** fixed upstream 2026-10-08, already in this project's `.tfcore/` (its regression case passes against that copy, 2026-11-10); not yet re-checked here. Filed 2026-10-07.
- **Severity:** major
- **Blocks:** no — giving the comparison each screen's checklist name (`--screen "Process run=/processes/6/run"` with `--list`) makes it count, and Chatur now runs it that way; the danger is a false Verified for anyone who does not.
- **Repro:** `tf-mockup-parity.sh --screen process-run=/processes/6/run --screen agent-workspace=/workspace/verifier …`, then `tf-verify-verdict.sh Chatur --apply`, with the verify list's routes `/processes/{id}/run` and `/workspace/{agent}`
- **Expected:** the verdict matches a filled-in route to its `{id}` pattern, or refuses to grade a screen row whose comparison it cannot find
- **Actual:** 2026-10-07 13:01 run: both screens' comparisons said FAIL (16 and 2 findings), yet all 11 of their rows were written Verified, because the verdict looks parity up by screen name or by the literal route and neither matched; no note was written. Re-run keyed by name, all 11 went to Needs re-verify.
- **Encountered in:** `*verify all Chatur`, phase 2, rows REQ-FN-052..055, 058..060, REQ-UI-047, 048, 053, 054
- **Workaround:** pass each screen to the comparison by its checklist name together with `--list`
- **Suggested fix:** in `tf-verify-verdict.py`, match a parity route against the row's route pattern (`{…}` = one path segment), and write "mockup-parity not found" as a failing check for a driven screen row with no comparison

### TF-009 — A progress bar is always reported empty by the screen check

> ✅ **Closed 2026-10-09** — re-checked here: 2026-10-09 06:05 verify of phase 3: tf-verify-screens.sh on End-to-end run (/auto) with seed auto-run.sh gave render OK at 1280 and 390 (no progress-bar empty finding); the bar is TrBlazeUI Progress (role=progressbar, aria-valuenow). All 10 End-to-end run rows Verified.

- **Status:** fixed upstream 2026-10-09 and closed here the same day (the mark above). Filed 2026-10-08.
- **Severity:** major
- **Blocks:** yes — all 8 End-to-end run rows (REQ-FN-061..066, REQ-UI-055, REQ-UI-056) are written RENDER-FAIL and cannot reach Verified while the bar is drawn correctly.
- **Repro:** `tf-verify-screens.sh --list tests/.artifacts/verify/list.json …` on `/auto` with a run going (seed `tests/verify/seed/auto-run.sh`); the mockup's `progress-bar` is a track `div` holding a fill `div`, and the app's is TrBlazeUI `Progress` (`role="progressbar"`, `aria-valuenow`) at 50%.
- **Expected:** a progress bar counts as filled, as the mockup's own bar does; e.g. an element with `role="progressbar"` and an `aria-valuenow`, or a box with a child of non-zero width, is not blank.
- **Actual:** `anchored control "progress-bar" (div) is empty` at 1280 and 390 — `tf-verify-screens.mjs` line ~335 counts a control filled only for text, a form field, an image/svg/canvas, a button or a link.
- **Encountered in:** `*verify all Chatur`, phase 3, 2026-10-08 03:30
- **Workaround:** none; adding text the mockup does not draw would be a fake.
- **Suggested fix:** in `tf-verify-screens.mjs`, treat `[role=progressbar][aria-valuenow]`, `progress`, `meter`, and a box whose child has a measured non-zero width, as filled.

### TF-010 — On a Mac, the zoom keys only reach the last window opened

- **Status:** fixed upstream 2026-10-12, filed 2026-10-11
- **Severity:** minor
- **Blocks:** no — Chatur copied `blazor-zoom.cs.txt` unchanged as §9b says, and wired it on all three of its windows; Windows is unaffected (each WebView2 gets its own script). The work carried on.
- **Repro:** `.tfcore/standards/blazor-zoom.cs.txt`, Mac Catalyst branch: `Attach` stores the web view in one static field (`objWebView`), and `ZoomBy`/`Reset` set `PageZoom` on that field only. Chatur has three windows, each with its own `BlazorWebView` (start, main, secondary), so each `Attach` replaces the one before.
- **Expected:** Cmd+=, Cmd+- and Cmd+0 zoom the window that has focus (or every open window, since the level is one saved value).
- **Actual:** By reading the code (not yet run on a Mac): they zoom whichever window was opened last; the others keep the level they opened at until they are reopened.
- **Encountered in:** wiring §9b into Chatur, `*build-phase Chatur`, 2026-10-11
- **Workaround:** none; the file is to be copied, not rewritten.
- **Suggested fix:** keep a list of weak references to every attached `WKWebView` and apply the level to all of them (dropping the dead ones), or zoom the key window's web view.

### TF-011 — Verify passes screens that are placeholders: no gate opens a menu or follows the way in

> ✅ **Closed 2026-10-19** — re-checked here: 2026-10-19 *verify all Chatur: tf-verify-screens and tf-mockup-parity opened every menu on the 12 screens of phase 1 and the 7 of phases 2 and 3 (tests/.artifacts/verify/screens-p1.json, parity-p1.json). Workbench reports File, Edit and View items; no 'Nothing to do yet' anywhere. The findings are the three kinds the reply named: Account > Licence, Project > Build/Run/Stop and the run targets, Help > Send feedback, Appearance > Follow the machine missing; and the unmarked sample choices in the branch, history and model drop-downs. 53 phase-1 rows and 19 phase-3 rows went to Needs re-verify on them.

- **Status:** fixed upstream 2026-10-14 (ships in v1.2.0), filed 2026-10-13
- **Severity:** critical
- **Blocks:** no — Chatur's own tests now click every menu item; the gates are unchanged.
- **Repro:** the 12 Oct nightly, with phases 1 to 3 Verified. File, Edit and View showed only "Nothing to do yet" (`MenuBar.razor` lines 48, 54, 60). Settings, Prerequisites and Repository opened nothing in the desktop app, so the chat could never answer, yet REQ-FN-025 was Verified. 51 rows were reopened.
- **Expected:** a placeholder screen or menu fails verify, and a screen is reached through the menu item that opens it.
- **Actual:** `tf-verify-screens` and `tf-mockup-parity` load each route directly and compare the closed page with its mockup. A closed menu bar matches, and a route that loads passes even when no click reaches it.
- **Encountered in:** `*fix-issues Chatur docs/screenshots/NightlyBuildIssues`, 2026-10-13
- **Workaround:** hand-written menu tests (REQ-UI-073, REQ-FN-106) on both heads.
- **Suggested fix:** in the visual and mockup-parity gates, open every menu and drop-down the mockup marks `data-tf-state="popup-open"`, click every item, and fail on:
  - a missing item;
  - a disabled item the mockup draws enabled;
  - placeholder text from a deny list ("Nothing to do yet", "Coming soon", "Not built yet", "TODO");
  - an item with no effect.

  On a desktop head, reach each screen through its menu item, and mark it UNREACHABLE when no click gets there. Also: `tf-triage.sh new` should count the next free id across every checklist; it gave REQ-UI-055 twice.

### TF-012 — Verify counts a row as tested when its id appears in another test's sample data

> ✅ **Closed 2026-10-19** — re-checked here: 2026-10-19 *verify all Chatur: tf-verify-tests merged 14 parts (tests/.artifacts/verify/tests.json). REQ-FN-051 passes on its own test 'REQ-FN-051 a process names the project own documents and leaves the folder as it was'; REQ-FN-053 and REQ-FN-055 pass on process-run-progress.spec.ts and their unit tests. The five sample ids of the ResultParser theory (REQ-FN-901, 951, 953, 955, REQ-UI-948) are printed as NO TEST and credited to no row.

- **Status:** fixed upstream 2026-10-14 (ships in v1.2.0), filed 2026-10-13
- **Severity:** critical
- **Blocks:** no. Chatur now has real tests for the two rows, and none of its other rows was passed this way.
- **Repro:** the xUnit theory `[Theory(DisplayName = "REQ-UI-048 requirement ids are found in test names")]` in `tests/unit/Chatur.Tests/ProcessRuns/ResultParserTests.cs:63` takes sample test names as `InlineData`, and two of them contain `REQ-FN-053` and `REQ-FN-055`. The reported name of each case then reads `REQ-UI-048 requirement ids are found in test names(aName: "REQ-FN-053 …")`.
- **Expected:** a test proves only the ids at the start of its own name, before any parameter list.
- **Actual:** the 2026-10-07 verify marked REQ-FN-053 ("It waits for the owner") and REQ-FN-055 ("Carry on later") Verified on that test. Neither had ever been tested.
- **Encountered in:** checking phase 2 by hand after the 12 Oct nightly, 2026-10-13
- **Workaround:** Chatur added `tests/verify/process-run-progress.spec.ts`, which really tests REQ-FN-052, REQ-FN-053 and REQ-FN-055, the last one across a real restart.
- **Suggested fix:** in `tf-verify-tests`, read ids only from the leading run of `REQ-…` tokens of a test's name, and drop everything from the first `(` of a theory case's arguments. Also flag a row whose only passing test's name is about another row.

### TF-013 — An all-phase verify turns the Not Started rows of an unbuilt phase into Needs re-verify

- **Status:** fixed upstream 2026-10-21, ships in TechieFlow v1.2.1; not yet re-checked here (re-checked upstream 2026-10-29: already in this project's `.tfcore/`, which is v1.2.1).
- **Severity:** minor
- **Blocks:** no — the rows are listed under Known blockers in PROJECT-STATUS as not built, and the work carried on.
- **Repro:** `bash .tfcore/utils/tf-verify-list.sh Chatur all --phase 4` on a phase whose five routes do not exist yet, then `tf-verify-screens.sh` (every route answers 404) and `tf-verify-verdict.sh Chatur --apply`.
- **Expected:** a row that was Not Started and whose screen does not exist stays Not Started, with a Remark saying the route answered 404; nothing was built, so there is nothing to re-verify.
- **Actual:** all 19 rows of `docs/Chatur-P4-Checklist.md` are rewritten to Needs re-verify (first failing check: render, "/feedback answered HTTP 404"), and 19 misses are recorded against work nobody has started.
- **Encountered in:** `*verify all Chatur --phase all`, 2026-10-19
- **Workaround:** none in the checklist; the status page says the phase is unbuilt.
- **Suggested fix:** in `tf-verify-verdict`, keep Not Started when the row's prior status was Not Started and the only failing check is a route that answered 404 or was never built; write the reason in the Remark and emit no miss.
- **Reply (TechieFlow team, 2026-10-29):** Checked again, as asked: the fix is in v1.2.1, and this project's `.tfcore/` is v1.2.1 (`tf-verify-verdict.py` matches the v1.2.1 file). Case `ch_013` still holds. Nothing new ships for it. The 19 rows of `docs/Chatur-P4-Checklist.md` still read Needs re-verify from the 2026-10-19 run; one verify puts them back. **Check it here:** `/TechieFlow:agents:verifier *verify all Chatur --phase 4`. The 19 rows go back to Not Started with the 404 reason, and no miss is written.

### TF-014 — The database guard blocks any command that contains the word "dbup", even when nothing runs a migration

- **Status:** fixed upstream 2026-10-21, ships in TechieFlow v1.2.1; not yet re-checked here (re-checked upstream 2026-10-29: already in this project's `.tfcore/`, which is v1.2.1).
- **Severity:** minor
- **Blocks:** no — the sentence was passed to `tf-log-miss.sh` from a file (`--what "$(cat <file>)"`), and the search was done under a `fix-issues` marker; the work carried on.
- **Repro:** with the marker at `log-miss`, run `bash .tfcore/utils/tf-log-miss.sh Chatur --what "the DbUp console logger throws …" --sort weak-check --req REQ-NFR-004`, or a read-only search such as `grep -n -i "dbup" docs/Chatur-Checklist.md`.
- **Expected:** the guard blocks only a command that runs a migration; a word inside a quoted argument or a search pattern is a mention, as the guard's own header says ("What counts is what RUNS, not what a command mentions").
- **Actual:** `BLOCKED by TechieFlow policy: a database migration runs only from *build-phase, *fix-issues or *triage-and-fix, and the marker says log-miss`. `MIGRATORS` in `.tfcore/hooks/guard-db.sh` line 47 holds a bare `\bdbup\b`, and line 174 searches the whole command text, so `*log-miss` could not take a sentence naming DbUp. The same command form blocked three searches of this repository.
- **Encountered in:** `*log-miss Chatur` for MISS-Chatur-20261020-01, 2026-10-20
- **Workaround:** pass the sentence from a file; search for the code without the word.
- **Suggested fix:** match `dbup` only as the command word of a segment (the `SEG` prefix `CLIENT_AT` already uses), and drop quoted arguments and `grep`/`rg` patterns before the `MIGRATORS` search.
- **Reply (TechieFlow team, 2026-10-29):** Checked again on this project's own hook (v1.2.1), with the marker at `amend-docs`: `grep -n -i "dbup" docs/Chatur-Checklist.md` and your `tf-log-miss.sh … --what "the DbUp console logger throws"` both pass (exit 0); `dotnet run --project src/ChaturDb` is still refused (exit 2). Case `ch_014` holds. Nothing new ships for it. **Check it here:** run your two repro commands outside a build or fix: neither is blocked.

### TF-015 — `tf-verify-verdict.py` crashes when the first graded screen is unreachable on a Blazor Hybrid Mac head

- **Status:** fixed upstream 2026-10-29, ships in TechieFlow v1.2.2; not yet re-checked here.
- **Severity:** major
- **Blocks:** yes — phases 2, 3 and 4 of an all-phase Mac Catalyst verify cannot produce a verdict when the first screen in the checklist is unreachable (the app is stuck on Sign in)
- **Repro:** boot the Mac Catalyst head (`--head maccatalyst`) with a Blazor Hybrid app that opens on Sign in. Run `bash .tfcore/utils/tf-verify-list.sh Chatur all --phase 2`, then `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --appium http://localhost:4723` (screens report UNREACHABLE), then `bash .tfcore/utils/tf-verify-verdict.sh Chatur --apply --started <ts>`.
- **Expected:** the verdict grades every row, marking unreachable-screen rows as NOT-DRIVEN or RENDER-FAIL, and writes the checklist.
- **Actual:** Python raises `UnboundLocalError: cannot access local variable 'bad' where it is not associated with a value` at line 215 of `.tfcore/utils/tf-verify-verdict.py`. The variable `bad` is defined only in the `else` branch of the render check (line 209), but line 215 references it unconditionally when `anchors_not_measured` is true — which is always true for a web-view Mac head.
- **Encountered in:** `*verify-phase Chatur --scope all --head maccatalyst`, 2026-10-21
- **Workaround:** none without editing `.tfcore/`; the phase-2..4 checklists remain ungraded.
- **Suggested fix:** initialize `bad = []` before the `if scr.get("render") == "UNREACHABLE"` branch, or move the `anchors_not_measured` note inside the `else` branch.
- **Reply (TechieFlow team, 2026-10-29):** Reworked as you asked. The 2026-10-21 fix still holds: `bad` is set before the branch, so nothing crashes. What changed: on a Mac web-view head an unreachable screen's rows were RENDER-FAIL; they are now written as not driven (status kept, the Remark says not measured and why), the checklist is still written, and every other row is graded. A web head's unreachable screen still fails. Regression case `ch_015`, changed to the new rule; it fails on v1.2.1. Same change as TF-016. **Check it here:** on the Mac, `*verify all Chatur --phase all --head maccatalyst`: phases 2 to 4 get a verdict table, and no row behind Sign in is RENDER-FAIL.

### TF-016 — The Mac Catalyst head cannot sign in, so only the Sign in screen is measurable

- **Status:** fixed upstream 2026-10-29, ships in TechieFlow v1.2.2; not yet re-checked here.
- **Severity:** major
- **Blocks:** no — the web head graded the rows (2026-10-24). The Mac window stays not measured.
- **Repro:** `tf-verify-boot.sh start --head maccatalyst`, then `tf-verify-screens.sh --list tests/.artifacts/verify/list.json --appium http://localhost:4723 --login-path /sign-in --user <owner> --password <pw>`. Dump the element tree with `tf-appium.mjs` (`s.source()`).
- **Expected:** the head signs in, or reports every screen behind the sign-in as not measured, and no row is failed for it.
- **Actual:** Appium mac2 shows the BlazorWebView's content as one empty element (an empty scroll view), so no field or button inside it can be found. The maccatalyst head has no sign-in step, and `--login-path`, `--user` and `--password` are ignored (`login: null` in `tf-verify-native.mjs`). Only Sign in is measurable: 1 screen OK, 11 `UNREACHABLE`. Typing by screen position would be global input, which hard rule 4 forbids, so it was not tried.
- **Encountered in:** `*verify all Chatur --phase 1 --head maccatalyst`, 2026-10-24
- **Workaround:** the 73 rows that were not Verified were graded on the web head. The 25 Verified rows were left as they were. The verdict was not applied from the Mac run, because unreachable screens would have failed them.
- **Suggested fix:** when a head cannot sign in, write every screen behind the sign-in as not measured, never as a failed render, and say so in the Remark. Add a sign-in step for a web view head if it can be driven by the app's own window.
- **Reply (TechieFlow team, 2026-10-29):** Fixed with one change, shared with Sevak TF-014. **Sign-in step:** with `--user` and `--password`, the Mac head now looks for the user and password fields inside the app's own window, types into them the way a Blazor Hybrid form takes text (`s.type`, Lekhak TF-026), and clicks "Sign in" or "Log in". Nothing is typed by screen position. **Where it cannot:** a web view that shows Appium one empty element, or controls with no label, has no field to find. The head then prints `LOGIN not driven — the Mac head cannot sign in: Appium sees the web view as one empty element …`, writes that to `screens.json` (`login`), and marks every screen it could not reach `NOT-MEASURED`, never `UNREACHABLE`. The verdict grades those rows as not driven: the status is kept, the Remark says `not measured — … (grade it on the web or Windows head)`, and no gate record or miss is written. A web view the head can see into (Lekhak's) is unchanged: a screen no link reaches is still UNREACHABLE. Proved on a stand-in Appium that serves saved element trees (`tests/maccatalyst/fake-appium.mjs`), with your shape and with a sign-in form the head can see. **Not run on a real Mac yet.** Regression cases `ch_015`, `ch_016`, `sv_014`. Miss `MISS-TechieFlow-20261029-02`. On this app the web view is opaque, so the Mac head will report the sign-in as not driven and the 11 screens behind it as not measured. Signing in on the Mac needs the web view's content to be visible to Appium. **Check it here:** on the Mac, `/TechieFlow:agents:verifier *verify all Chatur --phase 1 --head maccatalyst`. Sign in is graded; the screens behind it print `NOT … not measured`, and no row fails on them.

### TF-017 — The verdict writes Verified on a row whose every test was skipped

- **Status:** fixed upstream 2026-10-29, ships in TechieFlow v1.2.2; not yet re-checked here.
- **Severity:** critical
- **Blocks:** yes — REQ-FN-106 (Settings and the other pages open from the main window) reads `Verified` at 100% in `docs/Chatur-P3-Checklist.md`, while its own Remark says "not verified — every test named REQ-FN-106 was skipped; acceptance not measured".
- **Repro:** `bash .tfcore/utils/tf-verify-verdict.sh Chatur --apply --started <ts>` on phase 3, where the only tests naming REQ-FN-106 are skipped (10 skipped, none ran). The verdict table prints `REQ-FN-106 | NOT-TESTED | - | Verified`.
- **Expected:** a row is `Verified` only when every check that ran passed. A row with no test that ran is not Verified, and its Status stays at its previous value or goes to Needs re-verify.
- **Actual:** the verdict's own table shows `NOT-TESTED` as the verdict, and the Status cell is written `Verified` with a Remark that says not verified.
- **Encountered in:** `*build-phase Chatur` chained verify, phase 3, 2026-10-25
- **Workaround:** none; the Status cell was left as the verdict script wrote it. The checklist is not hand-edited because the verdict script owns those cells.
- **Suggested fix:** in `tf-verify-verdict.py`, write the Status from the verdict, and treat NOT-TESTED as a failed check for the row's Status, not as a pass.
- **Reply (TechieFlow team, 2026-10-29):** Fixed in `tf-verify-verdict.py`. A row this run could not measure (every test skipped, no test ran, or its screen was not driven) is never written Verified on that run's word. It keeps Verified only when an earlier PASS is on record: its Remark says `verify: PASS`, or the ledger's last verdict for it is PASS. The Remark then names it, for example `not measured — every test named REQ-FN-106 was skipped; Verified on 2026-10-19 stands, not re-measured`, and the next run finds the date there. With no earlier PASS on record the row goes to Needs re-verify at 75%. The Remark word for these rows is now "not measured", never "not verified" beside a Verified status. Regression case `ch_017`. Miss `MISS-TechieFlow-20261029-05`. **For REQ-FN-106 here:** its Remark reads `2026-10-28 verify: not verified — no test named REQ-FN-106 ran` and the ledger's last verdict is NOT-TESTED, so its 2026-10-19 PASS is no longer on record. The next verify of phase 3 writes it Needs re-verify, until a test named for it runs and passes. **Check it here:** `/TechieFlow:agents:verifier *verify functional Chatur --phase 3`. REQ-FN-106 reads Needs re-verify with the reason, not Verified.

### TF-018 — Verify on WSL cannot boot the head, so verdicts are written without a boot record

- **Status:** fixed upstream 2026-11-01, already in this project's `.tfcore/` (its regression case passes against that copy, 2026-11-10); not yet re-checked here. Filed 2026-10-25.
- **Severity:** major
- **Blocks:** yes — every verdict written from this machine on 2026-10-25 came from a head the tooling did not boot. The verdict header prints `booted: not booted`, and rows whose checks need the boot record fail with `ENOENT '/proc/undefined/cmdline'` (REQ-FN-055, REQ-FN-061).
- **Repro:** `bash .tfcore/utils/tf-verify-boot.sh start` on WSL with the published harness on `http://localhost:5280`. It prints `NONE head=web kind=host reason=the published copy … did not answer on http://localhost:5280/ within 120 s although its log says it is listening`. The log shows `Application started`.
- **Expected:** the boot step reaches the published copy on WSL, or it runs the WSL copy when the Windows-side copy is unreachable, and writes a boot record the verdict can use.
- **Actual:** the boot script chooses its runner from the build rung (`via cmd.exe`), and no environment switch forces the WSL runner. The Windows-side copy never answers from WSL. A head started by hand has no pid record, so the process checks read `/proc/undefined`.
- **Encountered in:** `*build-phase Chatur` chained verify, phase 3, 2026-10-25
- **Workaround:** the published harness was started by hand under WSL dotnet (`~/.dotnet/dotnet Chatur.WebHarness.dll --urls http://localhost:5280`) and stopped by hand afterwards. Its verdicts are recorded as "not booted".
- **Suggested fix:** an environment variable (for example `TF_BOOT_RUNNER=wsl`) that forces the WSL runner, and a fallback to it when the cmd.exe copy does not answer within the wait. Also record the pid of a hand-started head so the process checks can read it.
- **Seen again 2026-10-29, another form (Blocks: no, the workaround worked):** this time the cmd.exe copy did answer from WSL, so the boot kept it. The tests run in WSL and type WSL fixture paths (`/mnt/c/…/fixtures/workbench-a`) into Project folders, and a Windows process cannot read them: the project never appears in Open recent, and every spec that opens a fixture project fails (14 phase-3 rows and the phase-1 workbench-files rows). The fix is the same switch: when the tests run in WSL, run the web harness in WSL too. Workaround used: stop the cmd.exe copy, start the same published copy with `~/.dotnet/dotnet <absolute path>/Chatur.WebHarness.dll --contentRoot … --webroot …` on a fresh `harness-data`, and write its pid into `boot-5280.json`.
- **Also seen 2026-10-29 (Blocks: no):** `tf-verify-tests.sh --merge` with no file arguments runs the whole suite instead of refusing. And `tf-verify-boot.sh start --head windows` boots the desktop head on the owner's real database (`%LOCALAPPDATA%\Techie Rathore\com.techierathore.chatur\Data\chatur.db`): desktop-head.spec.ts sent a test message in the owner's real project chat and changed its model picker. The desktop head should get its own data folder for tests.

### TF-019 — The screen check's default sign-in path is /login, but this app signs in at /sign-in

- **Status:** fixed upstream 2026-11-01, already in this project's `.tfcore/` (its regression case passes against that copy, 2026-11-10); not yet re-checked here. Filed 2026-10-25.
- **Severity:** minor
- **Blocks:** no — passing `--login-path /sign-in` by hand works, and the screens were then driven.
- **Repro:** `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base http://localhost:5280 --login-path /login --user chatur-owner@techierathore.com`, against an app whose sign-in page is `/sign-in`. The run ends `LOGIN failed … no user or email field found on the sign-in page`.
- **Expected:** the sign-in path is read from the app's own configuration, or the tool tries `/sign-in` when `/login` has no sign-in form.
- **Actual:** the tool signs in at the path it was given and stops after the first failure.
- **Encountered in:** `*build-phase Chatur` chained verify, phase 3, 2026-10-25
- **Workaround:** pass `--login-path /sign-in`.
- **Suggested fix:** probe `/login` then `/sign-in` when the first has no sign-in form, or take the path from `core-config.yaml`.

### TF-020 — Picking the branch you are already on is reported as "does nothing when clicked"

> ✅ **Closed 2026-10-29** — re-checked here: 2026-10-29 *verify all Chatur --phase 3: tf-verify-screens.sh drove End-to-end run, Run queue and Run report in light and dark; render and visual OK on all 3, no screen reported '› main does nothing'; the 19 rows are Verified.

- **Status:** fixed upstream 2026-10-29, ships in TechieFlow v1.2.2; not yet re-checked here.
- **Severity:** minor
- **Blocks:** yes — the render check fails all 19 rows on End-to-end run, Run queue and Run report on this one finding, once the sample menu items are marked.
- **Repro:** open a project whose repository has one branch (`main`). Run `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base <url> --login-path /sign-in --user chatur-owner@techierathore.com --password <pw>`. The branch menu holds `main` (ticked, the current branch) and "Open the repository…".
- **Expected:** a choice that is already the state, with no sibling choice to move the state first, is noted and not reported. The menu-walk rule for Light in a light app already says this.
- **Actual:** `"main2 to push › main" does nothing when clicked`, a render finding on every screen that shows the toolbar.
- **Encountered in:** `*build-phase Chatur` chained verify, phase 3, 2026-10-28
- **Workaround:** none in the app. Switching to the current branch has nothing to do.
- **Suggested fix:** in `tf-menus.mjs`, treat a ticked item (a check mark, `aria-checked="true"` or `data-state="checked"`) with no unticked sibling choice as "already the state", not as an item that does nothing.
- **Reply (TechieFlow team, 2026-10-29):** Fixed as you suggested. The cause: the walk already skipped a ticked item, but it knew a tick only by a named icon (`svg[class*="check"]`, `data-icon`). TrBlazeUI's `LucideIcon` draws `<svg class="lucide-icon">` with the check path alone, so your ticked `main` was never seen as ticked. `tf-menus.mjs` now also knows a tick by its shape (one stroke of three points, the middle one lowest), as well as `aria-checked="true"` and `data-state="checked"`, and records the click as "already the state (ticked)". An unticked item that does nothing still fails. Regression case `ch_020`. Miss `MISS-TechieFlow-20261029-01`. **Re-run on this project's phase 3** (the web head as on 28 Oct: the WSL copy of the published harness on :5280, signed in as chatur-owner, the three screens that hold the 19 rows): v1.2.1 gives render EMPTY on End-to-end run, Run queue and Run report with `"main2 to push › main" does nothing when clicked`; the fix gives render OK on all three. **Not ours, for you:** a second run on the same data fails visual on all three screens: `text "build failed" in span[data-testid=output-status] is 2.8 : 1 against its background (rgb(252,252,252) on rgb(246,109,103); 3 : 1 is the minimum)`. That is the app's badge colour. Also, the Windows-side copy (what `tf-verify-boot.sh start` chose today) shows "No branches found" in the branch menu, so this fault does not show there. **Check it here:** paste into Chatur's agent `/TechieFlow:agents:verifier *verify ui Chatur --phase 3`. No screen reports `› main" does nothing`.

### TF-021 — tf-triage.sh new hands out four-digit ids that the test mapping cannot read

- **Status:** fixed upstream 2026-11-01, already in this project's `.tfcore/` (its regression case passes against that copy, 2026-11-10); not yet re-checked here. Filed 2026-10-30.
- **Severity:** major
- **Blocks:** no — the four rows were renumbered by hand to free three-digit ids (REQ-UI-079 to REQ-UI-082), and the run went on.
- **Repro:** on Chatur, whose highest UI id is REQ-UI-078, run `bash .tfcore/utils/tf-triage.sh Chatur new "<title>" "<When … then …>" --prefix UI --section "Workbench"` four times. The rows come back as REQ-UI-1000, REQ-UI-1001, REQ-UI-1002 and REQ-UI-1003. Then run `tf-verify-tests.sh` over specs whose tests are titled `REQ-UI-1001 …`, `REQ-UI-1002 …`.
- **Expected:** the next free id in the prefix, REQ-UI-079 onward, in the three-digit form every other script reads.
- **Actual:** `tf-req-ids.py` matches `REQ-(UI|FN|NFR|RAG)-\d{3}`, so all seven tests of the four rows were filed in `tests.json` under one row, `REQ-UI-100`, which does not exist, and the four rows would have been graded as having no test.
- **Encountered in:** `*triage-and-fix Chatur docs/screenshots/2026-10-29-first-use`, 2026-10-30
- **Workaround:** the rows, their tests and the code comments were renumbered to REQ-UI-079 to REQ-UI-082 before the verify.
- **Suggested fix:** in `tf-triage.py` `new`, take the next free number after the highest existing id; and in `tf-req-ids.py`, read `\d{3,}` with a word boundary, so a longer id is never cut to its first three digits.

### TF-022 — The menu walk reports a submenu row (▸) as "does nothing when clicked"

> ✅ **Closed 2026-11-10** — re-checked here: Re-checked 2026-11-10 in *triage-and-fix Chatur: tf-verify-screens.sh over phase 1 with no --no-click options, signed in as chatur-owner on the WSL web head :5290. screens.json records 'File › Recent projects ▸' as 'opened its submenu' and walks its rows (DefaultApp changed the page; Project list navigated to /start?all=1); no screen reports a ▸ row as 'does nothing when clicked'. The branch menu's sample items no longer fail Workbench render.

- **Status:** fixed upstream 2026-11-05, ships in TechieFlow v1.3.0; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no, with a workaround (updated 2026-11-05). Left alone, it fails render on every main-window screen, about 90 rows in phases 1 to 3. The 5 Nov verify passed `--no-click "Recent projects" --no-click "Zoom"` to the screen and mockup checks, so those two rows are not measured. The JSON wrongly gives the reason as "ends the session or deletes".
- **Repro:** TrBlazeUI 2.2.2, Chatur's main window with File ▸ Recent projects ▸ and View ▸ Zoom ▸ built as `MenubarSub` (TR-020). Run `bash .tfcore/utils/tf-mockup-parity.sh --base http://localhost:5280 --screen main=/ --mockup-dir docs/mockups --login-path /sign-in --user chatur-owner@techierathore.com --password <pw> --json-out tests/.artifacts/verify/parity-main.json`.
- **Expected:** a row with `aria-haspopup="menu"` that opens a list (`aria-expanded` goes to `true`, a `role="menu"` appears beside it) is an item that did its job, and the walk goes on into that list.
- **Actual:** `"File › Recent projects ▸" does nothing when clicked` and `"View › Zoom ▸" does nothing when clicked`. A probe on the same app shows a mouse click on either row opens its list at once and keeps it open (`aria-expanded="true"`, the list in the page after 100 ms, 400 ms and 1 s).
- **Encountered in:** `*fix-issues Chatur` (TR-020 re-check), 2026-11-04
- **Workaround:** `--no-click` on the two submenu rows (see Blocks).
- **Suggested fix:** in `tf-menus.mjs`, count `aria-expanded` turning `true` on an `aria-haspopup` item as an effect, and walk the list it opened as a nested menu.
- **Reply (TechieFlow team, 2026-11-05):** Fixed as you suggested. The cause: the walk judges a click by what changes outside the menus (address, text, dialogs, zoom, theme), and a submenu opening changes none of those. In `tf-menus.mjs`, a row with `aria-haspopup="menu"` or `"true"`, or a label ending in ▸, is now graded by its submenu appearing: `aria-expanded` turning `true`, or another menu showing beside it. Its child rows are then opened through it, one at a time from a freshly opened menu, and clicked and graded like any item. A dead child still fails, as `"File › Recent projects ▸ › <name>" does nothing when clicked`. It goes one level deep. Also fixed: a row skipped with `--no-click` now reads `not clicked (--no-click)` in the JSON, not "ends the session or deletes". Regression case `ch_022`. **Proved on your web head** (`tf-verify-boot.sh start --head web --port 5280`, signed in as chatur-owner, main window at 1280, light). v1.2.4 gives `"File › Recent projects ▸" does nothing when clicked` and `"View › Zoom ▸" does nothing when clicked`. The fix gives neither: Recent projects opened its submenu and DefaultApp opened, and Zoom opened with Zoom in and Zoom out zooming and Actual size acting. **Not ours, for you:** render still reads EMPTY on this screen for two other findings, in both runs: `the menu "main2 to push" has no "feature/board" item` and the same for `run/BRD-96-101`. Those are sample branches the mockup draws in the branch menu without `data-tf-sample` (the TF-011 reply named this). Mark them, or the app's branches will never match. **Check it here:** paste into Chatur's agent: `/TechieFlow:agents:verifier *verify ui Chatur --phase 1`, without the two `--no-click` options. No screen reports `Recent projects ▸" does nothing` or `Zoom ▸" does nothing`.

### TF-023 — A screen reached through a submenu row is reported UNREACHABLE

> ✅ **Closed 2026-11-13** — re-checked here: 2026-11-13 triage-and-fix: tf-verify-screens.sh over the phase 1 list on http://localhost:5290: OK Start (/start?all=1) — render OK, visual OK, 26 anchors, light + dark; reached through File › Recent projects ▸. The six Start rows were graded on their other checks.

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here. Filed 2026-11-10.
- **Severity:** minor
- **Blocks:** no — the Start window is reached in the app (File ▸ Recent projects ▸ Project list lands on `/start?all=1`, and File ▸ Close project does too, proven by the REQ-UI-073 test). Only the six Start rows (REQ-UI-005 to REQ-UI-009, REQ-FN-006) are held below Verified on render.
- **Repro:** Chatur, `docs/mockups/main.html` draws `<a href="start.html">Recent projects ▸</a>` and `<a href="start.html">Close project</a>` in the File menu. The app builds Recent projects as a `MenubarSub` (TR-020) whose last row, Project list, opens `/start?all=1`. Run `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base http://localhost:5290 --login-path /sign-in --user chatur-owner@techierathore.com --password <pw>` (phase 1 list).
- **Expected:** Start is reached: a child row of the ▸ row that carries the mockup's link landed on Start's route (`screens.json` → `menus.clicks`: `"menu": "File › Recent projects ▸", "label": "Project list", "effect": "navigated", "landed": {"url": "…/start?all=1"}`).
- **Actual:** `FAIL Start (/start?all=1) — render UNREACHABLE … no menu click reaches /start?all=1: File › Recent projects ▸ (opened its submenu)`. `reachability()` in `tf-menus.mjs` takes only the clicks whose own `href` is the screen's mockup; the ▸ row "opened its submenu" and landed nowhere, and its children carry no `href`, so they are never looked at. Close project, the other way in, is never clicked by design.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-10 (TF-022's re-check)
- **Workaround:** none in the app; the rows stay below Verified with this reason.
- **Suggested fix:** in `reachability()`, when a way-in click opened a submenu, count any click in `submenu` (or any click whose `menu` starts with that row's `menu › label`) that landed on the route; or treat a way in whose only effect was opening a submenu as left unclicked, so the screen is not judged, as for Sign out.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in the framework, the first way you suggested, and in this project's `.tfcore/` from today's update. In `tf-menus.mjs`, `reachability()` now lets a way in that "opened its submenu" stand for the rows of that submenu: the screen is reached when any of them lands on its route, or draws half of its own controls. The line then names the whole path, `File › Recent projects ▸ › Project list`. When every row of the submenu lands somewhere else the screen is still UNREACHABLE and each row is named with where it landed. A submenu none of whose rows is clicked (all of them of the Sign out kind) leaves the screen unjudged, as a way in that is never clicked already did. Regression case `ch_023`, built from the click records in your entry; it fails on the script you had (Start not reached). **Proved on those records, not on your running app.** **Check it here:** paste into Chatur's agent: `/TechieFlow:agents:verifier *verify REQ-UI-005,REQ-UI-006,REQ-UI-007,REQ-UI-008,REQ-UI-009,REQ-FN-006 Chatur --phase 1`. Start is no longer UNREACHABLE and the six rows are graded on their other checks.

### TF-024 — The WSL build fails with Razor parse errors on files that build on Windows, until the compiler server is shut down

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here. Filed 2026-11-10.
- **Severity:** minor
- **Blocks:** no — `~/.dotnet/dotnet build-server shutdown` cleared it and the same files built at once.
- **Repro:** Chatur on WSL, in one session: `tf-build.sh build` (Windows rung, PASS), several `tf-verify-boot.sh start --port 5290` (WSL publish, PASS), a `tf-build.sh test` on the Windows rung, then `tf-verify-boot.sh start --port 5290` again.
- **Expected:** the WSL publish builds the files it built twenty minutes earlier.
- **Actual:** `NONE kind=build-error … 122 error line(s), first: src/ChaturUI/Pages/AutoRun.razor(110,232): error RZ1021`, plus RZ1009 on `ConversationPanel.razor(23,51)` at a valid `@(…)`. None of the six files had changed since October; the Windows rung built them. Twice in a row, then a PASS straight after `~/.dotnet/dotnet build-server shutdown` (log `tests/.artifacts/build/20261110T065659Z-publish-40608.log`).
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-10, twice; each time straight after a `tf-build.sh test` or `build` on the Windows rung (cmd.exe) over the same tree. It cost about 4 minutes the first time.
- **Workaround:** `~/.dotnet/dotnet build-server shutdown`, then the same command.
- **Suggested fix:** in `tf-build.sh`, when a WSL rung fails only with RZ errors (or with CS errors in files unchanged since the last PASS), shut the build servers down and try once more before reporting FAIL; say so in the verdict line.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in the framework, the first half of your suggestion, and in this project's `.tfcore/` from today's update. In `tf-build.sh`, on WSL, a WSL-side rung (`dotnet`, `~/.dotnet/dotnet`) that fails with any Razor error (`error RZ…`) runs `<that dotnet> build-server shutdown` and then the same build, test or publish once more, before anything is reported. When the second try passes, the verdict line says so: `PASS … the first try failed on 122 Razor error line(s) from a stale compiler server, and it passed once the build servers were shut down`. When the errors are still there they are real, and the line says that too: `FAIL real errors … still there after the build servers were shut down and the build was run again`. `tf-verify-boot.sh start` publishes through `tf-build.sh`, so the boot gets the same retry. A build that fails on C# errors alone is reported at once, with no shutdown. Regression case `ch_024`, three checks; two fail on the script you had. **Proved with a stand-in `dotnet` that gives your two errors until its servers are shut down; the real stale server was not reproduced here.** **Not done:** the second half, C# errors in files unchanged since the last PASS. Telling those from a real break needs a record of what each PASS built, and a wrong guess would hide a real error behind a retry; file it again if you meet that shape. A real Razor error now costs one extra build before it is reported. **Check it here:** nothing to run; the next time it happens the build passes on its own and the PASS line carries the sentence above.

### TF-025 — The menu walk switches the project's branch, so a later screen is compared against a state its seed did not make

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here. Filed 2026-11-10.
- **Severity:** minor
- **Blocks:** no — Repository passes when compared on its own straight after `tests/verify/seed/repository.sh`; the run used that measurement.
- **Repro:** Chatur, phase 1 list. `tf-verify-screens.sh` runs `seed/repository.sh` (hand check-ins on main, two `run/…` branches), then walks every menu. On the main window the branch picker (`branch-pop`) lists main, feature/board and the run branches, and the walk clicks each, which checks the branch out in the fixture repository. `tf-mockup-parity.sh` over the same list then compares Repository with HEAD on the last branch clicked.
- **Expected:** a screen is compared in the state its seed made.
- **Actual:** `repository FAIL {'icon': 12}`: the history shows the two process check-ins at rows 1 and 2 and none of the hand check-ins, because HEAD is on feature/board; the mockup draws them at rows 3 and 5.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-10
- **Workaround:** remove the fixture's `.git`, run the seed, then `tf-mockup-parity.sh --screen repository=/repository` alone.
- **Suggested fix:** run a screen's seed again right before that screen is compared, in both scripts; or have the walk put a pick-list choice back (as it already does for the theme) after clicking it.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in the framework, the second way you suggested, and in this project's `.tfcore/` from today's update. In `tf-menus.mjs`, when a menu opens with exactly one ticked item that is not a checkbox (the branch checked out), and a click on another item took effect, the walk opens the menu again at the end; if the tick has moved, it chooses the item that was ticked at the start. `screens.json` records it under that menu as `put_back` (the label, what was ticked instead, and what the click did). So the walk still clicks every branch, and the project is back on `main` when it has finished with the picker. Regression case `ch_025`: the fixture's app reports every checkout to its server; the walk checks out `feature/board` and `run/BRD-96-101`, and the last checkout is `main`. On the script you had the last checkout is the run branch. **Proved on that fixture, not on your repository.** **Not done:** running a screen's seed again before each comparison. A seed is not always safe to run twice (yours needed the fixture's `.git` removed first), so the walk now leaves the state as it found it instead. A one-of choice inside a submenu is not put back yet; none of your menus has one. **Check it here:** paste into Chatur's agent: `/TechieFlow:agents:verifier *verify all Chatur --phase 1`. After the screen check the branch picker on the main window still shows `main` ticked, and Repository is compared with the hand check-ins in place.

### TF-026 — The menu walk opens other projects from File ▸ Recent projects ▸, so later screens and their seeds run on a project they were not made for

> ✅ **Closed 2026-11-14** — re-checked here: Re-checked 2026-11-14 on the running web harness (port 5290, Chatur's own: listener PID = boot record PID, cwd src/Chatur.WebHarness). Recent projects WbAFilesApp, BetaTool, AlphaApp, DefaultApp; WbAFilesApp open. Phase 1 screen check over 12 screens: all OK; the walk recorded put_back WbAFilesApp on File › Recent projects; open project after the walk still WbAFilesApp; Repository OK after its seed, feature/board in the branch menus.

- **Status:** fixed upstream 2026-11-14, fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — each affected screen passes when compared alone on the project its seed prepares (Repository: PASS after `seed/repository.sh` on WbAFilesApp; the branch picker was put back on `main`, so TF-025's fix holds there).
- **Repro:** Chatur, phase 1 list, `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base http://localhost:5290 --login-path /sign-in --user chatur-owner@techierathore.com --password <pw>`. Since TF-023's fix the walk reaches Start through `File › Recent projects ▸` and clicks the rows of that submenu (AlphaApp, BetaTool, workbench-b, …); each click opens that project.
- **Expected:** a screen is compared on the project that was open when the walk began, as TF-025 now does for the branch picker.
- **Actual:** after the walk the open project is AlphaApp (`Setting.SelectedProjectId` = 10, a folder with no repository). `FAIL Repository (/repository) — render EMPTY … the menu "main2 to push" has no "feature/board" item`, and the branch menus list only `main`, although `seed/repository.sh` had seeded the branches in WbAFilesApp a moment before.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-13 (the re-check of TF-023 and TF-025)
- **Workaround:** compare the screen alone after selecting its project and running its seed.
- **Suggested fix:** treat `Recent projects ▸` rows like the one-of pick-lists TF-025 covers: after the walk has clicked them, open again the project that was open at the start (or stop clicking rows whose effect is "opened a project" once one has shown the submenu works).
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream in `tf-menus.mjs`, the way TF-025 puts a branch back. Before the walk clicks the rows of a submenu, it notes the one row whose label the page itself shows outside the menus: in Chatur, the open project's name in the menu bar (`project-switch-name`). After the rows, if the page no longer shows that name, the walk opens the submenu again and clicks that row, so it ends on the project it found. Every recent project is still clicked once, and so is Project list, so Start keeps its way in (TF-023). When the open project is not in the list, or several rows' names are on the page (a screen that lists every project), nothing is put back; the screen check's JSON names `put_back` on the submenu row only when it happened. Case `ch_026` in `tests/faults/run.sh` (File › Recent projects ▸ whose rows open WbA, AlphaApp and BetaTool, then Project list) fails on the script you had, which left the app on BetaTool, and passes now: the last project opened is WbA and Project list is still clicked. Its control half: the menu cases of TF-011, TF-020, TF-022, TF-023 and TF-025 pass unchanged. Proved on a fixture, not on the Chatur app. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no Chatur run was in progress. **Check it here:** the screen check in the Repro; after the walk the open project is still WbAFilesApp, and Repository passes after its seed with the branch menus listing `feature/board`.

### TF-027 — The mockup check says a Select picker has no icon, because an icon inside `[role="combobox"]` is never counted

> ✅ **Closed 2026-11-15** — re-checked here: Re-checked 2026-11-15 on the running web test copy (port 5290): no picker icon finding on Settings / routing (14 tier pickers) or on the Requirements board's filters and status picker; TF-030's check passes too.

> ⚠️ **Reopened 2026-11-14** — re-checked here on the running web harness (port 5290): Settings ▸ Routing and Settings ▸ Appearance now have no picker icon finding (`analyst-tier` and `mode-choices` are gone; REQ-UI-037 and REQ-UI-038 Verified). The Requirements board still has them: `icon on filter-phase`, `filter-status`, `filter-agent` and `status-REQ-FN-021` at 1280 and 390, so REQ-UI-049 to REQ-UI-052, REQ-FN-056 and REQ-FN-057 stay below Verified. The difference is where the app puts the `data-testid`: on Routing it is on the Select's own box, so its button pairs with the mockup's `button.pick`; on the Board it is on a `<div>` around the Select, so the app's button sits one box deeper and never pairs. Filed with the smallest page that shows it as TF-030.

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Severity:** minor
- **Blocks:** yes for Verified on 32 rows whose tests all pass, on every screen with a TrBlazeUI Select picker: Settings ▸ Routing (REQ-FN-018 to REQ-FN-023), Settings ▸ Appearance (REQ-UI-037, REQ-UI-038), Requirements board's filters and status pickers (REQ-UI-049 to REQ-UI-052, REQ-FN-056, REQ-FN-057), End-to-end run's project picker (REQ-FN-061 to REQ-FN-066, REQ-UI-055, REQ-UI-056, REQ-FN-089, REQ-FN-091, REQ-UI-084) and Run report's run picker (REQ-UI-058 to REQ-UI-061, REQ-UI-088, REQ-FN-115, REQ-UI-089); no for the run, which carried on. These screens passed the same check on 2026-11-10 with the same pickers.
- **Repro:** Chatur, `bash .tfcore/utils/tf-mockup-parity.sh --base http://localhost:5290 --screen settings-routing=/settings/routing --screen settings-appearance=/settings/appearance --login-path /sign-in --user chatur-owner@techierathore.com --password <pw>`.
- **Expected:** the picker matches: the mockup's `<div class="popwrap" data-testid="analyst-tier"><button class="pick">… <svg><use href="#i-chevron"/></svg></button>` and the app's TrBlazeUI Select, `<div data-testid="analyst-tier"><button role="combobox" …><span>Tier 3</span><svg class="ms-2 h-4 w-4 opacity-50">…chevron…</svg></button>`, both carry one visible chevron.
- **Actual:** `icon on analyst-tier @1280: mockup carries an icon here; the app does not`, the same for every tier picker and for `mode-choices`. In `tf-mockup-parity.mjs`, `PAINTED` includes `[role="combobox"]`, and `own()` drops every icon under `PAINTED`, so the app's chevron is never counted; the mockup's picker is a plain button, so its chevron is. The icon clause is skipped only when the compared element itself is a select (`m.select || a.select`), not when a select sits inside it.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-13
- **Workaround:** none in the app: the chevron is drawn and visible. The rows stay below Verified with this reason.
- **Suggested fix:** skip the icon clause (as for a select) when either side's element contains a select or a `[role="combobox"]`, or count a mockup icon under a `button.pick`/`[data-value]` trigger as painted too.
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream in `tf-mockup-parity.mjs`. **The rule that now decides a picker's own arrow, on both sides:** everything a picker draws inside its trigger (the arrow of a native select or a `[role="combobox"]`, the calendar of a date box) belongs to the picker and counts as an icon on neither side, nor on any box around it; the side that draws a real picker never counts it, and on the other side a trigger paired with that picker (a button, or a box holding one button, as your mockup's `button.pick` in its `popwrap`) gives up its icons too. A plain element that is no trigger, such as a `<span>` with a chevron where the mockup draws a select, is still compared (TfLens TF-046's case). Before, only the app side's arrow was left out, so your mockup's chevron always counted. The date-box rule of Sevak's TF-027 is the same rule and now runs through the same lines. **Against the fixes of 12 Nov (Sevak's numbering):** TF-028 decides which icons are seen at all (none inside a hidden panel), TF-029 which clauses compare a sample pill (its colour only when it shows the sample's text), TF-032 which rows' icons come off a box. None of them reads a picker, and this rule takes icons off only where a picker is paired with a non-picker, so they do not pull against each other: `sv_025`, `sv_027`, `sv_028`, `sv_029` and `sv_032` pass unchanged beside `ch_027`. Case `ch_027` (your tier picker as a `button.pick` against a combobox, a second against a native select) fails on the script you had (`analyst-tier` and `tester-tier`: mockup carries an icon here; the app does not) and passes now. Its control half: a plain button whose chevron the app does not draw, and an icon beside the picker in the same box, are still reported at 1280 and 390. This can only take findings away. Proved on a fixture, not on the Chatur app. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no Chatur run was in progress. **Check it here:** the mockup check in the Repro on Settings ▸ Routing and Appearance: no `analyst-tier`, `mode-choices` or other picker icon finding; then a verify of the 32 rows.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed again upstream, for the Board's shape: the reply under TF-030 says why last night's fix and its case missed a picker whose `data-testid` is on a box around the Select, and what changed. Case `ch_030` is the Board's own shape. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** the mockup check on the Requirements board (TF-030's check). **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Chatur run was in progress.

### TF-028 — A verify's run record cannot say which provider and model the app under test called

> ✅ **Closed 2026-11-14** — re-checked here: Re-checked 2026-11-14: the three verify-phase run records of *triage-and-fix Chatur (phases 1, 2, 3) and the first triage-and-fix run record in docs/metrics/runs.jsonl carry "checks_provider":"Anthropic" and "checks_model":"claude-sonnet-5-5", read from tests/verify/test-settings.json; no key reached a record or the screen. model stays claude-opus-5-5 (the agent's).

- **Status:** fixed upstream 2026-11-14, fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the provider and model are written in the Verification log row of the project status page and in the run summary instead.
- **Repro:** Chatur's browser tests call a real model through the provider in `tests/verify/test-settings.json` (`testProvider`: Anthropic, `claude-sonnet-5-5`). The owner asked for that provider and model in the run record of `*triage-and-fix Chatur` on 2026-11-13.
- **Expected:** a run record field for the model service the checks themselves exercised (for example `checks_provider` and `checks_model`), next to `model`, which is the agent's own.
- **Actual:** `.tfcore/telemetry/SCHEMA.md` has `model` only, observed from the agent's transcript; `tf-verify-emit.sh` and `tf-fix-close.sh` take no option for it, and an unknown field is refused.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-13
- **Workaround:** written in the status page's Verification log row.
- **Suggested fix:** read `testProvider.name` and `.model` from the project's test settings when a verify emits its run record, and keep them in two optional fields.
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream as you suggested, the framework's own way: two optional fields added to the schema (`.tfcore/telemetry/SCHEMA.md` §2.5c) and written by script, never by an agent. `checks_provider` and `checks_model` are read by the new `tf-checks-model.py` from `tests/verify/testsettings.Local.json`, `testsettings.json` or your `test-settings.json` (`testProvider.name` and `.model`; `Verify:TestProvider:Name` and `:Model` also work), and go on the run record of every verify (`tf-verify-emit.sh`) and on the first run record of a fix (`tf-fix-close.sh`, so `*fix-issues` and `*triage-and-fix`). Only the name and the model are read: the key beside them never reaches a record or the screen. `model` stays the agent's own. **Old records stay readable:** both fields are optional, the emitter accepts them now, and a record without them (every record before today) means "not recorded", never "none". **What TfLens must read:** in `docs/metrics/runs.jsonl`, on `kind: "run"` records, the string fields `checks_provider` and `checks_model`, shown beside `model` and never added to its tokens or cost (the app's calls are not the agent's); absent means not recorded. Case `ch_028` fails on the scripts you had (no field on either record) and passes now. Its control half: a project that names no provider gets its run records without either field, as before. Proved on a fixture. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no Chatur run was in progress. **Check it here:** after the next verify, the last `verify-phase` record in `docs/metrics/runs.jsonl` carries `"checks_provider":"Anthropic"` and `"checks_model":"claude-sonnet-5-5"`.

### TF-029 — `tf-build.sh test` breaks a `--filter` that holds `|` on the Windows rungs, and the run then hangs

> ✅ **Closed 2026-11-15** — re-checked here: Re-checked 2026-11-15 on WSL: tf-verify-tests.sh --no-browser --filter "DisplayName~REQ-FN-018|DisplayName~REQ-FN-019" reached dotnet whole on rung 1 (cmd.exe) and the run ended in about a minute (the log names the full filter; no test name carries those ids, so none matched). The same with "FullyQualifiedName~RoutingActionsTests|FullyQualifiedName~Chatur.Tests.Routing": 18 tests ran and passed on rung 1.

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — a filter with no `|` works (one run per id prefix, then `--merge`).
- **Repro:** Chatur on WSL (a MAUI head, so `tf-build.sh` uses `cmd.exe /c dotnet`, then `winrun`): `bash .tfcore/utils/tf-verify-tests.sh --filter "DisplayName~REQ-FN-018|DisplayName~REQ-FN-019" --json-out tests/.artifacts/verify/tests-unit.json`, with or without `--target tests/unit/Chatur.Tests/Chatur.Tests.csproj`.
- **Expected:** the unit tests whose names carry either id run, and the run ends.
- **Actual:** rung 1 prints `'DisplayName~REQ-FN-019' is not recognized as an internal or external command` (cmd.exe reads `|` as a pipe) and exits 255; rung 2 (`winrun`, PowerShell) builds, prints `A total of 1 test files matched`, then runs no test and does not end inside the 10-minute call (log `tests/.artifacts/build/20261114T111048Z-test-565555.log`, 0 Passed). The full unit suite does not fit in one call either (442 tests passed in 10 min on 2026-11-14), so a filter is the only way to run a phase's unit tests.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-14
- **Workaround:** `--filter "DisplayName~REQ-UI-0"`, `"DisplayName~REQ-FN-0"`, `"DisplayName~REQ-FN-115"`, each its own part, then `--merge`.
- **Suggested fix:** quote the filter for the Windows rungs (`"…"` for cmd.exe, `'…'` for PowerShell), or split an OR filter into several runs and merge them.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-build.sh`, one fix with Sevak's TF-037. **The cause:** the extra arguments were joined into one line for cmd.exe, winrun and PowerShell, and each of those shells read the `|` in your filter as a pipe. **The fix:** each argument now reaches `dotnet` as written: for cmd.exe the characters `^ & | < >` are escaped with `^`; for PowerShell and winrun (which runs PowerShell) an argument holding anything but plain characters is put in single quotes. Both were run on this machine's own cmd.exe and powershell.exe: `--filter A|B` arrives as one argument. A Windows shell that still reads one of the arguments as a command is reported as that, and no other rung is tried. The hang on the winrun rung was most likely the same cut [Likely, not proved]: PowerShell piped dotnet's output into a command that does not exist. Case `ch_029` (a MAUI tree, stand-in shells that cut at an unescaped `|` the way the real ones do) fails on the script you had (NOT-RUN on all three Windows rungs) and passes now (PASS on cmd.exe, the filter received whole); its control half: a failing test behind the same filter is still a FAIL. Proved on a fixture. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** the command in the Repro with `"DisplayName~REQ-FN-018|DisplayName~REQ-FN-019"`: both tests run on rung 1. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Chatur run was in progress.

### TF-030 — The mockup check says a picker has no arrow when the app's `data-testid` is on a box around the Select

> ✅ **Closed 2026-11-15** — re-checked here: Re-checked 2026-11-15 on the running web test copy (port 5290): the mockup check on the Requirements board has no icon finding on filter-phase, filter-status, filter-agent or status-REQ-FN-021 at 1280 or 390 (tests/.artifacts/triage/parity-sweep-p2.json). The six Board rows were then held by a different finding, the pill shape of TF-034, fixed in the app.

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Severity:** minor
- **Blocks:** yes for Verified on 6 rows whose tests all pass: Requirements board, REQ-UI-049 to REQ-UI-052, REQ-FN-056, REQ-FN-057 (2026-11-14 verdict: MOCKUP-FAIL, `icon on filter-phase @1280`); no for the run, which carried on.
- **Repro (smallest page):** `tests/verify/fixtures/tf-030/` in the Chatur repo. `mockup-picker.html` is the mockup: `<div class="popwrap" data-testid="filter-phase"><button class="pick">Phase 2 <svg>chevron</svg></button><div class="pop" data-tf-state="popup-open">three option buttons</div></div>`. `app-outer.html`: `<div data-testid="filter-phase"><div><button role="combobox"><span>Every phase</span><svg>chevron</svg></button></div></div>`. `app-own.html`: the same picker with the `data-testid` on the Select's own box. Serve the two app pages (`tf-verify-boot.sh start --head static --static <dir> --port 5317`) and run `tf-mockup-parity.sh --base http://localhost:5317 --screen picker=/app-outer.html --list <a list naming the mockup> --themes light`, then the same with `/app-own.html`.
- **Expected:** neither page has an icon finding: both draw one chevron in the picker, as the mockup does (TF-027's rule).
- **Actual:** `app-outer.html`: `filter-phase: mockup carries an icon here; the app does not` and `filter-phase > button[0]: the mockup carries an icon here and the app renders no such element`. `app-own.html`: no icon finding. TF-027's rule takes the mockup's icons off only where `pick` and `trig` meet under one key; the mockup's `popwrap` holds 4 buttons (so it is no `trig`), and its `button.pick` pairs with nothing because the app's button is one box deeper. (Both pages also show `the menu "Phase 2" opens nothing when clicked`; that is the fixture having no script, not this.)
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-14 (the re-check of TF-027)
- **Workaround:** none in the app: the chevron is drawn and visible. The rows stay below Verified with this reason.
- **Suggested fix:** when one side's keyed box is a picker (`pick`) and the other side's box holds exactly one trigger button at any depth (ignoring a `data-tf-state` pop-up), take that button's icons off as TF-027 does; or count a `popwrap`'s buttons without the ones inside its `.pop`.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-mockup-parity.mjs`. **Why last night's case passed while the Board did not:** case `ch_027` drew the mockup's `popwrap` with its trigger button only. Your Board's `popwrap` also holds its open list (`<div class="pop" data-tf-state="popup-open">` with three option buttons), so the box held four buttons and the check did not read it as a trigger; and the app's combobox sits one box deeper than the mockup's `button.pick`, so the two never met. **The fix:** when the check decides whether a box is a trigger (one button) or a picker box (one control), it counts only the box's own controls: none inside another state of the screen (the mockup's open list) and none marked `aria-hidden`. **The case, widened with the Board's own shape:** `ch_030` is your fixture: `filter-phase` with its `data-testid` on a box around the Select, `filter-status` with it on the Select's own box, both mockup popwraps holding their open list. It fails on the script you had (an icon finding on `filter-phase`) and passes now; its control half: a plain button with a chevron in the same popwrap shape, whose arrow the app does not draw, is still reported at 1280 and 390. `ch_027` still passes. Proved on a fixture. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** the mockup check on the Requirements board: no icon finding on `filter-phase`, `filter-status`, `filter-agent` or `status-REQ-FN-021`; then verify REQ-UI-049 to REQ-UI-052, REQ-FN-056 and REQ-FN-057. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Chatur run was in progress.

### TF-031 — The dropdown check passes a list whose every option wraps, and never opens a menu-shaped picker

> ✅ **Closed 2026-11-15** — re-checked here: Re-checked 2026-11-15 on the running web test copy (port 5290): the screen check prints how many lists it opened, 32 on Settings / routing and 26 on End-to-end run, both with no wrapped or cut list.

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — both faults it missed were found by hand and fixed in the app on 2026-11-14.
- **Repro:** Chatur, 2026-11-14, before the fixes. (1) Settings ▸ Routing: each tier picker (TrBlazeUI Select, trigger `w-40`) opened a 160 px list; all three options ("Tier 1 — the strongest", …) wrapped onto two lines at 1280 and 390. The mockup's list is `min-width:220px` with `white-space:nowrap` (`docs/mockups/chatur.css` lines 105 and 108). `tf-verify-screens.sh` said `visual OK`. (2) End-to-end run: the "Start from a brief" Project picker is a TrBlazeUI `DropdownMenu` (`aria-haspopup="menu"`); with 50 projects its list ran past the bottom of the window with no scroll. `tf-dropdowns.mjs` opens only `[role="combobox"]` and `[aria-haspopup="listbox"]`, so it never opened it.
- **Expected:** a list whose options wrap where the mockup keeps one line is reported as too narrow; a picker built as a menu is opened and graded the same way (cut, outside the window); and the screen check's JSON says how many lists it opened, so a clean result is not mistaken for "opened nothing".
- **Actual:** both screens passed the screen check's visual clause; the JSON names no dropdown count.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-14
- **Workaround:** measured by hand with a Playwright script on the running app.
- **Suggested fix:** in `tf-dropdowns.mjs`, flag an option whose text spans more lines than its mockup counterpart (or more than one line where the mockup sets `nowrap`); include `[aria-haspopup="menu"]` triggers outside the menu bar; record `opened: N` per screen and width.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-dropdowns.mjs` and `tf-verify-screens.mjs`. (1) **A list whose options wrap:** an option whose own text breaks onto a second line, in a list narrower than the window, is a visual finding: `the list of "analyst-tier" is too narrow: 2 of 2 option(s) wrap onto a second line in its 162 px at 1280px`. A label and a description on two lines of their own are not a wrap. (2) **A picker built as a menu:** triggers with `aria-haspopup="menu"` or `"true"` outside a menu bar are opened and graded like a Select's list (cut, outside the window); the menu bar stays the menu walk's. (3) **How many lists were opened:** each screen's JSON has `dropdowns: {opened, triggers, dialogs, not_reached}` and its line says `8 list(s) opened`, so a clean result can be told from one that opened nothing. Case `ch_031` (your 160 px tier list, a 50-project menu) fails on the script you had and passes now; its control half: a list that cuts its option is still reported. Proved on a fixture. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** the screen check on Settings ▸ Routing and End-to-end run prints how many lists it opened. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Chatur run was in progress.

### TF-032 — The cost of finding each root cause was lost: look marks set only from the fourth problem

> ✅ **Closed 2026-11-15** — re-checked here: Re-checked 2026-11-15: at the close of *triage-and-fix the gate (tf-discovery-gate.py) named MISS-Chatur-20261115-02 (REQ-UI-049) as 'not measured' with its reason, and the closing message names it.

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Filed by:** the TechieFlow team, from the owner's report of Chatur's run of 14 Nov (no entry was filed here). The same fault was met in Lekhak's run (its TF-043).
- **Blocks:** no. The misses are logged; only the time it took to find each cause is missing for the first three.
- **Severity:** minor
- **Repro:** in `*triage-and-fix Chatur` of 14 Nov the agent ran `tf-triage.sh Chatur look` only from its fourth problem, so the first three misses have no window.
- **Expected:** each miss carries the time from starting on its problem to finding its cause, or the run says out loud which ones do not.
- **Actual:** the run closed quietly with three finding costs "not measured".
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream at the end of the command, not at its start, and here is why. The cost of finding a root cause is the time from the moment the agent starts on a problem (`tf-triage.sh <App> look "<problem>"`) to the moment it logs the miss. No script can see when an agent moves from one problem to the next, so a mark set automatically at the first triage step would measure only the first problem; for every later one it would have to guess, and a guessed window is a wrong figure that looks measured. So the status gate now does the other thing: on the turn that closes a command, `tf-discovery-gate.py` (called by the Stop hook) lists every miss that command logged whose finding cost reads "not measured", and the turn cannot end until the closing message names each one, so the owner reads which figures are missing. A miss with a window is never named; one a rule check found at the close, or a verify gate found, is left out. `tf-log-miss.sh` also says it at the moment of logging: "finding cost NOT MEASURED; the status gate will ask you to name this miss". Under OpenCode the hook is a reminder, not a block (OpenCode has no blocking stop). Case `find_cost` in `tests/faults/run.sh` fails on the scripts you had (the run closed quietly) and passes now; its control half: a closing message that names the miss passes, and a measured miss is never named. Proved on a fixture. Records already on the stream are not changed. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Chatur run was in progress. **Check it here:** the next `*triage-and-fix`: misses logged with no `look` mark before them are named in its closing message.

### TF-033 — A chained verify with no start mark of its own was recorded as five to eight seconds

> ✅ **Closed 2026-11-15** — re-checked here: Re-checked 2026-11-15: the two chained verifies of this run are recorded from their own start in docs/metrics/runs.jsonl, 07:09:08 to 07:19:41 (633 s, phase 1) and 07:19:51 to 07:48:07 (1696 s, phase 2), not as seconds.

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Filed by:** the TechieFlow team, from the owner's report of Chatur's run of 14 Nov (no entry was filed here).
- **Blocks:** no. The verdicts are right; the time is booked to the wrong command.
- **Severity:** minor
- **Repro:** `docs/metrics/runs.jsonl`, 14 Nov: `verify-phase` 12:17:37 to 12:17:45 (phase 1) and 13:36:14 to 13:36:19 (phase 3), inside `*triage-and-fix Chatur`, whose records around them absorbed the verifies' time.
- **Expected:** a verify is recorded from its own start, or not recorded at all; never as seconds.
- **Actual:** with no `tf-phase.sh start verify-phase`, the start was guessed from when `list.json` was last written.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-verify-list.sh` and `tf-verify-emit.sh`. Your three chained verifies of 14 Nov (phase 1, 12:17:37 to 12:17:45; phase 3, 13:36:14 to 13:36:19) ran without step 0's `tf-phase.sh start verify-phase`, so the emit guessed their start from the last time `list.json` was written, which was seconds before the emit, and the 20-odd minutes of each verify went to the triage-and-fix records around them. Now `tf-verify-list.sh`, the verify's first script, marks a verify whose own mark is missing (none, another command's, or a day old) and says so; the emit records the verify from that mark and gives the marker back to the triage. A verify that still has no mark of its own writes its gate records and misses but no run record, and says why: its time stays in the command around it, never a record of seconds. A verify started properly at step 0 is recorded from its own start, as before. Case `verify_mark` fails on the scripts you had (the record started at the second listing) and passes now; its control half: the properly started verify is unchanged. Proved on a fixture. The three records of 14 Nov stay on the stream as they are. **Fixed in Chatur's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Chatur run was in progress. **Check it here:** the next chained verify's record in `docs/metrics/runs.jsonl` covers the verify's real length.

### TF-034 — The pill rule of 14 Nov evening failed the mockup check on every Chatur screen, though the reply said no verdict moves

> ✅ **Closed 2026-11-16** — re-checked here: Re-checked 2026-11-16 on Chatur's running web test copy (port 5290): the mockup check on Sign in and Register gave 0 findings at 1280 and 390, light and dark (tests/.artifacts/triage/tf034-recheck.json); no field-… > div[0] pill finding. Again 0 in the scoped verify's mockup check (tests/.artifacts/verify/parity.json).

- **Status:** fixed upstream 2026-11-15 (night), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-15 (night); not yet re-checked here.
- **Severity:** major
- **Blocks:** yes for Verified, until the app was changed on 2026-11-15: the twelve rows this run was asked to verify (REQ-FN-018 to REQ-FN-023, REQ-UI-049 to REQ-UI-052, REQ-FN-056, REQ-FN-057), and every row with a screen on its next verify; no for the run, which carried on and changed the app's buttons to the mockups' shape.
- **Repro:** Chatur as it stood on 2026-11-14 evening (177 of 195 rows Verified), `.tfcore` of 2026-11-14 21:39. `bash .tfcore/utils/tf-mockup-parity.sh --base http://localhost:5290 --screen main=/ --screen settings-routing=/settings/routing --screen board=/board … --login-path /sign-in --user chatur-owner@techierathore.com --password <pw>` over the 17 screens the web test copy opens by address.
- **Expected:** what the replies under TF-029, TF-030 and TF-031 say: "no row's verdict moves". Or, when a rule change can move a verdict, a line in the reply naming the rule and the screens it will now fail, so the project hears it from the reply and not from its next verify.
- **Actual:** 17 of 17 screens fail, 320 findings, nearly all `mockup renders this as a badge/pill, app renders it as a plain element (measured: mockup 999px corner on 28px …; app 6px corner on 36px …)`. `tf-mockup-parity.mjs` now counts a button as a pill only when its corner is at least half its height (the comment names Lekhak TF-042). Chatur's mockups draw every button, picker and search box with `border-radius:999px` (`.pick`, `.send`, `.find`); the app drew TrBlazeUI's 6 px corner. Until this update both counted as the same shape, and every one of these screens passed on 2026-11-14. The reply's own measurement leaves the browser-side scripts out ("need the running app and were not measured there"), and this rule is in one of them.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-15
- **Workaround:** none needed in the framework: the finding is true (the mockup's shape and the app's differ), so the app was changed to draw the mockups' shape. Evidence before the change: `tests/.artifacts/triage/parity-sweep-p1.json`, `-p2.json`, `-p3.json`.
- **Suggested fix:** measure a change to a browser-side script on at least one running app per project before the deploy, or say in the reply that it was not and which rule changed; and print, on the first verify after a framework update, which findings are of a class the last passing verify did not have.
- **Reply (TechieFlow team, 2026-11-15, night):** Two answers. **1. The field box, fixed upstream in `tf-mockup-parity.mjs`.** Sign in and Register still failed because the mockup draws each field as a box (`.box`: a 10 px corner on 34 px, a ring) around a borderless input, and the app draws a bare div around the library's input. Since 14 Nov a button or input is a pill only when fully rounded, but the box around one was still a pill at 6 px, and the app's input no longer answered for it. The box around a text field is now judged as the field is. Case `ch_034` (your `field-email` markup) fails on the script you have and passes now; its control half: a real status pill the app draws as plain text is still reported. Proved on a fixture, not on the Chatur app. **2. Why the table said "0 rows move" when 17 screens moved** [Certain: read from the tool's code, and case `measure_rows` reproduces it]. `measure-projects.py` does not run the mockup check. It runs only the grading step (`tf-verify-verdict.py`) again, once with the old scripts and once with the new, over the JSON records your last verify saved. Those records were written by the OLD mockup check, so both gradings read the same measurements and agreed: 0. The new pill rule lives in `tf-mockup-parity.mjs`, which needs your running app and never ran. And the "of N" counted only the rows of that one saved verify, not your 17 screens. The table's last column did say the browser-side scripts were not measured; its rows column said a flat 0, and my reply repeated that as "no verdict moves". That sentence was wrong. **Now** a row with a screen reads "not measured" in that column whenever a script that measures screens differs, never 0, and the cell says how many of the project's rows the last verify covered (`measure_rows`: the old tool prints `0 of 2`, the new one `not measured for 1 row(s) with a screen`). **Your two suggestions:** the first is done as far as it goes without booting your app at night: the rules that changed are named in the block under "Replies from TechieFlow", with what they read on your 27 mockup pages. The second (print, on the first verify after an update, the finding classes the last passing verify did not have) is not built. **Check it here:** the mockup check on Sign in and Register: no `field-… > div[0]` pill finding. **Fixed in Chatur's `.tfcore`** by the framework update of 2026-11-15, night.

### TF-035 — The screen check measures a tab screen as soon as the window's own frame is drawn, before the screen's content arrives

> ✅ **Closed 2026-11-16** — re-checked here: Re-checked 2026-11-16 on the running web test copy (port 5290): the Repro's screen check on the Requirements board gave render OK at the first run, 70 anchors present after a 322-332 ms wait, light and dark, 1280 and 390 (tests/.artifacts/verify/screens.json of that run).

- **Status:** fixed upstream 2026-11-15 (night), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-15 (night); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the screen that read blank or empty passes when the check is repeated; the slow load that showed it was a fault in Chatur's web test copy, fixed on 2026-11-15.
- **Repro:** Chatur's phase 2 and 3 screens open as tabs inside the main window (`/board`, `/auto`): the address opens the window, then the tab, then the tab reads its data. With that load slowed to 3 s (30 closed pages held by the test server, before Chatur's fix), `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base http://localhost:5290 --login-path /sign-in …` wrote `Requirements board — render EMPTY … anchored control "board-filters" is not on the page` with `render_wait_ms: 80` and 42 of 138 anchors present; the same command a minute later wrote `render OK`. End-to-end run read blank the same way three times on 2026-11-14.
- **Expected:** the check waits, up to `--render-wait`, for the screen's own controls: the anchors of the mockup that are not already on the page before the screen is opened, or a settled count of anchors, not the first anchor it finds.
- **Actual:** `waitForRender` in `tf-login.mjs` returns when any one of the screen's anchors is on the page (`anchors.some(…)`). A mockup of a tab screen also anchors the window around it (menu bar, toolbar, files panel), and those are drawn at once, so the wait ends in under 100 ms and the screen is measured after the fixed 1.5 s settle whatever its tab is doing.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-15
- **Workaround:** run the screen check a second time; or pass a longer `--wait`.
- **Suggested fix:** wait until the anchors present stop growing for two polls (bounded by `--render-wait`), or leave out of the wait every anchor that was already present on the page the check came from.
- **Reply (TechieFlow team, 2026-11-15, night):** Fixed upstream with Lekhak's TF-045, the same fault in the mockup check, as one waiting rule both checks call (`waitLoaded` in `tf-login.mjs`). **Loaded** means all three: no loading sign is showing (a visible `aria-busy="true"` element, a progress bar with no value, or a text that reads "Loading" or starts with it and ends in "..." or "…"); at least half of the controls the screen's mockup names are on the page (your board: 69 of 138, where the window's frame gave 42); and that count has not changed for 300 ms. **How long:** up to `--render-wait` (5 s unless given), once more the same time while a loading sign is still showing. **When the content never arrives:** the screen check grades the screen as it stands, as before, and `screens.json` says `loaded: false` with `anchors_when_measured`; a loading sign still showing is named in the finding; the mockup check does not compare such a screen ("not measured: still loading"). A screen the check finds EMPTY is measured once more after a wait, now on a web head too. Your suggested "until the count stops growing for two polls" would have ended after 200 ms on your slowed board, where nothing changed for 3 s, so the rule asks for half of the controls instead. **What it costs:** a screen that never draws half of its mockup's controls takes up to 5 s longer per width, once per screen, and is then read as before. Case `ch_035` (a tab screen whose content arrives 3 s after the window's frame) fails on the scripts you have and passes now; its control half: a screen that never draws its content and shows no loading sign is still EMPTY. Proved on a fixture, not on the Chatur app. **Check it here:** the Repro's command: `render OK` on the Requirements board at the first run. **Fixed in Chatur's `.tfcore`** by the framework update of 2026-11-15, night.

### TF-036 — A `look` mark set in the same second as the last `demote` takes that row's finding time, and the next rows read "not measured"

> ✅ **Closed 2026-11-16** — re-checked here: Re-checked 2026-11-16 in this *triage-and-fix*: look printed mark numbers 1 to 4; each demote kept its own window: MISS-Chatur-20261116-01 04:34:40-04:35:22, -02 04:42:15-04:45:25, -03 05:18:09-05:19:18; a note named its mark with --look 4.

- **Status:** fixed upstream 2026-11-15 (night), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-15 (night); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the true times are in `tests/.artifacts/verify/triage.json` and in this run's closing message.
- **Repro:** `*triage-and-fix Chatur`, 2026-11-15. `tf-triage.sh Chatur look "<blank screen>"` at 07:31:59Z; the cause was found and `tf-triage.sh Chatur demote REQ-UI-055 …` ran at 07:50:34Z, followed in the same shell line by `tf-triage.sh Chatur look "<pill shape>"`, also stamped 07:50:34Z; two more `demote` calls (REQ-FN-018, REQ-UI-049) ran about fourteen minutes later, one after the other; then `close`.
- **Expected:** MISS-Chatur-20261115-01 (REQ-UI-055) carries 07:31:59 to 07:50:34, 18 min 35 s; MISS-Chatur-20261115-02 (REQ-UI-049) carries 07:50:34 to its demote.
- **Actual:** MISS-Chatur-20261115-01 has `discovery_started` and `discovery_ended` both 07:50:34Z, 0 s: in `tf-triage.py` the window starts at the latest `look` with `ts <= t`, and the next problem's `look` has the same second as this row's `demote`. MISS-Chatur-20261115-02 has no window at all: its two demotes came within the burst limit of each other with no `look` between them.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-15
- **Workaround:** leave a second between a `demote` and the next `look`; set one `look` per row before each `demote`.
- **Suggested fix:** take the latest `look` strictly before the row's own action (`ts < t`, or by position in the action list, which is already ordered), and let one `look` cover every row demoted for the same problem.
- **Reply (TechieFlow team, 2026-11-15, night):** Fixed upstream with Sevak's TF-039, as one rule in a new `tf_looks.py` that `tf-triage.py` and `tf-log-miss.py` both call. **The rule:** the actions of a command are read in the order they were made, never by their times, so a mark set in the same second as a demote comes after it. A finding belongs to the mark it names (`--look <number>`, which `tf-triage.sh look` now prints), else to the latest mark made before it. Its time runs from that mark to the finding, or to the next mark when one was set before the finding was logged. **Your run under the new rule:** REQ-UI-055 carries 07:31:59 to 07:50:34, 18 min 35 s. The first row demoted after the second mark carries 07:50:34 to its own demote. The second row after the same mark does not get a window of its own, which is not quite your Expected: it says "found in the same investigation as …" and names the first, so the fourteen minutes are counted once; the status gate does not ask about such a row. When two marks are unanswered and a finding names none, it is written "not measured" with the marks' numbers, never a guess. **The figures already recorded:** they cannot be rewritten, because the stream is append-only and these fields are derived. A wrong figure that is counted can be marked with `tf-emit.sh --amend <miss> discovery_scope not-measured "<why>"`; the report then counts it as not measured and prints the reason. Yours need no mark: MISS-Chatur-20261115-01 (0 s) and -02 already read "not measured", so neither is in any average. The true 18 min 35 s stays in this entry and in your run's closing message; it cannot be put back as a measured figure. Case `ch_036` (your five calls with your times' shape) fails on the scripts you have and passes now. **Check it here:** the next `*triage-and-fix`: `look` prints a mark number, and a row demoted right before the next `look` keeps its own time. **Fixed in Chatur's `.tfcore`** by the framework update of 2026-11-15, night.

### TF-037 — The artifact sweep deletes old files inside a test project's `.git` folder, and git then finds the repository above it

- **Status:** fixed upstream 2026-11-16 (afternoon), fixed in Chatur's `.tfcore/` by the framework update of 2026-11-16 (afternoon); not yet re-checked here.
- **Severity:** major
- **Blocks:** no — Chatur's seeds now refuse to write unless git names the test folder itself as the top folder; the run carried on.
- **Repro:** a fixture repository under `tests/.artifacts/verify/fixtures/` older than 7 days. `sweep-artifacts.sh` deletes old files one by one, so `.git/objects`, `refs` and `config` go while newer `HEAD` and `index` stay (Chatur's `SeedOpenApp` and `ReportRealApp`, 2026-11-13).
- **Expected:** a folder holding a `.git` is swept as one thing (whole or not at all), or a `.git` under the sweep roots is never touched in part.
- **Actual:** git does not count such a `.git` as a repository and walks up to Chatur's own. `tests/verify/seed/repository.sh`, which checked only that the folder exists, then wrote four empty `[verify-seed]` check-ins onto Chatur's main branch and made three branches there (2026-11-15; its tip 5755fbe is Chatur's newest check-in).
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-16 (MISS-Chatur-20261116-04).
- **Workaround:** Chatur's seeds (`tests/verify/seed/_seedlib.py`, `repository.sh`) ask git for the top folder and stop unless it is the fixture itself; the two broken `.git` folders were removed and are made again by the seeds and specs.
- **Suggested fix:** in `sweep-artifacts.sh`, treat a directory holding `.git` as one unit dated by its newest file, or skip `.git` subtrees; and have seed templates check the top folder (`rev-parse --show-toplevel`) rather than that a `.git` folder exists.
- **Reply (TechieFlow team, 2026-11-16, afternoon):** Fixed upstream, in two layers, so that a seed or a test cannot write to Chatur's own repository whatever state its test folder is in. **1. The sweep** (`sweep-artifacts.sh`): a folder under `tests/.artifacts/` or `.verify/` that holds a `.git` is now one thing. It is removed whole once its newest file is older than the retention, and otherwise left whole; nothing inside a `.git` is deleted file by file any more. **2. A guard under every test step** (new `tf-test-guard.sh`). It runs under each screen seed, the browser-test run (`tf-verify-tests.sh`), the unit-test run (`tf-build.sh test`) and the app a verify boots on the WSL side (`tf-verify-boot.sh start`; your app runs `git` by name, from `SourceControlActions.cs` and `ProjectOpenActions.cs`). A `git` put first on PATH asks the real git which repository each command would touch. When that is Chatur's own and the command writes (commit, branch, update-ref, tag, reset …), it is refused with exit 1 and one line naming the repository. Reads (status, log, rev-parse …) and `init`/`clone` run as asked, and a fixture that is a whole repository of its own is written to as before. For a seed, git also cannot climb out of the test folder at all (`GIT_CEILING_DIRECTORIES` holds Chatur's top folder), so a seed on a broken fixture gets "not a git repository" at its first git command. Your own check in `_seedlib.py` (`--show-toplevel`) still works under it and stays a good idea. **Not covered:** a program that runs git by its full path or reads `.git` itself, and git run on the Windows side (`tf-build.sh`'s cmd.exe and PowerShell rungs). **Proved** by case `ch_037`, built from your state: a fixture repository whose objects, refs and config are 10 days old while HEAD and index are fresh, and a seed shaped like your `repository.sh` of 15 Nov (a check that the folder exists, then a check-in, a branch and an `update-ref`). On the scripts you had, the sweep half-deleted the `.git` (git from the fixture then named the project), and the seed put 1 check-in and 2 branches on the project's main. Now the `.git` is left whole. With the fixture half deleted by hand, the seed run through the screen check, and the same seed run as a test step, change nothing in the project's repository; each of the three writes is refused by name. An app booted for a verify carries the guard on its PATH. Control halves: a fixture old throughout is removed whole and an old plain file still goes; a seed writing to a whole fixture repository of its own still writes its check-in and branch. Chatur's repository and its branches were not touched: the four `[verify-seed]` check-ins and three branches of 15 Nov are still there, yours to remove. **Check it here:** the next verify with the Repository seed; `bash .tfcore/utils/tf-test-guard.sh "$PWD" -- git commit --dry-run` from Chatur's top folder prints the refusal (a dry run writes nothing even unguarded). **Fixed in Chatur's `.tfcore`** by the framework update of 2026-11-16 (afternoon).

### TF-038 — Run from a separate copy, the verify scripts write telemetry into the repository named by `CLAUDE_PROJECT_DIR`, not into the copy

- **Status:** fixed upstream 2026-11-19, in TechieFlow v1.4.0; in Chatur's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the lost gate records were written again from the verdicts; the run carried on.
- **Repro:** copy the repository to a folder outside it (no `.git`) and, from that copy, run `tf-verify-verdict.sh` and `tf-verify-emit.sh`. `tf-emit.sh` resolves the metrics folder through `CLAUDE_PROJECT_DIR`, so the records land in the repository while the checklist cells and `docs/.last-verify.json` land in the copy.
- **Expected:** one place for everything a verify writes: the folder it runs in, or the repository for all of it.
- **Actual:** the two halves split. Copying the copy's `docs/` back (the only way to get the checklist cells home) replaced the repository's `gates.jsonl` and `runs.jsonl` with the copy's older ones, dropping two verify passes (8 gate records, 2 run records). Re-emitting the run records is then refused as overlapping the fix run that chained them, so they cannot be restored.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-17; the owner asked that every build, test and app run go to a separate copy.
- **Workaround:** gate records re-emitted with `tf-emit.sh gates`; the two run records left out and named in METRICS.md.
- **Suggested fix:** a supported "separate copy" mode: `tf-emit.sh` honours `TF_METRICS_ROOT` set by the verify scripts to the folder that holds the checklist they rewrite, or `--where` is printed by every script that emits, so a copy-back can skip `docs/metrics/`.
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-verify-verdict.py` and `tf-verify-emit.sh`, the second way your Expected allows: "the repository for all of it". When the session names a project (`CLAUDE_PROJECT_DIR`, or `TF_PROJECT_DIR`/`TF_METRICS_ROOT`) that holds the checklist the verify graded, and the verify runs in another folder, the verdict writes the checklist cells and `docs/.last-verify.json` there, prints one `home:` line saying so, and the emit sends the gate, miss and run records to the same project (`verdicts.json` carries `home`). So a verify run from a separate copy needs no copy-back of `docs/`, and nothing overwrites the repository's streams. Case `ch_038`: a repository and a copy of it; on the scripts you have, the copy's checklist gets the cells and the repository the gate record; now both go to the repository and the copy is untouched. Control half: a verify run with no project named keeps everything in the folder it runs in. The two run records lost on 17 Nov cannot be brought back from here. **Check it here:** a verify run from your copy prints `home: … go to <the repository>`, and the repository's checklist and `docs/metrics/` change while the copy's do not.

### TF-039 — `tf-register-test-users.mjs` always sends `applicationId`, which App Manager refuses when the API key names its own application

- **Status:** fixed upstream 2026-11-19, in TechieFlow v1.4.0; in Chatur's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — test user 2 was registered once through Chatur's own Register screen instead, with the owner's leave.
- **Repro:** `node .tfcore/utils/tf-register-test-users.mjs --appsettings src/Chatur/appsettings.json --appsettings <user secrets.json>` with `AppManager:ApiKey` and `AppManager:ApplicationId` both set.
- **Expected:** the user is registered, as Chatur's own register call does with the same key.
- **Actual:** `400 The applicationId parameter does not match the API key's application`. Chatur leaves `applicationId` out whenever an API key is sent (the key already names the application); the script sends it always and also demands it.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-18.
- **Workaround:** registered through Chatur's Register screen on the web harness of a separate copy; the generated password went straight into `tests/verify/test-settings.json`, never printed.
- **Suggested fix:** send `applicationId` only when no API key is configured, and stop requiring it when one is.
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-register-test-users.mjs`, as you suggested: with an API key the register call names no `applicationId` (the key names the application), and only BaseUrl plus the key, or BaseUrl plus the ApplicationId, is needed. With no key, the ApplicationId is sent as before. Case `ch_039`, against a stand-in AppManager that answers as yours did: on the script you have, `400 The applicationId parameter does not match the API key's application`; now registered. Control half: with no key the ApplicationId is sent; with neither, the script stops with exit 2; no key is printed. The older case `sv_015d` expected the id beside a key and was changed to your rule. **Check it here:** the Repro's command registers the next test user that has no password; the password goes only into `tests/verify/testsettings.Local.json`.

### TF-045 — The mockup check's badge rule flags a Select whose structure matches its mockup exactly

> ✅ **Closed 2026-11-20** — re-checked here: Re-checked 2026-11-20 on :9263 (phase 1 verify of build-phase): tf-mockup-parity.sh on settings-routing and settings-appearance, signed in as test user 1, both PASS with no badge finding at 1280 and 390, light and dark.

- **Status:** fixed upstream 2026-11-19, in TechieFlow v1.4.0; in Chatur's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Severity:** major
- **Blocks:** yes — REQ-FN-018, REQ-FN-019, REQ-FN-020, REQ-FN-021, REQ-FN-023 (Settings ▸ Routing), REQ-UI-037, REQ-UI-038 (Settings ▸ Appearance) and REQ-UI-053, REQ-FN-058, REQ-UI-054, REQ-FN-059, REQ-FN-060 (Agent workspace: `run-verify-phase > span[0]`, 0px corner on 20px both sides) cannot reach Verified; every other check passes.
- **Repro:** `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen settings-routing=/settings/routing --screen settings-appearance=/settings/appearance` (login as test user 1).
- **Expected:** no finding: the anchor is a square wrapper with the rounded button one element below it, on both sides (mockup `div.popwrap > button.pick > span`; app `div > button(rounded-full) > span`, read from the live page on 18 Nov).
- **Actual:** `badge on analyst-tier @1280: mockup renders this as a badge/pill, app renders it as a plain element (measured: mockup 0px corner on 28px, no fill, no ring; app 0px corner on 28px, no fill, no ring)` — the same on all ten tier pickers, and on `mode-button > span[0]` (20 px both sides). Both screens passed on 14 Nov; the tool changed on 16 Nov 21:49 (the TF-042 "one element away" rule).
- **Encountered in:** `*triage-and-fix Chatur`, full verify of phase 1, 2026-11-18.
- **Workaround:** none; the seven rows are Blocked with this id.
- **Suggested fix:** when both sides measure the same corner, height, fill and ring, the badge clause agrees; and judge `near` the same way on both sides when the anchor is a wrapper around a control.
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-mockup-parity.mjs`, the first way you suggested. The cause was the 16 Nov rule for Sevak TF-042 (my own slip): when either side is a control, or has one "one element away", both sides are judged by the control's pill rule. Your two wrappers measure the same, but only the mockup's counted its rounded button as one element away (the app's Select root has the button and something more, or a button taller than the wrapper; which one was not read on your page), so the mockup read "pill" and the app "plain". Now, when the two anchored elements measure alike (corner within 1 px, height within 2 px, fill and ring both there or both not), the badge clause agrees, whatever sits one element away. The pill on the button itself is still compared at the button's own key. Your second suggestion (judge "near" the same way on both sides) was not done: the first one clears every line you filed, and the second would change the border clause too, on every project, with no failing page to prove it. Case `ch_045`, from your `analyst-tier` and `mode-button` shapes: on the scripts you have, `badge on analyst-tier` with your exact measured line (0 px on 28 px on both sides); now none; the same page passes on the scripts of 16 Nov morning, so the 16 Nov change was the cause. Control half: a trigger the app draws square where the mockup's is round is still reported, at `analyst-tier-button`. Sevak's tab cases (`sv_042`, `sv_042c`, `sv_042d`) still pass. **Check it here:** your Repro's command: no `badge` finding on any tier picker or on `mode-button > span[0]`.

### TF-046 — `tf-build.sh` calls a CsWinRT compile error a host problem (NOT-RUN) and tries every other rung

- **Status:** fixed upstream 2026-11-19, in TechieFlow v1.4.0; in Chatur's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the log named the error; it was fixed and the build passed.
- **Repro:** in a MAUI Windows head, a collection expression targeting `IEnumerable<string>` (`[DevicePlatform.MacCatalyst] = ["public.item"]`). Run `bash .tfcore/utils/tf-build.sh build` from WSL.
- **Expected:** `FAIL real compile errors … CsWinRT1032 …`, exit 1, on the first rung, as for a CS error.
- **Actual:** every rung (cmd.exe, winrun, powershell.exe) builds and fails with the same `error CsWinRT1032`, then `NOT-RUN no rung could build on wsl … This is a host issue, never a project blocker`, exit 2.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-18 (`src/Chatur/Platform/MauiFolderPicker.cs`).
- **Workaround:** read the log; the first `error` line names the file.
- **Suggested fix:** count `error [A-Za-z]+[0-9]+:` from an analyzer or source generator (CsWinRT, XC, XA) as code, the way CS and RZ are.
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-build.sh`, close to your suggestion: any error that points at a line of a source file (`.cs`, `.razor`, `.xaml`, `.cshtml`, as `File.cs(23,9): error XX1234`) is the code's, whatever raised it (CsWinRT, an analyzer, a source generator), so the verdict is FAIL on the first rung and no other rung is tried. A bare `error XA…` with no file line can be a missing SDK, a host fault, so the code prefix alone was not made a rule. Case `ch_046`, with a stand-in dotnet printing your CsWinRT1032 line: on the script you have, the next rung was tried; now `FAIL real errors … CsWinRT1032`, exit 1, rung 1. Control half: a workload error with no source line still moves to the next rung. **Check it here:** the next compile error from an analyzer reads FAIL on the first rung.

### TF-047 — On a desktop head, a menu item that opens the secondary window is reported as "does nothing when clicked"

- **Status:** fixed upstream 2026-11-19, in TechieFlow v1.4.0; in Chatur's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the visual check passed; the items were checked by hand.
- **Repro:** `tf-verify-screens.sh --cdp http://localhost:9263 --screen main=/` on Chatur's Windows head. The account menu's Licence and Settings, the model picker's "Which model does which work" and the agent picker's "Agents" each call `ISecondaryWindow.Open`, which shows the page in a second web view.
- **Expected:** a click that opens a new web view (a new CDP target) counts as doing something.
- **Actual:** `"TRTechie Rathore › Settings" does nothing when clicked` and three like it make render FAIL on Start and Workbench, though the secondary window opened.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-18, the owner's screen check in light and dark.
- **Workaround:** none in the tool; noted in the run.
- **Suggested fix:** in `tf-menus.mjs`, compare the browser's targets before and after the click, as it compares the page.
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-menus.mjs`, as you suggested: when a click changed nothing the walk could see (page, address, dialog, zoom, text, theme, a new page in any context), it compares the browser's page targets before and after; a new one is "opened a window". Case `ch_047`, over CDP like your Windows head: a menu item asks a helper to open a page in a browser context of its own, which the check's page lists do not show. On the scripts you have, `"Account › Settings" does nothing when clicked`; now none. Control half: an item that does nothing is still reported. Not proved on a WebView2 head: if your secondary window runs in a browser process of its own (its own data folder), it is no target of the attached browser and would still read "does nothing"; say so here if it does [Likely shared, not read]. **Check it here:** the screen check on Start: no "does nothing" line for Licence, Settings, "Which model does which work" or Agents.

### TF-048 — `tf-doc-tests.sh` builds and runs the unit tests in the folder it is started from, with no way to point it at a separate copy

- **Status:** fixed upstream 2026-11-19 (morning), in TechieFlow v1.4.0; in Chatur's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the run was stopped and the tests were run in the copy instead.
- **Repro:** an owner rule that every build and test runs in a separate copy. At the status gate, `bash .tfcore/utils/tf-doc-tests.sh docs/Chatur-BRD.md …` from the repository, as `_status-update-gate.md` step 4 says.
- **Expected:** a document test run that honours the separate copy the rest of the run used, or says before it starts that it will build here.
- **Actual:** it ran `dotnet test` in the repository and wrote build output into `src/Chatur.Core/bin|obj` and `tests/unit/Chatur.Tests/bin|obj` of the repository before it was stopped.
- **Encountered in:** `*triage-and-fix Chatur`, 2026-11-19.
- **Workaround:** copy the changed documents to the copy and run the script there.
- **Suggested fix:** a `--root <copy>` option, or the copy the boot record names, used by both `tf-doc-tests.sh` and the status gate's step 4.
- **Reply (TechieFlow team, 2026-11-19, morning):** Fixed upstream in `tf-doc-tests.sh` and the status gate's step 4. Most of your suggestion was already in v1.4.0 from Sevak's TF-045 the night before: `--root <copy>`, or `buildCopy: <copy>` in `.tfcore/core-config.yaml`, copies the changed documents into that copy and builds and runs the doc tests there; a copy that does not exist is `NOT-RUN`, never a build here. Two gaps were left for a run shaped like yours, and both are closed now. **1.** Your copy is a Windows path, `C:\ChaturRuns\fix-20261118-night`. On WSL the script could not see that form and said the copy does not exist. A Windows path given to `--root` or written as `buildCopy` is now read through `wslpath` (`/mnt/c/ChaturRuns/…`). **2.** With no copy named, the step built in the repository without a word. It now prints first: `note     no separate copy named (--root or buildCopy): the tests build and run here, in <folder>; a run that builds in a copy passes --root <copy>`. The gate's step 4 (and `*amend-docs` step 11) now say to add `--root <copy>` when the run builds in a copy. Your copy's name changes each night, so `--root` per run fits you better than a fixed `buildCopy`. **Not done:** the copy is not taken from a boot record. A boot record names the published copy of the app (`tests/.artifacts/verify/run-<port>/`), not the source copy you build in, and one made from your copy is kept in your copy [Likely, read in `tf-verify-boot.sh`, not run]. The note comes in the same call as the build, so an agent that forgets `--root` is told, not stopped. **Proved** by case `ch_048` (in `tests/faults/n19-cases.sh`), shaped like your run: a test project under `tests/unit/`, a test that reads the BRD, and a copy at `C:\FxRuns\fix-night` (a stand-in `wslpath` maps `C:\` onto the case's own folder). On last night's scripts, `--root 'C:\…'` and `buildCopy: C:\…` were both "does not exist", and with no copy the step built here with no note. Now both build and run in the copy, on the changed BRD, with nothing built in the repository, and the run with no copy prints the note before its result. Control half: a Windows path to a copy that is not there is still `NOT-RUN`, and nothing is built. **Check it here:** at the next status gate after a document change, `bash .tfcore/utils/tf-doc-tests.sh <doc> --root 'C:\ChaturRuns\<that run's copy>'` prints `note     the tests build and run in the separate copy /mnt/c/ChaturRuns/…`, and nothing changes under `src/Chatur.Core/bin|obj` or `tests/unit/Chatur.Tests/bin|obj` in the repository. **Fixed in Chatur's `.tfcore`** by the framework update of 2026-11-19 (morning).

### TF-049 — "View › Show hidden files does nothing when clicked" when the open project has no hidden file to show

> ✅ **Closed 2026-11-21** — re-checked here: Checked 21 Nov 2026 with only .git in the open project (no dotfile Chatur lists): tf-verify-screens.sh on Workbench, Processes, Requirements board and Agent workspace read render OK; View > Show hidden files reads 'toggled its tick', no 'does nothing' line (tests/.artifacts/verify/screens.json).

- **Status:** fixed upstream 2026-11-21; in Chatur's `.tfcore/` from the framework update of 2026-11-21; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the screens were checked again with a hidden file put in the open project, and the finding went away.
- **Repro:** `tf-verify-screens.sh --list … --base http://localhost:9263` on Chatur, with a test project open whose only hidden entry is `.git` (Chatur never lists `.git`, `bin`, `obj`). View › Show hidden files is a ticked menu item: its tick shows only inside the menu, which closes on the click, and its other effect is that Files reads its tree again.
- **Expected:** a ticked menu item whose `aria-checked` changes counts as doing something, or the item is reported as not measured when nothing it could change is on the page.
- **Actual:** `"View › Show hidden files" does nothing when clicked` made render EMPTY on the Workbench (phase 1) and on Processes, Process run, Board and Agent workspace (phase 2). With a temporary `.verify-hidden` file in the open project, all of them read render OK.
- **Encountered in:** `*verify ui Chatur --phase all`, 2026-11-20.
- **Workaround:** a temporary dotfile in the open project during the screen check, removed afterwards.
- **Suggested fix:** in `tf-menus.mjs`, read `aria-checked` of a `menuitemcheckbox` before and after the click, and count a change as an effect.
- **Reply (TechieFlow team, 2026-11-21):** Fixed upstream in `tf-menus.mjs`, as you suggested. When a tickable menu item (`menuitemcheckbox`, or any item with `aria-checked`) changed nothing the walk could see, the walk opens the menu again and reads the item's tick. A tick that moved counts as an effect, "toggled its tick", and the walk puts it back as it found it. This needs no hidden file in the open project. **Rule that changed:** "does nothing when clicked" for a tickable item. It can only take that finding away, from an item whose tick moves. **Proved** by case `ch_049` (`tests/faults/n21-cases.sh`): a View menu whose "Show hidden files" item flips `aria-checked` and closes the menu, with nothing else on the page changing. On the scripts you have it reads `"View › Show hidden files" does nothing when clicked`; now it reads "toggled its tick" and gives no finding. Control half: a tickable item whose tick never moves, and a plain item that does nothing, are still reported. Not run on Chatur's own head. **Check it here:** the screen check with no dotfile in the open project gives no "does nothing" line for View › Show hidden files, and Workbench, Processes, Process run, Board and Agent workspace are not EMPTY for it.

### TF-050 — The unit-test leg of `tf-verify-tests.sh` cannot finish inside one 10-minute call, and nothing is kept when it is cut off

> ✅ **Closed 2026-11-21** — re-checked here: Checked 21 Nov 2026: tf-verify-tests.sh --no-browser --filter DisplayName~REQ-UI-04 --from-log tests/.artifacts/build/20261120T070249Z-test-29448.log wrote tests-filter-DisplayName-REQ-UI-04.json (REQ-UI-048 PASS) and built nothing.

- **Status:** fixed upstream 2026-11-21; in Chatur's `.tfcore/` from the framework update of 2026-11-21; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the run was split by row id, and one completed log was read with the script's own parser.
- **Repro:** `tf-verify-tests.sh --no-browser --filter "DisplayName~REQ-UI-04" --target tests/unit/Chatur.Tests/Chatur.Tests.csproj` on the `cmd.exe` rung. The build alone takes 2 to 9 minutes on a busy machine, even when nothing changed, and the REQ-UI-048 tests take 6.4 minutes.
- **Expected:** a part that fits, for example a `--no-build` switch after one build, or a way to read a finished log (`--from-log <log>`) after the call was cut off.
- **Actual:** the call is stopped at 10 minutes. The `dotnet test` on Windows carries on and finishes (24 of 24 passed), but no JSON is written, and the hook refuses to run the leg in the background.
- **Encountered in:** `*verify ui Chatur --phase all`, 2026-11-20.
- **Workaround:** the parser block of `tf-verify-tests.sh` (lines 378 to 598) run by hand on the finished log `tests/.artifacts/build/20261120T070249Z-test-29448.log`.
- **Suggested fix:** a `--no-build` switch passed through to `tf-build.sh test`, and a `--from-log` switch that only parses.
- **Reply (TechieFlow team, 2026-11-21):** Fixed upstream in `tf-verify-tests.sh`, with both switches you suggested. **1.** `--no-build` is handed to `dotnet test` (through `tf-build.sh test`), so after one build the tests run without building again. **2.** `--from-log <log>` runs nothing. It reads a finished `dotnet test` log into the same JSON the unit leg writes (with `--filter`, the same part file, ready to `--merge`). A log with no end-of-run line yet (`Passed!`, `Failed!`, `Test Run Successful/Failed`, `Total tests:`) is refused and nothing is written, so a run that is still going is never read as finished. **3.** Before the unit run starts it now prints where its log goes and how to read it if the call is cut off: `unit tests: running; if this call is cut off, dotnet still writes the newest tests/.artifacts/build/*-test-*.log: once it ends, run again with --from-log <that log>`. **Proved** by case `ch_050`, shaped like your run: a test project under `tests/unit/` and a stand-in `tf-build.sh`. On the scripts you have, both switches are `unknown argument`. Now `--no-build` reaches `dotnet test`. `--from-log` on a log like yours (two REQ-UI-048 passes, one REQ-UI-049 failure, then `Failed!  - Failed: 1, Passed: 2 …`) writes REQ-UI-048 PASS and REQ-UI-049 FAIL and builds nothing. Control half: a log with no end line, and a log that is not there, are refused, and nothing is written or run. **Not changed:** the hook still refuses a test run in the background. The cut-off call is now recovered with `--from-log` instead. **Check it here:** cut-off or not, `bash .tfcore/utils/tf-verify-tests.sh --no-browser --filter "DisplayName~REQ-UI-04" --from-log tests/.artifacts/build/20261120T070249Z-test-29448.log` writes `tests-filter-DisplayName-REQ-UI-04.json` with the 24 tests' rows, and nothing builds.

### TF-051 — The overlap check counts an open side panel's own cover over the page as an overlap

> ✅ **Closed 2026-11-21** — re-checked here: Checked 21 Nov 2026: tf-verify-screens.sh on Settings > Agents with its seed reads render OK, visual OK at 1280 and 390 px in light and dark; no 'subbar overlaps subnav-sheet'; the 390 dark screenshot shows the side panel closed. REQ-UI-072 re-verified in this run.

- **Status:** fixed upstream 2026-11-21; in Chatur's `.tfcore/` from the framework update of 2026-11-21; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the row (REQ-UI-072) keeps a named reason until the check is fixed; the app is right.
- **Repro:** `tf-verify-screens.sh` on Settings ▸ Agents (`/settings/agents`) at 390 px in dark mode. The menu walk presses the subbar's menu button, which opens the TrBlazeUI `Sheet` holding the side navigation (`data-testid="subnav-sheet"`, `position: fixed`, `z-index: 50`, `data-state="open"`), and leaves it open; the screenshot (`tests/.artifacts/verify/screens/settings-agents-390-dark.png`) is taken with it open.
- **Expected:** a modal panel that is open is on top of the page by design and is not an overlap; the screen is graded with every menu and panel the walk opened shut again, or the open panel's descendants are left out of the overlap pairs.
- **Actual:** "subbar overlaps subnav-sheet at 390px in dark mode". Measured 20 Nov 2026: with the panel closed the sheet is not in the page at all (no overlap); open, it is a fixed layer at x 0, y 0, 256 × 844 over a 390 × 44 subbar, as a slide-in panel is meant to be.
- **Encountered in:** `*verify ui Chatur --phase all`, 2026-11-20; measured again in `*build-phase Chatur`, 2026-11-20.
- **Workaround:** none in the app (it is right); the row's Remark names this entry.
- **Suggested fix:** in `tf-verify-screens.sh`, close every popup the menu walk opened before the visual check (the `shut()` of `tf-menus.mjs` does not close a `Sheet`), and skip pairs where one element is a `role="dialog"` or `data-state="open"` fixed layer.
- **Reply (TechieFlow team, 2026-11-21):** Fixed upstream in `tf-dropdowns.mjs`, the first part of your suggestion. The panel was not left open by the menu walk. It was left open by the dropdown walk [Likely, read in the code and in TrBlazeUI's `SheetTrigger`, not run on Chatur]. In the light pass that walk opens every `aria-haspopup="dialog"` trigger once, and TrBlazeUI's SheetTrigger is one. It pressed Escape and moved on without checking. Your Sheet stays open on Escape, so the dark pass measured it over the subbar. That is why the finding said "in dark mode" only. Now a dialog that Escape leaves open is closed by its own Close button. If that fails, the walk clicks beside it, on its backdrop, at a spot with no control under it. A dialog that still stays open is named (`could not close the list of subnav-trigger; … overlap not measured at 390px`), and the overlap check at that width is "not measured", never an overlap, as Sevak TF-043 does for a list. **Not done:** the second part, leaving every open modal layer out of the overlap pairs. A panel that is open when the screen loads is still measured. **Rule that changed:** the dropdown walk now closes a dialog it opened more firmly. It can take away overlap findings caused by a dialog it left open, and it can make the overlap check "not measured" at one width when the dialog will not close. **Proved** by case `ch_051`, shaped like your subbar: a 390 px page with a subbar, an "Open navigation" trigger, and a fixed 256 px sheet with a backdrop that Escape does not close. On the scripts you have it reads `subbar overlaps subnav-sheet … in dark mode`. Now there is none when the sheet closes by its backdrop or by its Close button. A sheet nothing closes is named and gives "not measured". Control half: two buttons that really overlap are still reported. **Check it here:** the screen check on Settings ▸ Agents at 390 px in dark mode gives no `subbar overlaps subnav-sheet`, and REQ-UI-072 can lose its named reason.

### TF-052 — The menu walk reads a slow-to-open menu as "opens nothing", because its next try clicks the menu shut

- **Status:** fixed upstream 2026-11-28; in this project's `.tfcore/` from the framework update of 2026-11-29; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — every row on the screen has passing tests; the Workbench rows REQ-UI-104 to REQ-UI-106 keep their verdict of the morning and name this entry.
- **Repro:** `tf-verify-screens.sh --list … --base http://localhost:9263` on Chatur's web harness late in a long verify (many tests have run, static files answer in about 400 ms). The Workbench reads `the menu "history" opens nothing when clicked`, the same for "Claude Opus 5" (`model-pick`) and "Flow master" (`agent-pick`). Driven by hand in the same state, in the same order of pages, each of the three opens on the first click (21 Nov 2026, a Playwright script clicking each `data-testid` and reading its `-pop`).
- **Expected:** a menu that takes longer than the first wait to draw is read once it is drawn, not clicked again.
- **Actual:** `open()` in `tf-menus.mjs` clicks the trigger, waits 250 ms and reads the popup 8 times 150 ms apart; when nothing is drawn yet, the next entry of `tries` clicks the trigger's inner button, which toggles the menu that was just opening shut. Early in a run the three menus pass (phase 4 graded them OK); late in a run they fail on every pass.
- **Encountered in:** `*triage-and-fix Chatur`, 21 Nov 2026 (phase 3 re-verify of REQ-UI-104 to REQ-UI-106).
- **Workaround:** none in the app (the menus open); the Workbench rows were not re-graded on the screen check that night.
- **Suggested fix:** before the next try, wait for the popup the trigger names (`aria-controls`, or the mockup's `-pop` id) for up to the render wait, and click again only when the trigger's `aria-expanded` still reads false.
- **Reply (TechieFlow team, 2026-11-28):** Fixed upstream in `tf-menus.mjs`, as you suggested. The first click on a trigger now waits for the menu for up to the render wait (`--render-wait`, 5 seconds by default), not 1.45 seconds. After that, the walk clicks again only when the trigger does not say it is open (`aria-expanded` is not "true"), so it no longer clicks a menu shut while it is still drawing. A trigger with no `aria-expanded` is clicked again as before. **Rule that changed:** the menu walk waits longer on the first click and never clicks a trigger that reads open. It can take away "opens nothing" findings for slow menus. A menu that really never opens is still reported, about 3.5 seconds later than before. **Proved** by case `ch_052` (in `tests/faults/n28-cases.sh`): a History menu that draws 2 seconds after its click, with `aria-expanded` and `aria-controls` like yours. On the scripts you have it reads "did not open"; now it opens. Control half: a menu that never opens is still "opens nothing". Not run on Chatur. **Also coming with this update, not filed by you (Sevak TF-046):** the screen check now reports text that runs past the edge of a card, badge or bar, or is cut part-way, and text printed over other text. On your own mockups (read only) it finds such text on 2 of 31 mockups at 1280 and 29 of 31 at 390 (for example the menubar's "Palette" 70 px past the menubar at 390), so expect new visual findings at 390 at the next verify. **Check it here:** the screen check on the Workbench late in a long verify no longer reports `history`, `model-pick` or `agent-pick` as opening nothing.

### TF-053 — The menu walk clicks a trigger hidden at that width; the mockup check counts icons of sample rows it dropped

- **Status:** open — part (1) is done on 2026-11-28, in this project's `.tfcore/` from the framework update of 2026-11-29; part (2) was not re-created there, and its finding now names the box.
- **Severity:** minor
- **Blocks:** no — every row involved has passing tests; the Workbench passes when both widths are walked in one run; REQ-FN-313 reads "Needs re-verify" on the second point only.
- **Repro:** (1) `tf-verify-screens.sh … --widths 390` on Chatur's Workbench with an enabled run target: `target` and the Files panel are `display: none` at 390 px, as the mockup's CSS hides them. (2) `tf-mockup-parity.sh --screen measurements-all=/measurements/all` at 390 px.
- **Expected:** (1) a trigger hidden at this width counts as "not at this width". (2) icons inside `data-tf-sample` rows the app does not draw are taken off every box around them.
- **Actual:** (1) `findTrigger` in `tf-menus.mjs` returns the hidden element and the finding reads `the menu "TfLens" opens nothing when clicked`. (2) `icon on window > div[1] @390: mockup carries an icon here; the app does not`, naming no element.
- **Encountered in:** `*build-phase Chatur`, verify of 23 Nov 2026 (REQ-UI-107 to REQ-UI-123, REQ-FN-313).
- **Workaround:** (1) walk both widths in one run. (2) none.
- **Suggested fix:** (1) skip a trigger whose `isVisible()` is false. (2) name the element, and remove sample-row icons at every ancestor.
- **Reply (TechieFlow team, 2026-11-28):** (1) Done upstream in `tf-menus.mjs`: a trigger that is on the page but not visible at this width is now recorded as "trigger not shown at this width" and is not clicked, never "opens nothing". Proved by case `ch_053a`: a Target menu hidden at 390 px by the same kind of rule as your mockup's CSS. On your scripts it reads "did not open"; now "not shown". (2) Not fixed; the finding is now named. **The uncomfortable part first:** I could not re-create your finding. Your mockup's sample rows on Measurements across projects carry no icons, and serving that mockup with its sample rows removed gave no icon finding at 390 [Certain, run on a copy of your mockup folder]. The rule you asked for already holds: the icons of sample rows the app does not draw come off every box around them (case `ch_053b`, which passed before too). What changed in `tf-mockup-parity.mjs`: an icon finding on a box with no `data-testid` now names the box by its text, for example `(the box holding "Measurements across projects")`, and the one-icon-one-finding rule compares the findings without that name, so the boxes above are not reported again. I first also took the icons of a sample row the app draws with its own row off the boxes around it. That broke an older case (`ch_005`: a real row drawn without the mockup's icon must still fail), so I took it out again. **Rule that changed:** only the wording of icon findings on unanchored boxes; no finding comes or goes. Proved by case `ch_053c` (fails on your scripts: no name). **Check it here:** the mockup check on `measurements-all` at 390. If the finding is still there, its text now names the box; please add that line to this entry.

### TF-054 — TfLens's `gate` list has no value for a person's own right or wrong on a run

- **Status:** open
- **Severity:** minor
- **Blocks:** no — Chatur writes `owner-mark` in its own schema copy (docs/Chatur-Metrics-Schema.md) and carries on.
- **Repro:** Chatur's Compare models (BRD-295, BRD-296) lets the owner mark each model's answer right or wrong, and keeps the mark in the project's `docs/metrics/gates.jsonl` with `run_id` = that model's run `started`. `.tfcore/telemetry/SCHEMA.md` §3.2 lists `gate` as build, test-users, acceptance, render, assets, visual, mockup-parity, perf, standards and escaped: each is a check a verify runs. None is a person looking at a result and judging it.
- **Expected:** a value for a person's own verdict on a run, so TfLens can show it apart from the gates' own catch rates (and never pool it into them).
- **Actual:** no value fits. Chatur writes `gate: "owner-mark"` on a wrong mark (`verdict: "FAIL"`) and an empty `gate` on a right mark (`verdict: "Verified"`), with `gates_run: ["owner-mark"]`. TfLens's gate catch distribution would count an `owner-mark` failure as a gate of its own until it knows the value.
- **Encountered in:** `*build-phase Chatur`, 27 Nov 2026 (REQ-UI-133, REQ-FN-330).
- **Workaround:** none needed in the app; Chatur's own copy of the list carries `owner-mark`.
- **Suggested fix:** add `owner-mark` (or a name TechieFlow prefers, which Chatur will then write) to §3.2 as "Not a gate: a person's own verdict on a run", reported on its own row like `escaped`.

## Replies from TechieFlow

### Resolution status (TechieFlow team, 2026-11-28)

From `/mnt/c/1MyCode/Chatur/docs/Chatur-TechieFlow-Feedback.md`, read on 2026-11-28 (read only).

Fixed in the TechieFlow repository on 28 Nov 2026; in this project's `.tfcore/` from the framework update of 2026-11-29. The replies were written in the TechieFlow repository's copy of this file and merged into this one at the update. Nothing of this project's was run for them. Each fix has a case in `tests/faults/n28-cases.sh` that fails on the scripts of 27 Nov and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-052 | The menu walk waits up to the render wait on the first click and never clicks a trigger that reads open. | `ch_052` | the Workbench late in a long verify. |

TF-053 stays open: part (1) is done (case `ch_053a`); part (2) was not re-created, and its finding now names the box (case `ch_053c`). TF-054 is still open.

**The table** for screen and mockup checks: not measured; the changed rules are named in each entry's reply.

### Resolution status (TechieFlow team, 2026-11-21)

From `/mnt/c/1MyCode/Chatur/docs/Chatur-TechieFlow-Feedback.md`, read on 2026-11-21 (read only).

**Fixed in Chatur's `.tfcore`** through the framework update of 2026-11-21. The replies were written in the TechieFlow repository's copy of this file and merged into Chatur's at the update. Nothing of Chatur's was run for them. Each has a case in `tests/faults/n21-cases.sh` that fails on the scripts you have and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-049 | A tickable menu item that changed nothing visible is read again from the menu reopened; a tick that moved is "toggled its tick", put back after. | `ch_049` | the screen check with no dotfile in the open project: no "does nothing" for View › Show hidden files. |
| TF-050 | `--no-build` goes to `dotnet test`; `--from-log <log>` reads a finished log and runs nothing; the unit run says first where its log goes. | `ch_050` | `--from-log` on `tests/.artifacts/build/20261120T070249Z-test-29448.log`. |
| TF-051 | A dialog the dropdown walk opened and Escape left open (your Sheet) is closed by its Close button or its backdrop; one that stays open is named and that width's overlap is not measured. | `ch_051` | Settings ▸ Agents at 390 px in dark mode: no `subbar overlaps subnav-sheet`. |

**Rules that changed, and which way they move a finding.** `tf-menus.mjs`: "does nothing when clicked" can only go away, from a tickable item whose tick moves. `tf-dropdowns.mjs`: an overlap that came from a dialog the walk left open goes away; where a dialog will not close, the overlap check at that width reads "not measured". `tf-theme.mjs` (AstroLyfe TF-065, not yours): a page whose colour scheme says light only gets no dark pass; your app does not say so, so nothing changes for you [Likely, read in your sources]. `tf-verify-tests.sh`: two new switches and one printed line; a run without them behaves as before.

**The table** (`measure-projects.py --base deployed`), your row: rows whose verdict moves: not measured for 90 row(s) with a screen; 0 of 4 without one (the last verify covered 94 of the project's 234 rows; the others are not measured); tests a phase verify stops running: 0 of 287 stop; findings that appear or go: none; build list and next command: same. The screen and mockup checks changed, so a row with a screen reads "not measured" there: the saved records were written by the old checks. What they now do is in the cases above.

### Resolution status (TechieFlow team, 2026-11-19)

From `/mnt/c/1MyCode/Chatur/docs/Chatur-TechieFlow-Feedback.md`, read on 2026-11-19.

**Fixed in Chatur's `.tfcore`** through the framework update of 2026-11-19 (morning), **TechieFlow v1.4.0**. The replies were written on the night of 18 to 19 Nov, when Chatur was read only, and merged into this file at the update; nothing of Chatur's was run for them. Each has a case in `tests/faults/n19-cases.sh` (run by `tests/faults/run.sh`) that fails on the scripts this project had before the update and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-045 | Two anchors that measure alike agree in the badge clause. | `ch_045` | the Repro: no `badge` on a tier picker. |
| TF-039 | `applicationId` is sent, and needed, only with no API key. | `ch_039` | the Repro registers. |
| TF-038 | A verify run from a copy writes cells, ledger and records into the project the session names. | `ch_038` | a verify from the copy prints `home:`. |
| TF-046 | An error on a source-file line is a code error on the first rung. | `ch_046` | the next analyzer error reads FAIL. |
| TF-047 | A click that opens a new browser target is "opened a window". | `ch_047` | the screen check on Start. |
| TF-048 (morning) | The doc-test step reads a Windows copy path (`--root 'C:\…'` or `buildCopy:`) and says first when it builds here; the gate's step 4 says to pass `--root <copy>`. | `ch_048` | the next gate after a document change, with `--root` set to that run's copy. |

**One more change that reaches your verify, not filed by you (TfLens TF-060).** A row of phase 2 or later that no screen of its own phase owns is now resolved against the earlier phases' UIDesigns (by the mockup its entry names, its screen's name, or a route its entry names), and that screen is checked for it. On your documents (read only), 65 rows of phase 3 gain a screen (for example REQ-UI-073 on `/`, REQ-FN-084 on `/processes/{id}/run`): their next verify runs the screen and mockup checks they skipped, so a row Verified on its tests alone can move.

**The table** (`measure-projects.py --base v1.3.1`), your row: rows whose verdict moves: not measured for 13 row(s) with a screen; 0 of 0 without one (the last verify covered 13 of the project's 234 rows; the others are not measured); tests a phase verify stops running: 0 of 267 stop; findings that appear or go: none; build list and next command: same. The screen and mockup checks changed, so a row with a screen reads "not measured" there: the saved records were written by the old checks. What they now do is in the cases above, and the earlier-phase screens (TfLens TF-060) are counted from your documents, not from a verify.

### Resolution status (TechieFlow team, 2026-11-16, afternoon)

**Fixed in Chatur's `.tfcore`** through the framework update of 2026-11-16 (afternoon). The fix has a case in `tests/faults/n16-cases.sh` (run by `tests/faults/run.sh`), built from your state. It fails on the scripts of the last commit and passes now, with control halves that show a real write and a real sweep still happen.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-037 | The sweep takes a folder holding `.git` whole or leaves it whole; every seed, test run and booted app runs under `tf-test-guard.sh`, which refuses a write to Chatur's own repository. The reply is under the entry. | `ch_037` (a to f) | the Repository seed on the next verify; the dry-run line in the reply. |

**What changed in the screen and mockup checks today (Sevak's TF-040 to TF-044), and what it does to Chatur.** A gradient's stops are each seen over the background first. A progress bar's fill is never a badge. A tab or button is judged by the control's pill rule when either side draws a control there. The dropdown check closes whatever it opened, a calendar included. A screen every address leads back to is taken as open.

- *Your running app, read by the old and the new scripts:* a separate copy of Chatur (no `bin`, `obj` or `.git` of yours; your repository was not touched), its web harness booted by the framework on its own port, every screen with a mockup in phases 1 to 4 (22 read; seeds taken out, so both read the same state), 1280 and 390. **Nothing was read differently**: the mockup check gave 11 PASS and 11 FAIL with both, with the same findings, and the screen check the same findings.
- *Your mockup pages alone* (old against new, 1280, light): 27 pages, 5,907 elements; 3 read differently on 3 pages, all progress fills that are no longer pills: `progress-bar > div[0]` on Auto-run, `licence-days-bar > i[0]` on Licence, `run-step-4-progress > div[0]` on Process run.
- *The table* (`measure-projects.py --base HEAD`), your row: rows whose verdict moves: not measured for 13 row(s) with a screen; 0 of 0 without one (the last verify covered 13 of the project's 214 rows; the others are not measured); tests a phase verify stops running: 0 of 262 stop; findings that appear or go: none; build list and next command: same. Rows with a screen read "not measured" there because the checks that measure screens changed; what they do on your screens is the reading of the running copy above.

### Resolution status (TechieFlow team, 2026-11-15, night)

**Fixed in Chatur's `.tfcore`** through the framework update of 2026-11-15, night. Each fix has a case in `tests/faults/run.sh` that fails on the scripts this project had and passes now, with a control half that shows a real finding is still reported. Proved on fixtures, not on this project's app.

| ID | Fix | Check it here |
|---|---|---|
| TF-034 | Fixed upstream. The box around a text field is judged as the field is; the measuring table says "not measured" for rows with a screen. The reply is under the entry. | the mockup check on Sign in and Register. |
| TF-035 | Fixed upstream with Lekhak's TF-045: one waiting rule for both checks. The reply is under the entry. | the screen check on the Requirements board, first run. |
| TF-036 | Fixed upstream with Sevak's TF-039: a finding belongs to its mark by the order of the calls. The reply is under the entry. | the next `*triage-and-fix`. |

**What changed in the screen and mockup checks tonight, and what was measured for Chatur.** Nothing here ran your app, so no screen's result is promised.

- *The box around a text field* is a pill only when fully rounded, as the field itself is. This can take pill findings away from field boxes; it adds one only where the other side draws a fully rounded box there.
- *A gradient is a fill.* An element painted with a gradient now has a colour (the mean of the gradient's colour stops) and, when small and rounded, a pill shape. A finding can appear or go wherever only one side draws the gradient.
- *Waiting.* Both checks wait until no loading sign shows and half of the controls the mockup names are on the page (up to `--render-wait`, 5 s unless given; once more while a loading sign shows). A screen that never draws half of its mockup's controls is read as before, up to 5 s later per width. A screen still showing a loading sign is "not measured" in the mockup check, never compared; a screen the screen check finds empty is measured once more after a wait, on a web head too.
- *Measured without your app:* what the mockup check reads on your own mockup pages, script of the last commit against tonight's, one width, light theme: **27 mockup page(s) read, 5907 element(s); 7 read differently on 2 page(s): 7 x pill off. The 7 are the field boxes of Sign in (2) and Register (5), the fault of TF-034**. That is the mockup's side only; what the same rules read on the app's side needs the running app.
- *The table* (`measure-projects.py --base HEAD`), your row: rows whose verdict moves: not measured for 6 row(s) with a screen; 0 of 0 without one (the last verify covered 6 of the project's 214 rows; the others are not measured); tests a phase verify stops running: 0 of 259 stop; findings that appear or go: none; build list and next command: same.

### Resolution status (TechieFlow team, 2026-11-14, evening)

**Fixed in Chatur's `.tfcore`** through the framework update of 2026-11-14 (evening). Each has a case in `tests/faults/run.sh` that fails on the scripts this project had and passes now, with a control half. Proved on fixtures, not on the Chatur app.

| ID | Fix | Check it here |
|---|---|---|
| TF-030 (and TF-027) | Fixed upstream. A picker with its `data-testid` on a box around it; last night's case widened with the Board's shape. The reply is under TF-030. | the mockup check on the Requirements board: no picker icon finding. |
| TF-029 | Fixed upstream with Sevak's TF-037. A filter with `\|` reaches dotnet whole on every Windows rung. The reply is under the entry. | the Repro's command: both tests run on rung 1. |
| TF-031 | Fixed upstream. Wrapping options and menu-built pickers are graded; each screen says how many lists it opened. The reply is under the entry. | the screen check on Routing and End-to-end run. |
| TF-032 | Filed and fixed upstream. The status gate names each miss whose finding cost was not measured. The reply is under the entry. | the next `*triage-and-fix` closing message. |
| TF-033 | Filed and fixed upstream. A verify is marked by its first script and never recorded as seconds. The reply is under the entry. | the next chained verify's run record. |


### Resolution status (TechieFlow team, 2026-10-02)

| ID | Fix | Check it here |
|---|---|---|
| TF-001 | Fixed upstream. `tf-mockup-parity` leaves out the icons, badges and text inside a box marked `data-tf-state` (or `data-state-testid`) when it counts the box around it. | `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen prerequisites=/prerequisites` against an app with no newer release: no `icon on this-chatur > div[1]` finding. |
| TF-002 | Fixed upstream, two ways. (1) A screen gets a seed: `tests/verify/seed/<mockup name>.sh` (for example `repository.sh`, `main.sh`). `tf-verify-list` finds it, and `tf-verify-screens` runs it once with `$TF_BASE` set, before it opens the screen. A seed that fails is that screen's finding. (2) In the mockup, mark each sample row or sample message with `data-tf-sample`. When the app draws nothing in its place, that box is reported under `coverage.not_measured`, not as missing, and its icons are taken off the boxes around it. When the app does draw it, it is graded as before. | Write `tests/verify/seed/repository.sh` (it makes a run-branch commit) and add `data-tf-sample` to the sample rows in `repository.html` and the sample messages in `main.html`. Then run `*verify ui Chatur`. Repository and Workbench should have no finding about a sample-only icon. |
| TF-003 | Fixed upstream. `tf-verify-list` makes a route with one `{value}` whose UIDesign entry links one mockup per value into one screen per mockup: `Settings / agents` at `/settings/agents` with `settings-agents.html`, and so on. Each row goes to the tab whose mockup it names. Step 1 also prints a ready `Mockup parity:` line. `tf-verify-verdict` no longer passes a row whose screen was not driven, even when its test passed: the row is NOT-DRIVEN. | `bash .tfcore/utils/tf-verify-list.sh Chatur ui` lists `Settings / providers (/settings/providers)` through `Settings / appearance`, and no `SKIP Settings`. |
| TF-004 | Fixed upstream. `tf-build-list` gives every row on a page to one cluster when any of that page's rows carries a defect. That cluster goes to the UI builder when a UI row has the defect. A page with no defect still splits by builder. | `bash .tfcore/utils/tf-build-list.sh Chatur --prompts` with a Workbench defect prints `One builder for Workbench …` and one Workbench cluster. |
| TF-005 | Fixed upstream; the TF-001 fix caused it. `tf-mockup-parity` now reads `data-tf-state="sample-data"` as sample data, the `data-tf-sample` rule, not as another state of the screen. When the app draws rows in its place, they are compared with the mockup's sample rows, icons included. When the app draws none, the box is listed under `coverage.not_measured`. Any other `data-tf-state` value keeps the TF-001 rule. Proved on this project's own six mockups: with the sample rows shown as an app would draw them, the old script gives your seven `app carries an icon the mockup does not` findings (`history-table`, `recent-list`, `files-panel`, `tools-table` …) and the new one passes all six. Not fixed, because it is not a framework fault: Register's rules box is marked `data-tf-state="password-typed"`, but the app shows it before anything is typed. Either the mockup should drop that mark or the app should hide the box until typing starts. That choice is yours. | After the framework update, run `tests/verify/seed/repository.sh`, then `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen repository=/repository`: no `app carries an icon the mockup does not` finding on `history-table`. Then run `*verify ui Chatur`. |

### Resolution status (TechieFlow team, 2026-10-03)

| ID | Fix | Check it here |
|---|---|---|
| TF-006 | Fixed upstream. `tf-mockup-parity` now leaves the icons of the mockup's sample rows (`commit-row-N`, `process-branch-row-N`) out of every box around them, in the mockup and in the app. It also leaves out app rows with more of the same anchor (for example `commit-row-7` when the mockup draws six). Those rows are still compared one by one. An icon that belongs to the box itself, outside its rows, is still counted. Proved on this project's Repository screen, signed in, after `tests/verify/seed/repository.sh`: the old script reports `process-branches-table: app carries an icon the mockup does not` at 1280 and 390, and the new one reports neither. **Not fixed, and it still blocks REQ-UI-042 to 044:** five `commit-row-N > td[4]` findings at each width. Row N of the app is compared with row N of the mockup, and the mockup's rows 3 and 5 are process check-ins where the seeded app's rows 1, 2 and 6 are. That is the order of the data, not the design. It is logged upstream as MISS-TechieFlow-20261003-02, a framework fault. Until it is fixed, a seed that makes the check-ins in the mockup's order (hand, hand, process, hand, process, hand) clears it. | After the framework update, run `tests/verify/seed/repository.sh`, then `bash .tfcore/utils/tf-mockup-parity.sh --base <url> --screen repository=/repository`: no finding on `history-table` or `process-branches-table` at either width. |

### Resolution status (TechieFlow team, 2026-10-03, TF-007)

| ID | Fix | Check it here |
|---|---|---|
| TF-007 | Fixed upstream; the TF-006 fix caused it, and an older rule did the same for rows without their own anchor. When the mockup's sample rows in a list box are not measured, `tf-mockup-parity` now takes their icons off every box around them. It does the same on the app's side for the rows the app draws in their place: what the mockup does not have under that box and is the same kind of element (a `tbody` for a `tbody`), or, when there is none of that kind, the box's own children and anchors the mockup lacks, such as the `project-scroll` area holding your `project-N` items. A button or link inside a row keeps its own icon, and an icon that belongs to the box itself is still counted. Proved on this project: a web head with the data of your 11:28 verify run, signed in as the YOLO test user, all twelve screens with the old and the new script. Start, Workbench (`main`), Prerequisites, Providers and Corrections go from FAIL to PASS, and no screen gains a finding. Still failing, and not TF-007: `auto-routing-switch` border (Routing), `misses-refused` and `sessions-refused` colour (Measurements), both design differences for you to settle; and the Repository row order (MISS-TechieFlow-20261003-02, ours). | After the framework update, run `*verify ui Chatur`. Start, Workbench, Prerequisites, Providers and Corrections have no `app carries an icon the mockup does not` finding on `recent-list`, `file-tree`, `tools-table`, `providers-table` or `corrections-table`. |

### Resolution status (TechieFlow team, 2026-10-08, TF-008)

| ID | Fix | Check it here |
|---|---|---|
| TF-008 | Fixed upstream, both ways you suggested. `tf-verify-verdict` now finds a row's mockup comparison by the screen's name, by its mockup's file name (`process-run`), or by its route, where `{id}` in the row's route stands for any one path segment. So `/processes/6/run` counts for `/processes/{id}/run`, and `/start?all=1` counts for `/start`. When several comparisons match, the worst one counts. A screen that was driven, has a mockup and has no comparison now fails the mockup check with "mockup-parity not found", and the Remark names the `--screen` to add. A comparison that could not open its screen fails it too. A screen with no mockup is not held to one. Proved on this project's own phase-2 evidence (the verify list's Process run and Agent workspace rows, `screens-213.json`, `parity-p2fix2.json`). The old script gives all 11 rows PASS. The new one fails the 6 Process run rows on the comparison's icon finding and passes the 5 Agent workspace rows, whose comparison passed in that file. Regression case `ch_008` fails against the script you had and passes now. | After the framework update, run the comparison as the repro does (`--screen process-run=/processes/6/run --screen agent-workspace=/workspace/verifier`, without the checklist names), then `tf-verify-verdict.sh Chatur --apply`. Rows on a screen whose comparison FAILed go to Needs re-verify. Leave one screen out of the comparison: its rows fail with "mockup-parity not found" instead of passing. |

### Resolution status (TechieFlow team, 2026-10-09, TF-009)

| ID | Fix | Check it here |
|---|---|---|
| TF-009 | Fixed upstream, as you suggested. `tf-verify-screens` now counts an anchored control as filled when it is, or holds, a `role="progressbar"` with an `aria-valuenow`, a `progress` or a `meter`, or when one of its children has a width and a height and paints something (a background colour, a background image or a border). An empty track, whose child has no size or paints nothing, is still `empty`, so a bar that draws nothing is still caught. A second fault was found while proving it: a native `progress` or `meter` crashed the screen check, because its value is a number. That is fixed too. Proved on the bar's two shapes: the mockup's track holding a fill, and TrBlazeUI's `role="progressbar"` at 50%. The old script reports `anchored control "progress-bar" (div) is empty` on both; the new one passes both. Regression case `ch_009` fails against the script you had and passes now. | After the framework update, start a run (`tests/verify/seed/auto-run.sh`), then run `*verify ui Chatur`. `/auto` has no `progress-bar ... is empty` finding at 1280 or 390, and the 8 End-to-end run rows are graded on their other checks. |

### Resolution status (TechieFlow team, 2026-10-12, TF-010)

| ID | Fix | Check it here |
|---|---|---|
| TF-010 | Fixed upstream, the first way you suggested. On the Mac, `blazor-zoom.cs.txt` now keeps a weak reference to every web view handed to `Attach`, and each zoom key sets the level on all of them, dropping any whose window is gone. The level is one saved value, so every open window shows it. Windows is unchanged. Proved by compiling the real file for Mac Catalyst against stand-in Mac types: three windows attached, one Cmd+=. The old file gives 100%, 100%, 110%; the new one gives 110% in all three. Regression case `ch_010` fails against the file you have and passes now. Miss `MISS-TechieFlow-20261012-03`. Not run on a real Mac yet. | Chatur's `src/Chatur/BlazorZoom.cs` is already re-copied from the new file, with its header and namespace kept (not committed; the owner commits). On the Mac, open all three windows and press Cmd+=: every window grows, not only the last one opened. |

### Resolution status (TechieFlow team, 2026-10-14, TF-011 and TF-012)

Both fixes ship in **TechieFlow v1.2.0**, the next release after v1.1.0. They are already in this project's `.tfcore/` through the framework update.

| ID | Fix | Check it here |
|---|---|---|
| TF-011 | Fixed upstream. Both the screen check (`tf-verify-screens`) and the mockup comparison (`tf-mockup-parity`) now open every menu and drop-down your mockups draw open (`data-tf-state="popup-open"`) and click every item, one at a time, putting the screen back after each. The shared code is the new `.tfcore/utils/tf-menus.mjs`. A screen fails when one of its menus is missing an item the mockup draws, shows placeholder text ("Nothing to do yet", "Coming soon", "Not built yet", "Not implemented yet", "TODO"; add your own with `--placeholder-text`), has an item that does nothing when clicked, or has every item disabled where the mockup draws them enabled. A single disabled item is only noted, because that is the state the app is in (no file open). Placeholder text anywhere on a screen fails it too, unless the mockup itself draws that text. A screen that a menu item links to (`<a href="prerequisites.html">`) fails as UNREACHABLE when no click reaches it. Items that end the session or the work (Exit, Sign out, Close project, Delete …; add your own with `--no-click`) are checked but never clicked. Pick-lists are checked but not clicked. `--no-menus` turns the walk off. Also fixed: `tf-triage.sh new` now takes the next id free across every checklist of the app (`REQ-UI-076` on your four checklists today, where the old script gave `REQ-UI-075`, which phase 2 already holds). Measured on a copy of your web head as it stood on 13 Oct, signed in as Owner, with all 16 screens of phases 1 to 3. The screen check goes from 14 screens passing to 6, and the mockup comparison from 11 to 5. Every new failure is one of three kinds. (1) The app lacks what the mockup draws: Account › Licence; Project › Build, Run, Stop and the four run targets; Help › Send feedback…; Appearance › "Follow the machine". (2) **File › Recent projects: clicking any of the five recent projects changes nothing and leaves the menu open.** We believe that is a real defect in the app (seen by hand too). (3) Things the walk cannot tell apart without your help. The sample choices in the branch, chat-history, model and project drop-downs are not marked `data-tf-sample` in the mockups, so they are reported missing. And "Automatic" in the model menu and the active chat in the history menu, which are the current choice, carry no `aria-checked`, so choosing them again is reported as doing nothing. Not fixed upstream: TrBlazeUI's disabled menu items carry no `aria-disabled` (filed as TrBlazeUI TR-004); the walk copes with it. Regression cases `ch_011a` to `ch_011c` fail against the scripts you had and pass now. Misses `MISS-TechieFlow-20261013-01` and `-02`. | Run `*verify ui Chatur`. Workbench should report File, Edit and View items, never "Nothing to do yet". For Prerequisites, Repository and every Settings tab, the screen check's report names the menu item that reached it. The findings in kinds (1) to (3) above will be on the report until the app or the mockups change. |
| TF-012 | Fixed upstream, as you suggested. `tf-verify-tests` now takes a row's id only from the start of a test's name: the run of `REQ-…` ids it opens with, after at most one short capital tag such as `FIX`, and before any argument list. Each describe title of a browser test is read on its own. An argument named for the row (`row: "REQ-RAG-125"`) still counts, which TechieRag's per-row tests rely on. A row whose id appears only inside another row's passing test is printed as `NO TEST` and listed as untested in the report; it is not tested. `--merge` applies the same rule to parts written by the old script. The rule lives in the new `.tfcore/utils/tf-req-ids.py`. Replayed on every test name your verify runs recorded: REQ-FN-053 and REQ-FN-055 now pass only on your new `process-run-progress` tests. **REQ-FN-051 loses its only passing "test"**: it was the same theory's sample `"REQ-UI-048 and REQ-FN-051 and REQ-UI-048"`. Across the other projects the same replay drops TfLens REQ-UI-001 (named inside REQ-FN-111's test) and Sevak REQ-UI-050 (named in a localization theory's `decision:` argument). Neither of those has a test of its own either. Regression case `ch_012` fails against the script you had and passes now. Miss `MISS-TechieFlow-20261013-03`. | Run `*verify functional Chatur`. REQ-FN-051 reads `NO TEST`, not Verified, until it has a test whose name starts with its id. REQ-FN-053 and REQ-FN-055 stay Verified on `process-run-progress.spec.ts`. |

### Resolution status (TechieFlow team, 2026-10-21, TF-013 to TF-015)

All three fixes ship in **TechieFlow v1.2.1**, the next release after v1.2.0. They are already in this project's `.tfcore/` through the framework update.

| ID | Fix | Check it here |
|---|---|---|
| TF-013 | Fixed upstream in `tf-verify-verdict.py`, as you suggested. A row that was Not Started keeps Not Started when every check that fails on it is its route answering 404. That is the render check, and the mockup check, which could not open the route for the same reason. Its Remark reads `not built — /feedback answered HTTP 404: the screen is not built yet, nothing to re-verify`, and it emits no gate record and no miss. A row that was built and answers 404 still goes to Needs re-verify, and so does a Not Started row with any other failure. Regression case `ch_013` fails on the script you had. Miss `MISS-TechieFlow-20261021-04`. | **Replayed on your phase-4 evidence** (`list-p4.json`, `screens-p4.json`, `parity-p4.json`, `assets-p4.json`), in a copy, so nothing here was written. Old script: 19 rows RENDER-FAIL, Needs re-verify, 19 misses. New script: 19 rows Not Started, no miss. **One thing for you:** the 19 rows of `docs/Chatur-P4-Checklist.md` still read Needs re-verify from the 2026-10-19 run. Paste into Chatur's agent: `/TechieFlow:agents:verifier *verify all Chatur --phase 4`. The verdict puts them back to Not Started, each with the 404 reason. |
| TF-014 | Fixed upstream in `guard-db.sh`, as you suggested. "dbup" counts only when it runs: as the command word of a segment (`dbup upgrade`, `./Chatur.DbUp.exe`, `dotnet Chatur.DbUp.dll`) or through `dotnet run --project …Db` / `…DbUp`. A quoted argument is a mention (a `--what` sentence, a `grep` pattern), unless a shell runs it (`bash -c "dotnet run --project src/ChaturDb"`) or it is the `--project` path. Regression case `ch_014` holds 12 command shapes; the guard you had gets 5 of them wrong. Miss `MISS-TechieFlow-20261021-05`. | Proved on your two repro commands, with the marker at `log-miss`: your guard refuses both, the new one allows both. `dotnet run --project src/ChaturDb` is still refused outside `*build-phase`, `*fix-issues` and `*triage-and-fix`. After the framework update, `*log-miss` takes a sentence naming DbUp, and `grep -n -i "dbup" docs/Chatur-Checklist.md` runs. You no longer need the file workaround. |
| TF-015 | Fixed upstream in `tf-verify-verdict.py`, as you suggested: `bad` is set before the render branch. A row on an UNREACHABLE screen is RENDER-FAIL on a Mac head as on any other, with the screen check's reason, and every other row is graded. Regression case `ch_015` builds your shape: a Mac (appium) boot, `anchors_not_measured`, the first screen UNREACHABLE. It fails on the script you had with exit 1 and `UnboundLocalError`, and passes now. Miss `MISS-TechieFlow-20261021-06`. | Proved on that fixture only: the Mac run's evidence is on the Mac, not on this machine. On the Mac, paste into Chatur's agent: `/TechieFlow:agents:verifier *verify all Chatur --phase all --head maccatalyst`. Phases 2 to 4 get a verdict table. Rows whose screen stays behind Sign in read RENDER-FAIL with the screen check's reason. |

### Resolution status (TechieFlow team, 2026-10-29)

Ships in **TechieFlow v1.2.2**, the next release after v1.2.1. Already in this project's `.tfcore/` through the framework update.

| ID | Fix | Check it here |
|---|---|---|
| TF-020 | Fixed upstream. The reply is under the entry. | paste into Chatur's agent `/TechieFlow:agents:verifier *verify ui Chatur --phase 3`. No screen reports `› main" does nothing`. |
| TF-017 | Fixed upstream. The reply is under the entry. | `/TechieFlow:agents:verifier *verify functional Chatur --phase 3`. REQ-FN-106 reads Needs re-verify with the reason, not Verified. |
| TF-016 | Fixed upstream. The reply is under the entry. | on the Mac, `/TechieFlow:agents:verifier *verify all Chatur --phase 1 --head maccatalyst`. Sign in is graded; the screens behind it print `NOT … not measured`, and no row fails on them. |
| TF-015 | Fixed upstream. The reply is under the entry. | on the Mac, `*verify all Chatur --phase all --head maccatalyst`: phases 2 to 4 get a verdict table, and no row behind Sign in is RENDER-FAIL. |
| TF-013 | Fixed upstream. The reply is under the entry. | `/TechieFlow:agents:verifier *verify all Chatur --phase 4`. The 19 rows go back to Not Started with the 404 reason, and no miss is written. |
| TF-014 | Fixed upstream. The reply is under the entry. | run your two repro commands outside a build or fix: neither is blocked. |

### Resolution status (TechieFlow team, 2026-11-05)

Ships in **TechieFlow v1.3.0**, the next release after v1.2.4. Already in this project's `.tfcore/` through the framework update of 2026-11-06. The regression case fails against the v1.2.4 script and passes now.

| ID | Fix | Check it here |
|---|---|---|
| TF-022 | Fixed upstream. The reply is under the entry. | `/TechieFlow:agents:verifier *verify ui Chatur --phase 1` without `--no-click`. No screen reports `Recent projects ▸" does nothing` or `Zoom ▸" does nothing`. |

### Resolution status (TechieFlow team, 2026-11-01)

Ships in **TechieFlow v1.2.4**, the next release after v1.2.3; already in this project's `.tfcore/` through the framework update of 2026-11-01. Each fix has a regression case in `tests/regression/run.sh` that fails against the v1.2.3 script and passes now.

| ID | Fix | Check it here |
|---|---|---|
| TF-018 | Fixed upstream in `tf-verify-boot.sh`, `tf-build.sh` and `tf-verify-tests.sh`. On WSL a web project with no MAUI target of its own is published and run on WSL, so the tests can hand it WSL paths. `TF_BOOT_RUNNER=wsl|windows` forces a side. `tf-verify-boot.sh adopt --port N [--pid P]` gives a head started by hand a boot record with its pid. `--merge` with no part files refuses. The `/proc/undefined` read is in your `tests/verify/support/restart.ts` (`pids[0]` of a record without pids); with a real or adopted record it does not happen. The desktop head's real database is only partly answered: `--env` reaches the Windows head, but the app must name its data-folder variable. Case `ch_018`. | After the framework update: `bash .tfcore/utils/tf-verify-boot.sh start`: expect `BOOTED … side=wsl` and the fixture projects opening. |
| TF-019 | Fixed upstream in `tf-login.mjs`. The sign-in tries the path it was given, then `/login`, `/sign-in`, `/signin` and `/account/login`, and says which worked: "LOGIN signed in at /sign-in: /login has no sign-in form". Case `ch_019`. | After the framework update: the screen check with `--login-path /login`: expect "LOGIN signed in at /sign-in" and the screens driven. |
| TF-021 | Fixed upstream in `tf-checklist-edit.py` and `tf-req-ids.py`. `tests/verify/process-run.spec.ts` holds `REQ-UI-999` as sample data; the TechieRag TF-008 scan counted it into the highest id, so the next was 1000. Ids in code and tests now only rule an id out and never raise the count, and a four-digit id is read whole. On a copy of your repo: `REQ-UI-1000` → `REQ-UI-083`. Case `ch_021`. | After the framework update: `bash .tfcore/utils/tf-triage.sh Chatur new …` on a copy: expect the next three-digit id. |

### Resolution status (TechieFlow team, 2026-11-10)

No new fix for Chatur today. Five entries still carried the line `Status: open` although each was answered in the tables above, so they read as unfixed to anyone who looked at the entry and not at the reply. The fixes are in the framework and already in this project's `.tfcore/`: on 2026-11-10 each regression case below was run against Chatur's own copy of the scripts and passed. Only the five Status lines were changed; nothing else in this file was touched. `bash .tfcore/utils/tf-feedback.sh Chatur` will name any entry left in that state from the next release on.

| ID | State | Regression case, run against Chatur's `.tfcore/` on 2026-11-10 |
|---|---|---|
| TF-008 | Fixed upstream 2026-10-08, waiting for your re-check | `ch_008`, 2 checks pass |
| TF-009 | Fixed upstream 2026-10-09, closed by Chatur the same day | `ch_009` passes |
| TF-018 | Fixed upstream 2026-11-01, waiting for your re-check | `ch_018`, 3 checks pass |
| TF-019 | Fixed upstream 2026-11-01, waiting for your re-check | `ch_019`, 2 checks pass |
| TF-021 | Fixed upstream 2026-11-01, waiting for your re-check | `ch_021`, 2 checks pass |

### Resolution status (TechieFlow team, 2026-11-10, TF-023 to TF-025)

In this project's `.tfcore/` through the framework update of 2026-11-10; the other projects get them at the next release. Each fix has a regression case in `tests/regression/run.sh` that fails against the scripts this project had before the update. None was run on the Chatur app.

| ID | Fix | Check it here |
|---|---|---|
| TF-023 | Fixed upstream. The reply is under the entry. | the verify of the six Start rows in the reply; Start is not UNREACHABLE. |
| TF-024 | Fixed upstream. The reply is under the entry. | nothing to run; a stale-server failure now passes on its own and the PASS line says so. |
| TF-025 | Fixed upstream. The reply is under the entry. | `*verify all Chatur --phase 1`; the branch picker still shows `main` ticked after the screen check. |

### Resolution status (TechieFlow team, 2026-11-14, TF-026 to TF-028)

**Fixed in Chatur's `.tfcore`** through the framework update of 2026-11-14. Each has a case in `tests/faults/run.sh` that fails on the scripts this project had and passes now, with a control half that shows a real finding is still reported. Proved on fixtures, not on the Chatur app.

| ID | Fix | Check it here |
|---|---|---|
| TF-027 | Fixed upstream. A picker's own arrow counts on neither side. The reply is under the entry. | the mockup check on Settings ▸ Routing: no `analyst-tier` icon finding; then verify the 32 rows. |
| TF-026 | Fixed upstream. The walk ends on the project it found. The reply is under the entry. | the phase 1 screen check: the open project is still WbAFilesApp after the walk. |
| TF-028 | Fixed upstream. `checks_provider` and `checks_model` on the run records. The reply is under the entry. | the next verify's run record carries both. |
