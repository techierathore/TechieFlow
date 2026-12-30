# TechieFlow — Changelog

| | |
|---|---|
| Purpose | Everything that has been done to this framework, newest first. Moved here on 2026-09-07 from `WorkFlow-Context.md`, which had grown to 344 KB and was mostly this log. Nothing below was edited in the move. |
| Audience | Anyone tracing why a rule exists. Not read at the start of a session: the briefing is `WorkFlow-Context.md`. |
| Companion | `WorkFlow-Context.md` (the briefing), `README.md` (how to use it), `docs/TechieFlow-Reset-Plan-2026-09-04.md` (the reset). |

---

## Not yet tagged (since v1.3.2)

- **2026-12-29 (night) — Four entries of project C, TF-066 to TF-069 (owner: "repair the full chatur reports ... and codex checking the result").** (1) Two jobs on one Mac ended each other's Mac sessions: every Mac2 runner used the driver's one port, and the Mac screen lock sat in each run's own temporary folder, so two projects never saw each other's lock. A project now names its runner port (`systemPort` in core-config, else `Verify:Mac:SystemPort`), sent by every session; the lock is in the user's own temporary folder; a click waits while another app's window lies over the control (`timeLimits.macFront`, 2 min) and then clicks nothing. (2) A throw-away test app's settings file could be neither removed nor forgotten: a test records the id before its app runs (`tf-resources.sh record prefs <id>`), and `cleanup --prefs`, typed on purpose, removes the file only on that proof, for an id of the project's that is not installed and not running (`tf_prefs.py`); FR-107 names this one exception. (3) A put-back of settings left waiting stopped the next Mac start, reported as a failed build: the start now puts them back first when no copy runs, keeps any setting changed after the run ended, and otherwise stops with `NONE kind=settings-pending`. (4) A project may set `verifyRemark: form: machine`: the remark reads `[REQ-x] Mac: PASS (web head); Windows: <its earlier part>`, Mac first, and a pass on one machine keeps a row Verified there only. Cases `ch_066` to `ch_069`; GPT-Astra reviewed the proposal and the result. Checked on a copy of project C on 30 Dec (Mac and web, phases 1 to 4, old against new: 626 rows, 0 fail only on the new framework, faults 670 passed; one earlier attempt stopped on a 600 s timeout in project C's own startup test, which passed in 6.8 s on the second run) and delivered the same day to all eight projects.

- **2026-12-29 (evening) — One time zone and two jobs (owner: "you are creating too many build jobs").** The build ran every suite in Asia/Kolkata and again in UTC, and GitHub had five jobs, three of them on Macs it did not have free. `tests/run-all.sh` now runs once, in Asia/Kolkata: half the time. GitHub runs it on Linux, which is also what Windows has in WSL, and on a stock Mac with a browser. `--tz`, the list of suites left out of the second zone and the rule to run a suite twice are gone. The few cases that compare two zones still do. Case `two_jobs`; `zone_once` and `clock_readers` are removed with what they guarded.

- **2026-12-29 (evening) — GitHub's first run of the side-by-side build was red on Linux; both causes were in the build itself (reviewed by GPT-Astra).** A case and a suite were taken with `mkdir`, and the `mkdir` of Ubuntu 26.04 tells both of two that race for a folder that they made it, so a case ran twice. The shell now makes the file itself, which only one can do (`cases_29h`). The installer test compared the shell script, run from the packed copy, with the installer, run from the live repository, where another suite left a `__pycache__` meanwhile; both now run from the packed copy. A Python cache folder is no longer packed. A failure on GitHub now shows up to three lines of what differed.
- **2026-12-29 (evening) — The session-start sweep never takes a model cache (Sevak TF-063, owner).** `tests/.artifacts/models` and `.verify/models` are kept in every project with no marker file and no setting. `.tf-keep` and `artifactKeep:` go on working for other folders. Case `sv_063`.

- **2026-12-29 (afternoon) — A change to the reader of the feedback files no longer costs four hours of app check (owner; design and safeguards reviewed by GPT-Astra).** `tf_feedback.py` was listed as read by both heads, so the repair below owed every phase on both, twice. Of a whole verify only the grading reads it, for a second per phase, and takes one thing from it: the ordered list of entries that can excuse a row. `scripts/tf_real_app_reads.py` makes that list with the approved scripts, found by the hashes the approval kept, and with the present ones, from the same bytes, for every feedback file of every app here and of the copy the approval was given on. The same everywhere: no head, and the whole faults suite as always. A difference stops the check and names the app, and `--full` gives no approval over it either, until somebody has looked and written down what they found, for that reader and those bytes only. Where it cannot be shown, the check stops and says why. Hours of both heads are never started by it: that is `--full`. The record keeps hashes and counts, and an approval without them is refused. A check that runs no head leaves the last approval's copy and results in place, and runs the faults suite in eight parts as the build does (about 4 minutes; it had taken 8). Case `reads_29`. Nothing under `.tfcore` changed for this.

- **2026-12-29 (noon) — A project can open an answered feedback entry again (Sevak TF-066; owner: "Yes apply the repair"; reviewed three times by GPT-Astra).** The one reader of the feedback files took the words of our reply as the state for good, so an entry whose fix a project found missing went on counting as fixed, and this repository's list of unanswered entries never showed it. `tf-feedback.sh <App> --reopen <ID> "<evidence>"` stands beside `--close`; a Status line "open again <date>" counts the same. From then on the last event decides (`after_reopening` in `tf_feedback.py`), and `scripts/tf-upstream-feedback.py` lists such an entry until that reopening is answered. Headings and replies inside fenced examples are no longer read. Case `sv_066`, three parts, each failing on the old files. Over 1,554 entries in 72 feedback files one changes its state: Sevak TF-063, which Sevak had opened again; it is answered.

- **2026-12-29 (morning) — A release refuses a red build; How-It-Works says eight checks (owner: "yes, update How-It-Works and make release refuse a red build"; MISS-TechieFlow-20261229-01).** `release.yml` ran two of the build's checks and published whatever the Validate run of that commit had said. Its new first job runs `scripts/require-green-build.mjs`: it asks GitHub for the Validate runs of the exact commit behind the tag, waits for one still going (75 minutes at most), and stops the release when the newest is red, stopped or absent, or when GitHub does not answer. A pull request's run does not count. The two later jobs check out that commit, not the tag again, and the publish job asks once more, since GitHub can retry it alone (GPT-Astra's review). A tag on a commit from before this change still runs that commit's older workflow. Nothing is built a second time. FR-50 revised; case `release_29`. Tried read-only on the real repository: v1.3.3 let through, v1.1.4, whose last run was red, refused. The workflow itself first runs with the next release. `docs/TechieFlow-How-It-Works.md` names the eight checks in three places, as proposed on 29 Dec. Nothing under `.tfcore` changed.

- **2026-12-29 — Quick fixes and a build that stays green (owner; reviewed by GPT-Astra; plan: `docs/TechieFlow-Fix-Plan-2026-12-28.md`).** `main` was red on GitHub since 26 Dec for three stale tests, handed over as known.
  1. **The red tests.** The stand-in Appium answers the sign-in question of 26 Dec; `n30-db` expects the wording that shipped; the planned-rows case runs on Linux too. A real fault beside them: five `.mjs` tools did nothing and reported success when the project's folder was a link or had a space in its path (`link_29`).
  2. **One build.** `bash tests/run-all.sh` is what an agent and GitHub both run: every suite, Asia/Kolkata then UTC, browser cases included. Suites run side by side and split into parts by a queue (`tests/cases.sh`); each case runs exactly once, and a case that stops, says nothing or has no function fails. The requirements are graded from the results the same run left (`tests/results.py`), refused when a file, zone or run differs. A mistyped case, suite or zone is refused. A FAIL line under exit 0 and a skip the machine does not explain are red. `ut_26a` failing once in UTC was a fault of `tf-limit.sh`: a time limit that had passed could end in an error instead of 124 (`limit_29`).
  3. **GitHub.** `validate.yml` runs that command in five jobs (Linux and a stock Mac, each zone; the browser cases) and ends in one check, `build`. Before, one job passed 60 minutes and was stopped (`bce962d`).
  4. **The app check** (`scripts/tf-real-app*`) could approve a comparison that showed nothing: on 25 Dec all 186 TrStudio rows read BUILD-FAIL on both sides. Now each row is matched by head and phase and must have one result on each side; a phase in which nothing passes on the old framework stops the run; the framework must be the same at the start, in the copy and at the end; files named by hand only add to what really changed; an unlisted script is refused at once; a kept old half is used only while the app, its framework, the runner, the tools and the results are unchanged, for one day; what is accepted is named by row, head, phase and verdict, with the measurement; unit tests that are cut off end the check; a row that passes on fewer checks than before, and tests that ran on one side only, stop it; one check of an app at a time. Records made before these rules approve nothing, and the next check compares with the framework the app has.
  5. **The suite guard** marks only a command that runs a suite, one mark for each session; reading a suite's file no longer blocks edits.
  6. **Documents.** `AGENTS.md` gives a Codex session its way in and says which source wins. Eight checks, not seven, everywhere; How-It-Works followed the same morning, after the owner's yes. One writer for each run record. `*maintain-framework` sizes the proof to the change. The Release Guide says how `main` is protected. `.tfcore/install-manifest.yaml` (51 of its 68 files gone, read by nothing) removed.
  New cases: `tests/faults/d29-cases.sh`. Whole build on the Mac mini, both zones, browser cases included, nothing skipped: green in 8 min 21 s. The same build on Apple's tools alone and three processors, as GitHub's Mac has: 4 min 24 s for one zone. App check, project C, `--full`, both heads, four phases, 4 h in all: 600 row results, 384 passing before and after, 0 worse, faults suite 636 passed, 0 skipped: approved for framework `33eccf6e2518a92f`. TrStudio was not run: its Architecture names a package its code does not have yet. MISS-TechieFlow-20261228-01 to -06.

- **2026-12-26 — Repairs after review.** Correction to the entry below: 11 of 13 original cases had recorded failures on partway copies, two manually changed. No original failure was recorded for `al_122` or `ts_026`. The host selection examples were dry runs. Tightened profile cleanup, settings checks, row choice, exact typing, list wrapping, version checks, named row evidence and timeout reporting. FR-101 revised, FR-107–112 added. MISS-TechieFlow-20261226-01 through -09. All 77 new cases passed individually, 18 in a browser. All 43 predicted old failures were observed; the new refusal also failed on the old side. The wider checks are not green: two fault cases and four regression results failed, three regression failures present before the work. See `tests/.artifacts/maintain/dec26-repairs-after-review/proof.md`. No live checks, delivery or release clearance.

- **2026-12-25/26 — Thirteen project entries fixed and answered (MISS-TechieFlow-20261225-02 to -14).** Each has a case that fails on the old code (`tests/faults/d25-fb-cases.sh`, plus `al_122`), and a reply under the entry in this repository's copy of the project's feedback file. Screen check: closing the browser no longer throws before `screens.json` is written (`tf-close.mjs`); a menu item whose target is the page it starts on is clicked again from another screen; a screen behind a list's row action is reached through `Verify:Screens:Choosers` (`tf-chooser.mjs`, FR-101); a click that changes only its own non-menu pop-up counts (`tf-popup.mjs`). Boot: picks the web host under `tests/` before `src/`, or `Verify:Head:Project`; a verify list with no screen boots nothing (`NONE kind=no-screens`). `tf-verify-emit.py` names each not-measured cause in place of "the sign-in failed". `tf-log-miss` requires `--found-by` inside a running build, verify or fix. Secrets: `tf-testsettings.py show` masks passwords in connection strings and addresses; the guard refuses `set-local` of a secret and `move`, which is the owner's one line (`tf-testsettings.py move A B`), printed by `tf-db-reach.py`. `tf-resources.sh cleanup` removes what the app under test made outside the project during the run, never what was there before. `tf-ci-repro` gives skipped steps' outputs a stand-in (`--output name=value`). The Mac typing helper waits for the value to settle and never types twice into a box that kept its text. Proof: regression 452 passed, 0 skipped (also under `TZ=UTC`); faults 532 passed, 0 skipped (was 509); mirror 22; portability 65; installer 32 checks; requirements 101 lines, 70 graded, 0 failed; `measure-projects --base 81f6ede`: 0 rows move, 0 tests stop, no findings change on 7 projects, but 6 rows with a screen are not measured and need a real-app run. Found on the way: the new helper files broke every test that copies checker files by name (fixed in the tests; installs copy the folder whole), and the boot picker crashed on bash 3.2 with an empty list (fixed).

- **2026-12-25 — `*maintain-framework`: the framework has a command for changing itself (owner; MISS-TechieFlow-20261225-01).** `*maintain-framework {kind} {change}` on the flow-master runs the Maintenance contract as six steps: start, proposal and wait, change, proof, record, close. Wired four ways: `.tfcore/tasks/maintain-framework.md`, its Claude Code copy, the persona line in both copies, `opencode.jsonc`. `tf-maintain.py` is its mechanical part: `where` stops in an app and names `*amend-docs`, `*build-phase`, `*triage-and-fix`; `start` records the documents the owner reviews; `propose` refuses a proposal that changes one without its full text; `approve` records the owner's yes and is refused in the unattended run that wrote the proposal; `apply` is the one route by which a reviewed document changes; `check` fails any other change to one. FR-100, proved by `maintain_25` (three parts, failing on the tree before). WORKFLOW.html rebuilt. Proof, before → after: mirror 22 → 22 passed; regression 342 → 342 passed, 0 failed (54 browser cases skipped both times), and 452 passed, 0 skipped with `TF_PLAYWRIGHT_DIR`; portability 65 → 65 (a GNU-only grep in the new case caught and fixed); install comparison 32 → 32 checks; requirements 99 lines, 69 graded → 100 lines, 70 graded, 0 failed. Measured against the last commit: 0 rows move, 0 tests stop, no findings, on all seven projects. Real-app check `--affected` on TrStudio phase 1, both heads: 0 rows only the new framework fails, 186 fail on both (the app's missing package); faults 509 passed, 0 failed, 0 skipped with the browser library. Release stamp not given: the Chatur part (four phases, both heads, about 4 h, because the set tool reads the new script as every phase) was started and stopped. README and How-It-Works untouched; neither names the command yet.

- **2026-12-14 (evening) — A Mac run that checked nothing can no longer report CLEAN (MISS-TechieFlow-20261214-08).** `scripts/tf-real-app.py` now checks sign-in and actual Mac screen openings for each requested phase, including when replaying an old coverage file. An opened screen whose controls differ is still measured. A web grade cannot stand in for the Mac's first screen. `realapp_mac_unchecked_14` and the saved failed Chatur phase 2 both gave CLEAN before the change; both now stop. The replay found four unopened screens. The signed-in Chatur run, TrStudio's real first screen with 21 web grades and the 600-row comparison still pass. 28 focused checks, 65 portability checks and 32 installer checks passed. Replays only; no Mac app or Appium session. Evidence: `tests/.artifacts/mac-coverage-1797257702/`. No distributed script changed.
- **2026-12-14 (earlier evening) — Release approved.** `ch_037f` reads the fixture process's PATH with `ps eww` on the mini and `/proc` on Linux. It rejected the guard in second place and confirmed it in first place. The browser-enabled faults suite passed 505 cases with zero failures and zero skips in 28 minutes. The tool supplemented the 12 Dec comparison; `stamp-ok` accepted `acb0b688a0cae32e`. This supersedes the morning refusal.

- **2026-12-14 (Mon) — Three release-check fixes; release approval REFUSED (Mac mini).** The 12 Dec comparison (600 rows, 0 stops, 0 ungraded, `acb0b688a0cae32e`) and all 247 evidence files are intact. The tool added only the separate 14 Dec faults result. `bash scripts/tf-real-app-check.sh Chatur --faults-only` with Playwright ran the browser cases: **504 passed, 0 failed, 1 skipped** in 28 min 02 s. `ch_037f` reads Linux `/proc`, unavailable on macOS. `stamp-ok` refused the skip even though the suite exited 0. Stopped there; the case still counts.
  1. `realapp_named_14` failed on both passing and failing named checks: both replaced the stamp and earlier evidence. Both now preserve them byte for byte, writing a separate `result.json` under `tests/.artifacts/real-app/named/`.
  2. `realapp_skips_14` formerly obtained approval despite a skip on `--affected` and no suite on `--full`. Both routes now require a complete suite with recorded counts and zero skips. A later suite can supplement only a matching fingerprint. The test proved refusal and acceptance on disposable records.
  3. `realapp_open_13a` now exercises two save/restore cycles. Before the fix even one left a nested snapshot and REQ-NFR-105/106. Both cycles now pass: the runner replaces folders by absolute path inside the copy and compares files before Mac boot. Chatur phase 2 (31 min 29 s): 46 rows, 23 Mac passes, 4/4 Mac screens matched, including all 50 board controls and all six board rows. The initial Process run comparison differed; five web rows lacked `right-build` on both versions. TrStudio phase 1 Mac `--no-tests` (9 min 42 s): CLEAN, 93 rows, 0 stops, 0 ungraded, the expected 21-screen web notice; six render failures the old run did not measure. Regression 452/452 (16 min 39 s), portability 65/65 (5.84 s), installer 32/32 (13.44 s).

  **Run isolation still open.** Inheriting `TF_PROJECT_DIR` first sent Chatur to the wrong settings (25 min 26 s, CLEAN despite 0/4 Mac screens opened) and regression to this repository's metrics (16 min 37 s, 425 passed, 27 failed). Repeated with the project override unset and regression outside the harness overrides. Voided the fixture run keys and five misses through `tf-emit.sh`; six fixture gates and two miss-fix entries remain in the append-only streams. The guard blocked an attempted `git status --short`. Evidence: `tests/.artifacts/review-1797222843/`, `real-app/named/rsMIcB80`, `real-app/named/AvhTRpyd` and `real-app/faults-jo0eTQjD` under `tests/.artifacts/`. No app updated.

- **2026-12-13 (Sun, early) — The late run's close-out: proof on an untouched app, what is still open, and the checker frozen (owner's assistant, Mac mini; documents only, no script changed).** (1) **Proof on an untouched TrStudio copy** (a named part: phase 1, Mac head, `--no-tests`, ended 03:04): the Mac app built, started and signed in, its first screen was compared inside it, the report printed "this app cannot yet open a screen by its address on the Mac: 21 screens graded on the web head", no row failed for a Mac reason, no screen was ungraded, the check ended CLEAN (0 rows only this framework fails). Not covered: phases 2 to 4, the tests, Sevak, AstroLyfe. Six TrStudio rows fail on the web head on the old framework and this one alike ("duration-select" missing on Video studio, "badge-high-runpod" on Comparison): the app's. (2) **Chatur's copy, from the late run**: 25 of 27 screens match inside the Mac app (37 of 39 screen checks; 12/12, 3/4, 11/11, 11/12); the two that differ are the Requirements board (release check, open) and Licence (the app's). The run used 4 h 16 min against 3 h; the Chatur `--affected` proof alone took 3 h 49 min (22:36 to 02:25). Stamp accepted: framework `acb0b688a0cae32e`, 600 rows. (3) **Open checker faults**, listed in `WorkFlow-Context.md` §6: the Requirements board's two extra rows on the Mac; the `--affected` proof's length; a named part overwrites the stamp record in `scripts/real-app/last-check.json` (stamp-ok then refuses until an `--affected` or `--full` run; on 13 Dec the record was put back from a copy taken before the named runs); a Mac build started from a remote shell cannot sign the app (keychain closed: "no rung could build on macos", reported as a host issue with no word about the cause); the browser half of the faults suite (66 cases) and the closing run record and status gate did not run in the late run; `.tfcore/utils/tf-clean.sh: No such file or directory` printed once in the TrStudio copy on its old framework. (4) **Owner's assistant's verdict, for the owner to confirm:** the framework is kept; work on the checker stops here for the fortnight; the next real test is TrStudio's own verify; checker work only on a Thursday night, one run of at most 3 hours, and only for a fault that stopped an app. No app was updated.

- **2026-12-12 (Sat, late) — Safe to put into an app nobody has touched: an app without the open-a-screen addition is no longer failed on the Mac (owner, Mac mini).** (1) An app whose settings do not declare `Verify:OpenScreen` keeps the afternoon's rule: the Mac app is started, signed in, the screen it opens on is compared with the web head, the other screens take the web head's grade, and one line per phase says "this app cannot yet open a screen by its address on the Mac: N screens graded on the web head; add the lines in .tfcore/standards/open-screen.cs.txt to compare them inside the Mac app" (in the verify report and the release report; information, stops nothing). An app that declares it keeps the evening's rule. (2) The request file reaches the app through its test settings (`Verify:OpenScreenFile`, written into the machine's own test settings file by `tf-verify-settings.py open-put` at boot and put back at stop, kept in the boot record as `open_screen`), never `TF_OPEN_SCREEN`; the app's lines are in the new `.tfcore/standards/open-screen.cs.txt`; Chatur's copy lines changed to match. (3) Checker faults that failed correct Chatur screens: the web reader skips `inert` and `aria-hidden` parts (Appearance's sample button) and names a control by its `<label for>` (Feedback, Compare models); the Mac reader counts a picker whose text is its value (the board's status pickers; it was not row order) and a link's pieces as one link; a clock time in a label is set aside (Agent workspace); the release check was meant to give the Mac the seeds' files as the web head's screen check found them (the board draws Agent workspace's rows on the Mac only): **this fix did not work in the proof run; the Requirements board still differs (open, see 13 Dec).** Licence differs because Chatur's web harness uses a made-up licence source and the Mac app asks App Manager: the app's. Cases `mac_undeclared_13a`-`c`, `open_settings_13a`/`b`, `mac_read_13a`, `web_read_13a`, `realapp_open_13a`/`b`, each failing on the evening's scripts; `mac_start_12a`-`c`, `data_one_12b`, `mac_open_12*` changed to the new rule. Misses MISS-TechieFlow-20261212-07 to -09. Release-check settings: TrStudio gets a `mac_boot`. No app was updated.

- **2026-12-12 (Sat, evening) — Every listed screen is opened and compared inside the Mac app; the words at each named control are compared as a report (owner, Mac mini).** (1) **Open by address**: an app declares `Verify:OpenScreen: "file"` in `tests/verify/testsettings.json`; `tf-verify-boot.sh` starts a desktop head with `TF_OPEN_SCREEN=<file>`; the new `tf-mac-open.mjs` writes each listed screen's address there, waits for the app to take it, scrolls the window and reads its controls (table columns and labelled selects included) and requires the web head's list for that screen, the user's name apart. A screen not opened reads "not opened on the Mac" with its reason and fails its rows; it is no longer graded on the web head's word, and `tf_cause.py` no longer turns such findings on three screens into one shared cause. A Mac-only file now puts every Mac phase in an `--affected` set. (2) **One data folder** (Chatur TF-064): the release check saves the web head's data as its screen check starts and the Mac app starts on it. (3) **Words**: `tf-mockup-parity.sh --words` (`tf-mockup-words.mjs`) pairs drawing and app by `data-testid` only and reports missing controls, labels, kinds, icons and table columns; it stops nothing; the release check runs it per phase. Cases `mac_open_12a`–`e`, `data_one_12a`/`b`, `words_12a`/`b`; `mac_start_12*`, `realapp_13a`/`d`/`13f_a` changed to the new rule. Measured on a copy of Chatur (proof in the session's closing message).
- **2026-12-12 (Sat) — The Mac start check compares both heads fresh (owner).** Before any test, the release check signs in on the freshly booted web head, grades the screen sign-in leads to and the home screen, and saves the app's data as it is then (`web_fresh_save`); the Mac starts on that copy (`mac_prepare`) and is compared with that fresh list first, so neither head opens on what an earlier one left open (Chatur phase 2 had reopened a run tab the web tests left). The report prints every label value the start check set aside under its own heading; a control missing on one head still fails (`mac_start_12c`, `realapp_13h`). `--no-tests` runs the screens and the start check without the tests. Chatur's copy: all four phases pass the start check (37 min 48 s). The start-check line says when the screen matched the web head fresh. An `--affected` run whose changed files touch no head no longer fails on an empty phase list. No app was updated.
- **2026-12-12 — Four stalls of the release check removed (owner, Mac mini): one clean-up tool, a release check proved by the part touched, the Mac app checked by starting it, one run at a time on the Mac screen, time limits.**
  (1) **Clean-up**: `tf-clean.sh` removes only folders inside the project's `tests/.artifacts`; it is on the allowed list both
  installers write; the guard refuses an agent's `rm`, `rmdir`, `unlink`, `find -delete` and `xargs rm` and names the tool
  (cases `clean_13a`, `rmguard_13a`, `asks_13a`). (2) **Release check**: `--affected` works out from the changed files (against
  the proved framework, `--base <folder>`, or `--changed`) the heads, phases and screens they can affect, prints that set, runs
  the faults suite beside it, and the stamp may be given from that; `--head`, `--screen`, one head only; every step has its time
  limit; `--full` is the weekly run and the tool says when the last one was. A screen in the set and not graded stops it
  (`realapp_13`, `realapp_13f`). (3) **Mac start check** (`tf-mac-start.mjs`): the Mac app is started, signed in, and the screen
  on view must show the web head's controls (the user's name and a label's data apart); every other screen takes the web
  head's grade, "graded on the web head; Mac start check passed" (`mac_start_12`). (4) **One run at a time on the Mac screen**
  (`tf-appium-lock.sh`): a second run waits, says who holds it and since when, and gives up at its own limit, never ending the
  other (`mac_turn_12`). (5) **Time limits** (`tf-limit.sh`, `timeLimits` in `core-config.yaml`): a step that reaches its
  limit is "stopped at its time limit", never a hang; the test-users check is the model (`limit_12`). Found on the way:
  `tf-verify-boot.sh stop` no longer ends pids a restart gave to other programs (`boot_pid_12`); `tf-long.sh stop` ends a
  step that runs under its own limit (`long_stop_12`); a step inside another limited step keeps its own limit (`limit_12d`);
  the stamp of a new framework keeps the last full run found from older records (`realapp_13g`). The Mac start check sets
  aside a label's data as well as the user's name: "Project: X" and a picker's value of the same shape ("A · B"), each said in
  its line. Chatur's settings: the Mac head starts on the data the web head's run just used, and the web head signs in by
  its own form for the list. No app was updated.
- **2026-12-11 — The Mac sign-out finds its window again after a restart; Chatur not updated (owner's order of 20:10).** The reach's restart left the sign-out using the window from before it, so Register and Start went unreached in the third release check (`tf-native-reach.mjs` finds the window again; `fake-mac2.mjs` gives a new window id per launch, so `ch_063f` covers it). Rechecked on the copy, Mac phase 1, four screens: Sign in, Register and Workbench reached; Start's OK is false (its screenshot is the Workbench), open. The release check stopped all three rounds; no stamp, so Chatur keeps its framework. TrStudio TF-025 answered, not worked on.
- **2026-12-10 — The Mac screen check signs in and reaches the screens behind it; Chatur's five entries; a Mac app behind sign-in is in the release check (owner).**
  (1) **TF-063** the Mac screen check signs in through the app's own form as the usage guide's test user (or
  `Verify:Login:TestUser`), its password never printed; signs out from the account menu to grade Sign in and Register;
  builds the Mac head signed when the app keeps its session in the Keychain (`tf-mac-buildargs.sh`, new); reaches a link
  inside a menu, one submenu down, in a second window, from the side bar, or by restarting the app after a screen's seed
  (`tf-native-reach.mjs`, new); reads tab links a method opens for a route, an icon button's AriaLabel, and the menu bar's
  triggers from the code (`tf_nav.py`); a label two screens share is never picked out of a menu, but clicked on a
  sibling screen's page; a page with no way to the screen starts the app again once. Cases `ch_063`, `ch_063_sign`,
  `ch_063_nav`, `ch_063_links`, `ch_063_sub`, `ch_063_back`. **TF-062** a sample row's icon is not a finding when the live
  row draws its own (`ch_062`). **TF-061** one cause fixed (adornments by test id) and `app_html` kept for the next
  report; not reproduced (`ch_061`). **TF-060** `NUGET_PACKAGES` and `DOTNET_ROOT` are allowed reads (`ch_060`).
  **TF-059** the guard refuses to print any file holding a key or password, by content, not name (`ch_059`).
  Project A's entries filed the same night: **TF-094** check 4 of `tf-db-reach.py` takes guards from every scanned file,
  so a guard file that refuses the owner's databases and opens none itself counts (`as_094`). **TF-093** the
  test-users check's `QUOTED` pattern no longer backtracks without end on a run of escaped backslashes (`as_093`).
  (2) **Release check**: Chatur (a Mac app that opens on Sign in) is in it; `stamp-ok` refuses a version whose check graded
  no Mac app signed in through its own form (`realapp_12`); the copy's seeds get a Mac data folder (`copy_replace`).

- **2026-12-09 — Project A's seven entries fixed; a framework check never holds a phase; `*owner-findings`; the release check grades every screen on every head (owner).**
  (1) **TF-084** a tab screen with no mockup of its own is noted "mockup not compared", never MOCKUP-FAIL (`tab_of` in
  `tf-verify-verdict.py`). **TF-085** an icon counts the same inside a picker's button or beside its combobox (`adornment`).
  **TF-087** a child with its own test id is also placed at its position and paired there when the boxes sit together; a
  box paired apart is re-paired with the sibling beside it; two badges are compared by border only when one is dashed
  (`tf-parity-pair.mjs`, new). **TF-088** the Mac screen check opens a tab's parent by the clicks the code, `--nav` or
  `Verify:Nav:<screen>` gives and clicks the tab (Tab elements, type 80, and PopUpButtons, type 14, are now found); an
  unreached screen keeps a window shot. **TF-089** the Mac zoom level is the text runs' growth (by width while a run stays
  on one line). **TF-090** the Mac mockup comparison leaves out svg text, matches a button by any of its names, counts a
  pop-up button, and grades the screen on view when several are given. Cases `as_084a`, `as_085a/b`, `mac_088a`-`c`,
  `zoom_089a`, `mac_090a`-`c`; each fails on 8 Dec's framework except the TF-087 half of `as_085a`, proven on project A's copy.
  (2) **The launch gap**: a Mac start with no `--profile Verify` is refused when the owner's installed copy is running too,
  not only when none runs (`mac_ours` in `tf-boot-launch.sh`; `la_013mh`).
  (3) **Disputed framework checks** (owner): a row that passes every check of the app's own and fails only a framework
  check an open entry names and is about is graded "Verified, framework check disputed (TF-n)", counted done, listed in the
  ledger's `disputed` map and re-graded when the entry closes. An entry the verdict filed for a shared cause does not
  dispute (`tf_dispute.py`, new; `dispute_11a`-`d`).
  (4) **The Mac head grades Sign in and Home**: with `--sign-out` (`Verify:SignOut`) a window that opened signed in is signed
  out first and the sign-in form is graded as drawn; the screen the app opens on is on view when its control changes
  nothing; clicks given come before a code link the window does not draw (`mac_open_11a`-`d`). Each screen is reached at
  the first width (a 390 pt pass had hidden Chart view's tabs), and an unreached shot is of the app's own window. A Mac
  comparison that did not have a screen on view is as one not given, never "not driven" (`macnot_11a`/`b`). `grade()`
  moved to `tf-native-grade.mjs` for the size limit.
  (5) **TF-086** `*owner-findings {App} {findings}` (flow-master): sorts the findings, runs amend-docs, build-phase and
  triage-and-fix in order, verifies what they did not, one gate, one closing message. Four wirings; WORKFLOW.html rebuilt.
  (6) **The release check missed 38 rows on 8 Dec** because it graded no mockup for Home (its filter left out a screen that
  is a variant of itself), no tab screen against a mockup and no Mac head, and sorted a row the checker failed on both
  frameworks as the app's. Now it grades the Mac head on a Mac (`mac_boot`, `mac_prepare`, `mac_nav`, `mac_sign_out`,
  `mac_parity`), sorts rows by head, lists disputed rows apart (never a pass), and a listed screen a check left ungraded
  stops the release; `update-framework.sh` refuses such a stamp (`realapp_11a`-`c`). A row only the new checker fails whose
  finding was measured and is the app's goes in `<App>-accepted.json` beside the app's settings, with the measurement: listed,
  stamped, and not a stop (`realapp_11d`).
  Fixtures that copy the mockup check now copy `tf-parity-pair.mjs` too. Misses MISS-TechieFlow-20261208-05 to -18 (-18, a fault case racing under load, is open).
  **Measured:** project A, phases 1 and 2, web (its test host) and Mac (its own app, `--profile Verify`), 280 row gradings: rows held by a framework check, old to new: web phase 1 29 to 0, phase 2 12 to 12 (other rows: the Review screen's stat tiles, measured as drawn without the mockup's border and fill, accepted as the app's); Mac phase 1 38 to 0, phase 2 12 to 0. None stopped, none held by a disputed check, none ungraded; 75 pass only on the new; 9 fail on both (open UAT defects, rows with no test). New half 46 min 31 s; old half 8-9 Dec. Every suite passes in UTC and Asia/Kolkata (faults and regression with Playwright); `maccatalyst` 49 of 49 in both zones. The Linux job is unproved until the pipeline runs it.

- **2026-12-08 — TrStudio's comparison is clean; TF-082 fixed; the sweep keeps a project copy; project A clean (owner).**
  (1) **The 13 stopped rows were one checker rule** (`tf-mockup-parity.mjs`, 7 Dec's `rows_09`): it took the icons of every
  unnamed sample box, so a card's own sample picture left the mockup's side. It now takes only an unnamed sample box that
  stands beside a named one of the same kind. Case `rows_09c` (fails on 7 Dec). `wrap_09` was rebuilt on two screens: its
  control had never passed, the lost and added icons cancelling out (`wrap_09b`, last night's).
  (2) **The sweep took half of the real-app copy** (session start, 8 Dec): rsync keeps the app's old dates. A folder holding
  `.tfcore/` is now swept whole or not at all (`tf_sweep.py`). Case `sweep_10`.
  (3) **Project A TF-082:** a UIDesign screen that is a tab of another ("the X tab of A", or `tab "X" of /route`) is listed with
  its parent's route and the tab; the screen check clicks the tab first (`openTab` in `tf-login.mjs`), UNREACHABLE when the
  parent draws no such tab, NOT-MEASURED when no UIDesign names the parent. Cases `as_082a` to `as_082d` (fail on 7 Dec).
  Misses MISS-TechieFlow-20261208-01 to -03.
  **Measured, Mac mini:** TrStudio, four phases, 297 rows: 237 pass on both frameworks, 60 grade the same on both, none
  stopped; old half 55 min 43 s (7 Dec night), new half 59 min 32 s (8 Dec). Suites: every one passes in UTC and Asia/Kolkata
  except `maccatalyst` while the Mac's screen was locked (24 checks, both zones: no test app could show a window); faults and regression were also run with Playwright (`TF_PLAYWRIGHT_DIR`).
  Project A, phases 1 and 2 (8 Dec, after its test database's machine changed address: `copy_replace` in the app's settings
  changes it in the copy only): 138 rows, 5 pass on the old framework and 17 on the new, none stopped, 119 fail on both,
  70 min 24 s. Against the app, phase 2: TF-083's Title-icon finding 4 on the old, 0 on the new; TF-081's menu-label findings
  93 on the old, 0 on the new; TF-082's Rules on a chart UNREACHABLE on the old, OK on the new. `maccatalyst` with the
  screen unlocked: passes in UTC; in Asia/Kolkata 2 checks failed once (a click judged as changing nothing) and passed on
  the rerun, logged as an open miss.
  **Not done:** TF-082 has no Mac head tab click and a tab screen has no mockup line of its own; the Mac click timing miss is
  not fixed (not reproduced). The Linux job is unproved until the pipeline runs it.

- **2026-12-07 (night) — The real-app check is a comparison, on two apps; one same finding on three screens is not measured; nine entries fixed (owner).**
  (1) **A comparison.** `scripts/tf-real-app-check.sh <App>` now runs the whole verify twice on one copy of the app: with the
  framework the app has today, then with this one (`update-framework.sh` into the copy). `scripts/tf-real-app.py compare --old … --new …`
  sorts the rows. A row that passes on the old and fails on the new stops the release (exit 1, and `update-framework.sh` refuses
  the version, naming the rows). A row that fails on both is the app's or the copy's: listed "For the app", it stops nothing. A row
  the old run did not measure and the new one fails is listed "Not sorted". `--only-new` runs the new half again after a fix and
  compares with the old half kept. The stamp `scripts/real-app/last-check.json` holds one record per app. Cases `real_app_08a` to `08f`.
  (2) **Two apps.** The second is a private project ("project A"), on a copy and through its test web host, phase 1; its settings
  live in `scripts/real-app/private/`, which is git-ignored, and the stamp holds its label, counts and nothing else.
  (3) **The shared-cause rule covers reached screens** (`tf_cause.py`, owner's decision): one same failing finding of the screen,
  asset or mockup check on three or more screens of a run leaves those rows NOT-MEASURED with their status kept, and is written
  once into the project's framework feedback file for the app's agent to judge as the app's fault or the checker's. Cases `cause_08f`, `cause_08g`.
  (4) **Entries fixed, a case each:** project A TF-076 (a control in a tab panel drawn closed), TF-077 (one route drawn once per
  role: listed per role, the screen check signs in as that role's test user, otherwise NOT-MEASURED), TF-078 (a one-character
  menu item), TF-079 (a later-phase control in a group the app already draws), TF-080 (a border the colour of its own fill; a
  route with a value reached through the list), TF-081 (a later-phase tag and a differing count in a menu label); TrBlazeUI TF-007
  (the sweep and the run environment keep the temporary folder), TF-008 (`npm install` of a package named playwright, and a
  searched text read as a file), TF-009 (a release number above the last release tag fails the gate's document check on a
  library: `tf-release-number.py`, rule in `fix-issues.md` step 5a); and the guard's refusal of a framework script run from a
  project copy under `tests/.artifacts/`. Cases in `tests/faults/d09a-cases.sh`, `d09b-cases.sh`, `d09c-cases.sh`.
  (5) **Found by the second app and fixed in the mockup check, a case each:** a pick box the mockup draws open read as a box with
  no border (`border_09`); a sort arrow drawn with CSS not seen as the icon the app draws (`arrow_09`); a long sample list keeping
  the icons of its last rows (`rows_09`); an unnamed wrapper charged with the icons of a named box inside it (`wrap_09`). The
  first try at the sort arrow failed seven screens of the second app and the comparison stopped it; it was narrowed.
  **Measured, Mac mini:** project A, phase 1: 88 rows, 3 pass on both frameworks, 82 fail on both, none stopped, 35 min 28 s. TrStudio, four phases: 297 rows, 237 pass on the old framework and 224 on the new, 13 stopped (all one mockup-check rule, fixed 8 Dec), 50 fail on both, 1 not sorted, 111 min 16 s.
  **Not done:** TF-077 in the mockup check and on a Mac head (a role's variant is NOT-MEASURED there, not signed in); TF-076 does
  not click each tab; the guard still does not treat a line break as the end of a command (open miss); the second app ran without
  its unit tests and beside its own running build, on the one test database the two share.
- **2026-12-07 (afternoon) — A real app is the checker's test; one cause is not dozens of defects; the suites run side by side (owner).**
  (1) `scripts/tf-real-app-check.sh [<App>]` copies an app (TrStudio by default; settings in `scripts/real-app/<App>.json`) into
  `tests/.artifacts/real-app/`, puts this framework into the copy with `update-framework.sh`, and runs the verify there phase by
  phase: unit tests, boot of the test web host, browser tests, screen check, asset check, mockup check, verdict (never `--apply`).
  The app's own folder is only read. `scripts/tf-real-app.py compare` names every row that was Verified and that a check now
  fails, whose screen was not reached, or that the app's last verify passed and this run did not, and records the result against
  the framework's fingerprint in `scripts/real-app/last-check.json`. `update-framework.sh` refuses (exit 3) to put a framework
  into a project when no clean check of that fingerprint is on record; a preview and a throw-away project under
  `tests/.artifacts/` are not asked, `--unchecked` is the owner's override. First run on TrStudio, all four phases: 58 min 51 s;
  284 Verified rows, 237 passed again, 42 did not (19 failing tests, 22 mockup findings, 1 render finding), 5 not measured as
  before. So the check on record is NOT clean and the gate refuses this version. Not settled: which of the 42 are the checker's.
  The mockup check has not changed since before TrStudio's verify of 5 Dec, and the copy starts from fresh test data, so some are
  the copy's data order and some are tests the app has outgrown; the check cannot yet tell these apart (it has no run of the
  old framework on the same copy to compare with). (2) `tf_cause.py`, read by `tf-verify-verdict.py`: when 3 or more screens of
  one run are unreachable for the same reason (the first finding with names, routes and numbers taken out), their rows are
  NOT-MEASURED and keep Status and %, and `--apply` writes one entry naming the cause, the screens and the rows in the
  project's framework feedback file (none when an open entry carries the same cause key). A screen unreachable for a reason of
  its own, and a row whose test failed, are graded as before. (3) `tests/run-all.sh` starts every suite at once, keeps the
  suites of one lane (`tests/lanes.txt`: requirements, bugs, doc-check, verify and mirror share fixtures) one after another,
  and prints each suite's line and the time on the clock: 23 min 51 s for all sixteen in Asia/Kolkata on the owner's Mac mini,
  where the suites' own times add up to 65 min 45 s. The pipeline still runs them one after another. Cases in
  `tests/faults/d08-cases.sh`: `cause_08a` to `cause_08e`, `real_app_08a` to `real_app_08e`, `par_08a` to `par_08c`.

- **2026-12-07 — Project A's TF-075 and TF-074; a test build keeps the app's own id (owner, 5 Dec).**
  TF-075: `tf-menus.mjs` no longer holds against the app a mockup menu item that only moves between mockup files (a test id
  starting `mi-mockup-`, or the item marked `data-tf-state` or `data-tf-sample`), and a screen whose route takes a value
  (`/x/{id}`) counts as reached when its menu item lands on `/x`, unless `/x` is another listed screen. Read over the project's
  recorded run of 6 Dec and its real mockup: the item is no longer owed and the screen is reached. TF-074, on a Mac app
  head: `tf-verify-native.mjs` signs in with the test settings' `Verify:Login:User`, `Password` or `TestUser`; a first screen
  with no password field and no Sign in button is a window already signed in; a screen the code's link labels do not reach
  is reached by the toolbar, tab or menu control named for it (the name less a trailing bracket or "form", on view or inside
  a menu on view, opened in turn; a route with a value is no longer skipped unseen); and `tf-verify-verdict.py` leaves a
  Verified row no check could run for as it was (Status, %, Remark) instead of sending it to Needs re-verify (`tf_signin.py`
  holds the rule). Owner's decision: `tf-profile-watch.py` leaves the installed copy's settings file and cache alone when a
  copy with the same id is installed and never lists them for the closing check; `snapshot` keeps each settings file's
  values and the new `settings-back`, run by the boot's stop once the app has quit, writes back every setting the run
  changed, naming it, never its value. Cases in `tests/faults/d07-cases.sh`: `as_075a` to `as_075d`, `as_074a` to `as_074i`,
  `owner_copy_07a` to `owner_copy_07f`. Not run on the real Mac window: every TF-074 part and the settings put-back were
  proved on stand-ins (the fake driver, a settings file inside the test folder).

- **2026-12-05 (afternoon) — A Mac session is tied to the built copy, not the bundle id; `tf-screen.sh off` wins (a project's TF-073).**
  With a second copy of the app (same bundle id) in /Applications, mac2 resolved a session named by bundle id to that copy:
  "Application does not have a process ID", then a 240 s timeout. `openSession` now names the built `.app` with the bundle id
  beside it and `noReset` (mac2 5.2.2 activates it, never relaunches), and passes `appium:showServerLogs` so the runner's lines
  stay in the Appium log. The boot's stop quits the built copy by its pid, no longer `tell application id`. The host check names
  Accessibility only when the runner says access was refused (`tf-verify-native.mjs` uses it too). `tf-screen.sh off` writes
  `owner-screen.off`, which the status, guard, session opener and session-start hook read before `TF_OWNER_SCREEN=1`.
  Cases `ts_073a` to `ts_073d`; `la_013sa`, `la_013sh`, `la_013mb` expect the `.app`.

- **2026-12-05 — No private project's material in the public repository; a stopped run names what stopped it; TrStudio TF-021, TF-022.**
  `tests/mockup-check/as-reviewed/` is now Orchardly, an invented orchard app (30 screens, two invented reviews, 32 findings, two
  present pages) that carries every fault the cases need; every case fails and passes as before. Test files that named two
  private projects now say project A and project L, and their fixtures use invented apps; a coding-standards sample, CHANGELOG
  and session notes lost sign-in addresses, screen names and test names taken from them. New mirror check: no file under
  `tests/` names a private project. `tf-feedback-gate.py` acts on what stopped the run (an open entry the closing message ties
  to a stop, whatever its Blocks mark), not on `Blocks: yes` alone (case `stopped_first_05`). The sweep takes a build's `bin/` or
  `obj/` whole or not at all (TrStudio TF-021, MT7091; case `ts_021`). The guard no longer reads the `2` and `1` of `2>&1` as
  arguments, which had let an install into /Applications through (TrStudio TF-022; case `ts_022`). Framework put into TrStudio.

v1.3.2 is the last published tag (`90014fa`, 21 Nov 2026; v1.3.1 is `15b61bb`, v1.3.0 is `96bea45`). What follows is
in no tag yet. **The owner names the next tag when it is published; no file names it** (owner, 1 Dec 2026, evening: a
number written ahead of a release was wrong twice: in this heading and the release notes' file name, and in three
scripts' comments). The text to paste into the release is `docs/TechieFlow-Release-Notes.md`.
This file has no section for v1.3.2 itself: which of the entries below it already carried was not read from git
here, so the section is everything since v1.3.1 that is in the repository now. Until then `BASE_URL` and `CDP_URL`
are still set for a test run; they go in a later release.

- **The projects' feedback reaches this repository by itself; 20 open entries answered (owner, 2026-12-04, night; Mac mini).**
  New `scripts/tf-upstream-feedback.py` reads `docs/<P>-TechieFlow-Feedback.md` in every project under `~/MyCode` and
  lists the open entries nobody answered (a Reply line under the entry there, a Resolution status row in the copy
  here, or fixed upstream). `session-pointer.sh` prints the list at a session's start and `guard-status-html.sh` (0d)
  holds a run's end while one is listed, in this repository only (both call the script only where it exists). In a
  project, new `tf-feedback-gate.py` (0c) holds the end of a turn that wrote a feedback file with an open
  `Blocks: yes` entry until the closing message's first line names its id (`_status-update-gate.md` says so).
  Cases `upstream_04`, `blocked_first_04`. The entries, each with a case in `tests/faults/d04-cases.sh` or
  `d04b-cases.sh`. AstroLyfe TF-072: `Verify:Db:KeptTestDatabases` (`tf-db-common.py`, `tf-db-reach.py` check 3) and
  `tf-mockup-parity.sh --appium` through new `tf-mockup-parity-native.mjs` for a Mac head (`as_072a`, `as_072b`).
  TF-063: duplicate ids are counted and warned (`tf_feedback.py`, doc-check). TF-064: the Owner-UAT counts part
  (`tf-selfcheck.sh`). TF-069: `guard-verify-deps.sh` reads only what the shell runs. TF-070: `tf-verify-zoom.mjs`
  measures the text's growth on a Mac head. TF-071: `blazor-zoom.cs.txt` uses CSS zoom and the text-size-adjust rule,
  and `tf-maccatalyst-check.sh` requires both. TF-066, TF-067, TF-068 were fixed on 30 Nov and only answered now.
  TrStudio TF-015 (`tf-build.sh` reruns without the shared compiler server), TF-017 (`tf-standards-scan.py` skips a
  Python virtual environment), TF-019 (`sweep-artifacts.sh` keeps a live `verify/run-*` folder whole), TF-020
  (`Verify:Login:Script` in `tf-login.mjs`; `tf-verify-env.sh` checks the sign-in); TF-016 and TF-018 answered, not
  opened (an install into `/Applications` and a secret in `testsettings.Local.json` stay the owner's `!` lines; the
  refusal says which). Chatur TF-054 (`owner-mark` in SCHEMA.md §3.2, its own line in `tf-metrics.sh`), TF-056 (an icon
  the app adds in a sample box is not graded), TF-057 (new `tf-mockup-seed.mjs`: a screen's seed just before the mockup
  check measures it, and listed routes with a value). Sevak TF-062 (fixed 30 Nov, answered now), TF-063 (the sweep
  keeps `.tf-keep` folders and `artifactKeep:` paths). Not run against a real Mac app: TF-070 and TF-072 (b).

- **A mockup quality check that a mockups or amend-docs run must pass before it ends (owner, 2026-12-04; Mac mini).**
  In two reviews of AstroLyfe's mockups on one day, the owner found by eye faults a script can catch. The old step
  checked only links, dead ends, inert buttons and anchors. New `tf-mockup-check.py` (with `tf_mockup_*.py` modules and
  `standards/screen-words.txt`) checks these rules. (1) The page header holds only the title and buttons; a sentence
  beside the title fails unless it is marked `data-tf-value`. (2) The toolbar has one button per menu option, is the
  same on every screen of a role, and carries no screen's own action. (3) A count on a tab, badge, pager or strip of
  counts equals the rows drawn. (4) A fixed set named in the UI design draws that many rows. (5) No button opens its
  own page or a list the page already draws; Refresh only on a region marked calculated. (6) For Blazor source, every
  tab, grid column and form field of a present page is in the mockup or in the UI design's new "Left out, and why"
  table; other stacks are listed in `tf_mockup_source.py`. (7) The owner's findings are kept as rows of
  `docs/<App>-Owner-Findings.md`, each with a scope and a check, and re-checked on every run. `--review` refuses a
  review point that has no row. A finding no code can check is asked per screen. (8) No screen text talks about the
  design or how the program works. `tf-doc-check` runs the check. The Stop hook (`tf-mockup-gate.py`, from
  `guard-status-html.sh`) refuses to end `*mockups`, `*amend-docs` or a day-1 run on any FAIL, on a review point with
  no row, or on an unanswered question. Templates: optional "Left out, and why" and "Mockup rules" sections.
  New suite `tests/mockup-check/` (14 cases). The as-reviewed AstroLyfe set fails by name on every fault the owner
  listed; its corrected twin passes. Controls cover each wrong flag found on the four other projects. Miss
  `MISS-TechieFlow-20261204-01` (weak-check). The four other projects' results are in their feedback files.

- **The pipeline's second time zone only where a clock is read (owner, 2026-12-02; Mac mini).** Validate ran all
  fourteen suites in UTC and again in Asia/Kolkata. The second zone guards one fault, a script that mixes local and
  UTC time. Both jobs now run every suite in Asia/Kolkata, and in UTC all but `install-scripts`, `mirror` (no clock)
  and `requirements` (it runs the other suites again inside itself, about 8 of a pass's 18 minutes here). Measured
  first: eleven of the fourteen suites name a clock-reading script, so the saving is about a quarter of the suite
  time, not the half the maintainer had told the owner. New case `zone_once` (`tests/faults/d02-cases.sh`): the
  Asia/Kolkata pass leaves nothing out, the two jobs' lists are the same, and a suite left out of the UTC pass names
  no script from the clock-readers list at the top of `tests/regression/run.sh`; control: a list with `goal` in it
  is refused. Fails on the workflow of 1 Dec. Release Guide §3 says the same.

- **The pipeline's Node.js warning, and no version number written ahead (owner, 2026-12-01, evening; Mac mini).**
  Run 46664966330 (commit 82f8c7b) was red with no failing case: the Linux job passed, and GitHub never gave the Mac
  job a machine ("The job was not acquired by Runner of type hosted", "Internal server error"). Both workflows now
  use `actions/checkout@v5` and `actions/setup-node@v5`, which run on Node.js 24, so the "Node.js 20 is deprecated"
  warning goes. The release notes file lost the number in its name; every number for a release not yet made, in
  this section, the briefing, the feedback replies and three script comments now says "the next release" or "a later
  release". Of the last ten Validate runs seven were red: six on a case written on one system and first run on the
  other by the pipeline (three on the Mac, two on Linux, one on both), one on GitHub's side. After these changes every `tests/*/run.sh` passed under /bin/bash 3.2 on the Mac mini, 14 of 14 in UTC and in Asia/Kolkata; `npm run validate` and `npm run test:install` pass. The new action versions are proved only when the pipeline next runs.

- **The release named, and the two open misses closed with guards (owner, 2026-12-01, afternoon; Mac mini).**
  Owner's correction: the last published tag is v1.3.2, not v1.3.1; this section's heading and the release notes say
  so. MISS-TechieFlow-20261201-06: the run guard read a word holding a
  variable as "not known", so `S=/private/tmp/x; cp -R a $S/b; cmd > $S/out` passed where the Write tool was refused.
  `tf_guard.py` now follows what the command itself sets (`NAME=value`, `export`, one variable built from another,
  `for NAME in …`; a value outside the project is kept over a later one); a variable the command does not set is
  still not known and passes. Cases `var_01a`, `var_01b`; FR-89 names it. MISS-TechieFlow-20261201-07: new
  `tf_guard_suite.py`. A Bash command that names a suite's run.sh marks `.tfcore/.session/suite-run.json` with the
  session's id; while such a run is alive with its working folder inside the project, a write under `.tfcore` (its
  `.session` folder apart) is refused: the Edit and Write tools, `sed -i` and `perl -pi`, a redirect, `cp`, and a program that names a
  `.tfcore` path and writes a file. Another session, a read and a file elsewhere pass; with no such process left the
  mark is removed. Cases `suite_01a`, `suite_01b`. Both cases fail on the hooks of the morning. Not covered: a
  document or a test file edited during a run (the owner's rule names scripts under `.tfcore`), and a suite started
  from another window. The first full run of the afternoon went red in the goal suite: `suite_01`'s stand-in left a
  `sleep 120` behind, which that suite reads as its own leftover; the stand-in now sleeps 97 seconds and is ended
  with its child. Second run, nothing the suites read edited while it went: 14 of 14 under /bin/bash 3.2 in UTC and
  14 of 14 in Asia/Kolkata with the browser cases on (faults 286 cases, regression 452); `npm run validate` and
  `npm run test:install` pass. The Linux job was not run.

- **The first framework run on the Mac mini: the red pipeline, the owner's own copy, the owner's test (owner,
  2026-12-01; Mac, macOS 27.2.1). Not deployed.** Pipeline run 46440509970 (commit 4b68e35) was red on both jobs for
  three cases, read from the run page's annotations. `docs_30a`, `docs_30b` (Linux and Mac, both zones):
  `tf-phase.sh start` dropped the outer command when the inner one started in the same second (`"$OS" != "$NOW"`), so
  a document step started in a build's first second ended by removing the build's marker; the test is gone from the
  condition. `la_013mb` (Mac): `PlistBuddy` prints "File Doesn't Exist, Will Create: …" on stdout for a missing
  Info.plist and that sentence became the bundle id; new `plist_get` in `tf-boot-launch.sh` returns nothing for a
  missing file. Seen only on this Mac, under /bin/bash: `dev_stop` failed on every run because macOS 27 shows no
  environment for Apple's own programs in `ps -E` (bash and sleep among them; measured), so `--stop` could not find
  the goal runner by its TF_DEVELOP_RUN mark; `tf-develop-watch.py` `kin()` now also takes the supervisor's process
  group and every descendant of a found process. TrStudio TF-013/TF-014, three more guards: `strayCopies()` in
  `tf-appium.mjs` names a running copy of the app without the project's launch arguments (the owner's own), and
  `openSession` refuses while one runs (`la_013sg`, control `la_013sh`); `mac_stray_refuse` stops the Mac boot before
  it opens anything beside it (`la_013mf`, control `la_013mg`); the run guard refuses a typed command that starts the
  project's own app without the arguments, `open` on its .app, by name or bundle id, or the program inside it (rule
  `launch` in `tf_guard_data.py`, cases `launch_01a`, `launch_01b`). Chatur TF-055 was fixed on 29 Nov; new case
  `ch_055c` proves it in the markup of TrBlazeUI's MenubarItem and MenubarShortcut. Chatur TF-058 (a second TF-055
  in Chatur's file): the UsageGuide template's first section is `Owner's test`, optional, once per system
  (`Owner's test (Mac)`), `own 3600`: a section with a word limit of its own, not counted in the document's budget,
  its parts under the entry rules (cases `ug_058a`, `ug_058b`; Schemas §3.7). The schema reader moved from
  `tf-doc-check.py` to new `tf_doc_schema.py`, so the checker stays under its size ceiling. Found while listing what
  the projects must change: `tf-standards-scan.py` counted `$env:NAME = …` (a variable a test sets for the app it
  starts) and Windows' own LOCALAPPDATA as settings read from the environment, 8 of Chatur's 71 findings (cases
  `standards_01a`, `standards_01b`); `CDP_URL=… cmd` passed the guard where `BASE_URL=… cmd` was refused (one shape
  added to guard-shapes-30.txt). New case file `tests/faults/d01-cases.sh`; `run.sh` sources `d[0-9]*-cases.sh`.
  FR-92 and FR-95 name the new cases. Replies, with the list of what each project must change for the guards of
  30 Nov, in `docs/Chatur-TechieFlow-Feedback.md` and `docs/TrStudio-TechieFlow-Feedback.md` (TF-012 to TF-016 and
  TF-056 to TF-058 taken in; `replies_complete` now knows TrStudio's numbering is its own). Each new case fails with
  its rule taken out. Cases that failed once and passed alone, all races in a fixture, none in a script: `la_013c`
  (1 run in 13: the stand-in cmd.exe is started in the background and `stop` could end it before it wrote its line;
  the Windows-launch cases now wait for the line, and the failure names what the boot printed) and, on the cold
  first run, `assets_login_b` and `sv_026b` (`sleep 1` after starting a test server; the 17 such places in
  `tests/faults` now wait until the server answers). Two misses left open that morning and closed in the afternoon (the entry above): a Bash write through a path held in a
  shell variable passes the outside-the-project guard (this run kept its working files in the session's temp folder
  for two hours that way), and nothing stops an edit while a suite run is still going (the first full run's verify
  and requirements results were spoiled so, and a test server stayed on port 5117). Last run, nothing edited while
  it went: every `tests/*/run.sh` under /bin/bash 3.2, 14 of 14 in UTC (97 browser cases skipped, as in the pipeline)
  and 14 of 14 in Asia/Kolkata with the browser cases on (faults 282 cases, regression 452, none failed; one skipped
  that needs /proc); `npm run validate` and `npm run test:install` pass. The Linux job was not run. No app window was opened: Appium is not
  installed on this Mac, so the live Mac suite printed SKIP; the browser cases ran headless from a Playwright found
  in the npm cache.

- **The three half-rules closed, and a void that names only what came before it (owner, 2026-11-30, second pass;
  Windows). Not deployed.** (j) `tf-phase.sh start` records the test server's databases (`tf-resources.sh snapshot`);
  the closing check names a database new since then under any name, never dropping it (`forget db` once dropped by
  hand); case `res_30g`. (c) The app under test is not an agent command, so no hook saw its own writes: new
  `tf-profile-watch.py`, called by `tf-verify-boot.sh` when a desktop head starts and at `stop`, names what the app wrote
  in its own data places (%LOCALAPPDATA%, %APPDATA%, Programs, the Start menu; the Mac's Library; Linux's .local/.config);
  the closing check lists it until `forget outside`; nothing is deleted; case `res_30h`. (a) The Mac head withholds a
  screenshot while a test-settings secret is on the native screen (`tf-appium.mjs`, case `mask_30b`), and the guard
  refuses an agent's own page screenshot that does not call `guardScreenshots` (two shapes). MISS-TechieFlow-20261130-17
  fixed: a `run-void` names the matching records above it on the stream, so the corrected record written after it
  counts (`tf-metrics.sh`, `tf-estimate.sh`, `tf-develop.sh`, `tf-fix-close.sh`; case `void_30`); this run's corrected
  record now counts.

- **The owner's data rules made guards and checks; the Linux pipeline case (owner, 2026-11-30; Windows). Not deployed.**
  Pipeline: run 46336645125 failed FR-89/FR-90 on Linux only. Two things differ from this machine: GitHub's Linux
  machine sets no TMPDIR, and it checks out to a Linux folder, while this repository sits on a Windows drive, where
  `run_env_29` takes its WSL branch and never runs the Linux lines. The morning fix (the unquoted `$TMPDIR`) stands;
  new case `ci_linux_30` copies the suite to the system temp folder and runs FR-89/FR-90 there with TMPDIR unset; it
  fails on 6887f53's suite (the faults run dies after its header line) and passes now. Guards, all in
  `tf_guard_data.py` beside `tf_guard.py`, read by `guard-run.sh`, now also for Claude Code's Read/Grep/Glob and
  OpenCode's read/grep/glob (and OpenCode's bash `workdir`): (a) secrets are used, never shown: the user-secrets
  folder, secrets files, printed or listed secrets and the environment, credential stores and desktop screenshots
  are refused; new `tf-secret.sh` hands a test-settings value to a program by key and masks it in the output;
  `tf-secret-mask.mjs` covers secrets in every page screenshot `tf-login.mjs` pages take; `tf-testsettings.py show`
  masks connection strings and keys too. (b) A test setting or secret in the environment or on a command line is
  refused; new `tf-standards-scan.py` fails test code that reads settings from the environment. (c) powershell, cmd
  and Windows programs are read: installs, Start menu, %LOCALAPPDATA%, registry and Credential Manager writes are
  refused; `Verify:InstallScript` is the one act allowed outside. (d) An agent's `dotnet build` into bin/obj is
  refused; `tf-build.sh`, `tf-verify-boot.sh`, `tf-verify-tests.sh` build under `tests/.artifacts/build`
  (`--artifacts-path`); `--published`/`Verify:Published` starts a published build; `adopt --cdp` (AstroLyfe TF-067);
  new `tf-boot-launch.sh`, `tf-boot-heads.py`. (e) `Verify:Launch:NeedsArguments`/`Arguments`: no launch without
  them, a running copy is attached to (`NONE kind=launch-args` otherwise); the mac2 session never kills or relaunches
  it (TrStudio TF-013/014, Sevak TF-013). (f) new `tf-db-reach.py` (from AstroLyfe's db-reach-check.py) runs first in
  `tf-verify-list.sh` with the standards scan; a FAIL stops the verify. (j) new `tf-resources.sh`: a ledger of every
  database, container, credential and folder a test makes, `new-db` names in the framework's pattern, cleanup at
  `tf-phase.sh start`, `tf-goal.sh` exit and the Stop hook, which refuses to close while anything is left; `orphans`
  lists old leftovers and drops nothing. (g) Reads pass (AstroLyfe TF-068): `dotnet workload list`, `appium driver
  list`, `defaults read`, a path that is only text in a program, a relative path after an unknown `cd`, a framework
  script copied into a fixture. (h) The BRD, UI design and mockups are refused during a build, fix or verify; the
  build's document step (`tf-phase.sh start amend-docs` nested in the build) makes the owner's requested change
  lawful (build-phase.md). (i) AstroLyfe TF-066: the seed runs without blocking the page and a CDP page settles after
  it (`tf-seed-settle.mjs`), a destroyed context is retried once; Sevak TF-062: a size is read back from the page and
  one the page did not take is written "not applied" and not graded. Cases: guards_30 (guard-shapes-30.txt),
  secret_30, standards_30, harness_30, mask_30, docs_30, ci_linux_30, bd_067, bd_067w, la_013, la_013m, la_013s,
  db_reach_30a-e, res_30a-f, as_066, sv_062; each fails on the scripts of 29 Nov. FR-91 to FR-99. Proved in both
  harnesses on a fixture (tests/.artifacts/harness30). Sentences deleted where a guard now works: build-phase's
  "never edit the BRD or mockups", verify-phase's "the BRD or the mockups" and `--password` on the command line,
  _smoke-test-policy's "not environment variables", the UsageGuide template's "never an environment variable",
  the briefing's "no script prints a password".

- **My CI fix broke the Linux job (owner, 2026-11-30; Windows).** Run 46336645125 (commit 6887f53): the Mac job
  passed, the Linux job failed on FR-89 and FR-90 only. Cause: the success message of `run_env_29a` held `"$TMPDIR"`
  inside a double-quoted string; under `set -u` the faults suite stopped dead wherever TMPDIR is unset, which is
  GitHub's Linux machines, printing no FAIL line, so it raised no annotation, and FR-89/FR-90, which run that case,
  failed with it. The Mac sets TMPDIR, and my runs on WSL both set it and take the case's other branch. Re-created by
  running the Linux branch with TMPDIR unset (exit 1, no output), fixed, and re-run that way. So it cannot hide again:
  Validate now annotates a suite that fails without a FAIL line (exit code and last line), the requirements suite
  prints a failing purpose-built check's reason on the indented line the annotation picks up, and `_faults_hold` names
  the case. MISS-TechieFlow-20261130-01.

- **The Mac's mktemp (owner, 2026-11-30; Windows).** Validate's Mac job failed on `run_env_29a`, FR-89 and FR-90 (run
  46295602059, commit 2ed7ff3; the Linux job passed). On a Mac `mktemp -d` with no template ignores TMPDIR and makes
  its folder under `/var/folders`, so the guard of 29 Nov, which let a bare `mktemp` through once the run's
  environment was set, still let a Mac run write outside the project, and the `-p` it suggested does not exist there.
  `tf_guard.py` now refuses every `mktemp` that names no folder, on every system, and points at
  `mktemp -d tests/.artifacts/tmp/<name>.XXXXXX`; `run_env_29a` names its folder through `$TMPDIR`; two shapes added to
  `guard-shapes.txt`. MISS-TechieFlow-20261129-10 (the stream dates it in UTC). Only the next Mac job proves it.

- **Three rules made hooks: no git, nothing outside the project, not the owner's screen; Chatur TF-052 again and
  TF-055; the closing check and an owner's "no next command" (owner, 2026-11-29; Windows). Not deployed.**
  In two days four runs broke rules written only as sentences. Git: `block-git.sh` let reads through in YOLO and
  bypass mode, which is how a Chatur run read `git rev-parse` inside a test fixture and the Mac run `git ls-files -s`
  (its second call, a write, was refused); it also missed git after `if`, `!`, inside a quoted `$( )` and in
  `python -c`/`node -e` code. Now every git and gh call an agent makes is refused in every mode; the command is read by
  the new `.tfcore/hooks/tf_guard.py`, which also reads scripts run from `tests/.artifacts`, `.verify` or outside the
  project (a project's committed scripts, such as Chatur's repository seed, and the framework's own may still run
  git). Writes: new `guard-run.sh` (both harnesses, Bash and the Write/Edit tools) refuses a write, folder or
  temporary file outside the project: redirects, mkdir/cp/mv/tee/dd/rm, output flags, mktemp, npm installing where
  no package.json is, global and machine installs, `dotnet run <file>.cs`, `playwright install`. New `tf-run-env.sh`
  puts TMPDIR, TMP, TEMP and npm's and pip's caches in `tests/.artifacts/tmp`; on WSL with the project on a Windows drive TMPDIR stays `/tmp` (that drive holds no socket files: Chrome stopped at start, case `lk_040`) and only the Windows tools get the project's temp folder,
  handed to Claude Code by `session-pointer.sh` through `CLAUDE_ENV_FILE`, to OpenCode by the plugin's shell env, and
  exported by `tf-goal.sh`. Screen: new `tf-screen.sh on|off|status`, also set by `TF_OWNER_SCREEN=1` at launch and
  `tf-goal.sh --owner-screen`; while on, `guard-run.sh` refuses `open`, `osascript`, `screencapture`, Appium, headed
  browsers and app binaries, `tf-verify-boot.sh` starts no desktop head (NONE kind=owner-screen, listed),
  `tf-appium.mjs` opens no session and `tf-verify-tests.sh` passes no Appium address. Proved in both harnesses on a
  fixture: a headless Claude Code session and an `opencode run` each saw TMPDIR inside, and had `git status` and
  `mkdir /tmp/…` refused. Chatur TF-055: `tf-menus.mjs` drops a trailing shortcut for either system from a label;
  `tf-theme.mjs` `markLaterPhase` treats a mockup part marked `data-tf-platform` for another system as another
  state (`TF_APP_PLATFORM`; WSL counts as Windows). Chatur TF-052 again: the 28 Nov fix did not reach the cause; the
  walk switched the project's branch, the app's menus stopped answering for a while, and the next three menus were
  graded in that state. A menu that opens nothing is now tried once more on the reopened screen, a refused
  put-back too, and the finding names the click before it. `tf-owner-text.py` no longer asks for a next command when
  the owner's own last prompt says to give none (the OpenCode plugin passes `last_user_message`). Rules text: every
  sentence a guard now enforces was deleted from the personas, tasks, the app AGENTS.md, CLAUDE.md and builder
  templates, the routing subagents and the unattended prompt; the descriptions that said YOLO allows git reads
  were corrected; WORKFLOW.html gains the switch and a "Refused in every run" table. Validate: the morning's Mac
  failure (`sv_061a`) was fixed by the Mac commit; its run of 10:46 UTC passed in both jobs. Cases `guards_29`
  (60 shapes in `tests/faults/guard-shapes.txt`), `run_env_29`, `closing_29`, `ch_055`, `ch_052b`; misses
  MISS-TechieFlow-20261129-01 to -08. Also: `scripts/install.mjs` had its own copy of the settings and lacked the new hook (the installer test caught it); `scripts/test-install.mjs` now keeps its sandbox in `tests/.artifacts/tmp` and names npm's folder with `--prefix`, so npm never climbs to the framework's `package.json` (32 checks pass inside the repo, on the Windows drive); `tests/install-scripts` case d picks a tool the stock PATH lacks (this WSL has `/usr/bin/claude`).

- **The install scripts typed on a Mac, `setup-machine.sh`, and WORKFLOW.html back (owner, 2026-11-29; Mac).**
  On the owner's Mac `scaffold-greenfield.sh` and `scaffold-brownfield.sh` answered "permission denied" when
  typed by path: they were stored without the execute bit (`update-framework.sh` had it). Typed as `zsh <file>`,
  all three stopped (zsh has no `BASH_SOURCE`, so `update-framework.sh` took the current folder for the framework
  and printed "Refusing to update the reference template itself"); typed as `sh update-framework.sh`, bash in
  POSIX mode refused its process substitution. All four root scripts are now executable and restart themselves
  under bash whichever shell starts them; a throw-away target under the framework's own `tests/.artifacts/` is
  allowed (the installer too). `scripts/test-install.mjs` no longer sets 0755 itself, which had hidden the missing
  bit, and refuses a temporary folder inside the repository, where `npm install` walks up into the framework's own
  `package.json`. New `setup-machine.sh`: `tfyolo` and the OpenCode folder into the login shell's profile through
  `tf-yolo-alias.sh` (`TF_PROFILE`; its block now also puts `~/.opencode/bin` on PATH), and one line each for node,
  dotnet, claude and opencode. WORKFLOW.html is back at the root, built by `scripts/workflow-page.mjs` from the
  agent files, `opencode.jsonc` and the root scripts; `validate.mjs` fails when it is older than the commands, and
  neither the updater nor the installer deletes a project's copy any more. README: a "Commands" section. New suite
  `tests/install-scripts` (the scripts from zsh, sh and bash, with the stock PATH on a Mac; `setup-machine.sh`
  against a throw-away home; the page check); the Ubuntu job of Validate installs zsh for it.

- **Four faults from two private apps and one new command (2026-11-28; Windows). Deployed to Sevak and Chatur on 2026-11-29, replies merged.**
  Sevak TF-046 (new `tf-text-fit.mjs`, read by `tf-verify-screens.mjs`): the screen check reports text that runs
  past the edge of a box that paints (card, badge, bar) or that a box hiding its overflow cuts part-way, and two
  pieces of text that print over each other; a scroller, an ellipsis, a reader-only box, and text under a dialog,
  sticky bar or popup are left out. On the projects' own mockups it finds such text mostly at 390 px (Chatur 29 of
  31 mockups, Sevak 25 of 44, TrBlazeUI 11 of 11), real overflows in the designs. It also measures at the sizes the project names
  under `Verify:Screens:Sizes` in its test settings (`WIDTHxHEIGHT@RATIO`), and takes `--sizes` and `--scale`.
  `overlayOf` moved to the new file; the screen check loads it only when present, so a fixture without it runs as
  before. Case `sv_046`. Sevak TF-061 (new `tf-long.sh`; `guard-build.sh` message; `_yolo-mode.md`): `start`
  runs a command past ten minutes in a session of its own, `wait` reads it in the foreground (RUNNING exit 3, then
  DONE with the verdict line and the command's exit code). Case `sv_061`. Chatur TF-052 (`tf-menus.mjs`): the first
  click on a menu trigger waits up to the render wait (passed from the screen check), and no click goes to a trigger
  reading `aria-expanded="true"`. Case `ch_052`. Chatur TF-053 (`tf-menus.mjs`, `tf-mockup-parity.mjs`): a trigger
  not visible at the width is "not shown"; an icon finding on an unanchored box names it by its text, and the
  one-icon-one-finding rule compares findings without that name. The icon count Chatur reported was not re-created
  and not changed (a first change to sample rows the app draws broke regression case `ch_005` and was taken out).
  Cases `ch_053a` to `ch_053c`. Regression case `sv_019` copies `tf-text-fit.mjs` into its fixture (it holds
  `overlayOf` now).
  New command `tf-plan-usage.sh` (owner's request): output tokens of the plan's models since the weekly reset, each
  project's and model's share, the pace, and the four weeks before, from Claude Code's and OpenCode's records on the
  machine (WSL reads the Windows side too); settings in `docs/plan-usage.json` or `~/.techieflow/plan-usage.json`
  (template `.tfcore/templates/plan-usage.json`); a per-file cache in `tests/.artifacts/plan-usage/`. Case
  `plan_usage`, in both time zones. Usage guide section "Plan usage". `scripts/measure-projects.py` counts
  `tf-text-fit.mjs` as a screen-side script. Comments in `tf-verify-screens.mjs`, `tf-menus.mjs` and
  `tf-mockup-parity.mjs` were shortened by as much as the code added.

- **Three Chatur faults, one AstroLyfe fault and a test case (2026-11-21, later; Windows). Deployed nowhere.**
  Chatur TF-049 (`tf-menus.mjs`, MISS-TechieFlow-20261121-04): a tickable menu item that changed nothing the walk
  could see is read again from the menu reopened; a tick that moved is "toggled its tick" and is put back. Case
  `ch_049`. Chatur TF-050 (`tf-verify-tests.sh`, -05): `--no-build` goes to `dotnet test`; `--from-log <log>` only
  parses a finished log (refused while it has no end-of-run line); the unit run first prints how to read its log if
  the call is cut off; `verify-phase.md` step 3 says so. Case `ch_050`. Chatur TF-051 (`tf-dropdowns.mjs`, -06): a
  dialog the dropdown walk opened and Escape left open (TrBlazeUI's Sheet) is closed by its Close button, then by a
  click beside it on a spot with no control; one still open is named and that width's overlap is not measured. Case
  `ch_051`. AstroLyfe TF-065 (`tf-theme.mjs`, one line each in `tf-verify-screens.mjs` and `tf-mockup-parity.mjs`,
  -07): a page whose meta, `<html>` and `<body>` colour scheme still say light only once dark is put on has no dark
  theme, in auto mode and under `--themes light,dark`. Case `as_065`. MISS-TechieFlow-20261121-03 closed: case
  `lk_046c` runs the scripts from its fixture's own `.tfcore`, so a command running in this repository no longer
  fails it. Every touched script at its size ceiling had comments shortened by as much as the code added.

- **Two check faults and two document lines (2026-11-21; Windows). Deployed nowhere.**
  TrStudio TF-011 (`tf-mockup-parity.mjs`, MISS-TechieFlow-20261121-01): a mockup's drawn slider (a textless box of
  class `slider`, a range input, or a library's `role="slider"` handle and the textless box around it) is a slider
  and nothing in it a badge; the two sides are matched by count under the same parent, and a slider the app does not
  draw is a `missing` slider. A mockup box with no text, no icon and no class saying badge, pill, chip, tag or dot is
  no longer reported as a missing badge; `tf_059`'s control half changed with it (its unnamed track is no longer
  reported where the app draws no switch; its dot now carries class `dot`). Case `ts_011`. The script is at its size
  ceiling, so comments were shortened by as much as the code added. TfLens TF-061 (`tf_signin.py`, new;
  `tf-verify-verdict.py`, `tf-verify-emit.py`; MISS-TechieFlow-20261121-02): when `screens.json` says the sign-in
  failed, a row whose screen was sent to the sign-in page or whose test failed waiting for an address is
  `NOT-MEASURED`, keeps its Status and % exactly (a Verified row too, with or without an earlier PASS on record) and
  gets no gate record and no miss; the same when no screen check signed in and a test stopped on the sign-in path.
  Not covered on purpose: the Sign-in screen's own rows, and a test stopping on the sign-in path in a run whose screen
  check did sign in. Case `tf_061` (three halves). Both cases are in `tests/faults/n21-cases.sh`. README "Watching a
  long run": one line on `instanceIdleTimeout=-1` under `[general]` in `.wslconfig`. `docs/TechieFlow-How-It-Works.md`
  no longer names a version in its two "added 2026-11-08" notes; `WorkFlow-Context.md` lost its two as well. Replies
  are in this repository's copies of the TrStudio and TfLens feedback files only.
- **Deployed (2026-11-20; Windows).** `update-framework.sh` on AstroLyfe, Chatur, Sevak, TfLens, TechieRag and Lekhak, then AppManager once its agent had
  finished (not TrStudio, which the Mac pulls); each `.tfcore` now matches this tree byte for byte. Earlier replies were
  already in every app; AstroLyfe got one new resolution section (the TF-062 follow-ups), by insertion only. Its stopped
  develop run is not resumed, and `tf-develop.sh --mode` in a plain session there says `off`.
- **The develop run documented end to end, and its two open misses fixed (2026-11-19, night; Windows).**
  README: rows for `*develop-status`, `--follow`, `--stop`, `--resume` and `--model` in both harness columns, and a
  section "Watching a long run" (where the run runs, how the launching window follows it, other windows, a closed
  window, sleep, restart and WSL shutdown, stop and resume, log and Build Report, the model). The same facts in
  `docs/TechieFlow-How-It-Works.md` §3.11, `docs/OpenCode-Deployment-Guide.md` §8, `WorkFlow-Context.md` §2 item 9
  (open items trimmed to stay under 3,000 words) and the flow-master `*help` table. MISS-TechieFlow-20261119-04: develop
  mode, and the database container it unlocks, now hold only in processes carrying the run's own `TF_DEVELOP_RUN`
  (`tf-develop.sh --mode`; `guard-verify-deps.sh`); a stopped run's `develop.json` no longer turns a new session into
  develop mode. Case `dev_mode`; regression `dev_002` now sets the mark. MISS-TechieFlow-20261119-03: the Build Report
  takes each attempt's tokens from the goal cycles' own output (`.tfcore/.session/develop-tokens.json`), saved at the
  step's end, rescued from the cycle files before a resume or `--report`, and moved aside at the next step's start
  instead of being picked by file time (a file on a Windows drive can read a second early). On a copy of AstroLyfe's
  run the report reads 29,314 tokens out instead of 4,763. Case `dev_tokens`. Deployed nowhere.
- **AstroLyfe TF-062: a develop run can be followed, checked and stopped, and runs on the launching session's
  model (2026-11-19, evening; Windows).** The run started on AstroLyfe at 17:48 could not be seen: the launching
  window ended its turn, `develop.log` had one line per step, nothing said whether it was alive, and it ran on
  Sonnet (the routing default) from an Opus window. A new `tf-develop-watch.py` and five switches of `tf-develop.sh`:
  `--follow [--next]` (the launching window follows the run to its end: Monitor in Claude Code, a background
  command in OpenCode), `--status` (`*develop-status {App}`: pid and host checked, never assumed), progress inside a
  step (each goal cycle and each verify, into `develop.log`), the model (`--model`, else the launching session's,
  read from its Claude Code transcript or OpenCode store, else refused; passed with `--no-fallback`), and `--stop`
  (every process carrying the run's `TF_DEVELOP_RUN` mark, the step recorded for `--resume`). Cases `dev_follow`,
  `dev_follow_next`, `dev_status`, `dev_progress`, `dev_model`, `dev_stop` in `tests/develop/run.sh` fail on the
  morning's scripts and pass now. Deployed to AstroLyfe only; its run is not resumed.

- **Chatur TF-048 and the deploy (2026-11-19, morning; Windows).** Case `ch_048` in `tests/faults/n19-cases.sh`
  fails on the scripts of the night before and passes now. Chatur's copy was a Windows path
  (`C:\ChaturRuns\fix-20261118-night`), which `tf-doc-tests.sh` could not see on WSL, so `--root` or `buildCopy`
  named that way read "does not exist"; with no copy named the step built in the repository without a word. A Windows
  path is now read through `wslpath`, the step prints a `note` first when it builds here, and the status gate's step 4
  and `*amend-docs` step 11 say to pass `--root <copy>` (step 4 reworded to keep the shared rules at 3,000 words).
  Miss MISS-TechieFlow-20261119-01 (weak-check). Then `update-framework.sh` ran on Chatur, Sevak, TfLens, AstroLyfe,
  AppManager and Lekhak (not TechieRag, TrStudio or TrBlazeUI); each now holds this working tree byte for byte. The
  night's replies were merged into each app's own feedback file under their entries (never copied over), with the
  entries' Status lines; AppManager had none.
- **The faults of 17 and 18 Nov from five projects, and the owner's two metrics faults (2026-11-19, night;
  Windows; deployed nowhere).** Sevak and Chatur were running their own fix runs, so no app folder was written,
  run in or updated; every app file was read only, and the replies are in this repository's copies of the
  feedback files. Each fault has a case in `tests/faults/n19-cases.sh` (or `n19-metrics-cases.sh`), sourced by
  `tests/faults/run.sh`, that fails on the scripts the projects had on 18 Nov (the working tree of 16 Nov) and
  passes now, with a control half.
  - Chatur TF-045 (`ch_045`), my own slip of 16 Nov: the Sevak TF-042 rule read "a control one element away" on
    one side only, so two wrappers measuring alike (0 px on 28 px, no fill, no ring) were "a badge on one side".
    Two anchors that measure alike now agree. The page passes on `4659972`, so the 16 Nov change was the cause.
  - TfLens TF-059 (`tf_059`): a mockup switch's empty track was a missing badge where the app draws a library
    switch (which the badge count leaves out). It is now that switch's track. The same page fails on every
    version since 11 Nov, so the 16 Nov change is not the cause; why TfLens passed on 12 Nov is not known.
  - TfLens TF-060 (`tf_060`): a later phase's row no screen of its own phase owns is resolved against the earlier
    phases' UIDesigns (its mockup, its screen's name, or a route its entry names). On the projects' documents,
    274 later-phase rows in 6 projects (AstroLyfe 7, Chatur 65, Lekhak 18, Sevak 56, TfLens 57, TrStudio 71) gain a
    screen and will be screen- and mockup-checked from their next verify.
  - Chatur TF-039 (`ch_039`): `tf-register-test-users.mjs` sends and needs `ApplicationId` only with no API key.
  - Chatur TF-046 (`ch_046`, filed during the run): `tf-build.sh` counts any error on a line of a `.cs`, `.razor`,
    `.xaml` or `.cshtml` file as a code error on the first rung (CsWinRT1032 was tried on every rung, then "host issue").
  - Chatur TF-047 (`ch_047`, filed during the run): `tf-menus.mjs` compares the browser's page targets before and after
    a click that changed nothing else, so a second web view opened by a menu item is "opened a window". Proved over
    CDP with a page in a browser context of its own; not on a WebView2 head.
  - Chatur TF-038 (`ch_038`): a verify run from a separate copy writes its checklist cells, ledger and records into
    the project the session names, when that project holds the checklist (verdicts.json `home`).
  - Sevak TF-045 (`sv_045`): `buildCopy:` in `core-config.yaml` (or `tf-doc-tests.sh --root`) makes the gate's doc
    tests build and run in that copy; a missing copy is NOT-RUN, never a build in the repository.
  - Lekhak TF-046 (`lk_046`, `lk_046c`): `tf-fix-close.sh` leaves a run record with no start out of its follow-up
    and names it; with no start at all it writes no run record (the source of Lekhak's six).
  - TrStudio TF-008 (`ts_008`): the status facts shorten a long phase name so `current_phase` fits the guard's 120.
  - TrStudio TF-009 (`ts_009`): `<CodesignProvision>` counts as a profile. TrStudio's own project: WARN to OK.
  - TrStudio TF-010 (`ts_010`): a select at opacity 0 is not graded; the label under it is, when it cuts sideways.
  - Owner: a Claude Code reply was counted once per content block (`tokens_once`); TechieBlog's estimate-phase of
    16 Nov recorded 772,297 output tokens for 20,193. Most older records are 2 to 5 times high and stay as written.
  - Owner: `tf-estimate.sh` charged every row one verify and one fix pass (`estimate_phases`); history is now counted
    per finished phase. Over 28 built phases the old method gave verify 0.15 and fix 4.5 times what was spent; the
    new one 0.99 and 0.99 (SCHEMA §2.8, new field `basis_phases`).
  - `*develop-end-to-end` for an existing app (owner's option A): a new `tf-develop-plan.py` skips a Day-1 stage whose
    documents exist (or writes only the missing ones), runs every row of a Large app's Phases table in order
    (`build-pN` with `appPhase` set, then `handoff-pN`), and `--no-git` leaves git to the owner; `--dry-run` prints
    the plan. Cases in the new `tests/develop/run.sh`; a dry run on a scaffolded two-phase Large app. A second dry
    run, on a scratch copy of AppManager's documents (Large, two phases), first planned to write a second usage guide
    (AppManager's is `-Usage-Guide.md`) and a UIDesign for its finished phase 1; the plan now accepts every name the
    readers accept and wants a design only for a phase still to build (`dev_names`). It now plans phase 2's missing
    UIDesign, skips phase 1, then builds and hands off phase 2.
  - `sv_015d` expected `applicationId` beside a key; it now expects what Chatur TF-039 asks.

- **Chatur TF-037 and Sevak TF-040 to TF-044 (2026-11-16, afternoon; Windows).** First, the Mac commit `4659972` was
  run here before any change: `tests/faults` 119 ok, none skipped (Playwright from TrBlazeUI); `tests/regression`
  449 ok, 1 skipped (`lk_032`, a Mac), on a whole copy of `4659972`: nothing failed on Windows. Each
  fault below has a case in `tests/faults/n16-cases.sh` (sourced by `run.sh`), built from the project's own page or
  state, that fails on the scripts of `4659972` and passes now, with a control half.
  - Chatur TF-037 (`ch_037`): the sweep deleted old files one by one, so a test repository under `tests/.artifacts/`
    kept HEAD and index and lost its objects and refs; git then found Chatur's own repository, and a seed wrote
    four check-ins and three branches onto Chatur's main. `sweep-artifacts.sh` now takes a folder holding `.git`
    whole (once its newest file is old) or leaves it whole. And a new `tf-test-guard.sh` runs under every seed
    (`tf-verify-screens.mjs`), every browser test run (`tf-verify-tests.sh`), every unit-test run (`tf-build.sh
    test`) and every app `tf-verify-boot.sh start` runs on this side (Chatur's app runs `git` by name): a `git` put first on PATH refuses any write to the project's own repository, whatever state the test
    folder is in; for a seed, git also cannot climb out of the test folder (`GIT_CEILING_DIRECTORIES`). Proved with
    the test folder half deleted. Not covered: git called by full path, a library reading `.git` itself, and git
    on the Windows side of `tf-build.sh`'s cmd.exe and PowerShell rungs.
  - Sevak TF-040 (`sv_040`): a gradient's stops are each seen over what is behind them before the mean is taken.
  - Sevak TF-041 (`sv_041`): a textless box in a progress bar, or as tall as a track that clips it, is a fill, never
    a badge (HTML elements only: an SVG's insides are no fill).
  - Sevak TF-042 (`sv_042`, `sv_042c`, `sv_042d`): when either side draws the box as a control (or `role="tab"`), or
    the element one away is one (Sevak anchors a `<span>` around TrBlazeUI's tab button), both sides are judged by the
    control's pill rule. The span shape was missed by the first version and found by reading Sevak's running copy.
  - Sevak TF-043 (`sv_043`): the dropdown check closes whatever its click opened (the trigger, Escape, then a click
    on a spot with nothing under it). One that stays open is named, not opened again on that route, and that
    width's overlap check is left out.
  - Sevak TF-044 (`sv_044`): when the hop away comes back to the screen by itself, the screen is open: it has arrived
    when half its controls are on the page.
  - `tf-mockup-parity.mjs` took out as many bytes as it gained (comments shortened); `tf-verify-tests.sh` stays at
    600 lines.
  - Found in the full run here: `tests/requirements` kept `CLAUDE_PROJECT_DIR`, so under Claude Code `fr_35` and
    `fr_55` wrote two `Fx` run records into this repository's `runs.jsonl` and failed (the 18 Oct fix covered
    `tests/regression` only). It now clears it as the other suites do; the two records are voided
    (MISS-TechieFlow-20261116-10).

- **TrStudio TF-003 to TF-007 (2026-11-16, Mac; deployed to TrStudio only).** Each fault has a case that fails on
  the scripts of `572b111` and passes now, with a control half; the new cases live in `tests/faults/ts-cases.sh`,
  which `tests/faults/run.sh` sources (it is near the test-file size cap), against a stand-in mac2 server,
  `tests/faults/fake-mac2.mjs`. Then checked on TrStudio's running app.
  - TF-003 (`ts_003`): a later phase's box the app already draws is no other state. `laterReached` in `tf-theme.mjs`
    unmarks it on the mockup when the app holds its anchor, or with none its tag and text under the same anchor, so
    both sides number their siblings alike. On the app: Login's and Setup required's shifted-box findings are gone.
  - TF-005 (`ts_005`): rows are counted from the text nodes' line boxes, a new row when a box's bottom sits more
    than half a box below the row's. A fixed-height button is one row; `am_015`'s padded wrap still shows.
  - TF-004 (`ts_004`): the click-path code moved to `tf_nav.py`. A page's own links count, the screen nothing in the
    menu reaches gets `nav_from`, and list.json carries the link graph (`links`). The Mac checker tells the screen on
    view by its own links (not menu labels) and plans from there.
  - TF-006 (`ts_006`): a C# call whose first two arguments are a label and a route is a menu link; a wholly computed
    href is no link (it matched every one-segment route); a label not on view is looked for again after a
    "Switch to …" control.
  - TF-007 (`ts_007`, `ts_007c`, `ts_007e`): a control is scrolled into the window first (aimed at the web view, by
    the full distance: mac2's delta is in points, and aimed at the window TrStudio's page moved 19 points); a click
    that changes nothing is no step, unless the window already shows that screen. Found on the real app and fixed:
    "Account" matched "Create an account" (labels now match only with icons or punctuation around them), and the
    sign-in typed nothing holding "@" or "!" (`tf-appium.mjs` reads the field back and types again with
    `macos: keys`).
  - `tests/maccatalyst/make-hybrid.sh`: Manage Crowd is driven before Broken. After Broken's unhandled error the web
    view stops, and the old expectation passed on a window the click had not changed.
  - On the app (16 Nov): Mac head, signed out, four screens reached at 1280 and 390; signed in, the seven admin
    screens. Not reached: Character library, Comparison, Account, because both configured test users land on the
    management surface with no switch (TrStudio's data). TF-001 seen on its no-password branch only.

- **Nine faults of 15 Nov from four projects (2026-11-15, night; deployed to Chatur, Sevak, Lekhak, TfLens,
  AppManager, AstroLyfe and TechieRag; not TrStudio, which was being worked on from the Mac).** Each fault that
  needed code has a case in `tests/faults/run.sh` that fails on the scripts of `15b61bb` and passes now, with a
  control half. Proved on fixtures, and the first on this machine's real cmd.exe, PowerShell and dotnet 10.
  - Lekhak TF-044 (`lk_044`): cmd.exe split a test filter at its space; dotnet refused it (MSB1008) and the next
    rungs were tried. On the script Lekhak had on 14 Nov those rungs cut the command at the `;` of the logger
    argument and ran every test, twice (reproduced here with a throw-away project). Now, when an extra argument
    holds anything but plain characters, the Windows rungs get the extra arguments in a file, one a line
    (`dotnet test <target> @file`): a space, `|`, `~`, `'` and `"` arrive whole. A `"` in a filter goes as `%22`,
    because dotnet itself breaks on it (MSB4177). Arguments dotnet refuses are one `FAIL` line and no other rung
    is started; `tf-verify-tests.sh` then exits 2.
  - Chatur TF-034 (`ch_034`, `measure_rows`): since 14 Nov a control is a pill only when fully rounded, but the
    box around a text field was still a pill at 6 px, so Sign in and Register kept failing. The box around a
    text field is judged as the field is. And `measure-projects.py` said "0 rows move": it replays the grading
    step over records the old mockup check wrote, for the rows of the last verify only. A row with a screen now
    reads "not measured" when a script that measures screens differs, and the cell says how many of the
    project's rows the last verify covered.
  - Chatur TF-035 = Lekhak TF-045 (`ch_035`): one waiting rule for the screen check and the mockup check,
    `waitLoaded` in `tf-login.mjs`. Loaded: no loading sign, half of the mockup's controls on the page, that
    count quiet for 300 ms. It waits up to `--render-wait`, once more while a loading sign shows. A screen still
    loading is "not measured" in the mockup check; the screen check grades it as it stands and says so.
  - Chatur TF-036 = Sevak TF-039 (`ch_036`): which `look` mark a finding belongs to is one rule in
    `tf_looks.py`, by the order of the calls or the mark `--look` names. Rows logged together right after one mark: the
    first carries the time and the others name it. Two marks open and none named: not measured, with the reason. A wrong figure already
    recorded is marked with `tf-emit.sh --amend <miss> discovery_scope not-measured "<why>"`.
  - Lekhak TF-040: nothing owed. Lekhak found both symptoms were its own app's; the mockup half is TF-045.
  - TrStudio TF-001 (`ts_001`): the Mac boot matched "REQUIRES user authentication" in capitals only; macOS 27.2
    prints it in small letters. The host checks moved to `tf-mac-host-check.sh`, which stops the boot before the
    driver starts and names the one-time `sudo` command, also when the driver's helper timed out enabling
    Automation Mode. The boot script shrank by 26 lines.
  - TrStudio TF-002 (`ts_002`): a gradient is a fill. The mean of its colour stops is read on both sides.
  - Not measured on any running app: the three mockup and screen rules above. `measure-projects.py` says so
    per project.

## v1.3.0 and v1.3.1 (since v1.2.4)

v1.2.4 is the tag at `4699d14`. What follows is in no published package yet and goes out as **v1.3.0**, not
v1.2.5: besides the bug fixes it adds a feature, effort estimates in tokens with a new command, a new script and
a new telemetry stream, so a minor version (owner, 2026-11-08).

- **New: `*estimate-phase {App}` — what a phase should cost in tokens and time, set beside what it did cost.**
  - Run before `*build-phase`. `tf-estimate.sh <repo> --phase N [--family <repo> ...] [--dry-run] [--json]`
    reads the phase's checklist rows and the repo's live run records. Per cmd (build-phase, verify-phase,
    fix-issues) and per row prefix (REQ-UI, REQ-FN, REQ-RAG, REQ-NFR …) it takes each earlier run's output
    tokens and wall time per row, and gives each row the first quartile, median and third quartile: low,
    mid, high. A UI row is estimated from UI history only.
  - Fewer than three runs: the history of the family repos the owner names is added (basis `family`).
    Still fewer than three: "no precedent", never a number. Runs on the phase's own rows are left out, so a
    finished phase can be estimated honestly after the fact.
  - It prints per row and per phase: build, machine QA (verify plus fix) and the total, with the basis and
    the model that made the estimate. Owner UAT time has no stream and prints "not measured".
  - The records go to a new stream, `docs/metrics/estimates.jsonl` (SCHEMA.md §2.8), through `tf-emit.sh`,
    never to `runs.jsonl`. The rule that tokens are never estimated into a measurement stands. `tf-emit.sh`
    refuses an estimate whose figures are out of order, or that carries a number with basis `none`.
  - `tf-emit.sh --current-model` names the estimating model, read from the session pointer the way a run's
    window is read.
  - Reconciliation: `tf-metrics.sh --estimates`, and an `estimates` block in `--report` and `--rollup`. Per
    phase and estimating model it prints the estimate's mid and range beside the actual. The actual is the
    live runs of that cmd that touched the phase's rows; a run that also touched other rows counts its share
    only, labelled apportioned. Fewer than three runs: insufficient data. Two columns, never one number.
  - metrics-report gains question 6, "estimate against actual", and its provenance rule a fourth
    separation: an estimate never pools with a measurement (SCHEMA.md §6). `*handoff-phase` prints the
    reconciliation table last; `build-phase.md` names `*estimate-phase` as the step before.
  - Registered in the Claude mirror, `opencode.jsonc`, the flow-master command table, `routing.yaml`
    (economy), the README and How-It-Works. `install-metrics.sh` seeds the sixth stream.
  - **Known bias, stated:** a row's QA figure is one verify pass and one fix pass. On Sevak phase 3, the first
    reconciliation, verify ran 40 times over the phase's rows and its actual sits far above the estimate.
  - Suite: `tests/estimate/run.sh` (19 cases: enough history, family fallback, no precedent, the refusals,
    the model, the reconciliation). DECISIONS.md 2026-11-08 says why estimates have their own stream.

- **Ten faults of 14 Nov from three projects, and the failed Linux CI of `0c8158f` (2026-11-14, evening;
  deployed to Chatur, Sevak, TfLens, AppManager, AstroLyfe and TechieRag; not Lekhak, where a session was running,
  nor TrStudio).** Each fault
  has a case in `tests/faults/run.sh` that fails on the scripts of the last commit and passes now, with a control
  half. Proved on fixtures; `scripts/measure-projects.py --base HEAD`: no row verdict, test or document finding
  moves in 13 projects; the browser-side scripts that changed need a running app and were not measured.
  - Lekhak TF-042 (`lk_042`): the check draws the app in the mockup's site theme; Lekhak's mockups say
    fluent-modern, the app runs minimal, so its buttons had a 6 px corner there. A button or link is now a pill only
    when fully rounded; every shape and colour finding prints both measured values and the site theme the app
    was drawn in. No model reads either page; the clause rules are fixed code rules.
  - Chatur TF-030 / TF-027 reopened (`ch_030`, the Board's own shape): a box's controls inside another state
    (a mockup's open list) or `aria-hidden` are not counted when deciding trigger or picker. `ch_027` had drawn the
    popwrap without its open list.
  - Chatur TF-029 = Sevak TF-037 (`ch_029`): `tf-build.sh` escapes extra arguments for cmd.exe (`^`) and quotes
    them for PowerShell and winrun; a shell that cuts one is reported, no other rung tried; a WSL rung on a tree
    the Windows side builds removes the restore files it wrote. Proved on this machine's real cmd.exe and
    powershell.exe.
  - Chatur TF-031 (`ch_031`), Lekhak TF-041 (`lk_041`), Sevak TF-038 (`sv_038`): `tf-dropdowns.mjs` grades
    wrapped options in a list narrower than the window, opens menu-built pickers outside a menu bar, measures
    every native select (Lekhak's `cutSelects` rule), opens `aria-haspopup="dialog"` triggers and grades the
    pickers inside, names mockup pickers in another state that no click reached, and each screen's JSON and
    line say how many lists were opened.
  - Lekhak TF-040 (`lk_040`): a screen failed on console errors alone is opened again and charged only the errors
    that come back (`console_once` keeps the rest); an EMPTY screen on a desktop head is measured once more.
    The cause on the head was not found; Chromium's console replay (Lekhak's guess) is not reproduced by stock
    Chromium. The mockup check's half of TF-040 is still open.
  - Sevak TF-036 (`sv_036`): `miss_class` is replaced by a correction with a reason (SCHEMA §5.5.7); the amend
    check moved to `tf-amend.py`; `--open-miss`, the report and the miss list read the corrected class.
  - Owner item 9 (`find_cost`; Lekhak TF-043, Chatur TF-032): the status gate (`tf-discovery-gate.py`, Stop hook
    check 6) names every miss of the closing command whose finding cost is "not measured" until the closing
    message says so. Chosen over an automatic mark: no script sees when an agent moves to the next problem.
  - Owner item 10 (`verify_mark`; Chatur TF-033): `tf-verify-list.sh` marks a verify that skipped step 0; the emit
    records from that mark and ends it; a verify with no mark gets no run record. Its program moved to
    `tf-verify-emit.py`.
  - Size limits held by moving code, not raising ceilings: theme and mockup helpers to `tf-theme.mjs`, the
    duplicate render wait to `tf-login.mjs`, the amend check and the verify emit program to their own files.
  - **CI of `0c8158f`**: the Linux job's only real failure was `ch_010`. `dotnet run -p:TargetFramework=net<N>.0`
    restores for the project file's `net10.0` and then cannot build net<N>.0 (NETSDK1005), so the case passed only
    where the newest SDK is 10; the runner's is older. The case now writes the target into its copied project.
    FR-69, 72 to 77 and 85 failed with it because `tests/requirements` grades every line whose check names
    `tests/regression/run.sh` by one run of the whole regression suite. Skip lines in the regression and faults
    suites now read `skipped: <case> — needs <what>` and each suite ends with the count of skipped cases.
  - Found while reproducing CI: `tests/requirements/run.sh` ran each check with the FR list still on its stdin, and
    the regression suite read it, so FR-27 to FR-72 were never graded or printed. Checks now get no stdin, and the
    runner fails when it reports fewer FR lines than the document has. `sv_005`'s fixture gets the start mark step 0
    writes (it had none, which the verify's own mark of item 10 now notices); its assertion is unchanged.

- **Ten faults of 13 Nov from five projects (2026-11-14; deployed to Chatur, Sevak, Lekhak, TfLens, AppManager,
  AstroLyfe and TechieRag).** Each has a case in `tests/faults/run.sh` that fails on the scripts of the last
  commit and passes now, with a control half that shows a real finding is still reported. Proved on fixtures;
  `scripts/measure-projects.py --base HEAD`: no row verdict, test or document finding moves in 13 projects; the
  browser-side changes (parity, menus, dropdowns) need a running app and were not measured.
  - **Chatur TF-027** (`ch_027`): a picker's own arrow counts as an icon on neither side. A trigger (a button, or a box
    with one) paired with the app's `[role=combobox]` or native select gives up its icons, as the app's arrow
    always did; a plain `<span>` with a chevron is still compared (`tf_046`); the date-box rule of Sevak TF-027 runs through the same lines (`pick` in the in-page
    signature). Held 32 Chatur rows. `sv_025` to `sv_032` pass unchanged beside it.
  - **Chatur TF-026** (`ch_026`): the menu walk notes the submenu row whose label the page shows outside the
    menus (the open project's name) and clicks it again after the rows, so later screens and seeds run on the
    project the walk found. `tf-menus.mjs`'s submenu path is one helper now (`toChild`).
  - **Chatur TF-028** (`ch_028`): run records gain `checks_provider` and `checks_model` (SCHEMA.md §2.5c), the
    provider and model the app under test called, read by the new `tf-checks-model.py` from the test settings
    and written by `tf-verify-emit.sh` and `tf-fix-close.sh`. Optional; never the key; TfLens reads them beside
    `model`.
  - **TfLens TF-058** (`tf_058`): the new `tf-dropdowns.mjs`, run by the screen check at every width, opens each
    `[role=combobox]` / `[aria-haspopup=listbox]` list once: an option cut short or a list outside the window is
    a visual finding. A native select is left out. Adds findings.
  - **Sevak TF-033 to TF-035** (filed here from the owner's report): `tf-log-miss.py` takes a miss's discovery
    window from the latest `tf-triage.sh look` mark (`sv_033`); a miss-fix carries every part of a fix recorded
    around chained verifies, not the first (`sv_034`; 26 Sevak records had 61 s of a 111-minute fix); `--amend`
    with a reason is a correction that replaces a set value or clears it with `none`, recorded on the stream
    and applied by `tf-metrics.sh` and `tf-misses-md.py` (`sv_035`, SCHEMA.md §5.5.7).
  - **AstroLyfe TF-001** (`as_001`; the file was started here): `tf-verify-tests.sh` writes the boot address
    into `tests/verify/testsettings.Local.json` as `Verify:BaseUrl` / `Verify:CdpUrl` for the run and puts the
    keys back after (`tf-verify-settings.py`); `BASE_URL` and `CDP_URL` stay set for now. The
    test-users check also reads `docs/<App>-TestNUsageDoc.md`, a section running to the next heading of its level.
  - **AppManager TF-031** (`am_031`): `tf-verify-list.py` printed the guide's Password column; it prints
    `password: set|not set` now and keeps no value in `list.json`. `tests/faults/secrets/scan.py` runs every
    script in `.tfcore/utils` four ways against a project of fake secrets and fails on any that appears.
  - **AppManager TF-032** (`am_032`): `tf-brd-status.py` without `--phase` refreshes every phase whose checklist
    is newer than its BRD, the status gate's own test.
  - Over-limit files took out what they added (`tf-emit.sh` 1832 → 1822 lines, `tf-menus.mjs`,
    `tf-mockup-parity.mjs`, `tf-verify-screens.mjs`); the ceilings were lowered.

- **Sevak TF-031 and TF-032, TfLens TF-057 (2026-11-12, evening; deployed to Sevak, Chatur and TfLens only).**
  Each has a case in `tests/faults/run.sh` that fails on the scripts of the last commit and passes now, with a
  control half that shows a real finding is still reported.
  - **TF-032** (`sv_032`): `tf-mockup-parity.mjs` listed at most 200 anchors inside a box, so the rows that
    repeat a mockup sample row (same anchor, or the same with other numbers) past the 200th kept their icons on
    the box: Sevak's Assistant conversation with about 95 answers read "app carries an icon the mockup does
    not". The list is complete now; the rule is unchanged. It cannot meet TF-029's: that one decides which
    clauses compare the one element paired with the sample, this one which icons count on the boxes around.
  - **TF-031** (`sv_031`): a test tagged `@boot:<kind>` runs only on the run of `list-<kind>.json`, alone of
    its row, and the main run leaves every `@boot:` test out (`tf_boot_grep` in `tf-verify-around.sh`).
    Untagged, the other boot runs every test of the row as before and says so. No project carries the tag yet.
  - **TF-057** (`tf_057`): `tf-phase.sh end` inside a nested command gives the marker back to the outer
    command, its start unchanged, instead of deleting it. Ending the outer one, or a lone command, removes it.

- **Sevak TF-026 to TF-030 and the set-up rule (2026-11-12; deployed to Sevak, Chatur and TrStudio only).**
  Each has a case in `tests/faults/run.sh` that fails on the scripts of the last commit and passes now.
  - **TF-028** (`sv_028`): `tf-mockup-parity.mjs` no longer counts an icon nobody sees, one with no box at all
    (`hidden`, `display:none` or under one), as an icon of the boxes around it, on either side. Sevak keeps its
    other tab panels mounted and hidden. On the mockups of all projects this takes 75 hidden icons out of the
    count (closed dropdown menus, the other theme's toggle icon, hidden empty states and alerts).
  - **TF-029** (`sv_029`): an anchor inside a mockup sample box (`data-tf-sample`) that shows another value
    than the sample is not compared by colour or badge; with the same value it still is. Before, only the
    box's unanchored children were spared.
  - **TF-027** (`sv_027`): a native date, time, month or week box in the mockup is not compared by its icon,
    and the icons the app draws at its place (a picker's calendar) are no box's icon, as TF-025 did for a select.
  - **TF-030** (`sv_030`): `tf-login.mjs openFresh` makes the hop away a second time, to a route no page
    answers, when the first one leaves the address on the screen or every one of its controls in place: the
    screen the app's root opens can now be measured at its second width.
  - **TF-026** (`sv_026`): a row whose checklist entry says `needs-boot: relaunch` (or `install`) is listed
    by `tf-verify-list.py` under "Rows on another boot", with a list file and the line that runs and merges it.
    While the browser tests run, `tf-verify-tests.sh` restores the desktop head's window whenever it is
    minimized (`tf-login.mjs keepDrawing`), and it does not build the unit tests while a desktop head is up;
    `verify-phase.md` runs them before the boot and merges them.
  - **Set-up tests (owner, 2026-11-11 19:07)** (`setup_first`): a test tagged `@setup` runs first in every
    phase verify, is graded against no row and is not listed as "no row id". New file
    `.tfcore/utils/tf-verify-around.sh`; `measure-projects.py` no longer counts such a test as left out.
  - `tf-mockup-parity.mjs` and `tf-verify-tests.sh` took out as many lines as they gained (size rule).

- **The per-fix routine runs the portability scan and the installer test on every fix (owner, 2026-11-11).**
  Not only before a release: main went red on 10 Nov because a fix skipped both. `WorkFlow-Context.md` §7 item 4,
  the Release Guide and the header of `tests/regression/run.sh` say so.

- **Code review of 2026-11-10: its faults fixed, a size rule, and a table of what a change does to every project
  (2026-11-11, after the v1.3.0 tag; deployed to Sevak and Chatur that evening, nowhere else).** `docs/TechieFlow-Code-Review-2026-11-10.md` is the review.
  - **The Validate workflow was red on main since `d12f51c` (run 42866216408).** Two causes, both from the
    10 Nov change that makes the updater keep other packages' `.codex` files. The install test's stand-in for
    the retired adapter's `config.toml` did not name TechieFlow, so the updater now kept it and "the retired
    adapter is removed by both routes" failed. And the new case `codex_keep_empty` put `mktemp` and `mkdir -p`
    on one line, which the portability rule reads as GNU `mktemp -p`; that one finding failed the validator,
    the portability step and, because `tests/portability/run.sh` is one of `tests/*/run.sh`, both every-suite
    steps on both jobs. Fixed in `scripts/test-install.mjs` (the fixture) and `tests/regression/run.sh` (the line).
  - **Faults found by reading, each with a case in the new `tests/faults/run.sh` that fails on the old script.**
    `guard-status.sh` refused any python or node command naming `PROJECT-STATUS.md`, a read included, and missed a
    one-liner with a `;` before the path; it now refuses those only when they write (`status_read`).
    `tf-emit.sh`, `tf-test-users-check.py` and `tf-register-test-users.mjs` used a command marker of any age;
    they now ignore one older than 24 hours, as `tf-phase.sh` says (`marker_age`). `tf-emit.sh` reads
    `TF_PROJECT_DIR` (`emit_root`) and `TF_YOLO_TTL_HOURS` (`yolo_ttl`). `tf-doc-check.py` reads a checklist row
    whose id is in backticks (`backtick_row`). `tf-build-list.py` no longer hands an `Owner-UAT` row to a builder
    (`owner_uat`). Seven scripts read `appPhase: "2"` as phase 1 (`quoted_phase`). `tf-assets.sh` takes the
    sign-in from the test settings as the screen check does (`assets_login`).
  - **`handoff-phase.md` told the model to write what `tf-doc-check.py` fails** (`handoff_prose`): four usage-guide
    sections the template does not have, one bare next-command line, seven feedback fields of eight, a Summary
    with no blocking count. It now names the template's sections and points at the scripts that print the rest.
    It and `productguide.md` start the command marker like every other command.
  - **Sevak TF-025.** A select (`<select>` or `role="combobox"`) is no longer compared by its icon, and the
    chevron inside one is no icon of the boxes around it, the way TF-023 treats a checkbox. Case `sv_025`.
  - **Not reproduced as faults, code left alone:** the fix close writing `Needs re-verify` for a held Blocked
    row (the miss vocabulary has no Blocked value and the miss stays open either way); the phone-height
    threshold, 600 px in the screen check and 700 in the mockup check (no project measures at a width between).
  - **New: `scripts/measure-projects.py`.** Before a deploy or release it runs the old and the new scripts over a
    copy of every project's documents, spec files and saved verify records and prints per project the rows
    whose verdict moves, the tests a phase verify stops running, and the findings that appear or go. Read only.
    Project folders come from `~/.techieflow/project-roots.txt`. The maintenance contract asks for its table in
    every fix reply (`WorkFlow-Context.md` §7, 4b).
  - **New: the size rule** (`tests/mirror/size-check.py`, ceilings in `size-ceilings.txt`): 600 lines and 40,000
    bytes a script, 30 lines a python or node block inside bash, 1,500 lines a test file. A file already over is
    listed with its size and may not grow. Nine scripts, 27 files with long blocks and the regression file are
    listed; nothing had to shrink.
  - **Cuts that change no result.** Defect history out of the body comments of the six check scripts (the
    headers and docstrings print as help and were left). Unused: two imports each in `tf-mockup-parity.mjs` and
    `tf-verify-screens.mjs`, `tests_ran` in the verdict, `glob` in `tf-status-facts.py`. Thirteen flags no task,
    test or project passes: `tf-verify-boot.sh --probe-path` and `adopt --url`/`--log`; `tf-goal.sh
    --default-wait-min`, `--probe-max-hours`, `--stall-min`; `tf-mockup-parity.mjs --max-findings`,
    `--thin-ratio`; `tf-assets.sh --min-bytes`; `tf-perf.sh --warmup`; `tf-status-evidence.sh --no-build`;
    `tf-verify-emit.sh --mode`. Kept: `tf-verify-boot.sh --config` (TfLens's documents use it),
    `tf-assets.sh --include-external` (the script's own output names it), `tf-routing.sh` (the README and the
    Routing Guide name it), and the two mockup marks of 10 Nov.

- **Chatur TF-023, TF-024 and TF-025 (2026-11-10, third run).**
  - `tf-menus.mjs` (TF-023): a way in that "opened its submenu" stands for the rows of that submenu, so a
    screen opened by one of them is reached, and the line names the whole path. Start was UNREACHABLE and
    six rows were held: the mockup links "Recent projects ▸" and the app opens Start from that row's last
    child. Case `ch_023`, from the click records in the entry.
  - `tf-menus.mjs` (TF-025): a one-of choice the walk moved is chosen back. When a menu opens with exactly
    one ticked item that is not a checkbox and a click on another item took effect, the item ticked at the
    start is chosen again at the end (`put_back` in `screens.json`). The walk had left Chatur's fixture on
    the last branch it clicked. Case `ch_025`, whose app reports every checkout to its server. A one-of
    choice inside a submenu is not put back yet.
  - `tf-build.sh` (TF-024): on WSL a WSL-side rung that fails with a Razor (RZ) error shuts the build
    servers down and runs once more before it reports; the PASS or FAIL line says it did. C# errors alone
    are reported at once. Case `ch_024`, with a stand-in dotnet; the real stale server was not reproduced.
  - `tf-login.mjs` (`lk_037b`, the real cause): the case failed again in this run's first full regression,
    so the cause given in the second run, a one-second wait margin, was wrong. A screen counted as arrived
    as soon as one control it had not seen before was attached, a control every screen shares included.
    A page drawn late by an earlier move then passed for the next screen, and every screen was read one
    page behind. Arrival now needs a new control and at least half of the screen's own controls; when
    the wait runs out, a first view that draws fewer than half still counts if one new control is there.
    Case `lk_037d` gives the wrong "PASS, compared 1 of the app's 2 controls" on the script before the
    fix. `lk_037` also lets the stand-in app finish drawing between its two tool runs. Five runs in a
    row pass. A sparse first view on a desktop head now takes the whole wait (5 s) before it is read.
  - Misses `MISS-TechieFlow-20261110-16` to `-19`, the last for that wrong diagnosis. Deployed to Chatur
    and Sevak.

- **Every open feedback entry, and five faults of the framework's own (2026-11-10, second run).**
  Found first: 19 projects carry `.tfcore/`, 9 have a TechieFlow feedback file, and 5 entries were open
  (Sevak TF-017, TF-018, TF-019, TF-022 and a day-one project's TF-001). Five Chatur entries and TechieRag
  TF-009 read open to the owner and were not: each was fixed, in the framework and in the project's own
  `.tfcore/`; the entry's own `Status: open` line had never been changed.
  - `tf-verify-verdict.py` (Sevak TF-017): a `Blocked` row keeps its Status, its % and its reason
    whatever the run found. The finding is appended after the reason, no gate record or miss is written,
    and a second run replaces the appended finding, so the Remark does not grow. Case `sv_017`.
  - `tf-theme.mjs`, `tf-verify-screens.mjs`, `tf-mockup-parity.mjs`, `mockups.md` (Sevak TF-018): a mockup
    control that a later phase builds carries `data-tf-phase="<n>"`, on it or on a box around it. Both
    checks read it as another state while the phase graded is lower than n, and as nothing from phase n
    on. The phase comes from `--phase`, the list, or `appPhase`. Case `sv_018`.
  - `tf-verify-screens.mjs`, `mockups.md` (Sevak TF-019): a control the mockup marks `data-tf-overlay`
    (an edge grab handle, a floating button) is left out of the overlap check. Case `sv_019`.
  - `tf-verify-boot.sh` (Sevak TF-022): another Windows head counts only while a process its boot record
    names is running under the same program name (one `tasklist.exe` call). A record whose app is gone is
    marked stopped, and the line names the ports it counted. New `heads [--port N]` prints the count. On
    Sevak's real records: 10 → 0, one of them a process id that now belongs to a browser. Case `sv_022`.
  - `SCHEMA.md` (a day-one project's TF-001): the run record's `mode` row names `stage1`, `stage2`,
    `launch` and `reconcile` beside `build` and `fix`. Case `md_001` reads every task for a mode the row
    does not name.
  - `tf_feedback.py`: an entry that is fixed or closed while its own Status line still says open is named
    by `tf-feedback.sh <App>`, and no feedback file kept here may hold one. Case `status_stale`. The five
    Chatur lines were corrected in Chatur's file and here.
  - `update-framework.sh`, `scripts/install.mjs`: the retired Codex adapter is removed file by file: its
    rules file, a config or hooks file that names TechieFlow, an agent wrapper whose description begins
    "TechieFlow". Anything else under `.codex/` stays; the folder goes only when empty. The whole folder
    used to go, and with it the two agent files the TechieRag and TrBlazeUI packages install (Sevak,
    Chatur, TechieBlog and Lekhak hold them). Case `codex_keep` runs both routes for real.
  - `tf-verify-tests.sh`, `tf-verify-verdict.py`: a phase verify lists every test whose title carries no
    row id before it runs, prints each as `NOT RUN (no row id) <file> — "<title>"` under a FINDING line,
    keeps them in `tests.json` (`unnumbered_not_run`, carried through `--merge`), and the verdict repeats
    them under its table. On Sevak's tree: 3 of 194 tests. Cases `sv_021f` and `sv_021g`. One more
    Playwright call (`--list`), 14 s on Sevak.
  - `tf-login.mjs` (the cause of `lk_035a`'s one failure): a page load cut off by a change of the
    machine's network (`net::ERR_NETWORK_CHANGED`) is tried again, three tries in all; any other failure
    is reported at once. Case `lk_035c`, on a stand-in page, with no network.
  - `tf-mockup-parity.mjs` (the cause of `lk_037b`'s one failure): when a desktop app had not moved to
    the screen within the wait, the page still on view was compared and passed on the shared top bar. It
    is now NOT-MEASURED with the reason. `--render-wait <ms>` is accepted, as the screen check takes it.
    Case `lk_037c` (9 s late against a 5 s wait) gives the wrong PASS on the script before the fix;
    `lk_037a` and `lk_037b` now wait 20 s for a page that draws 4 s late, where the margin was 1 s.
  - `tf-goal.sh`, `tests/goal/run.sh`: a goal run pins `CLAUDE_PROJECT_DIR` and `TF_PROJECT_DIR` to the app
    for everything it starts. Started from inside a TechieFlow session, the goal suite's stand-in harness
    had written a sentinel into the framework's own `.tfcore/.session/`, removed the session's YOLO flag
    and rewritten `.opencode/opencode.jsonc`, and three checks failed. The suite also starts without the
    session's variables and compares that folder before and after (check 37). Case `goal_guard`.
  - Fifteen misses, `MISS-TechieFlow-20261110-01` to `-15`, the last for the morning run leaving out its
    own misses, run record and briefing refresh. Deployed to Sevak only.

- **Sevak TF-020, TF-021, TF-023 and TF-024 (2026-11-10): three checks that failed rows for no fault of the app.**
  - `tf-mockup-parity.mjs` (TF-023): a checkbox, radio or switch is no longer compared by its fill, its
    tick or its pill shape. Chromium paints a native checked box itself, so it read "no fill, no icon"
    beside a library's `role="checkbox"` button holding an svg tick: an icon and a colour finding on
    Sevak's Import at both widths and themes, nine rows held at Needs re-verify. The icon, colour and
    badge clauses are not applicable to a toggle, and what is drawn inside one is no icon or badge of the
    box around it. The checked state is not compared, because the tick follows the app's data.
  - `tf-verify-list.py`, `tf-verify-tests.sh`, `verify-phase.md` (TF-021): `list.json` names the phases
    that have a checklist. On a project with several, scope `ui`, `functional` or `all` keeps only the
    browser tests carrying the graded phase's row ids, as a list of ids already did, and prints the spec
    files that ran. `--all-specs` still runs everything, and a project with one checklist is unchanged.
    `--phase all` now boots once per phase (steps 1 and 3 to 7 per phase) instead of sharing one boot.
    On Sevak's files, read only: phase 4's 80 ids keep 47 tests under `tests/verify/p4` and none of the
    145 under `p1` to `p3`.
  - `tf-verify-screens.mjs` (TF-020, TF-024): a control inside a box with `display: none` is not
    visible. It was graded "visible, zero width" because only the control's own style was read.
    **Not changed:** a control the app hides where its mockup shows it is still not a finding of this
    check, whether the control or a box around it is hidden.
  - Cases `sv_021` (5 checks, 3 fail on the scripts before the fix), `sv_023` (2 checks, 1 fails) and
    `sv_024` (2 checks, both fail). Not measured on the other projects' running apps: none was booted.

- **TechieRag TF-009 and TF-010 (2026-11-05 and 2026-11-08): the verifier raised rows it had not measured,
  and could not measure a test that only fits in memory alone.**
  - `tf-verify-verdict.py`: a `Blocked` row whose checks all pass stays `Blocked` (new verdict `BLOCKED-HELD`:
    Status and % kept, the pass in the Remark, no gate record). REQ-RAG-146 was written `Verified 100%` on
    a test of its built half while its other half waited on the owner.
  - `tf-verify-verdict.py`: a row some of whose tests passed and some were skipped is `NOT-TESTED`, never
    `Verified` (the Sevak TF-004 rule, for every test). REQ-RAG-155 was Verified on stand-in tests while
    its three live tests skipped. Measured on every project's latest test results: 20 rows will read
    `NOT-TESTED` at their next verify (TechieRag 11, Chatur 6, AstroLyfe 2, Lekhak 1). Those with an
    earlier PASS on record keep `Verified`, marked not re-measured.
  - `tf-verify-tests.sh --filter "<dotnet test filter>"`: runs only the unit tests the filter selects, no
    browser tests, into `tests-filter-<filter>.json`, which `--merge` combines with the full run so a pass
    alone stands over the earlier skip. verify-phase.md step 5 names it.
  - Cases `tr_009` and `tr_010`; all four checks fail against the v1.2.4 scripts.

- **FW-002: the repository lock let two builds run at once on the Ubuntu 26.04 CI runner (runs 42474539895 on
  ab48ace and 42486414491 on 5b114e8).** `tf_043c` printed `order: start start end end` on CI and never here.
  The first fix (5b114e8) blamed `find -mmin +1` and moved the age check to python; CI failed the same way, so
  that was not the cause. Every decision in `tf-lock.sh` leaned on an outside tool: `mkdir` to claim the lock,
  `cut` and `hostname` to read its owner, `find` for its age, and that runner ships different core tools from
  Ubuntu 24.04 and macOS. With a `mkdir` that reports success on a folder that already exists, the 5b114e8
  lock reproduces CI's output exactly. The lock is now claimed by creating its owner file with bash's own
  no-clobber redirection, an exclusive create that fails when the file exists whatever `mkdir` says; the
  owner is read with `read` and the host is `$HOSTNAME`, so nothing outside bash decides. Release never
  `rm -rf`s (a waiter may already have claimed inside the folder), a takeover re-reads the dead owner before
  removing it, and `TF_LOCK_TRACE=<file>` records every decision; `tf_043c` prints that trace if it ever
  fails again. Case `fw_002`: with `mkdir`, `find`, `cut` and `hostname` all replaced by broken ones, two
  builds started together run one after the other; it fails against the 5b114e8 lock. The eight FR lines that
  failed in tests/requirements run the regression suite and failed with it.

- **`tf-estimate.sh` read TechieBlog's Prod-Deploy-Checklist.md as the app (owner, 2026-11-08).** It took the
  first `*-Checklist.md` by name, and "Prod-Deploy" sorts before "TechieBlog", so every phase-1 row read "no
  precedent" even with a family. The app is now resolved as the framework names it: `--app {App}` (the task
  passes it), then core-config.yaml `customTechnicalDocuments.brd`, then the one checklist with its own BRD,
  otherwise the script stops and asks. Case `es_017` (a repo with a second checklist that sorts first).

- **A phase estimated after the fact is labelled (owner, 2026-11-08).** When runs on the phase's own rows already
  exist, the records carry `basis_note: "retro"`, the table prints ESTIMATED AFTER THE FACT and the
  reconciliation prints "estimated after the fact" on that phase; a forecast of the same phase always wins over
  a later retro batch. SCHEMA.md §2.8, DECISIONS.md 2026-11-08. Cases `es_018`, `es_019`.

- **After handoff, estimated and reconciled on its own line (owner, 2026-11-08).** `*triage-and-fix` and
  `*triage-issues` runs are a step of their own, "after handoff", never counted inside machine QA's
  `fix-issues`. `tf-estimate.sh` estimates it from triage history by row prefix with the same rule (three
  runs, else the family, else no precedent) and prints it in its own column; the records carry `cmd`
  `triage`. `tf-metrics.sh --estimates` gives it its own line, apportioned by the rows each run named, with
  the runs that named none counted, and ends each phase with three parts, build, machine QA and after
  handoff, each estimate beside actual over the same rows. `*triage-and-fix` step 6 prints the table.
  Before this, TrBlazeUI's 36 triage runs (4.4M output tokens) and Lekhak's 15 (965k) were in no estimate
  and no actual. Cases `es_015` and `es_016`.

- **The reconciliation now counts runs that named no row.** `tf-metrics.sh --estimates` prints, per cmd,
  how many runs in the repo recorded no row: they cannot be placed in any phase, so their cost is in no
  actual and is never shared out. On Sevak that is 29 fix-issues runs, which is why its phase-3 fix actual
  reads low.

- **CI was red on 8bd1909 (run 42172148834): the installer kept its own copy of the `.gitignore` lines.**
  On 2026-11-05 the three shell scripts gained `tests/verify/testsettings.Local.json` (Sevak TF-015) and
  `scripts/install.mjs` did not, so `npm run test:install` failed six checks, each with one difference,
  `.gitignore`, on both runners.
  - The lines now live in one file, `.tfcore/data/gitignore-blocks.tsv`. The three scripts read it through
    `.tfcore/utils/tf-gitignore-blocks.sh`, and the installer reads the same file. No route keeps a copy.
  - New installer check: every line of the list is written by both routes, and no script carries a list of
    its own.
  - `tests/requirements/run.sh` failed with it: FR-48, FR-49, FR-51 and FR-63 run `npm run test:install`.
    It prints `FR-48   FAIL`, which the workflow's `^FAIL` filter never matched, so the stock-Mac job was red
    with no annotation at all. The filter now matches that shape too, and each annotation carries the note
    line under its FAIL.
  - `tests/regression/run.sh` `tf_043c` (two builds, one lock) failed on Ubuntu only. It is not from 8bd1909:
    the same case failed on 215a333 and 4699d14 and passed on re-run, and it passes every time here, under
    load too. Its `order:` note now reaches the annotation, so the next red run says what happened.

- **TechieBlog TF-004 (owner, 2026-11-05): a defect found during a run had no discovery cost of its own.**
  A run's tokens are one window over every row it touched. Misses are written together at a command's close,
  so "from the step's start to the record" would give them all the same window. Each miss gets a slice of
  its own instead: from the latest mark before it (a new `tf-triage.sh <App> look "<problem>"`, run as
  triage starts on each issue; the previous finding; or the start) to when it was logged.
  - `tf-emit.sh` reads that slice's tokens from the transcript or opencode.db, as for a run. Slices never
    overlap.
  - Findings logged within 2 minutes with no `look` between them, a verify pass that opens several misses,
    and `*log-miss` read `discovery_scope: not-measured` with `discovery_why`. Never an even share.
  - `tf-metrics.sh` reports discovery beside fix cost per miss (`per_miss_cost`) and the mean over measured
    ones. Older misses are "not recorded".
  - Fields in SCHEMA §5.5.12; triage-issues step 3 runs `look`.
  - **Replayed on TechieBlog's 5 Nov session:** REQ-UI-016 was logged 17 s after REQ-UI-017, so both read
    "found together". The two cost 147,938 output tokens in 18 minutes, of the run's 445,629.

  Case `bl_004`.

- **Feedback sweep of 2026-11-05: six entries from four apps.** Each has a case in `tests/regression/run.sh`
  that fails against the v1.2.4 scripts and passes now (`sv_016c` and the second half of `lk_039` are the
  checks that the allowed shape still passes).
  - **Sevak TF-016 (owner's rule, 2026-11-05): a verify test created test user 1 on the shared AppManager.**
    The rule let the Register test submit test user 1's address for the "email already in use" path. On 3 Nov
    AppManager no longer held that user, so the submit created it (user 14). `tf-test-users-check.py` now
    passes such a submit, or a register call, only when the same test signs in with that address earlier and
    stops (a skip, return, throw or assertion) between the two; the address may be literal, a constant, or
    typed by name. A sign-in form's own submit is not a Register submit. Verify-phase step 4, the verifier, the
    usage-guide template and stack rule Q4a say so; Q4a adds that the owner-run register-test-users script is
    the only place a test user is registered. `fw_001`'s allowed example now signs in first.
    - **Measured on all 18 projects with a `.tfcore`:** one new finding, TfLens
      `tests/verify/ui-auth-shell.spec.ts:129` (Register with test user 1, no sign-in first). Sevak's fixed test
      passes; its 3 Nov shape fails. Every other project is unchanged.

    Case `sv_016`.
  - **Sevak TF-015: the verify harness's settings were environment variables.** Stack rules Q1 and Q11.2 allow
    appsettings-style files only. New `tf-testsettings.py` and `tf-testsettings.mjs` read
    `tests/verify/testsettings.json` with the git-ignored `testsettings.Local.json` laid over it key by key
    (`Verify:Runner`, `TestUsers:1:Password`). `tf-verify-boot.sh` takes `Verify:Runner`,
    `Verify:BootWaitSeconds`, `Verify:WindowsAppData` and `Verify:AppEnv` (handed to the app as `--env`) from
    them; `TF_BOOT_RUNNER`, `TF_BOOT_WAIT` and `TF_WIN_APPDATA` still work for this release and print the key
    and file to move to. The screen and mockup checks take their sign-in from `Verify:Login` when the command
    line names none. New `tf-register-test-users.mjs` (owner-run, refuses inside a verify) registers each
    `TestUsers:<n>` that has no password through AppManager's public-key and register calls and writes the
    password into the Local file only. Template `.tfcore/templates/verify/testsettings.json`; the usage-guide
    template, Q4a, the smoke-test policy and `tf-doc-check`'s Password-cell rule name the Local file; the
    `.gitignore` block adds it. The framework never read `.env.local`: Sevak's own scripts did, and they are
    the app's to move. Proved on a stand-in AppManager only. Case `sv_015`.
  - **Chatur TF-022: a submenu row was "does nothing when clicked".** In `tf-menus.mjs` a row with
    `aria-haspopup` (or a label ending in ▸) is graded by its submenu opening, and each child row is opened
    through it and clicked in turn, one level deep. A row skipped by `--no-click` now says so, not "ends the
    session or deletes". **On Chatur's web head**, main window: v1.2.4 gives `File › Recent projects ▸` and
    `View › Zoom ▸` "does nothing"; now both open, the recent project opens and Zoom in, Zoom out and Actual
    size act. Case `ch_022`.
  - **Lekhak TF-038: a desktop head left on the screen's route by a test was measured as left.** The new
    `openFresh()` in `tf-login.mjs`, used by both checks on `--cdp`: when the app is already on the route it is
    moved to another route and back, so the screen is drawn from its first state, then the window and every
    scrolled box go to the top. The fixture reproduces Lekhak's finding (`admin-topbar` "content is cut off
    vertically") on v1.2.4. Not proved on BlogAdmin's Windows head. Case `lk_038`.
  - **Lekhak TF-039: a fix's miss stayed open after its re-verify passed.** `tf-fix-close.sh`:
    - a close started after the re-verify now follows up the last run of the same command. For each open miss
      on its rows, a newer gate record with a different verdict gets a miss-fix filed under that run. The
      record's own time is used, because a chained verify carries the fix's start. Rows of older fixes are
      left alone.
    - every open miss on a row is closed, not only the newest;
    - a second close skips the windows a close of the same command already recorded, so it no longer
      collides with its own run record;
    - `triage-and-fix` is in the `fix_cmd` vocabulary (`tf-emit.sh`, SCHEMA §5.5).

    **Replayed on a copy of Lekhak's 3 Nov records** without the hand-written record: v1.2.4 writes nothing
    and REQ-UI-154 stays open; now both of its misses get Verified and the row is closed. Case `lk_039`.
  - **TechieBlog TF-003 (owner's rule, 2026-11-05): a wont-fix miss counted as open.** `tf-emit.sh
    --open-miss` and `--open-misses` now treat a latest miss-fix of `Verified` or `wont-fix` as closed, as
    `metrics-report.md` already said. `--open-miss <REQ> <class>` finds the open miss of that class. The
    triage, log-miss and verify emitters pass the class, so a regression and a partial-implementation on
    one row are two misses. This reverses the 2026-08 design note in `tf-metrics.sh`, which kept wont-fix
    live so that a repeat failure joined it. The cost: a wont-fix row that fails verify again opens one new
    miss. SCHEMA §5.5.4 and the emit gate say so.
    - **Measured on every project:** only TechieBlog changes; its `--open-misses` list goes from 13 to 1 (12
      wont-fix).

    Case `bl_003`.

## v1.2.4 (since v1.2.3)

v1.2.3 was tagged on 2026-10-30 at `2d9bc3d`. What follows was deployed to all 18 projects with
`update-framework.sh` on 2026-11-01 and went out as v1.2.4: one new check that enforces a rule the prompts already stated, and bug fixes, so a patch version.

- **FW-001 (owner, 2026-11-01): verify tests created accounts on the shared production AppManager on
  every run.** (First numbered TF-056; TfLens filed its own TF-056 the same day, and TF numbers in
  `tests/regression` belong to TfLens, so the framework's own defects now take FW numbers.) Two causes: Chatur `tests/verify/signin-register.spec.ts:96` registered
  `chatur-verify-<Date.now()>@techierathore.com` for REQ-FN-004, and Sevak
  `tests/verify/p1/a-setup-shell-auth.spec.ts:377` registered `sevak-verify-<Date.now()>@example.com` for
  REQ-UI-006. The owner deleted the users by hand. The prompts said "use a test user from the usage guide,
  never an invented one", but nothing checked it. The new `tf-test-users-check.py` scans every verify spec
  and unit or integration test file. It fails a register call (`AuthSvc/register`, `UserSvc/register`,
  `device-register`, a client's `Register…()`) or a register-form submit, and an address built at run time
  (`Date.now()`, a Guid, random, a timestamp) that is not in the usage guide's Test users table. Allowed:
  Test users addresses, so the "email already in use" path with test user 1 passes. Also allowed: a submit
  with no address typed (the form's own validation), a `.invalid` or `@example.com` address in a test that
  registers nothing (Forgot password), and a file whose AppManager client is replaced. It runs in two places:
  - **The verify verdict**, as gate `test-users`, after build and before acceptance. The row goes to Needs
    re-verify and `tf-verify-emit.sh` writes its gate record and miss.
  - **`tf-build.sh build|test`**, over the builder's changed test files, before anything is built. It
    prints a FAIL line and writes one gate record per row.
  The rule is enforced only on an app that signs in through a shared AppManager (its Architecture's sign-in
  row, or its Test users section). An app with its own accounts (TechieBlog, Lekhak, AppManager itself) gets
  NOTE lines and a PASS. The verifier, the verify task, the builder prompt and the usage-guide template now
  carry the sentence. tf-doc-check's `appmanager-test-users` rule fails a Test users section that does not
  say it. The gate is in SCHEMA.md and `tf-metrics.sh` (`LATE_GATES` from 2026-11-01).
  - **Measured on every project with a `.tfcore`:** Chatur 4 findings (REQ-FN-004, REQ-FN-005), Sevak 4
    (REQ-UI-006, plus `tests/verify/p3/verify-env.ts` `registerThrowaway()`), AstroLyfe 5
    (`tests/ui-smoke/AxeScan.spec.ts`, `auth-signup.spec.ts`: sign-ups at `astrolyfe.*.${Date.now()}@example.com`).
    TfLens and Xpenser pass. TechieBlog has 13 notes, AppManager 46, Lekhak 1: all local accounts, none failed.
  - **Replayed on a copy of Chatur's phase-1 evidence:** exactly two rows change, REQ-FN-004 and REQ-FN-005
    (NOT-DRIVEN → TEST-USERS-FAIL). REQ-UI-004, which uses test user 1, is unchanged.
  - **The doc rule now fails** the Test users section of Chatur, Sevak, TfLens and Xpenser until each adds
    the sentence.
  Case `fw_001`.

- **CI shows its failures without a sign-in (2026-11-02).** Run 153 (`c5e1a31`) failed in both "every
  suite" steps on the Linux job, and the log is visible only to a signed-in user. Every suite passed here on a
  clean copy (no ignored files, Linux disk, UTC, no Claude Code variables, Windows tools off PATH, the scripts
  forced to plain Linux, a real dotnet in place), so the cause is on the runner. `validate.yml` now writes each
  failing case's `FAIL` line as an error annotation, and the runner's OS, bash and Python as a notice. Both show
  on the public run page and through the API.

- **Feedback sweep of 2026-11-01: twelve open entries fixed.** Each case fails against the v1.2.3 scripts
  and passes now. Misses `MISS-TechieFlow-20261101-01` to `-06`, closed in the same run.
  - **Lekhak TF-037**: on a desktop head a screen is opened by pushState, and the app draws it a moment
    later. Both checks read the page after a fixed 1.5 s, so AI Setup's anchors were "not on the page" over
    a screenshot of Note Studio. The screen check (`tf-verify-screens.mjs`) and the mockup check
    (`tf-mockup-parity.mjs`) now note the anchors on the page before the move. After it they wait (at most
    5 s) for one of the screen's own new anchors, then for the page to stop changing. Case `lk_037`.
  - **Chatur TF-019**: `tf-login.mjs` tries the given sign-in path, then `/login`, `/sign-in`, `/signin`
    and `/account/login`. It says which one worked ("LOGIN signed in at /sign-in: /login has no sign-in
    form"). Case `ch_019`.
  - **Sevak TF-011**: a minimized Windows window draws no frames. On a desktop head both checks now count
    animation frames before measuring. On none, they restore the head's own window once, by the process id
    the boot recorded. If it still draws nothing, the screen is NOT-MEASURED ("the app window is not
    drawing"), and the verdict grades its rows as not driven. The restore itself is not proved on a real
    Windows window. Case `sv_011`.
  - **AppManager TF-030, TechieBlog TF-002 and Chatur TF-018, one change**: on WSL, `tf-verify-boot.sh`
    ran a web project's copy on Windows, where NAT-mode WSL cannot reach it and a Windows process cannot
    read the WSL paths the tests type. Now:
    - A web project with no MAUI target of its own is published and run on WSL. When WSL cannot build it,
      the Windows copy is bound to `0.0.0.0` and reached at `localhost` or the WSL gateway.
    - `TF_BOOT_RUNNER=wsl|windows` names the side (through the new `TF_BUILD_SIDE` in `tf-build.sh`).
    - `tf-verify-boot.sh adopt --port N [--pid P]` gives a head started by hand a boot record.
    - `tf-verify-tests.sh --merge` with no part files refuses.

    Cases `am_030`, `bl_002`, `ch_018`.
  - **Sevak TF-013**: `tf-verify-boot.sh start --env NAME=VALUE` (repeatable) is kept in the boot record. It
    reaches the Mac app through `open --env` and the mac2 session's `appium:environment`, and the Windows
    head through `set`. Not proved on a Mac. Case `sv_013`.
  - **Sevak TF-008**: three items written `**BRD-171** (was BRD-49) — …` were skipped by `tf-split-brd`. They
    are read now, and the self-check line names the BRD file and any id it could not read. On Sevak: 52 of
    55 → all 55. Case `sv_008`.
  - **Sevak TF-012**: `tf-devguide-list` now also reads the project folders a root `*.slnx` / `*.sln` lists.
    `apps/` is a samples folder only on a library. On Sevak, phase 3: NOTHING → 9 screens. The other 16
    projects list exactly what they did. Case `sv_012`.
  - **Chatur TF-021**: a test's sample checklist held `REQ-UI-999`. The TechieRag TF-008 scan counted it into
    the highest id, so triage handed out `REQ-UI-1000`, and `tf-req-ids.py` cut `REQ-UI-1001` to `REQ-UI-100`.
    Ids in code and tests now only rule an id out; they never raise the count. Ids of four digits are read
    whole. On a copy of Chatur: `REQ-UI-1000` → `REQ-UI-083`. Case `ch_021`.
  - **TfLens TF-055**: in the doc-check baseline, a section or entry over its size limit was old only at
    the identical word count. It is now old at any count no larger than the baseline's, as a whole-document
    finding already was. Case `tf_055`.
  - **TfLens TF-056** (filed during this sweep): `tf-mockup-parity.mjs` read a translucent colour at full
    strength. The mockup's `rgba(59,130,246,.08)` note bucketed as `accent` against the app's opaque pale blue
    (`neutral`). A colour under 99 % opacity is now blended over what is painted behind it before it is
    bucketed. A strong translucent colour still keeps its hue.
    - **Measured on the mockups of 12 projects:** anchored colours change bucket in Chatur (146 of 4,366),
      AppManager (42 of 334), TfLens (30 of 920) and TrBlazeUI (14 of 1,970); the other 8 are unchanged.
    - **On TfLens's last evidence:** its 4 colour findings were all this one, and they go.
    - **Not measured:** the app side of Chatur, AppManager and TrBlazeUI, which were not running. A pale
      translucent chip in a mockup against a solid chip in the app is now a difference where it was not.

    Case `tf_056`.

## v1.2.3 (since v1.2.1)

Tagged on 2026-10-30 at `2d9bc3d`. This section was written as "Unreleased, ships as v1.2.2"; v1.2.2 was
never tagged, and these changes shipped as v1.2.3.

- **Feedback sweep of 2026-10-29: nine entries, all from verify runs.** Each new case fails against
  the v1.2.1 scripts and passes now. **Chatur TF-020**: the menu walk knew a ticked item only by a
  named check icon. TrBlazeUI's `LucideIcon` draws `<svg class="lucide-icon">` with the path alone,
  so the branch already checked out ("main") read as "does nothing when clicked". `tf-menus.mjs` now
  also knows a tick by its shape (one stroke of three points, the middle one lowest) and records it as
  "already the state (ticked)"; an unticked item that does nothing still fails. Proved on Chatur's
  web head (the WSL copy, as on 28 Oct), phase 3: v1.2.1 gives render EMPTY on End-to-end run, Run
  queue and Run report on that finding (19 rows); the fix gives render OK on all three. Case
  `ch_020`. **Chatur TF-017**: a row whose tests were all skipped kept the Verified it read before,
  with a Remark saying "not verified" (REQ-FN-106). `tf-verify-verdict.py` now writes Verified on a
  row it could not measure only when an earlier PASS is on record (in its Remark or the ledger), and
  says "Verified on <date> stands, not re-measured"; without one the row goes to Needs re-verify. The
  Remark mark for NOT-TESTED and NOT-DRIVEN rows is now "not measured". Case `ch_017`. **Chatur
  TF-016, Sevak TF-014 and Chatur TF-015, one change**: on a Mac web-view head Appium sees the web
  view as one empty element. `tf-verify-native.mjs` now has a sign-in step (the user and password
  fields found in the app's own window, typed with `s.type`, then "Sign in" or "Log in"); where the
  web view is opaque it says the sign-in was not driven and why, and every screen it could not reach
  is NOT-MEASURED, never UNREACHABLE. The verdict grades those rows as not driven ("not measured …
  grade it on the web or Windows head"), no gate record; on 21 Oct they became RENDER-FAIL. A web
  view the head can see into (Lekhak's) is unchanged: an unlinked screen is still UNREACHABLE. Proved
  on a stand-in Appium (`tests/maccatalyst/fake-appium.mjs`), not on a Mac. Cases `ch_015`, `ch_016`,
  `sv_014`. **TechieBlog TF-001**: `tf-doc-check`'s baseline compared a size finding with its size
  word, so re-sizing a project (Small to Large) made an unchanged over-length finding new. `_shape()`
  now drops the size word. On a copy of TechieBlog's documents, baselined as Small and checked as
  Large: v1.2.1 gives 1 FAIL (Coding Standards, 2,786 words), the fix 0. Case `bl_001`. **TechieRag
  TF-008**: `tf-triage new` also skips ids that the project's `src/`, `source/`, `tests/` and `test/`
  carry, and `tf-verify-tests` warns (WARN line, `tests_older_than_row` in tests.json, a ⚠ note in
  the Remark) when a row logged by triage has tests that carried its id before the day it was logged.
  The day comes from the history, else from the files' dates. Case `tr_008`. **Chatur TF-013, TF-014
  and TF-015** were already in v1.2.1 (`ch_013`, `ch_014` hold); Chatur's `.tfcore/` is v1.2.1. **Found
  in this run**: `tf-log-miss --fixed --started` inside a running `*fix-issues` skipped the marker and
  wrote a log-miss run record over the fix run's window (voided). The marker is now read whether or not
  `--started` is given. Case `tf_029`. Misses `MISS-TechieFlow-20261029-01` to `-06`, `weak-check`,
  closed in the same run. **CI fix, 2026-10-30**: the Validate run on commit 08d6432 failed
  on both runners. The new `tr_008` case dated its test files with `touch -d`, which a stock Mac does
  not have, so the portability check failed, and with it `npm run validate`, `tests/portability/run.sh`
  and the suite steps in both time zones. It now uses `touch -t`, which works on both. Every
  `tests/*/run.sh` passes in UTC and in Asia/Kolkata. `dev_001` fails about half the time on the
  owner's WSL machine because its clock steps back by about 0.7 s (twice in 40 s, measured) while
  the case relies on one-second windows. On a steady clock it passes.

- **Feedback sweep of 2026-10-21: seven open entries fixed.** Each has a regression case that fails
  against the v1.2.0 scripts and passes now. **Sevak TF-007**: after a theme is put on a page,
  `tf-theme.mjs` now runs every fade and finite animation to its end before anything is read. The
  mockup was read with no wait, so a `transition: all .12s` row gave its light colour in dark mode.
  Reading the settled colours exposed a second fault in `tf-mockup-parity.mjs`: a grey with a slight
  tint (Sevak's dark nav text `#a6adc5`) was called "accent". A colour under 25% saturation is now
  neutral. Measured on the mockups of 14 projects: only Sevak, TrBlazeUI and MyDiary-Kimi have
  tinted greys that change class; the other 11 are unchanged. Case `sv_007`. **Sevak TF-010**: a box
  the mockup marks `data-tf-sample` that the app draws is graded on being there with a size, never
  on its colour, text or badge. This also covers sample rows the app fills (Chatur's check-in rows).
  Case `sv_010`. Proved on Sevak's Windows head, old then new: Welcome FAIL → PASS; Backup's two
  badge findings and Tasks' badge finding are gone. Backup and Tasks still fail on one real
  difference each: the active nav item is indigo in the mockup's dark theme and grey in the app's.
  **Sevak TF-009**: a row whose unit tests passed while its on-app test was skipped said "no unit
  test carrying its id"; it now says how many unit tests passed and why they do not count. Case
  `sv_009`. **Chatur TF-013**: a Not Started row whose only failing checks are its route answering
  404 (render, and the mockup check that could not open it) keeps Not Started, says "not built" and
  emits no miss. Replayed on Chatur's phase-4 evidence: 19 rows Needs re-verify with 19 misses →
  19 Not Started with none. Case `ch_013`. **Chatur TF-015**: `tf-verify-verdict.py` crashed with
  `UnboundLocalError` on `bad` when a Mac head's screen was UNREACHABLE; `bad` is set first, and the
  row is RENDER-FAIL as on any head. Case `ch_015`. **Chatur TF-014**: `guard-db.sh` refused any
  command holding the word "dbup". DbUp now counts only when it runs: as a command word (`dbup
  upgrade`, `./App.DbUp.exe`, `dotnet App.DbUp.dll`) or through `dotnet run --project …DbUp`, and a
  quoted argument is a mention unless a shell runs it (`bash -c "…"`). Case `ch_014`, 12 commands.
  **Lekhak TF-036**: on WSL, `tf-build.sh` now builds a project listed in a solution that has a
  MAUI head on the Windows side first, as the solution builds; outside such a solution, a project
  whose `obj/` was last built Windows-side starts there. Proved on Lekhak: the old step gave
  NOT-RUN (MSB3491, three tries on `~/.dotnet/dotnet`); the new one ran the tests Windows-side.
  Case `lk_036`. Misses `MISS-TechieFlow-20261021-01` to `-07`, one per entry, `weak-check`, closed in the
  same run. The whole regression suite holds, 344 checks, in local time and in UTC; the verify
  self-test holds, 67 checks.

## v1.1.1 and v1.2.0 (since v1.1.0)

v1.1.0 was tagged and published on 2026-10-01; v1.1.1 was tagged on 2026-10-16 and v1.2.0 on
2026-10-18 (it adds a command and a coding standard, so a minor version). This heading read "since
v1.0.4" until 2026-10-13, after v1.1.0 had shipped, and "Unreleased" until 2026-10-21. This section
lists what the dated entries do not.

- **Feedback sweep of 2026-10-18: six open entries fixed, one standard added.** Each has a regression case that
  fails against the shipped scripts and passes now. **Lekhak TF-035** (major): `tf-verify-screens.mjs` called an
  unticked TrBlazeUI checkbox (`<button role="checkbox" aria-checked="false">`, no text, no child) empty, so AI
  Note Studio's rows were a false RENDER-FAIL; a checkbox, switch or radio that paints its own box is now drawn,
  and `tf-mockup-parity.mjs` no longer compares those controls by border style (a native checkbox computes
  `none`). Proved on BlogAdmin's Windows head: render EMPTY → OK, 31 → 22 parity findings, none on the checkbox;
  across the other projects' last evidence nothing else changes. Case `lk_035`. **Lekhak TF-034 and TechieRag
  TF-007**: the Stop hook printed `tf-brd-status.sh <App>-P<n>`, which then looked for `<App>-P<n>-P<m>-Checklist.md`;
  the hook now prints `<App> --phase <n>` and the script also reads a suffixed name. Case `lk_034`. **TrBlazeUI
  TF-006**: `tf_feedback.state_map` kept one state per id across all feedback files, so a library's ten TR-002s
  collapsed into the last one read; `tf-owner-text.py` now resolves an id in the file whose project its line or
  message names, and asks "whose?" when several disagree. Case `tb_006`. **TechieRag TF-005**: `tf-triage.sh new`
  also counts ids in the telemetry streams, and without `--prefix` a checklist with no FN row takes its one prefix
  or asks. Case `tr_005`. **TechieRag TF-006**: `tf-verify-boot.sh` takes a windows head only with a BlazorWebView,
  refuses a plain MAUI app at once (`kind=no-webview`) instead of waiting 300 s, and stops the Windows-side relay on
  a failed start. Case `tr_006`. **Stack answer Q4a (owner)**: an app that signs in through AppManager registers its
  own three test users (owner walkthrough, second user, unattended runs) through AppManager's register call, keeps
  the passwords in git-ignored secrets and lists them in its UsageGuide; an agent never asks for, stores or uses the
  owner's personal AppManager account. In both copies of the .NET answer set, `_smoke-test-policy.md`, the UsageGuide
  template, and a new `tf-doc-check` rule `appmanager-test-users`. Measured: adds 3 findings to TfLens's guide (two
  written passwords, no unattended-run user) and 3 to Xpenser's; Chatur and Sevak pass. Case `std_q4a`. **Found on
  the way**: `tests/regression/run.sh` did not clear `CLAUDE_PROJECT_DIR`, and `tf-emit.sh` prefers it to the folder
  it runs in, so a run started inside a Claude Code session wrote 18 fixture records into this repository's
  `docs/metrics/` and failed 17 checks. The suite now unsets it, as the verify and bugs suites already did. The
  18 records were removed by restoring the four files to the last commit (owner's decision).
- **A delete by absolute path was denied in every mode (owner, 2026-10-18).** The deployed `settings.json` denied
  `Bash(rm -rf /*)` and `Bash(rm -rf ~/*)` to stop a wipe of the disk or home folder, but a deny rule's `*` matches
  any text, so `rm -rf /mnt/c/...` was refused even in bypass mode and a scratch folder was handed to the owner.
  `block-git.sh` now refuses a delete of `/`, `/*`, `~`, `~/*` or the home folder in every mode, YOLO included;
  the deny list keeps only the exact `rm -rf /` and `rm -rf ~`. In `update-framework.sh`, both scaffolds, the npm
  installer and the permissions guide. Case `rm_wipe`.
- **Lekhak TF-033: the dark pass drew a page half dark (2026-10-16).** `tf-theme.mjs` `FORCE` added the
  `dark` class only when the page declared no theme attribute. Lekhak's light mode is
  `<html data-theme="light" class="">` and its own switch sets `data-theme` and `dark` together, so the
  dark pass gave `data-theme="dark"` with no class: Lekhak's dark text over TrBlazeUI's light tokens, an
  Info Alert at 1.06 : 1, a false visual FAIL. The dark pass now adds `dark` to `<html>` whenever no
  light/dark class is on the page, and records it so the restore removes it. Both the screen check and
  the mockup check use it. Case `lk_033` fails against the shipped script (no class, one low-contrast
  text) and passes now, and against Lekhak's deployed copy. Miss `MISS-TechieFlow-20261016-01`,
  `weak-check`, closed in the same run. The reply is in Lekhak's file and copied here. **Deployed:**
  `update-framework.sh` ran in all 18 projects on this machine, every one exit 0, and all 18 copies of
  `tf-theme.mjs` match this repository. The whole regression suite holds, 320 checks. The commit failed
  CI: `lk_033`'s JavaScript `${css}<` read to the portability scan as bash 4.1's `{fd}<`, and the
  briefing's date line took it to 3,002 words and named a private project. Both fixed; miss
  `MISS-TechieFlow-20261016-02`, `ignored` (only the regression suite was run after the last edits).
- **The per-fix test routine is shorter (owner, 2026-10-14).** On the machine a fix is made on, the
  regression suite runs once, in that machine's own time zone, plus the suite of the area touched. It
  runs a second time with `TZ=UTC` only when the fix touched a script that reads the local clock. Those
  ten scripts are listed at the top of `tests/regression/run.sh`, and the new case `clock_readers`
  fails when a script reads the local clock but is missing from the list (proved: removing
  `guard-verify.sh` from the list fails it). The portability check and `npm run test:install` move to
  before a release (Release Guide §3); CI's two-time-zone run is unchanged. Also in
  `WorkFlow-Context.md` §7.
- **Sevak TF-006: a working theme menu and workspace switcher called dead; oklch() read as white
  (2026-10-14).** Filed by Sevak as TF-005 and renumbered, because TF-005 is the `--phase` entry, which
  Sevak's rewrite of its file had dropped; restored. `tf-menus.mjs`: a click's effect now includes the
  theme (light/dark classes and `data-*theme` on `<html>`/`<body>`, and their painted background); a
  choice already in force is clicked again once a sibling moved the state, and only one still inert is a
  finding; the walk puts the theme back as it found it; a popover trigger's `aria-controls` names the
  box to read (TrBlazeUI's Popover is `role="group"`). `tf-theme.mjs`: colours converted by a one-pixel
  canvas, as parity's TF-027 already did; the `rgb()` pattern read every `oklch()` surface as white,
  so every TrBlazeUI app was "no dark theme" and its text contrast was never measured. Case `sv_006`
  (all three checks fail on the old scripts). Proved on Sevak's Windows head, old then new: phase-1
  list 5 screens "no dark theme" → light + dark, visual OK in both (no new contrast finding); `/welcome`
  FAIL with 4 menu findings → OK. Miss `MISS-TechieFlow-20261014-02`.
- **`tfyolo`: Claude Code started in bypass mode with YOLO on (owner, 2026-10-14).** Typed in a
  terminal inside a project, it turns YOLO on, starts Claude Code with
  `--permission-mode bypassPermissions` at the project root in that terminal, and turns YOLO off
  when the session ends, Ctrl+C included. `tfyolo -c` continues the last conversation, and any
  other arguments are passed on to `claude`. It opens or closes no window. It refuses outside a
  TechieFlow project, or in one whose settings do not register `block-git.sh`. The work is done by
  `tf-yolo-start.sh`; `tf-yolo-alias.sh install|remove|status` puts the `tfyolo` shell function once
  in `~/.bashrc` / `~/.zshrc`, between marker lines. Installed on this WSL machine. Proved:
  - a stand-in `claude` in the scratch project and in Chatur saw the right arguments, the project
    root, YOLO on and OpenCode not asking, and everything was put back afterwards;
  - a real `claude -p` launch answered;
  - Ctrl+C restores everything, and a second install leaves one copy in the profile.
  Case `tfyolo`. Not run on the Mac yet: its `~/.zshrc` needs the one install there.
- **YOLO stops the harness asking, as far as each harness allows (owner, 2026-10-14).** "If it's
  still asking for permission then what's the purpose of YOLO mode?" `tf-yolo.sh on` used to change
  only TechieFlow's own hooks. Three changes:
  - OpenCode: on `on`, the config file it reads last (`.opencode/opencode.jsonc` in a project; its
    read order was checked on 2.0.27) is rewritten with every `ask` made `allow`, every `deny` kept in
    place, and every agent handled; `off`, `done` or an expired flag put the exact text back
    (`tf-yolo-perms.py`). Proved there: `rm -r` ran without asking and a git write was still refused.
  - OpenCode 1.x: the plugin's `permission.ask` now approves every kind of request, not only shell
    commands.
  - Claude Code: a new PreToolUse hook, `yolo-allow.sh` (every tool), approves each call while the
    flag is live, including in the session already open. It is registered by both scaffolds, the
    updater and the npm installer.
  Proved with Claude Code's own debug log (2.1.299), two limits no project file can lift: a hook's
  allow does not override a settings `ask` rule or a built-in safety check ("requires the full
  permission pipeline"), and `defaultMode: bypassPermissions` in project or local settings is
  ignored ("only policy/user/flag settings may grant bypass mode"). So the owner's request to set
  bypass mode in the project's settings was built, measured as ignored, and removed. The remaining
  prompts go only in a session started with `claude --permission-mode bypassPermissions`, which
  `tf-goal.sh` already uses. Case `yolo_perms` (fails against the scripts deployed before).
  `_yolo-mode.md` and `TechieFlow-Permissions-And-YOLO.md` say so. Miss `MISS-TechieFlow-20261014-01`.
- **Chatur TF-011 and TF-012: menus are opened, and a test proves only the rows its name starts with
  (2026-10-14).** TF-011: both browser gates loaded each route and compared the closed page, so File, Edit
  and View holding only "Nothing to do yet" passed, and screens no click opened passed. New
  `tf-menus.mjs`, called by `tf-verify-screens` and `tf-mockup-parity`: every menu a mockup draws open
  (`data-tf-state="popup-open"`; with none marked, the app's own `aria-haspopup` menus) is opened and
  every item clicked, and a screen fails on a missing item, placeholder text, an item that does nothing,
  a menu wholly disabled where the mockup is not, and, as UNREACHABLE, a screen a menu item links to that
  no click reached. Placeholder text on the page itself fails the screen too. Exit, Sign out, Close …
  and Delete are never clicked; pick-lists are checked, not clicked; a menu that will not close is shut
  by reopening the screen (TrBlazeUI's stays open on Escape, filed as TR-004 with its missing
  `aria-disabled`). `tf-triage new` and `tf-log-miss --new` take the next id across every checklist of
  the app. TF-012: `tf-verify-tests` reads ids from the leading run of a name (after one short capital
  tag, before any argument list, plus an argument named `row`/`req`), each describe title on its own,
  in runs and merges alike (`tf-req-ids.py`), and lists a row named only inside another row's passing
  test. Measured on Chatur's web head, 16 screens: screen check 14 → 6 passing, mockup comparison
  11 → 5. Every new failure is a gap against the mockup, a recent-project item that does nothing (an
  app defect), or a mark the mockup or the app owes. Replaying every recorded test name in all
  projects drops only Chatur REQ-FN-051/053/055, TfLens REQ-UI-001 and Sevak REQ-UI-050, none of
  which had a test of its own; real Playwright reports from AppManager and Chatur read unchanged. Cases
  `ch_011a`–`c` and `ch_012`, each failing against Chatur's scripts. `mockups.md` step 6 says how a
  menu is drawn. Misses `MISS-TechieFlow-20261013-01` to `-03`. Ships in v1.2.0.
- **TfLens TF-053/054 and Chatur TF-010 (2026-10-12).** `tf-mockup-parity`: an element whose own
  `overflow` is `auto` or `scroll` is not "cut off" on that axis, and an `svg` over 48 px on either side
  is not an icon. Measured on TfLens signed in, 14 screens: exactly the four filed findings go, none
  added, /harness FAIL to PASS. `blazor-zoom.cs.txt` on the Mac keeps a weak reference to every attached
  `WKWebView` and zooms them all; Chatur's copy re-copied. Cases `tf_053`, `tf_054`, `ch_010` (the real
  file compiled against stand-in Mac types; old file 100/100/110%, new 110% in all three), each failing
  against the old file. Misses `MISS-TechieFlow-20261012-01` to `-03`. Deployed to all 18 projects.
- **Lekhak TF-032: the Xcode check no longer stops tf-build.sh (2026-10-11).** The 26.5 Mac Catalyst SDK
  refuses Xcode 27; `tf-verify-boot.sh` built again with `-p:ValidateXcodeVersion=false`, but `tf-build.sh`
  (and the unit rung of `tf-verify-tests.sh`, which calls it) read the refusal as a wrong rung and said
  NOT-RUN, so `*build-phase` asked the owner to install Xcode 26.6. `tf-build.sh` now runs that rung once
  more with the check off on a Mac and prints a `note` line; the boot reads the note instead of retrying
  itself. Proved on Lekhak with no flag passed: BlogAdmin build PASS, `tf-build.sh test` PASS (913),
  boot still `xcode-check=off`. `lk_032` fails against Lekhak's script. Miss `MISS-TechieFlow-20261011-05`.
- **OS zoom applied to TrStudio and XVault (2026-10-11).** Both took the standard snippet, the page hook,
  the four Mac app-delegate members, and a scene manifest with `SceneDelegate` (both quit at the first
  window on macOS 27 without it). The snippet gained `#nullable enable` (both projects have nullable on;
  BlogAdmin has not) and `BlazorZoom.FirstLevel`, the level used until one is saved: TrStudio keeps its
  screen-width start (about 160% on a 4K panel, REQ-FN-072) and its in-page `WebViewZoom.cs` is gone, so
  Cmd+0 now means 100% there, not that start. XVault proved live on this Mac: menu, 130/120/100%, and
  130% kept across stop and start. TrStudio not built: its restore needs `TrBlazeUI.Components` 1.0.9
  from GitHub Packages, which answered 401. `tf-verify-zoom` now prints one FAIL line, exit 2, when no
  app or page answers, instead of a stack trace. TrSetup is the one Blazor Hybrid repo here still without zoom.
- **Lekhak TF-030: OS zoom in every Blazor Hybrid head (2026-10-11).** BlogAdmin's Mac head ignored
  Cmd+=; nothing in the framework asked for zoom. `coding-standards-dotnet.md` §9b: Cmd/Ctrl plus `=`, `-`,
  `0` zoom 50% to 300% in 10% steps, kept in MAUI Preferences (`tf.zoom`), View › Zoom In / Zoom Out /
  Actual Size on the Mac; the code is `.tfcore/standards/blazor-zoom.cs.txt` (`.txt` so a root-level
  `.csproj` never compiles it). Two findings shaped it: from macOS 26 the main menu ignores an app
  delegate's `BuildMenu`, so commands go through `UIMainMenuSystem`, with the Format menu off because its
  Font › Bigger and Smaller own Cmd+= and Cmd+- and UIKit silently drops a menu repeating a shortcut; and
  the WinUI WebView2 control exposes no `ZoomFactor`, so Windows turns WebView2's zoom off and a page
  script handles Ctrl keys and wheel. `tf-maccatalyst-check.sh` now also reads Windows-only MAUI projects
  and WARNs on a BlazorWebView head without zoom. New `tf-verify-zoom.sh` (`--appium` measures the
  window's pictures from vertical-edge profiles, since the accessibility tree does not follow page zoom
  and BlogAdmin's header height does not scale; `--cdp` reads the page). An acceptance line ending
  `zoom-check: keys|kept` is carried by `tf-verify-list` and graded by the verdict from
  `zoom/<REQ>.json`; the marker is outside the word cap. Templates carry the two rows. Proved on BlogAdmin
  (macOS 27): menu, 130/120/100%, 130% kept across stop and start; Windows code compiled against WinUI
  and run in Chromium (clamp, wheel, reload), not run on Windows. Also fixed: a Mac-head verify failed
  every screen with a mockup ("mockup-parity not found"), since parity never runs on a Mac. `lk_030`
  fails 2 of 3 against Lekhak's scripts. Miss `MISS-TechieFlow-20261011-04`.
- **Lekhak TF-028 and TF-029: removed rows and kept-whole phases (2026-10-11).** TF-028: `amend-docs.md`
  step 7 wrote `N/A (removed {date})`, a status `tf-doc-check` refuses, and the check asked an `N/A` row
  for an acceptance line, BRD item, mockup and detail entry it cannot have (13 findings on Lekhak no edit
  could clear). Step 7 now writes `N/A`, `%` 0, `removed {date}: <reason>` in Remarks; an `N/A` row keeps
  its Remarks checks and skips the detail rules, and a retired BRD item it names still counts as having a
  row. TF-029: a phase over the size cap could never pass the status gate, even after the owner chose to
  keep a finished phase whole. New Phases status `kept-whole` (template, Schemas §3.11): that phase's
  requirement cap, row cap and word maximum WARN instead of FAIL; any other status still FAILs. The
  baseline now keeps a `N requirements` finding OLD while its count does not grow, as it did for words,
  lines and rows. Proved on a copy of Lekhak's `docs/`: 13 findings gone, three size FAILs to WARN once
  phase 1 reads `kept-whole`. `lk_028` and `lk_029` fail against Lekhak's scripts and pass now. Misses
  `MISS-TechieFlow-20261011-02` and `-03`.
- **Sevak TF-005: `*verify` grades any phase, or every phase (2026-10-11).** `*verify all Sevak` graded only
  `Sevak-P3-Checklist.md`: `verify-phase.md` read `appPhase` and never passed `--phase` to
  `tf-verify-list.sh`, so 86 built rows of phases 1 and 2 were never graded. `*verify {scope} {App}
  [--phase N|all]`: `tf-verify-list.sh --phase all` prints `PHASES 1 2 3` and writes nothing, the task runs
  steps 1 and 4 to 6 once per phase on one boot, and a phase with no checklist is refused. The ledger keeps
  `row_phases` and a scope-all pass clears only its own phase (phase 2's used to wipe phase 1's verdicts).
  Run and gate records carry `app_phase` (SCHEMA §2, §3), and a later pass of one command starts where
  the earlier one ended (the second record used to be refused as an overlap). `tf-status-facts` names the
  phase in a verify on a multi-phase project and finds built rows waiting in other phases' checklists
  (`--phase N`, or `--phase all` for several; a build of this phase still first); flow-master names it
  too. Measured on every project: the next command changes on three, Sevak (`--phase all`, 86 rows),
  TfLens (`--phase all`, 8 rows) and Chatur (`--phase 1`, REQ-FN-012, which a phase-3 scope-all run had
  dropped from the ledger). `sv_005` fails 4 of 5 against the deployed scripts. Also merged: the Mac's and
  this machine's copies of Lekhak TF-025 (the Mac's fix kept; this machine's crash-pass case is `lk_025e`).
  Documented in the README (which command next, the command table), How-It-Works §3.5 and a new
  requirement line, FR-85, graded by `sv_005`. MISS-TechieFlow-20261011-01.
- **Lekhak TF-027: the Mac screen check graded screens it never showed (2026-10-10, on the Mac).**
  On BlogAdmin 13 of 18 screens were unreachable and Search results passed on the Dashboard.
  `tf-verify-native` no longer grades a screen nothing reached (only route `/` may be the screen on view).
  `tf-verify-list` reads from the code which project serves each screen (`@page`) and the
  labels that reach it (`href`/`Href` with visible text; layout links on every screen, page links on that
  page; only the screen's own project and its references). The native check skips another head's screens
  and clicks that path. Each screen is measured at `--widths` (1280,390): System Events resizes the window
  and the width it took is recorded (BlogAdmin's minimum is 616). Pictures are the window alone
  (`screencapture -l`, window number from CGWindowList), the boot picture included. Test users are plain
  text, and a missing list.json names `tf-verify-list.sh`. Proved live on BlogAdmin: 9 website pages
  SKIP, 7 admin screens OK at 1280/616 with the right pictures, Connection settings UNREACHABLE (its link
  shows only when signed out), and no false pass. `lk_027` fails 3/3 against the deployed scripts. The Mac
  self-test gains four hybrid checks. MISS-TechieFlow-20261010-04.
- **Lekhak TF-025, TF-026, TF-008 (2026-10-10, on the Mac).** TF-025: `tf-mockup-parity` took the
  mockup's site theme off the app after the first pass, so the TF-024 dark pass compared the app in the
  viewer's site theme (minimal, grey primary) with the mockup's (fluent-modern, blue). The site theme now
  stays on through both passes, and the app gets its own light/dark class back for the dark pass so a
  class-driven dark mode still switches. TF-026, the Mac head: `tf-verify-boot.sh` printed BOOTED with no
  mac2 session possible. It now checks Automation Mode (`automationmodetool`) and the mac2 driver version
  against Xcode (4.1.1 is the first that builds with Xcode 27, per the driver's change log) before the
  build, and names each fix. It says BOOTED only after `firstScreen` (new in `tf-appium.mjs`) opens a session and
  finds the app's own window, not a dialog, saving it as `boot-<port>-window.png`. It launches with
  `-ApplePersistenceIgnoreState YES` and answers a reopen dialog with Don't Reopen. `stop` quits through
  AppleScript and kills only after 15 s. `tf-appium.mjs` gains `s.type()` (click, then W3C key actions:
  the only input a Blazor Hybrid `@bind` took). `tf-build.sh` clears a Mac Catalyst target's bin/obj when
  a `Platforms/MacCatalyst` plist or entitlements file is newer than the built bundle. TF-008 (unanswered
  since 2026-09-28): `tf-doc-check` resolves a mockup link from the mockup's folder at any depth. On
  Lekhak's docs this removes its 60 false FAILs and adds none. Regression cases `lk_008`, `lk_025`, `lk_026`, each failing
  against Lekhak's deployed scripts. Every change is Mac-only or platform-neutral: the boot changes sit
  inside the maccatalyst head or behind a Mac state's `bundle_id`, and the build change only acts on a
  `-maccatalyst` target. MISS-TechieFlow-20261010-01 to -03.
- **Validate on Ubuntu was red since 4b39c84: a same-second resume lost an attempt (2026-10-09).**
  `tf-develop.sh` keyed each phase attempt by its start second. On the CI runner a blocked build and its
  `--resume` started in the same second, the second entry overwrote the first, and `dev_001` read 1
  attempt where it wants 2 (runs 37789251857, 37820115510, 37900781161; the stock-Mac job passed). On the
  Windows mount the two always fell in different seconds, so local runs passed. Attempts are now numbered
  and keyed by number. `dev_001` gains a sixth check that holds the clock still, so it fails every time
  against the old keying instead of 2 runs in 5. Reproduced and proved on a tarball of e51afba outside the
  mount, with no Playwright, in UTC and Asia/Kolkata. Deployed to the 18 projects. MISS-TechieFlow-20261009-02.
- **Chatur TF-009: a progress bar counts as filled (2026-10-09).** `tf-verify-screens.mjs` counted an
  anchored control filled only for text, a form field, an image or a link, so a bar showing its value as a
  width was always `empty` and Chatur's 8 End-to-end run rows were RENDER-FAIL. It now also counts a
  `role="progressbar"` with `aria-valuenow`, a `progress` or `meter` (on the control or inside it), and a box
  with a child that has size and paints a background, background image or border; an empty track is still
  empty. A native `progress`/`meter` crashed the check (its `value` is a number, and `.trim()` was called on
  it); both text reads now go through `String()`. Regression case `ch_009`; MISS-TechieFlow-20261009-01.
- **`*develop-end-to-end`: a brief to a UAT-ready app, unattended (2026-10-08, owner request).** A new
  flow-master command for greenfield apps. The owner gives a brief and a git repository with a remote. The new
  `tf-develop.sh` then runs four phases, each an unattended `tf-goal.sh` run that waits out a usage limit and
  resumes: Day 1 stage 1, Day 1 stage 2, build with inline verify and fixes, and handoff. The new rule
  `_develop-mode.md` answers every Day 1 question from the brief, or else from the .NET answer set; the
  stack, sign-in and database choices are written into the Architecture. It skips the owner review between the
  stages, the one command allowed to (`_yolo-mode.md` and `day1-greenfield.md` say so), and creates the
  database server locally when none is reachable. Git: the agent's git guard is unchanged; the supervisor
  commits and pushes after each phase from its own shell, for this command only, and only in a folder that
  is the top of its own repository. After each phase it writes `docs/<App>-Build-Report.md` and
  `docs/metrics/develop-report.json`: elapsed time (limit waits included), the agent's working time and
  tokens per phase, summed from the run records, and the totals. A Large brief builds its phase 1.
  Regression case `dev_001`; `tests/develop/prove.sh` runs the real thing on a small brief in either harness.
  Two misses logged on the way: the contrast rule shipped without measuring its effect across projects,
  and `tf-develop.sh`'s first test run staged the TechieFlow repository from a folder inside it.
  **Proved for real on a small brief (TinyTodo), in both harnesses.** Claude Code (Sonnet): UAT-ready in
  30 min, 23 of 23 rows Verified, 426,294 tokens out. OpenCode (gpt-5.6-terra, then mimo-v2.5 after a usage limit):
  UAT-ready in 1 h 43 min, 17 of 17 Verified, 69,296 tokens out plus 160,917 reasoning. Each phase was committed and
  pushed. The runs found five faults, all fixed with a regression case. (1) `guard-verify-deps.sh` refused the
  database container the rule asks for; during a develop run one `docker run|create --name <app>-db` now passes
  (`dev_002`). (2) The agent stopped "blocked" on a mockup it had drawn itself; the rule now says the mockups are
  its own to redraw. (3) With no `--model`, OpenCode fell back to the machine's local model server; the tier's
  routed model is used now. (4) The report overwrote a phase's earlier attempts and counted a chained
  command's tokens twice; every attempt is kept, nested records are dropped, and working time is the union of
  the windows (`dev_001`). (5) OpenCode tokens were unmeasured; see the next entry. New `--report` rewrites
  the report from the saved state.
- **CI red after the 2026-10-08 push, fixed the same day.** Three findings of the macOS portability check:
  `setsid` in `tf-develop.sh` (now `tf_setsid`), `sed -i` in a regression case (now `tf_sed_inplace`), and a
  pattern in `guard-verify-deps.sh` that read as bash-4 `|&`. Two in `tests/verify`: the screen check's result
  line had moved its anchor count (the themes now come after it again), and the fixture's "clean" Home
  screen had a default-blue link on a dark bar at 1.66 : 1, which the new contrast rule rightly failed (the
  fixture link is now readable). One in `tests/requirements` (FR-34): `develop-end-to-end.md` wrote no run
  record; its launch now records itself before the phases start. Only the regression and mirror suites had
  been run before the push; every suite CI runs now passes here in both time zones. Miss logged.
- **OpenCode 2 tokens are measured again (2026-10-08).** OpenCode 2 keeps sessions in `session_v2` and
  messages in `session_message`; the old tables stopped on 2026-09-27, so every OpenCode run record since carries
  `tokens_scope: none`, in every project. `tf-emit.sh` now reads both. It counts every root session OpenCode
  recorded in the project's folder, with its sub-agents, inside the record's window, because the plugin's
  pointer keeps only the first session of an instance. Records already written stay as they are (append-only).
  Regression case `oc_v2` fails on the old emitter.
- **The code must use the packages the Architecture requires (2026-10-08, owner yes).** The OpenCode proof
  searched NuGet for `TrBlazeUI` instead of `TrBlazeUI.Components`, decided the library was unpublished, built
  plain components and had every row Verified. The .NET answer set now names the exact packages and has a
  `Required packages:` line, which the Architecture template copies. New `tf-stack-check.sh` finds each listed
  package in the project files of any stack, and `tf-verify-verdict.py` runs it itself: a missing package fails
  every row's build check. No line checks nothing, so the 18 existing projects are unaffected until their
  Architecture names packages. On the two proofs it passes the Claude Code app and fails the OpenCode one.
  Regression case `dev_003`.
- **Chatur TF-008: a filled-in route finds its mockup comparison, and a missing one fails (2026-10-08).**
  `tf-verify-verdict.py` looked a comparison up by the screen's name or its literal route, so
  `process-run=/processes/6/run` never met the row's `/processes/{id}/run` and 11 rows were Verified past a FAIL.
  It now matches by screen name, mockup file name or route (`{…}` is one path segment, a query string is
  ignored), takes the worst when several match, and fails the mockup check, as `other`, for a driven screen that has a
  mockup and no comparison. A comparison that could not open its screen (ERROR) fails it too. On Chatur's own
  phase-2 evidence the old script gives 11 PASS; the new one fails the 6 Process run rows on the FAIL.
  Regression case `ch_008`.
- **Lekhak TF-024: screens and mockups are checked in light and dark mode (2026-10-08).** New
  `tf-theme.mjs`, shared by `tf-verify-screens` and `tf-mockup-parity`, sets a theme two ways: the browser
  colour scheme, and the light/dark value of `data-*theme` attributes and mode classes on `<html>`/`<body>`.
  It always puts the page back as it was. The screen check runs light, then dark once a screen shows the app has a dark theme
  (`--themes` forces it). Its visual check now measures text against the colour painted behind it (3.0 : 1,
  `--min-contrast`, disabled controls exempt, text over an image skipped) and, in dark mode, flags a box over
  2% of the window painted lighter than 0.8 luminance. The mockup check compares a second time in the other
  theme. When the mockup draws no such theme, that pass compares with the mockup as drawn and leaves colour out.
  New failure classes `low-contrast` and `light-surface` (SCHEMA §3.3). Proved on Lekhak's desktop head: four
  admin screens graded in both themes, the dark screenshots really dark. Regression case `lk_024`, which fails against the old scripts.
- **TrBlazeUI TF-003 to TF-005: a library is treated as a library (2026-10-08).** `tf-doc-check.py` and
  `tf-triage.py new` no longer ask a UI row for a mockup link when `metrics.project_type` is `library` or
  `docs`; a link that is there must still resolve (28 findings gone on TrBlazeUI, nothing else changed).
  `tf-fix-close.sh --cmd triage-and-fix` files the run under that command, and `triage-and-fix.md` no longer
  asks for a second, refused record. `fix-issues.md` step 5a: on a library the shipped documents (UsageGuide,
  DevGuide, AI reference, feedback replies) are brought up to date before the gate, and `tf-status-facts.py`
  then offers the release instead of `*handoff-phase`. `tf-devguide-list.py` reads `project_type` when `appKind`
  is unset: TrBlazeUI's list went from NOTHING to 368 components. Regression cases `tb_003` to `tb_005`.
- **Mac Catalyst rules in the .NET standards, and a check for them (2026-10-07).** `coding-standards-dotnet.md`
  gains §9 Mac Catalyst heads (Enforcement becomes §10): the scene manifest and `SceneDelegate`, keychain and signing,
  a clean build after an SDK or workload update, opening the `.app` with `open`, and how Blazor Hybrid screens are
  checked on a Mac; §7 adds the `nav-<screen>` AutomationId for the control that opens a screen. New
  `tf-maccatalyst-check.sh` reads the project only, so it runs on Windows too: FAIL for a missing manifest or
  delegate, WARN for `keychain-access-groups` with no profile and no Debug entitlements file without it.
  `tf-verify-boot.sh --head maccatalyst` runs it first and stops on a FAIL from macOS 27 on: Lekhak's BlogAdmin now
  stops in 0.15 s with the reason instead of after a 30 s build. On the stock `dotnet new maui` template it FAILs.
  Six cases in `tests/maccatalyst/run.sh` (34 cases in all), one of which found the check missing a
  `<CodesignEntitlements Condition=…>` element. `docs/Lekhak-Mac-Launch-Fixes.md` is the note for the Lekhak team.
- **A Mac Catalyst head is driven (2026-10-07, part of Lekhak TF-003).** MISS-TechieFlow-20260928-07 stays open
  for Blazor Hybrid Mac heads. `tf-verify-boot.sh start --head maccatalyst` (picked unasked on a Mac when
  there is no web head) builds the head with `tf-build.sh`, starts the `.app`, and reaches it over Appium
  `mac2` at `runtimeVerification.appium.maccatalyst.url` or `http://localhost:4723`, starting a local Appium
  when none answers. `tf-verify-screens.sh --appium <url>` runs the new `tf-verify-native.mjs`: each screen
  reached by clicking `nav-<screen>` or the tab named after it, anchors matched as `AutomationId`, render
  (present, filled, list rows, blank window) and visual (overlap, zero size, outside the window), a
  screenshot of the app's window only, and the same `screens.json` the verdict reads. `tf-appium.mjs` is a
  package-free WebDriver client for it and for acceptance tests, which now get `APPIUM_URL`,
  `TF_BUNDLE_ID` and `TF_APP_PATH`. Found on the way and handled: the session opens the app by its path
  (by bundle id it was "not found" outside /Applications); Appium relaunches the app under a new pid, so
  `stop` also ends whatever runs from the boot's `.app`; a .NET Mac Catalyst SDK made for an older Xcode is
  built again with `-p:ValidateXcodeVersion=false` and the state says so; an app that quits on start is a
  build failure, with the scene-manifest fix named when macOS 27 stopped it for having none (the stock
  `dotnet new maui` template has none). A Blazor Hybrid Mac head is refused as `kind=no-driver`: probed
  three ways, neither `data-testid` nor an HTML `id` reaches mac2 or the macOS accessibility tree;
  the owner chose (same day) to check it without control names: blank window, error bar, overlap of controls only, the screenshot, and "names not measured on a Mac" in its Remark. The Windows, web and static heads
  are unchanged. Self-test `tests/maccatalyst/run.sh` (16 cases, a generated four-screen fixture app;
  skips off a Mac or without Appium and mac2); `tests/verify`, `tests/regression`, `tests/portability` and
  `tests/mirror` pass on the Mac.
- **Test projects run one at a time (TechieRag TF-004, 2026-10-06).** MISS-TechieFlow-20261006-07.
  `tf-doc-tests.sh` ran `tf-build.sh test` on the whole solution. On a 7.8 GB WSL machine TechieRag's
  local-model tests took the memory while TechieRag.Tests walked folders, and a test that passes alone
  failed "Cannot allocate memory", twice in a day. `tf-doc-tests.sh` now runs only the test projects
  holding a file that reads the document, each on its own. `tf-build.sh test` on a solution with
  several test projects (by test-SDK reference) runs each alone and merges the verdicts into one line
  with a joined log; `TF_TEST_TOGETHER=1` keeps the single run. On TechieRag for real: the document
  check ran TechieRag.Tests only and passed in 110 s; the split solution run took 193 s, and
  TechieRag.Local.Tests failed on its own because the library's memory check refused the model with
  3.0 GB free, now contained to that project. Case `tr_004`. A first real run failed with a syntax
  error because the maintainer edited the script while bash was still reading it; re-run untouched.
- **The previous phase's handoff counted for a newly built one (TechieRag TF-003, 2026-10-06).**
  MISS-TechieFlow-20261006-06. `tf-status-facts.py` treated any Verification log row naming handoff
  as this phase's. TechieRag at phase 3, all rows Verified, read "UAT — handoff done" from phase 2's
  handoff and sent the owner to set Released with no guide describing phase 3. A handoff row now
  counts only when its status-table cell names this phase's checklist; an older row naming none
  counts in phase 1 only. On all 18 projects only TechieRag's facts change, now pointing at
  `*handoff-phase TechieRag`. Case `tr_003`.
- **A quoted "all others fixed" was still applied (TechieRag TF-002, 2026-10-06).**
  MISS-TechieFlow-20261006-05. The TF-001 fix removed code and double-quoted text only from entry
  headings and bodies, not from replies, and its reply claimed otherwise. A reply that quoted the July
  line (`…only because of the July "All others fixed app-side" line`) named no id, so it covered every
  id its block named, and 13 entries the block called open read fixed. Every mark in a reply (the
  blanket sentence, the fixed and the open words) is now tested on the text without code and quotes;
  ids are still read from the full text. On Sevak's file with the quote restored: 36 fixed · 1 open
  becomes 23 fixed · 14 open, the same entry for entry as the reworded file. No other feedback file
  changes. Case `tr_002` is the reported repro, with an unquoted blanket line as the control.
- **The feedback-file reader called entries fixed that nothing had fixed (TechieRag TF-001,
  2026-10-06).** MISS-TechieFlow-20261006-04. `tf_feedback.py` read a whole "## Replies from …"
  section as one reply, and marked every id a line named once the line said "fixed". An old summary's
  "Open: TR-RAG-001 …; TR-RAG-002. All others fixed app-side", kept verbatim in a private project's
  TechieRag file, reached every entry up to the highest id named anywhere in that section. Each new
  reply moved the line further. A fixed or closed mark in an entry's heading was never read. Now each
  dated "### " block is its own reply. "All others" is bounded by its own line and never covers the
  ids it names. A line that says both open and fixed is read clause by clause, and a "fixed" clause
  with no id answers the clause before it. Shorthand (`028/029/030`, `031..034`, `027…030`) names every
  id it covers. The heading's mark counts, and code or quoted text is never a mark. Across all 46
  feedback files in the 18 projects, only that file changes (1 open · 38 fixed · 7 closed to 22 open ·
  15 fixed · 9 closed; the 21 reopened entries have no fix written anywhere, five of them say OPEN in
  their own heading), plus its copy in TechieRag and two `TR-001` entries headed "✅ RESOLVED", now
  closed. Case `tr_001`, which fails 10 of 10 against the old reader; `replies_complete` reads
  TechieRag's numbering from `tr_` cases.
- **Three Sevak defects: the database guard, two Windows heads, and a unit pass standing in for a
  skipped app test (Sevak TF-002 to TF-004, 2026-10-06).** Misses MISS-TechieFlow-20261006-01 to -03.
  - *TF-002.* `guard-db.sh` matched a database client named anywhere in the command, so it missed a
    sub-agent's `python3 <script>` that deleted four owner settings from Sevak's app database. It also
    refused a `grep` or a written note that only named a client and a SQL verb; the maintainer's own
    grep was refused while triaging this. It now reads the code an interpreter runs (inline, heredoc,
    a file written in the same command, or a script file, including after a `cd`). Code that uses a
    database library and holds a SQL write is refused unless every database path it names is under
    `tests/.artifacts/`, `/tmp` or `:memory:`. A client counts only as the command being run, and a
    heredoc feeding anything else is data. Sevak's copy got 5 of 13 real command shapes wrong, the new
    one none (`sv_002`). No framework script and no Sevak script run directly is refused. Sevak's
    outage spec writes its app database directly; it runs under `npx playwright`, which the guard
    does not open, and the reply says so.
  - *TF-003.* Every Windows head started WebView2 on DevTools port 9222, and `--port` moved only the
    relay. `stop` (and a failed boot) ran `taskkill /IM`, closing every copy of the app. The DevTools
    port now follows the relay port (9223 keeps 9222, any other is relay + 20000). A second head while
    one is up gets its own WebView2 data folder, because two copies of one app share a browser
    process. The boot records its own Windows process ids and `stop` kills those alone. Proved on
    MyDiary with two copies up: one page per relay, separate browser ids, and stopping one left the
    other answering (`sv_003`, which tests `stop` and the port rule's shape off Windows).
  - *TF-004.* Outcomes did not record where they ran, so a unit pass made a row whose on-app tests were
    all skipped read PASS. Each outcome now carries its source, in one run and in `--merge`. Such a row
    is NOT-TESTED with the skip's reason, for every row class. On Sevak's own result files: 24 PASS to
    16, and exactly the eight rows they named changed (`sv_004`).
  Deployed to all 18 projects.
- **The validate run on `main` was red, plus Lekhak TF-023 and AppManager TF-029 (2026-10-04).**
  Misses MISS-TechieFlow-20261004-05 to -07.
  - *CI (run 37197177120, commit `dc61ca7`, both jobs).* Two causes, both the maintainer's, found by
    running every CI step on a Linux-filesystem copy. (1) `tests/portability/run.sh` refused a line in
    `sv_001b` that held a `sed` and a `tr '\n'`; the `sed` is now an `awk`. (2) `test:install` found the
    installer's `opencode.jsonc` executable where the shell's was not: on a legacy update, `copyFileSync`
    copies the template's mode onto the existing file, while `cp` keeps that file's. The installer now
    writes the content only, in both places it replaces the root config. Proved with the template file
    both executable and not. The four requirement lines that run `test:install` (FR-48, 49, 51, 63)
    pass again. Not run here: the stock-Mac job itself.
  - *Lekhak TF-023.* `tf-phase.sh start` baselined only the checklists and the status file, while
    `*amend-docs` and day-1 close on `tf-doc-check.sh --app`: 128 old findings on a copy of Lekhak's
    documents read as new. It now baselines every file `--app` reads. `--baseline-write` also keeps
    findings filed under another name (the mockup-folder checks, 60 on Lekhak). A size finding whose
    count has not grown stays old. A new finding, or growth past the maximum, still FAILs. On the copy:
    128 FAIL to 0, 691 OLD. Case `lk_023`; `tb_002` still holds.
  - *AppManager TF-029.* `tf-render-html` strips leading numbers from heading ids, so a markdown table
    of contents linking GitHub's ids (`#37-group-service-groupsvc`) went nowhere: 35 of 235 in-page links
    in AppManager's API guide. A heading now also carries GitHub's id when it differs, and H1, H5 and H6
    get it as their only id. The spec (`html-render-shell.md` §1) says so. On the real guide: 35 dead to
    0. Case `am_029`.
  Deployed to all 18 projects.
- **Four script defects from AppManager and Lekhak (AppManager TF-028, Lekhak TF-020 to TF-022,
  2026-10-04).** All four were logged as this maintainer's misses (MISS-TechieFlow-20261004-01 to -04):
  each reached a project after the reset, three as checks too weak to see the case, one as a thing the
  framework never said.
  - *TF-028.* `tf-mockup-parity` took Bootstrap's `.table-responsive` for the app shell's scroll
    container at 390px (`overflow-x: auto` alone makes the browser compute `overflow-y: auto`), and
    reported a page escape that did not exist. The AppManager TF-014 rule had been tested on a long
    report and a real shell, never on a wide table. A box whose only child is a table, and a box that
    is wider inside than out while its height fits its content, are no longer candidates. `am_014b`
    still holds. Case `am_028`, proved against AppManager's deployed copy (it gave the project's exact
    finding) and the new one (no finding).
  - *TF-020.* `tf-metrics.sh` counted gate records with no `req_id` or `verdict` as failures, passes
    included. They are now scored nowhere and named in the report as malformed, and `tf-emit.sh gates`
    refuses such a record. On Lekhak's real stream: 72 failures to 68, `build` 4 to 3, the four records
    listed. Only Lekhak's four, across all 18 projects' streams, have this shape. `tf_020`'s fixture
    carried `result` in place of `verdict`, and now carries a verdict. Case `lk_020`.
  - *TF-021.* `tf-verify-tests.sh` never passed a desktop head's debugging address to the tests. When
    `--base` answers `/json/version`, or `boot.json` says `mode: cdp` with no `--base`, the tests now
    get it as `CDP_URL`. A suite that reads `process.env.CDP_URL` nowhere is refused at once, not run
    for ten minutes into a wrong port. Lekhak must change two lines to read it. Case `lk_021`.
  - *TF-022.* `tf-verify-list` printed each parity screen by its mockup's file name only, and
    `tf-mockup-parity` looked only at the top of `docs/mockups/`, so `admin/prompt-manager.html` read
    `NO-MOCKUP`. The parity line now carries `--list <list.json>`, which gives each screen its resolved
    mockup; without a list, a single match in a subfolder is used and two of one name are never guessed
    between. Case `lk_022`.
  Not proved on a running app: TF-021 and TF-028 need Lekhak's desktop head and AppManager's site
  booted; the cases reproduce each project's own output instead. Lekhak filed TF-023 during this pass;
  it is not answered yet. Deployed to all 18 projects.
- **The TF-006 fix broke five Chatur screens; fixed (Chatur TF-007, 2026-10-03).** TF-006 took
  anchored sample rows (`recent-tflens`) off the mockup's list box. It left the app's real rows in their
  place (`recent-chatur`) on the app's box, and the older TF-002 rule did the same for unanchored sample
  rows (`tools-table > tbody[0]`). Start, Workbench, Prerequisites, Providers and Corrections read "app
  carries an icon the mockup does not", and 55 rows stayed off Verified. `ch_006` had tried only rows
  numbered like the mockup's. Now, when sample rows are not measured, their icons come off every box
  that holds the whole row, never off a button inside it. On the app's side the same goes for the rows
  in that place: unknown elements of the same kind under that box, or, when there are none, the box's
  unknown children and its own anchors (a scroll area). Proved on Chatur's twelve screens with its own
  data, old against new: five FAIL to PASS, no new finding. A first draft stripped too widely (six new
  findings on Repository buttons, and a table's own icon lost), caught by the same run and by `ch_006`.
  Regression case `ch_007`; MISS-TechieFlow-20261003-03.
- **A table no longer counts its sample rows' icons on one side only (Chatur TF-006, 2026-10-03).**
  When a mockup's sample-data `tbody` was "not measured", its row icons came off the mockup's table,
  while the app's table still counted every row icon. Yet each row (`commit-row-N`) was compared on its
  own. `history-table` and `process-branches-table` read "app carries an icon the mockup does not".
  `tf-mockup-parity` now records the anchors inside each box. The icons of a mockup sample row, and of
  an app row with the same anchor or more of the same (`commit-row-7`), are left out of every box
  around them on both sides. A box's own icon is still counted. Proved on Chatur's Repository screen
  (the old script's `process-branches-table` finding at both widths is gone) and by regression case
  `ch_006`. Still open: rows are paired with sample rows by position, so live data in another order
  than the mockup's sample gives row-level icon findings (MISS-TechieFlow-20261003-02).
- **A command started inside another one keeps the outer command's document baseline (TrBlazeUI
  TF-002, 2026-10-02).** `*triage-and-fix` runs `verify-phase` and `metrics-report` with their own
  step 0, and each `tf-phase.sh start` wrote a new baseline. The findings on the rows the triage had
  just added became "old" and stopped blocking. A start of `verify-phase` or `metrics-report` while
  the marker names `build-phase`, `fix-issues` or `triage-and-fix` (as the command or as its "outer")
  now keeps the baseline and says so. Because the marker is never ended, a standalone verify right
  after a fix also keeps the fix's baseline. That makes the gate stricter, never looser. Regression
  case `tb_002`.
- **The release workflow no longer fails a good publish (2026-10-01).** v1.1.0 published, but the
  "Confirm the version is on npm" step gave up after one minute; npm listed the version three minutes
  after accepting it. The step now waits up to ten minutes and asks the registry directly
  (`--prefer-online`). The version still comes only from the release tag; nothing else changed.
- **The framework runs on a stock Mac** (pull request #6). Every shell script runs on Apple's own bash
  3.2 and the BSD `sed`, `date`, `stat` and `xargs`, with no Homebrew, newer bash or GNU coreutils, and
  behaves as before on Linux and WSL. GNU-only and bash-4-only spellings go through a new shim library,
  `.tfcore/utils/tf-portable.sh` (`tf_timeout`, `tf_setsid`, `tf_sed_inplace`, `tf_stat_mtime`,
  `tf_stat_size`, `tf_date_from`, `tf_epoch_frac`, `tf_realpath`, `tf_relpath`, `tf_read_lines`);
  `scaffold-*.sh` and `update-framework.sh` load it from the template. What a Mac user notices:
  unattended `tf-goal.sh` runs now stop the harness's whole process tree there, as on Linux;
  `tf-harness.sh` and `tf-verify-boot.sh stop` find processes with `ps` where there is no `/proc`; a
  build without `--` no longer stops on bash 3.2 with "EXTRA[@]: unbound variable".
- **python3 on a Mac comes from Apple's Command Line Tools** (`xcode-select --install`). README,
  `docs/TechieFlow-Installation.md` and `docs/TechieFlow-Setup.md` §16 say a stock Mac is enough and give
  that as the python3 fix.
- **A portability check in `npm run validate`.** `tests/portability/run.sh` fails on any GNU-only or
  bash-4-only construct outside the shim (a deliberate exception is one commented line in
  `tests/portability/exceptions.txt`, and an exception that matches nothing fails too), and runs the
  shim's own tests. Because validate runs before every publish, a release can no longer ship a
  script that breaks on a Mac.
- **CI on a stock Mac, in two time zones.** The Validate workflow gained a second job on macOS with only
  Apple's bash and tools on the path. Both jobs run `npm run validate`, `npm run test:install` and every
  `tests/*/run.sh`, each suite twice: in UTC and in Asia/Kolkata.
- **The framework has an opinion on how agents talk to people.** New projects' `AGENTS.md` ends with four
  "How to talk to me" rules (confidence tags, the unwelcome answer first, no warm-up, disagreement in a
  fixed shape), from `app-agents-md-tmpl.md` (2026-09-28). The README and How-It-Works §3.3 now say so.
  Day-1 writes `AGENTS.md`; an update does not rewrite it, so an existing project does not gain them.
- **OpenCode 2 is the version the framework targets** (the plugin still loads on 1.x). The docs install
  it with `https://opencode.ai/v2/install` (the plain `/install` address now asks for a version), and so
  does the Docker fallback's `docs/Dockerfile`. The OpenCode Deployment Guide's commands and example
  config were checked against 2.0.18: `run` has no `--command` flag (a persona command is sent through
  `--agent` instead), `export` is `session export`, `stats` takes `--project .`, and `compaction.prune`
  is dropped by 2.0.18 as an unsupported legacy setting. The agent check is now `opencode run --agent
  flow-master` (its first line names the agent) and `opencode plugin list`; `opencode debug agents` asks
  the shared background service and listed none of the framework's agents in a folder where a run used
  them. What does not work on 2.x is written down wherever OpenCode is set up: YOLO's auto-approval
  (use `--auto`) and the Stop nudge's owner-text check.
- **Documentation brought in line with the code (2026-09-29).** The Permissions page describes the sweep
  keeping files a test names (TF-004) and `guard-verify.sh` unlocking only rows graded today (TF-007).
  Setup §11 and the Deployment Guide say which heads the verify scripts drive (web, the Blazor Hybrid
  Windows head over CDP, static) and that Android, iOS and Mac Catalyst have no driver; the FlaUI /
  Appium-Windows instructions for other MAUI Windows heads are gone, since no script drives them. The
  Release Guide lists the portability check and the Mac job. The design notes (`Capability-Matrix.md`,
  `Adapter-Design.md`, `Coupling-Points.md`) carry a dated note on what OpenCode 2 changed.
- **FR-84.** The phase-document requirement in `docs/TechieFlow-Requirements.md` shared the number FR-73
  with the browser-lock requirement. The miss stream names FR-73 for the lock, and a stream is never
  edited, so the phase-document one is now FR-84.

## 2026-10-02 — Chatur TF-005: the TF-001 fix failed every list the app fills with real rows

A regression from this morning's Chatur TF-001 fix. That fix left everything inside a `data-tf-state` box
out of the box around it. Chatur marks its sample rows `data-tf-state="sample-data"`, so once a seed made
the app draw real rows, each list read "app carries an icon the mockup does not": 29 rows on Register,
Start, Workbench, Prerequisites and Repository stayed Needs re-verify, and TF-002 could not be confirmed.
`tf-mockup-parity` now reads `data-tf-state="sample-data"` exactly as `data-tf-sample`: walked and
numbered like any box, compared when the app draws something in its place, listed in
`coverage.not_measured` and taken off the boxes around it when it draws nothing. Every other state value
keeps the TF-001 rule. Case `ch_005` covers all three outcomes: real rows pass, no rows are not
measured, and rows without their icons still fail. The case fails on the script Chatur had, with
Chatur's own message. Proved on Chatur's six affected mockups served with the mark removed, as an app
would draw them: the old script gave its seven findings, the new one passes all six. Register's
`password-typed` box, which the app shows before typing, is a mockup-or-app question for Chatur, and the
reply says so. Miss `MISS-TechieFlow-20261002-07`, sorted `weak-check`: the TF-001 case covered only a
state the app does not draw.

## 2026-10-02 — Sevak TF-001: raising the size rewrote AGENTS.md and CLAUDE.md

`*amend-docs` step 4 runs `tf-day1-files.sh <App> --size M|L` when a project grows. The script wrote
every file on every call, so Sevak's `--size L --kind app` archived its own AGENTS.md and CLAUDE.md and
replaced them with blank templates, and cut `customTechnicalDocuments` to three entries, one of them a
coding standards file Sevak does not have. Each flag now does only its own part. `--size`, `--kind` and
`--phase` set their keys, plus the Phases file for Large. `--prefix`, day-1 stage 2, writes
`.editorconfig`, AGENTS.md and CLAUDE.md, and adds the day-1 document paths where missing, keeping every
entry already listed, so a stage-2 re-run cannot drop entries either. A call with no flag is refused.
The two day-1 tasks say which call writes what; the duplicate-sentence baseline is refreshed for their
shared line. Case `sv_001` fails on the script Sevak had and passes now; `replies_complete` reads Sevak's
numbers from `sv_` cases. Miss `MISS-TechieFlow-20261002-05` is logged as fixed. The reply is in Sevak's
feedback file, copied here. Proved on Sevak itself: `--size L --kind app` left its config byte-identical
and AGENTS.md and CLAUDE.md unchanged.

Found on the way: the requirements grade failed 14 lines at random, all through one regression case,
`am_005b`. `tf-verify-tests` made its start stamp with `mktemp` in `/tmp` and kept only TRX reports newer
than it; on `/mnt/c` the report's time comes from the Windows clock, here 0.66 s apart from WSL's, so a
report written a second after the stamp could read as older and be dropped. The stamp is now made under
the project's `tests/.artifacts/`, on the report's own drive. `am_005` failed 3 runs in 20 on the old
script and 0 in 20 now. Miss `MISS-TechieFlow-20261002-06`.

## 2026-10-02 — Chatur TF-001 to TF-004: state boxes, sample data, tab routes, one builder per defect

Chatur's build left about 45 working rows short of Verified because of the mockup check, and two of its
Settings rows were Verified without their screen being driven.

- **TF-001.** The Lekhak TF-011 fix stopped `tf-mockup-parity` walking a box marked `data-tf-state` or
  `data-state-testid`, but the box around it still counted that box's icons, badges and text, so
  This Chatur's row read "mockup carries an icon here; the app does not" for a download icon shown only
  when a newer build exists. The probe's icon, badge and text readers now skip anything inside a state
  box. Case `ch_001`.
- **TF-002.** A mockup full of sample rows was graded against a fresh, empty app. Two answers. A box
  marked `data-tf-sample` that the app draws nothing in place of is listed in `coverage.not_measured`
  and its icons and badges come off the boxes around it; when the app does draw it, it is graded as
  before. `tf-verify-screens` treats an anchor on such a box like a state anchor. And a screen can have
  `tests/verify/seed/<mockup name>.sh`: `tf-verify-list` records it, `tf-verify-screens` runs it once
  with `TF_BASE` before driving the screen, and a failing seed is that screen's render finding. The
  verdict notes the not-measured count. Cases `ch_002a`, `ch_002b`.
- **TF-003.** `/settings/{tab}` was one screen, skipped for want of a value, and `tf-verify-verdict` still
  passed its rows on their tests because the app was booted. `tf-verify-list` now splits a route with one
  value into one screen per mockup its UIDesign entry links (`Settings / agents`, `/settings/agents`),
  each row going to the tab its mockup names, and prints a ready `Mockup parity:` line. A row whose
  screen was not driven is NOT-DRIVEN whether or not the app booted. This tightens every project: a row
  on a route that still needs `--route-value` is no longer Verified on its test. Cases `ch_003a`, `ch_003b`.
- **TF-004.** `tf-build-list` clustered by page and builder, so a page's UI and backend rows both carried
  its defect to two builders at once. A page with a defect row is now one cluster, given to the UI
  builder when a UI row carries the defect. Case `ch_004`.

The 2026-09-19 Chatur case `ch_001` is now `ch_render`: Chatur's new file numbers from TF-001 again, and
`replies_complete` reads Chatur's numbers from `ch_NNN`. `mockups.md` says how to mark a state box and a
sample row; `verify-phase.md` says when a seed is written and points step 5 at the printed parity line.
Every new case fails against the scripts Chatur had and passes now; the regression, verify, bugs,
mirror and portability suites pass. Misses `MISS-TechieFlow-20261002-01` to `-04` are logged as fixed.
The reply is in Chatur's feedback file, copied here.

## 2026-09-30 — CI's stock-Mac job failed on the TF-019 regression case

Commit `6836d8e` (TF-019) turned the Validate workflow's macOS job red: both "Every tests/*/run.sh"
steps failed, while the Ubuntu job passed. The only suite change in that commit was `lk_019`, which
runs `tf-ci-repro.sh`, and that script needed two things a stock Mac lacks: PyYAML in its python3,
and rsync's `--filter` (the copy used `rsync --filter=':- .gitignore'`). The raw log needs a signed-in
GitHub account, so the cause is inferred from the diff, not read from the log. The script now:
- reads the workflow with PyYAML when it is installed, and otherwise with a built-in reader for the
  part of YAML workflow files use. On all 25 workflow files across the owner's projects it gives
  exactly the same result as PyYAML;
- makes the clean copy in Python, reading every `.gitignore` the way git does. On Lekhak (945 files),
  TechieFlow (327) and TechieBlog (928) it copies exactly the files the rsync version did.
`lk_019a` now runs without PyYAML (`TF_CI_REPRO_NO_PYYAML=1`), so the Ubuntu job covers the Mac path
too, and new `lk_019d` fails if the script calls rsync again. Missed at the time because the
portability check reads shell scripts only; the new script's Python dependencies were never checked
against a stock Mac.

## 2026-09-30 — Lekhak TF-019: a CI failure was "fixed" on the strength of a warm-cache local run

- **TF-019 (minor).** Lekhak's CI failed with NETSDK1112: the solution was restored in Debug, so the
  win-x64 runtime pack a Release build of the self-contained Windows head needs was never downloaded.
  `triage-and-fix` ran the workflow's commands on the developer's machine, where `~/.nuget/packages`
  already held the pack, saw them pass, and called the CI failure fixed. The next CI run failed again
  (MISS-Lekhak-20260930-02). No task said how to reproduce a CI failure, and none counted a CI run as
  evidence. New `.tfcore/utils/tf-ci-repro.sh [<workflow>] [--job <id>] [--list] [--keep] [--run-setup]`
  (logic in `tf-ci-repro.py`) copies the repository to a temp folder outside it without
  anything `.gitignore` ignores, points the NuGet, npm, yarn, pnpm, pip, Go, Gradle and Maven caches at
  empty folders, and runs the job's `run:` steps in the runner's shell. A Windows job runs Windows-side
  from WSL. It stops at the first failure: `PASS`, `FAIL` (exit 1, first error) or `NOT-RUN`. `uses:`
  steps, steps that need a secret and machine-setup steps (workload, apt, choco, brew, winget) are
  skipped with the reason. Step outputs, `env:` and simple `if:` expressions are carried. `triage-issues`
  now lists a failed CI run as evidence and reproduces it only with the script; `fix-issues` step 3
  requires its PASS and says the owner's next CI run is the final check. `triage-and-fix` reaches both
  through the steps it borrows.

Regression case `lk_019` fails against the framework Lekhak had and passes now. Proved on Lekhak's own
repo: with the workflow as it was before Lekhak's fix, the script failed at Build with the same
NETSDK1112 as CI run 36711733872 (4 min); with the current workflow it passed restore, build and all
855 tests (6 min 40 s), and removed its temp copy. Miss `MISS-TechieFlow-20260930-04` is logged as fixed.
The reply is in Lekhak's feedback file, copied here.

## 2026-09-30 — Lekhak TF-016, TF-017 and TF-018: document edits, scoped verify, test reasons

- **TF-016 (major).** `*amend-docs` removed a paragraph from Lekhak's UsageGuide that a unit test
  (`RuleDocTests`) reads, ran no test, closed green, and only CI caught it. New
  `.tfcore/utils/tf-doc-tests.sh <doc>…` looks for test source files that name a changed document and,
  when one does, runs the unit tests through `tf-build.sh test`: `NONE`, `PASS`, `FAIL` (exit 1) or
  `NOT-RUN`. The status gate (new step 4) and `*amend-docs` step 11 run it on every document the
  command changed; a `FAIL` keeps the phase open. It is a written step, not checked by the Stop hook.
  Only .NET test projects are run; any other stack gets `NOT-RUN` and a line to run its own tests.
- **TF-017 (minor).** `tf-verify-tests.sh` never read `list.json`, so `*verify REQ-NFR-042` (one row, a
  unit test, no screen) ran every browser spec and was stopped at 30 minutes. A verify scoped to a list
  of ids now passes `--grep <the ids>` to Playwright, and skips the browser run when no row in scope has
  a screen and no file under `tests/verify/` names one. `ui`, `functional`, `all`, `--spec`, the new
  `--all-specs`, and a run without `list.json` run everything as before; `--list` names another file.
- **TF-018 (minor).** The unit-log reader wrote "unit test skipped: <name>" as the reason for every
  outcome that was not a failure, including a pass. A pass now has no reason.

Regression cases `lk_016`, `lk_017` and `lk_018` fail against the scripts Lekhak had and pass now
(`lk_017c`, a full verify still running every spec, is the control). Proved on Lekhak's own repo:
`tf-doc-tests.sh docs/Lekhak-UsageGuide.md` found `RuleDocTests.cs` and two other readers
and ran the 855-test suite (PASS, 36 s); the BRD printed `NONE`. `tf-verify-list.sh Lekhak REQ-NFR-042`
then `tf-verify-tests.sh --base http://localhost:59689` skipped the browser run and finished in 1 m 19 s
with REQ-NFR-042 PASS and an empty reason. Misses `MISS-TechieFlow-20260930-01` (TF-017), `-02` (TF-018) and
`-03` (TF-016) are logged as fixed. The reply is in Lekhak's feedback
file, copied here. Deployed to all 18 projects on the owner's Windows machine; the changed files are
byte-identical in each.

## 2026-09-29 — Lekhak TF-015: a rendered index linked raw markdown

`tf-render-html` copied every link target as written, so the index of Lekhak's split product guide
kept `href="./Lekhak-ProductGuide-Admin.md"` and a reader clicking through in a browser landed on raw
markdown; the split DevGuide index had the same shape, and Lekhak fixed the hrefs by hand after each
render. A relative link to a `.md` file is now written as `.html` when that page's HTML already sits
beside the rendered page or is written by the same run, with its `#anchor` kept. Everything else stays
as written: a markdown file with no rendered twin (an agent document, the checklist, the miss log, a
feedback file), web links, absolute paths and anchor-only links. The rule is in `html-render-shell.md`.
Regression case `lk_015` fails 3 of 3 against the old renderer and passes now; on a copy of Lekhak's
`docs/productguides/`, all six index links came out `.html`. `MISS-TechieFlow-20260929-03` is logged as
fixed. The reply is in Lekhak's feedback file, copied here.

## 2026-09-29 — Lekhak TF-014: the DevGuide lister crashed on a hidden build folder

`tf-devguide-list.sh Lekhak --update` stopped with "[Errno 2] No such file or directory:
'tfbuild/AdminChk/…/.playwright/package/cli.js'", so `*devguide --update` could not run and Lekhak wrote
its handoff entries by hand. `walk()` went into `.tfbuild/` (a build folder the project's agents made; it
was not pruned) and `lstrip("./")` stripped the dot, so the path pointed at a folder that does not exist.
Now every hidden folder is pruned (it holds tool output, never a page) and only a leading `./` is
stripped. Found while fixing it: `--update` and both library lists read only `src/`, and Lekhak's code is
in `source/`, so `--update` would have reported no change even without the crash. They now read `src/`
and `source/`, the folders `tf-verify-boot.sh` looks in. And when the guide is not at
`docs/<App>-DevGuide.md` but a file of that name is elsewhere under `docs/` (Lekhak keeps five, one per
role, in `docs/devguides/`), `--update` names them and says to carry their entries over instead of
reporting "everything is new". Regression case `lk_014` fails 3 of 3 against the old script and passes
now. `MISS-TechieFlow-20260929-02` is logged as fixed. The reply is in Lekhak's feedback file, copied
here.

## 2026-09-29 — Lekhak TF-013: the mockup check's theme switch left `class="dark"` on

The TF-010 switch copied the mockup's `data-*` theme attributes onto the app but left a class-driven
dark mode alone. BlogAdmin keeps `class="dark"` on `<html>`, so its info note kept the dark background
and AI Setup read "color reembed-note — mockup neutral, app accent". `tf-mockup-parity` now also reads
the class tokens on `<html>` and `<body>` that name a light or dark mode (`dark`, `light`, `theme-dark`,
`dark-mode` and the like, never a utility class such as `bg-light`). When the mockup declares a theme
(an attribute or a mode class), the app's mode classes are replaced by the mockup's for the probe, and
the app's own go back afterwards. A mockup that declares no theme leaves the app as it is, as before.
Regression case `lk_013` fails against the script Lekhak had, with the reported finding, and passes now;
`lk_010` and `lk_011` still hold. `MISS-TechieFlow-20260929-01` is logged as fixed. The reply is in
Lekhak's feedback file, copied here. Not re-checked on Lekhak's own screen yet: its desktop app was not
running.

## 2026-09-28 — Lekhak TF-012: the checker failed a Remark the verdict script wrote

`tf-verify-verdict.py` copied a passing test's title, "REQ-UI-133 AI Setup embedding card shows
Found/Not found …", into the Remark. `tf-doc-check.py` then failed it under its not-present rule, which
exists for an agent claiming a file is missing without naming the path it tried. Two framework scripts
disagreed on every verify. The verdict now writes a test's title and failure message in backticks (new
`quoted()`; backticks and pipes inside become `'` and `/`). The checker applies the not-present rule
only outside backtick spans, and counts an unclosed span (a Remark cut at its word cap) as quoted to its
end. Regression case `lk_012` fails against the scripts Lekhak had, with the reported message, and
checks that an unquoted "model file not found" still fails. `MISS-TechieFlow-20260928-10` is logged
as fixed. The reply is in Lekhak's feedback file, copied here.

## 2026-09-28 — Lekhak TF-010 and TF-011: the mockup check's theme and state-only boxes

- **TF-010.** `tf-mockup-parity` graded an attached BlogAdmin in the viewer's saved dark theme against a
  light mockup, and every accent control read "mockup accent, app neutral". Before the app is probed,
  the mockup's `data-*` attributes on `<html>` and `<body>` whose name contains theme, mode or scheme
  are set on the app page. After the probe, the app's own values go back (an attribute it lacked is
  removed), so an attached app is left as the viewer had it. `widths[].theme` records both sides when
  they differed. `--keep-app-theme` opts out. It depends on no stack: it works wherever the mockup and
  the app declare the theme the same way, which a mockup drawn from the app's design system does.
- **TF-011.** A mockup box marked `data-tf-state` or `data-state-testid` (Lekhak's own form) is left out
  of the parity walk and is not counted when its siblings are numbered. A database-down alert first in
  a card had paired the app's Host/Port row with it: "border style differs — mockup solid, app none".
  `tf-verify-screens` also accepts `data-state-testid` as a state-only mark.

Regression cases `lk_010` (attached app: graded in the mockup's theme, left in its own) and `lk_011`
(both marks) fail against the scripts Lekhak had, with the two reported findings. Misses
`MISS-TechieFlow-20260928-08` and `-09` are logged as fixed. The reply was written in Lekhak's own
feedback file and copied here.

## 2026-09-28 — Lekhak TF-009: the TF-001 fix works; the failed boot predates its deploy

Lekhak reported that the TF-001 fix did not boot its web head. The failed boot state was written at
11:23 UTC, before the fix was deployed there (about 11:45). A boot at 12:45 UTC with the deployed script
started the app on port 59689. The running process had `ASPNETCORE_ENVIRONMENT=Development` and
`APPDATA` set to the Windows roaming folder, and the log had no missing-secret error. No code change.
The reply is in `docs/Lekhak-TechieFlow-Feedback.md`, copied from the project, which now also holds
its open TF-008.

## 2026-09-28 — Lekhak TF-001 to TF-007: six verify defects fixed, the Mac driver left open

Lekhak filed seven entries from its first verify runs (`docs/Lekhak-TechieFlow-Feedback.md`). Six are
fixed and answered in that file, each with a regression case (`lk_001` to `lk_007`) that fails against
the scripts as Lekhak had them. They were run against a saved copy of those scripts; every defect
check failed there.

- **TF-001, the web head's secrets.** The report said the app ran outside Development, but its log
  says "Hosting environment: Development". The real cause: the published copy ran on the WSL side,
  which reads user-secrets from `~/.microsoft/usersecrets`, while the owner's secrets were only in
  `%APPDATA%\Microsoft\UserSecrets` on Windows. The .NET secrets reader looks under `$APPDATA` first on
  any system, so when only the Windows store holds the project's `UserSecretsId`, `tf-verify-boot.sh`
  now passes `APPDATA=<the Windows roaming folder>` to the app and prints one line. New
  `--environment <Name>`. `TF_WIN_APPDATA` overrides the lookup (the test uses it).
- **TF-002.** `tf-verify-screens.mjs` creates its browser context with `ignoreHTTPSErrors`, as
  `tf-mockup-parity` and `tf-assets` already did.
- **TF-004.** `sweep-artifacts.sh` keeps any file under `tests/.artifacts/` or `.verify/` that a file
  under `tests/` names by path, at any age, and reports how many it kept. The Playwright config is not
  read, because it names outputs. The framework's own output folders are never kept. Only a named
  thing inside a folder counts, and a pattern stops at `${`, so `shots/${n}.png` keeps nothing. On
  Lekhak it keeps `hindi-src`, `run-blogadmin.cmd`, `cdp-relay.cjs` and `serials-seed.mjs`. The last
  three would have gone on 2026-10-03.
- **TF-005.** `tf-verify-screens` fills route parameters from `--route-value Name=value` or
  `route_values` in the list (list-wide or per screen). A route still missing a value is not driven:
  the script prints `SKIP` with the option to pass, and the verdict's note names it. A mockup control
  marked `data-tf-state="<state>"` (on it or on a box around it) is not owed on the first view.
- **TF-006.** `tf-assets.sh --cdp` and `tf-mockup-parity.sh --cdp` attach to a desktop head. Screens
  open by pushState. The asset check fetches each declared file from inside the page and grades the
  status and size it got. Disconnecting leaves the app running.
- **TF-007.** Each test's own outcome and a `ran_at` time are written into every tests JSON. `--merge`
  reads the parts oldest first, and a later run of the same test stands. A later skip never replaces a
  run that happened, and an older part without outcomes counts each of its tests as the row's result.
  `docs/.last-verify.json` is kept row by row with `row_dates`, `row_runs` and `this_run`. A scope-`all`
  run starts it afresh. `guard-verify.sh` unlocks a `Verified` only for a row graded today, and
  `tf-fix-close.sh` reads only rows graded since its fix began.

**TF-003 (no Mac Catalyst driver) stays open.** It has to be built and proved on a Mac. Lekhak's
Appium mac2 steps are recorded in the reply as the plan. Misses `MISS-TechieFlow-20260928-01` to `-07`
are logged: six fixed, `-07` open. Suites: regression all hold (with `TF_PLAYWRIGHT_DIR` pointing at
Lekhak's Playwright), mirror 19/0, verify 67/0, bugs 52/0, portability 65/0, doc-check clean. The
three `tests/bugs` failures listed as open in the briefing no longer happen.

## 2026-09-27 — The OpenCode plugin loads on OpenCode 2 as well as on 1.x

On the owner's Mac, OpenCode 2 refused `.opencode/plugin/techieflow.js`: "Plugin must export a default
definition with an id and an effect or setup function". OpenCode 2 replaced the plugin API: the default
export must be `{ id, setup }`, hooks are registered through `context.tool.hook`, `context.shell.hook`
and `context.event.subscribe()`, the context names no project directory, and there is no
`permission.ask`. The file now default-exports `{ id, server, setup }`: 1.x reads `server` (its own V1
module form, the same function as before), 2.x reads `setup`, and each ignores the other. `setup` feeds
2.x's hooks and events into the unchanged 1.x hook code, so the guards, the shell env and telemetry stay
one implementation. Differences the plugin now handles: the shell tool is `shell`, not `bash`; `edit`
and `write` take `path`, not `filePath` (the bridge now reads either); the root session is created
before the plugin subscribes, so it is learned from its first event and `session.get` gives its
parent; a turn ends with `session.execution.*`. These were found on a pre-release build
(`0.0.0-next-17444`, which is not OpenCode 2) against a scripted model, and the plugin was checked again
on the released OpenCode 2.0.18 on the owner's Mac on 2026-09-28: `opencode plugin list` lists it, it
loads with no error, and a `git commit` is blocked with block-git.sh's message while the session goes
on. Tested with OpenCode 1.18.32: the same results as the unchanged file. Not on 2.x: YOLO
auto-approval (OpenCode 2's own `--auto` flag is the switch there) and the owner-text check of the Stop
nudge (2.x gives a plugin no session messages); checks 1-4 of that nudge run. Deployed to all 18 projects on the owner's Windows machine (checked 2026-09-29).

## 2026-09-27 — The status-gate Stop hook skipped its checks when the shell had an OPENCODE_* variable

On the owner's Mac (macOS 26, Asia/Kolkata) `tests/regression` failed one case, `owner_handoff_a`: the
Stop hook `guard-status-html.sh` let TfLens's jargon hand-off through with exit 0 and named none of its
faults. The time zone was the first suspect and is not the cause: every suite now runs in UTC and in
Asia/Kolkata on both CI jobs, and a diagnostic run on macOS 15 and macOS 26, with TZ set and with the
system zone set, passed the case each time. The cause is how the hook tells the harness apart. It took
any variable starting `OPENCODE` as "this is OpenCode" before it looked at Claude Code's own variables,
so a Claude Code turn in a shell that has, say, an OpenCode API key or config path exported looked for
`.tfcore/.session/opencode.json`, found none, and skipped checks 2-5 (the document check, the BRD
status, the run record and the owner-text check). `OPENCODE=1` reproduces the owner's failure line for
line on Linux. The hook now takes the harness in the order `tf-harness.sh` and `tf-emit.sh` already use:
`TF_HARNESS` (which the OpenCode plugin sets on every guard it runs), then `CLAUDECODE`,
`CLAUDE_CODE_ENTRYPOINT`, `CLAUDE_CODE_SESSION_ID` or `CLAUDE_PROJECT_DIR`, then `OPENCODE*`. Every other
script that compares transcript or file times was checked for mixed local and UTC time and needed no
change: the hook itself reads transcript and run-record timestamps as UTC and file times as epochs, and
`tf-yolo.sh`, `tf-triage.py`, `tf-log-miss.py`, `tf-emit.sh`, `metrics-session.sh`, `tf-metrics.sh` and
`tf-verify-emit.sh` do the same. New regression case `harness_env`, failing against the old hook: a Claude
Code turn with `OPENCODE_API_KEY` set is still checked, and an OpenCode turn named by `TF_HARNESS` still
reads `opencode.json`. Deployed to all 18 projects on the owner's Windows machine (checked 2026-09-29).

## 2026-09-27 — TF-052 follow-up: log-miss and triage close read the "outer" command as their own

Since TF-052, `tf-phase.sh start` keeps a command still in the marker as `"outer"`, written first, and
every reader must take the marker's own `cmd` and `started`. `tf-log-miss.py` and `tf-triage.py close`
read them with a first-match regex, so after an earlier command they took the outer one: a `*log-miss`
after `*triage-issues` believed triage was still running and wrote no run record, and a triage close
without `--started` after `*fix-issues` recorded the triage from the fix's start. Both now parse the
marker as JSON and take its top-level `cmd` and `started`. Every other reader was checked and already
does (`guard-db.sh`, `tf-emit.sh`, `tf-yolo.sh`, `tf-verify-emit.sh`, `tf-fix-close.sh`, and the greedy
`sed` reads in `tf-phase.sh` and `tf-verify-emit.sh`, which land on the last, top-level value). Found by
the stock-Mac CI job of the portability branch, which is the first CI to run `tests/bugs`: its case
"log-miss: run record cmd log-miss" had failed since TF-052 and now passes unchanged. New case "triage
close without --started takes its own start", failing against the old script. Two other `tests/bugs`
cases were stale since TF-052 and were updated on the owner's decision: the fix-close repeat now looks
for the script's wording "run record already there", and REQ-UI-004 is graded in that case's ledger so
the "no open miss on REQ-UI-004" path is reached (TF-052 part 3 names a row no verify graded
differently). Suites: bugs 52/52, regression, mirror, routing, goal, doc-check pass; verify and
requirements as before in this container (no Playwright browser). Deployed to all 18 projects on the owner's Windows machine (checked 2026-09-29).

## 2026-09-22 — TrBlazeUI's TF-001

`tf-triage.py close` wrote every action in `triage.json` ever taken, so each close logged earlier runs'
bugs again: 13 false escaped checks and 5 misses on 2026-09-19, one more of each on 2026-09-22. Close now
skips actions older than `--started`, prints how many, and empties the list once written (a refused
record waits for the next close of the same run). New `tf-emit.sh --void-miss <miss_id> "<reason>"`
writes a `miss-void` (SCHEMA §5.5.11), `run-void`'s answer for misses; `tf-metrics.sh`, `--open-miss`,
`--open-misses` and `tf-misses-md.py` honour it. Case `tb_001`, failing on TrBlazeUI's deployed copy and
passing now; `replies_complete` reads TrBlazeUI's numbering from `tb_` cases. Deployed to all 20; the six
false TrBlazeUI misses withdrawn; reply written in TrBlazeUI's file and copied here. The 14 false check
records stay: no `gate-void` exists. Miss `MISS-TechieFlow-20260922-01`. Suites: regression, mirror pass;
bugs unchanged at its 3 known failures. OpenCode not run.

## 2026-09-19, later — AppManager's TF-025 to TF-027

Three hook and script slips from AppManager's first `*triage-and-fix`. **TF-025**: `guard-build.sh` read
the `&` in a quoted screen name (`"Scorecard & Portfolio=…"`) as a background job; quoted strings are now
blanked before the `&` test unless the string itself names a build, so `powershell.exe -Command "dotnet
run &"` is still refused. **TF-026**: `tf-triage.py close` counted the running app's `logs/` and `*.log`
files as code changes; both are skipped (69 files on AppManager, none source). **TF-027**: `guard-db.sh`
allowed migrations only under `build-phase` and `fix-issues`, though `triage-and-fix` step 3 runs the
fix-issues steps; `triage-and-fix` is added, `triage-issues` still refused. Cases `am_025` to `am_027`,
each failing on AppManager's deployed copy and passing now; the suite takes `TF_REGRESSION_HOOKS` for
that. Misses `MISS-TechieFlow-20260919-03` to `-05`. Deployed to all 20 (each differed by exactly this
change); replies written into AppManager's own file and copied here. Suites: regression, mirror pass.

## 2026-09-19 — Chatur's TF-001

`html-render-shell.md` §0 listed "a feedback file" among the human documents, and `tf-render-html.py`
drew it, so the status gate's "every human document this command wrote" left
`Chatur-TrBlazeUI-Feedback.html` behind, which the owner had asked more than once to be rid of. New
`is_feedback_file()`: a name ending `-Feedback.md` carrying the template's `| Upstream |` row or an id'd
entry heading is refused with exit 2, like the checklist and the miss log; a document merely named
`*-Feedback.md` still renders. §0 and §9 of the shell, `_status-update-gate.md` step 4,
`generate-html.md` and `render-workflow-docs.md` no longer point at feedback files. Case `ch_001`,
proved to fail on the renderer with the refusal taken out; `replies_complete` now reads Chatur's
numbering from `ch_` cases. All five feedback files here are refused. Deployed to all 20 projects
carrying the renderer (each differed by exactly this change) and proved in Chatur, whose `docs/` had
no feedback file on this machine, so the answered file was copied there. Misses
`MISS-TechieFlow-20260919-01` (`ignored`) and `-02`: clearing MyDiary's two stale feedback HTML copies,
the maintainer deleted `MyDiary-TechieRag-Feedback.html` without checking for a markdown source, and it
was the only copy there; restored as markdown from `TechieRag/docs/MyDiary-TechieRag-Feedback.md`
(written 20 minutes before the HTML was rendered). Suites: regression, mirror pass. OpenCode not run:
the change is a script and task text that OpenCode reads through the same `.tfcore/` files.

## 2026-09-18, later — AppManager's TF-024

`tf-doc-check.py` chose a template from the file name's ending, so `docs/AppManager-api-usage-guide.md`
(an API reference) was graded as the UsageGuide of an app "AppManager-api": 18 FAILs. New
`foreign_prefix()`: the name's app must have a `-BRD.md` or `-Checklist.md` in the same folder, or the
file is skipped with a WARN naming why; a folder with neither checks every name as before (fixtures,
lone documents). No opt-out marker, so no document can hide from the checker by a comment. Across all
19 projects only seven files change, none the framework's own. Case `am_024`; miss
`MISS-TechieFlow-20260918-02` (`weak-check`). Deployed to all 19. Suites: regression, doc-check pass.

## 2026-09-18 — AppManager's TF-023

The DevGuide budget (Medium 7,000/10,000) was sized for 20 screens at 300/450 each, so AppManager's
54-screen guide failed at 11,861 words with every entry inside its own limit. `tf-doc-check.py` now
adds each entry's per-entry target and maximum for every entry past the size's screen cap
(`SCREEN_CAP`: 10, 20, 20 per phase); only DevGuide and UsageGuide carry both a budget and per-entry
limits. The per-role split under `docs/devguides/` was never checkable and is withdrawn from
`handoff-phase.md` and `productguide.md` rather than given a schema. Case `am_023`; miss
`MISS-TechieFlow-20260918-01` (`unsaid`); no new FR line. Deployed to all 19. Across every guide on
the machine only AppStudio's message changes (a 17-screen Small guide, still failing). OpenCode not
run: no model reachable from this machine that day.

## 2026-09-17, afternoon — AppManager's TF-022

The builder prompt template hardcoded `docs/<App>-UsageGuide.md`; AppManager's guide is
`docs/<App>-Usage-Guide.md`, the spelling TF-009 taught the readers. The template now takes
`{UsageGuide}`, filled by `tf-build-list.py` from `tf-verify-list.py`'s reader; the status tool's
owner-run line uses the same reader. Case `am_022`; FR-83; miss `MISS-TechieFlow-20260917-03`
(`ignored`). Deployed to all 19 (both scripts and the template), every copy matching: only
AppManager's prompt changes, status output unchanged everywhere; same under OpenCode. AstroLyfe has no
usage guide at all, so its prompt still names the default spelling. Suites: regression, mirror,
verify, doc-check pass; requirements 84 lines with the same 4 older `tests/bugs` failures.

## 2026-09-17 — AppManager's TF-020 and TF-021; TF-017 closed

**TF-020.** `tf-build-list.py --prompts` in FIX mode gave each builder the title and acceptance line
only, not the `⚠` defect the row was listed for. Each fix row now prints `Defect: <clause>` in the
working list and the prompt, plus one closing rule line. Case `am_020`; FR-81; miss
`MISS-TechieFlow-20260917-01` (`unsaid`).

**TF-021.** `tf-verify-verdict.py --apply` rewrote Remarks to the verdict alone, erasing `⚠ DevGuide`
notes and writing Verified over them. Non-verify defect clauses are now kept; a pass on such a row is
`DEFECT-OPEN` → `Needs re-verify`, no gate record. Case `am_021`; FR-82; miss
`MISS-TechieFlow-20260917-02` (`unsaid`). The defect marks moved to one file, `tf_defect.py`, used by
the status facts, the build list and the verdict writer.

Proved on AppManager's real 2026-09-17 verify evidence (old 60 PASS; new 4 DEFECT-OPEN on exactly the
four rows filed, 56 PASS) and its build list (0 → 5 Defect lines), same under OpenCode. Across 19
projects status facts are unchanged; the build list gains Defect lines on XVault, AppManager,
AstroLyfe, MyDiary and TechieBlog only. Deployed to all 19, every copy matching. TF-017 closed in
AppManager with `am_017` run against its deployed scripts. A `log-miss` run record given the session
start was voided. Suites: regression, mirror 19, verify 67 pass; requirements 83 lines, FR-81/82 pass;
`tests/bugs` still fails its 3 older checks (FR-28, FR-31 to FR-33).

## 2026-09-16, evening — AppManager's TF-018 and TF-019

**TF-018.** `tf-status-facts.py` and `tf-brd-status.py` counted `N/A` as verified: AppManager read
"89 of 89 verified" and a BRD line "9 | 9" with REQ-NFR-008 never verified. `N/A` stays terminal
(nothing to build, handoff still reachable) but is left out of both numbers and named: "67 of 88
verified, 1 not applicable", log "67/88 Verified, 1 N/A", and a BRD screen whose rows are all `N/A`
reads "Not applicable". Case `am_018`; FR-80; miss `MISS-TechieFlow-20260916-03` (`unsaid`).

**TF-019.** `tf-status-facts.py` named `*verify all` for 21 `Needs re-verify` rows carrying
"⚠ DevGuide <date>: <defect> <file:line>", while build-phase step 7 and `tf-build-list.py` treat
them as fix work; a verify grades the acceptance line, which none of those defects is in. A
`Needs re-verify` row whose Remarks carry a mark the framework writes for a defect (DevGuide, UAT bug,
prod bug, miss, each failing verify check, visual, SECURITY) now makes `*build-phase` the next
command. The first cut took any `⚠`; running it over every checklist on this machine showed
hand-written ones meaning "not verifiable here" (TfLens REQ-FN-063), "residual" (AppStudio) and
"honest non-observation" (TechieDesk), and sending those to a build is TfLens's old loop, so the list
was narrowed. Case `am_019` (a hand-written `⚠` row still goes to a verify); miss
`MISS-TechieFlow-20260916-04` (`ignored`).

Proved on a copy of AppManager's checklist and BRD: old `Verify — 21 to verify, 68 of 89 verified`,
`*verify all`, BRD `9 | 9`; new `Build — 21 to fix, 67 of 88 verified, 1 not applicable`,
`*build-phase`, BRD `8 | 8`. Across the machine the figures change wherever a checklist holds `N/A`
rows (TfLens, TechieBlog, TechieDesk, Xpenser, Lekhak, TrSetup); the next command changes only for
AppManager and MyDiary (verify → build: DevGuide and render defects) and gains a "to fix" count on
AstroLyfe, TechieBlog and TechieDesk, each a real defect mark. Deployed to all 19 projects.

## 2026-09-16, afternoon — AppManager's TF-017

A row whose acceptance line carries "*Roadmap — not in this phase's scope.*" was open work to both
scripts: `tf-build-list.py` gave REQ-NFR-008 a builder prompt (a builder built it on 2026-09-14
against the owner's decision) and `tf-status-facts.py` counted it "not built" and named
`*build-phase` as the next command, which landed on the same row again. One reader,
`.tfcore/utils/tf_roadmap.py`, finds such rows (the nearest REQ anchor or bold id above the
acceptance line; the status table is never read) and both scripts import it. The build list counts
them apart (`… 0 Blocked, 1 roadmap, 89 total`) and names them; the status facts leave them out of
the next-command decision, name them in the reason, and mark them in the open list.
`tf-selfcheck.sh` reads the new count. No task prose changed. Case `am_017`, failing against the
old scripts; miss `MISS-TechieFlow-20260916-02`. Proved on a copy of AppManager's checklist with
the row back at In Progress (AppManager has since set it to N/A): old FIX / `*build-phase`, new
NOTHING / `*handoff-phase`; every other checklist on this machine reads the same as before. The
same run under OpenCode printed the same lines. Deployed to all 19 projects, every copy matching;
reply written to both copies of AppManager's feedback file. Suites: regression, mirror 19, verify 67,
goal 36, routing 42 and doc-check pass; requirements 80 lines, FR-79 graded and passing. `tests/bugs`
fails 3 checks (log-miss run record, fix-close run record, fix-close unnamed row), and with them
FR-28 and FR-31 to FR-33: the same 3 fail with the old scripts put back, so they predate this change
and were not investigated here.

## 2026-09-16 — AppManager's TF-016

`tf-verify-list.py` read screens from the UIDesign only, so AppManager, which has none, left every UI
row without a screen and the verdict credited REQ-UI-027 with build and acceptance only. When the
UIDesign names no screens, the checklist's `## Page:` / `### Page:` headings are read instead: the
name, the first route that opens as written (no `{id}`), the mockup of the first entry under it. A
row belongs to the heading it sits under whether its anchor is below it or above it (AppManager has
both), and any other `###` heading (`### Cross-page:`) ends the page before it — the first cut
missed both and put REQ-UI-002 on Applications and TechieRag's REQ-UI-009/010 on Token Usage, caught
by reading the output. Case `am_016`, failing against the old script; miss
`MISS-TechieFlow-20260916-01`. Proved on every checklist on this machine: the seven with a UIDesign
print exactly what they printed before; AppManager (20 of 29 UI rows now resolved), TechieRag and
AppStudio gain correct screens. Then on AppManager's admin site, booted on 5041: screens, assets and
parity run from the new list, and the verdict on the same evidence credits REQ-UI-027 with six
checks where the old list gave two. AppManager's ledger was left untouched. Deployed to all 19
projects, every copy matching; reply written to both copies of AppManager's feedback file.

## 2026-09-15, evening — AppManager's TF-015

`tf-mockup-parity.mjs` `lineCount` divided an element's full height by its line height, so a
one-line badge with 4px padding and `line-height: 1` read 18 / 9.756 = 1.85, rounded to 2 rows, and
was reported as wrapping. Vertical padding and borders are now taken off the height first. Case
`am_015` (a padded badge on one line is not reported; text that really wraps in a padded box still
is), failing against the old script; miss `MISS-TechieFlow-20260915-03`. Proved on AppManager's own
admin site, booted on 5041 and signed in as the usage guide's admin, on `/reports/device-adoption`:
the old script FAIL with the two `wrap` findings AppManager filed, the new one PASS with none.
Deployed to all 19 projects, every copy matching.

## 2026-09-15 — TfLens's TF-051 and TF-052

`tf-triage.sh` `demote`, `new` and `note` take `--phase N`, and without it find a row in an earlier
phase's checklist, so a Phase 1 row a Phase 3 verify fails can be demoted. Inside `*fix-issues` the
inline verify took the fix's start, so its run record covered the fix and `tf-fix-close.sh` was
refused; and the close read one ledger, so rows of an earlier scoped verify got `Needs re-verify`.
Now `tf-phase.sh start` keeps the calling command as `outer` in the marker, `tf-verify-emit.sh`
records the verify from its own start, and `tf-fix-close.sh` records the fix around any run it
chained and takes verdicts from the gate records of every verify since the fix started, the ledger
only when it belongs to the fix. One sentence added to `fix-issues.md` step 4. `tests/regression/run.sh`
takes `TF_REGRESSION_UTILS` so a project can run a case against its own deployed copy. Cases
`tf_051` and `tf_052`, both failing against the old scripts; misses `MISS-TechieFlow-20260915-01`
and `-02`. Proved on copies of TfLens's checklists and stream (REQ-NFR-003 demoted in the Phase 1
checklist; MISS-TfLens-20260911-39 closed `Verified` where the old close wrote `Needs re-verify`).
Deployed to all 19 projects, every copy matching. `WorkFlow-Context.md` trimmed back under its cap.

## 2026-09-14, night — TfLens's TF-049 and TF-050

`tf-build.sh --print` (and `test --print`) now prints the resolved command and runs nothing, as
`handoff-phase.md` has said since the reset. `tf-devguide-list.py` skips the sample and test folders
and any `*.spec.*` or `*.test.*` file when reading routes, so a test's screenshot `path:` is not a
page. Cases `tf_049` and `tf_050`; misses `MISS-TechieFlow-20260914-12` and `-13`. Proved on TfLens
(`dotnet build TfLens.slnx`; the two `.png` lines gone, 19 routes kept) and AppManager. Deployed to
all 19 projects. Suite 156 checks.

## 2026-09-14, night — AppManager's TF-014

`tf-mockup-parity` reported `document-scroll` on every page whose document scrolls, including an app
whose document is its only scroller. It is raised only when the shell has a content scroll container
(a box at least half the viewport each way that scrolls inside itself) and the document scrolls too.
Case `am_014`; miss `MISS-TechieFlow-20260914-11`. Proved on AppManager's adoption report, 6600 px,
signed in: no finding. Deployed to all 19 projects. Suite 152 checks.

## 2026-09-14, night — TfLens's TF-048

Browser checks run side by side share one signed-in user, and the acceptance tests change that user's
settings and window: 11 false parity findings on TfLens. The lock `tf-build.sh` takes moved to
`tf-lock.sh`, and `tf-verify-tests.sh`, `tf-verify-screens.sh` and `tf-mockup-parity.sh` take it too;
a script the holder starts shares it. FR-73 says it. Case `tf_048`; miss `MISS-TechieFlow-20260914-10`,
`unsaid`. Deployed to all 19 projects, every copy matching. Suite 150 checks.

## 2026-09-14, evening — AppManager's TF-009 to TF-013

All five found by AppManager's `*build-phase` and its chained verify the same day. Cases `am_009` to
`am_013` in `tests/regression/run.sh`, each failing against the scripts as AppManager had them and
passing now. Misses `MISS-TechieFlow-20260914-05` to `-09`, `weak-check`, closed in the same run.
The reply is in AppManager's own file and copied here byte for byte; `tf-feedback.sh` reads all five
as fixed and waiting for a re-check. **Deployed:** `update-framework.sh` ran in all 19 projects, every
one exit 0, and every copy of the changed files matches this repository byte for byte. The whole
regression suite holds, 147 checks. Every proof below ran on AppManager's own admin site, booted from
its copy on port 5041 and signed in as its usage guide's admin user, old and new script on the same
data; the results are in AppManager's `tests/.artifacts/fix-parity/tf011/`.

- **TF-009, no test users from a guide named `{App}-Usage-Guide.md`** (`tf-verify-list.py`,
  `tf-devguide-list.py`). Only `{App}-UsageGuide.md` was looked for, the heading only at `##`, and
  only the template's numbered table read. Both spellings are tried, the heading may sit at `##` or
  `###`, and a table is read by its header names (user or email, role); the numbered shape reads as
  before, and the devguide list uses the same reader. AppManager's two users are listed; TfLens's
  guide reads exactly as before.
- **TF-010, the first web project in sorted order booted** (`tf-verify-boot.sh`). AppManager's API
  sorts before its admin site and has no screens. Among several web projects the one that serves
  screens is booted — its folder holds `.razor` or `.cshtml` pages, or it references a Razor SDK
  project — one such is taken and the choice printed; several or none stop with the candidates named.
  `start --dry-run` prints the pick without booting. On AppManager, a bare `start` now boots the admin
  site and says why.
- **TF-011, no way past a sign-in the page keeps for itself** (`tf-mockup-parity.mjs`, `tf-assets.sh`,
  new `tf-login.mjs` and `tf-assets-browser.mjs`). Both tools took only `--cookie`; AppManager sets
  none, so every path answered 401 and nothing was graded. The sign-in recipe (TF-033, TF-044) and the
  way a 401 screen is reached (TF-006) moved out of `tf-verify-screens.mjs` into `tf-login.mjs`, which
  all three checks now share; parity and assets take `--login-path`, `--user`, `--password` and
  `--storage-state`. Parity keeps one signed-in tab per width on the app and a separate tab for the
  mockups. Assets opens each path in a signed-in browser, takes the document it drew, and still
  fetches each declared asset itself, so a 404 stays visible. On AppManager: assets from `declared 0`
  on both paths to 11 graded on each, none failing; parity from `app returned HTTP 401` to the screen
  reached at both widths — where it is UNGRADEABLE because AppManager's mockup carries no test ids,
  and reports the page's 6600 px document height, both AppManager's to judge.
- **TF-012, a password field read as the sign-in page** (`tf-login.mjs`, used by
  `tf-verify-screens.mjs`). AppManager's signed-in "Create user" form has one for the new account.
  Signed out now means: on the sign-in address, or a password field with a button beside it that says
  sign in or log in. On AppManager, `/users/create` from UNREACHABLE at both widths to render OK at
  both; a sign-in form drawn at a screen's own address still reads as signed out.
- **TF-013, the whole browser suite in one command** (`tf-verify-tests.sh`). `--shard N/M` and
  `--spec` run parts, each writing its own `playwright-<NofM>.json` and `tests-<NofM>.json`;
  `--merge` combines the parts' rows (FAIL wins, PASS over NOT-TESTED, counts add) and totals into
  one `tests.json`. Shard 1/30 of AppManager's own suite ran through it against the booted site:
  11 of 11 tests passed, one row mapped.
- **A slip of ours, caught by the suite before it shipped.** Moving the sign-in recipe into
  `tf-login.mjs` broke every regression case that copied `tf-verify-screens.mjs` or
  `tf-mockup-parity.mjs` alone into its fixture (22 checks). The cases now copy the module beside
  the script; a project gets the whole `utils/` folder from `update-framework.sh`, so no project was
  affected.

## 2026-09-14, afternoon — TfLens's TF-047

Found by TfLens's `*fix-issues` the same day: with its mockups updated, these were the only findings
left on 13 of its rows. Case `tf_047` in `tests/regression/run.sh`, failing against the script as
TfLens had it and passing now. Miss `MISS-TechieFlow-20260914-04`, `weak-check`, closed in the same
run. The reply is in TfLens's own file and copied here byte for byte; `tf-feedback.sh` reads TF-047
as fixed and waiting for a re-check. **Deployed:** `update-framework.sh` ran in all 19 projects, every
one exit 0, and all 19 copies of `tf-mockup-parity.mjs` match this repository byte for byte. The whole
regression suite holds, 133 checks.

- **TF-047, a treatment one element away, an icon in another child, wrap on other text**
  (`tf-mockup-parity.mjs`). Keys pair by position, and a component library draws the active link's
  fill on the `<a>` inside a `<li>` and the filter's ring on the `InputGroup` around the input, so the
  badge and stroke clauses compared the control with the plain box beside the one carrying the
  treatment. Now the probe keeps each element's neighbours one step away — the parent when it is the
  same row and its other children carry no text, and the only child — and when the sides disagree the
  plain side is read there. The card header a library wraps once more paired the mockup's description
  with the app's toolbar, so the toolbar's icon read as one the mockup lacks while the header held one
  icon on both sides: an `icon` finding is dropped when the parent or grandparent is paired with the
  same number of icons on both sides (up to four), the rule `missing` has followed since TF-027. And
  `wrap` compared row counts of texts that read differently; it is now not applicable unless the
  digit-folded texts match. Proved on TfLens's own app, signed in as its demo user, `/misses`,
  `/effort` and `/prices` at 1280 and 390, old and new script run together on the same data: 15
  findings became 0, all three screens PASS, the comparison counts (242, 248, 222) unchanged, and
  `wrap` on `/misses` graded on 18 pairs instead of 26. A first, cold run of the old script showed six
  extra `missing` findings at 390 on `/misses` that neither TfLens's own run nor the warm run had;
  that clause is untouched.

## 2026-09-14, later — TfLens's TF-046

Found by TfLens's `*verify ui` the same morning. Case `tf_046` in `tests/regression/run.sh`, failing
against the script as TfLens had it and passing now. Miss `MISS-TechieFlow-20260914-03`, `weak-check`,
closed in the same run. The reply is in TfLens's own file and copied here byte for byte;
`tf-feedback.sh` reads TF-046 as fixed and waiting for a re-check, and TF-045 as closed by TfLens.
**Deployed:** `update-framework.sh` ran in all 19 projects, every one exit 0, and all 19 copies of
`tf-mockup-parity.mjs` match this repository byte for byte. The whole regression suite holds, 130 checks.

- **TF-046, one extra icon reported at every element that contains it** (`tf-mockup-parity.mjs`). The
  icon clause asks "is there an icon anywhere inside?", which is true of the element holding the icon
  and of each wrapper and anchor above it. The probe now numbers every icon on the page and records
  which icons each element holds and how deep it sits; an `icon` finding is dropped when all its icons
  are already reported on a deeper element in the same direction. A container with an extra icon of
  its own is still reported, and so is an icon the app lost, once. Proved on TfLens's own app, signed
  in, `/misses`, `/effort` and `/prices` at 1280 and 390, old and new script run together on the same
  data: 42 findings became 28, 26 `icon` findings became 12, the 14 removed were each an element
  containing one kept, and the 16 other findings and the three FAIL verdicts were identical.

## 2026-09-14 — AppManager's TF-007 and TF-008

Both found by AppManager while re-checking TF-005 and TF-003. Cases `am_007` and `am_008` in
`tests/regression/run.sh`, each failing against the scripts as AppManager had them and passing now.
Misses `MISS-TechieFlow-20260914-01` and `-02`, both `weak-check`, fixed in the same run. The replies
are in `docs/AppManager-TechieFlow-Feedback.md` and copied into AppManager's own file, where
`tf-feedback.sh` reads both as fixed and waiting for a re-check. **Deployed:** `update-framework.sh` ran
in all 19 projects, every one exit 0, and all 19 copies of the three changed scripts match this
repository byte for byte. Both re-checks were run in AppManager with its deployed scripts:
`tf-build-list.sh` labels the UI cluster `[builder]`, and `tf-verify-tests.sh --no-browser` with no
`--target` ran the unit tests, PASS, `REQ-NFR-007` mapped.

- **TF-007, no unit test run for a `.slnx`-only solution** (`tf-verify-tests.sh`). `ls *.sln *.slnx`
  fails when either pattern matches nothing, and `tests/*/*.csproj` looked one folder deep. Each
  pattern is tested on its own now, and a test project is found at any depth under `tests/`. With no
  solution, the only test project becomes the target; several are named, never guessed between. On
  AppManager with no `--target`: unit tests PASS, one TRX report, `REQ-NFR-007` PASS, 160 s. Before:
  skipped.
- **TF-008, UI clusters always labelled `trblazeui`** (`tf-build-list.py`). The framework copies
  `.trblazeui/` into every project, so that folder is no evidence. The label now comes from a TrBlazeUI
  package or project reference in a `.csproj` or `.props` file, or, before any project file exists,
  from the Architecture document naming it. A printed line says which and why. AppManager: `[builder]`.
  TfLens and TechieBlog: still `[trblazeui]`. The framework self-check still reads the list (87 rows,
  all accounted for).

## 2026-09-13, later — AppManager's TF-001 to TF-006

AppManager's first feedback file, filed while building it. AppManager numbers its entries from
TF-001, which TfLens's numbers also use, so its cases are `am_001` to `am_006` in
`tests/regression/run.sh`, and `replies_complete` reads them against AppManager's file only. Each
fails against the scripts AppManager has and passes now. Misses `MISS-TechieFlow-20260913-06` to `-11`.

- **TF-001, `--add-missing` blind to a migrated checklist** (`weak-check`). BRD ids were read only
  from a `*BRD:*` line or the status table; a checklist migrated from an older plan names them on the
  requirement line, so all 88 items were appended. The requirement line and the lines under it are
  read now. On a copy of AppManager's files: nothing to add. `</content>` and `</invoke>` in the report
  were the editing tool's text, not the script's.
- **TF-002, an entry cut at its own heading** (`weak-check`). A `### Page:` heading straight under an
  anchor ended the entry before its content. On AppManager's checklist, 106 false findings became 67
  real ones, from 24 UI entries never checked before.
- **TF-003, `Done (pre-existing)` read as open** (`weak-check`). `norm()` drops a bracketed tail, so
  the status arrived as `done`; `tf-build-list.py` and `tf-brd-status.py` both listed only the
  bracketed spelling. AppManager: 32 rows to build became 14; the BRD table's 55 of 87 became 73.
- **TF-004, a Web API never booted** (`weak-check`). `poll_http` accepted only 2xx/3xx at `/`; any HTTP
  answer counts now, `--probe-path` exists, and a NONE says when the log shows the app listening.
  `tf-build.sh` follows `ProjectReference`s and, on a side change, clears the other side's
  `*staticwebassets*.json` as well as `scopedcss`. AppManagerApi: NONE after 151 s before, BOOTED in
  9 s now; AppManagerUI's 461 Windows paths cleared, and AppManagerWeb booted.
- **TF-005, Testing Platform unit tests never mapped** (`weak-check`). When every such project agrees,
  the runner passes `-p:TestingPlatformCommandLineArguments=--report-xunit-trx` (or `--report-trx`)
  and reads the TRX; console lines match in any case. On a copy of AppManager's 286 tests: 0 rows
  mapped before, `REQ-NFR-007` PASS now.
- **TF-006, a 401 page graded unreachable** (`weak-check`). With `--login-path`, a 401 or 403 is judged
  by what the page draws; still signed out, the tool signs in again and opens the screen from inside
  the page, counting it only when the page changed. On AppManagerWeb's Devices screen: UNREACHABLE
  before, render and visual OK now.

---

## 2026-09-13 — TF-042 to TF-045: builders side by side, sign-in, and badges one wrapper deeper

Four from TfLens's build and verify of 2026-09-12, fixed in one `*triage-and-fix` pass under YOLO.
Each has a case in `tests/regression/run.sh` that fails against the scripts TfLens has and passes
now. Misses `MISS-TechieFlow-20260913-01` to `-05`.

- **TF-042, overflow read as clipping** (`weak-check`). The clip clause took `scrollWidth` alone, so a
  sidebar whose rail handle straddles its edge by 8px failed every screen with nothing clipped. An
  element whose overflow is visible is now cut off only where a clipping ancestor ends first. **A slip
  of ours from TF-039 was found on the way** (`-02`, `regression`): `paintedRight()` cut a descendant
  by the measured element itself, so a card that really clips, holding screen-reader text, read as
  holding everything.
- **TF-043, one build output for every builder** (`weak-check`, blocker). TF-034 isolated the state
  files and not the build: every start ran `dotnet run` over the shared `bin/` and `obj/`, and TfLens
  apps served a 0-byte or foreign stylesheet with a 200, or a dll older than its source. `start` now
  publishes Debug into `tests/.artifacts/verify/run-<port>/` through the new `tf-build.sh publish`
  and runs that copy with the project folder as its content root; `tf-build.sh` holds a per-repository
  lock (`tests/.artifacts/build/.lock`) for build, test and publish, taken over when its holder died;
  `stop --port` also finds an orphaned copy by its path. Proved on a real Blazor Server app, where the
  old script let a sibling build change a running app's stylesheet and the new one did not. **Two
  mistakes of the first version were caught on that app before shipping:** the start line left a
  waiting group holding the caller's output, so an agent reading `start` would have waited forever
  (now a case, `tf_043e`), and `dotnet publish` defaults to Release, which is not what `dotnet run`
  runs. The Windows-side run of the copy was not exercised.
- **TF-044, sign-in before the page was interactive** (`weak-check`, blocker). `login()` now types,
  reads both values back, presses, and types again while the page stays on the sign-in address, up to
  four times; fields and buttons are picked by selector order, not page order. On the real app the
  old sign-in failed one run in three and the new one none.
- **TF-045, positional pairing** (`weak-check`). A mockup badge is found in the app by its text under
  the same anchor at any depth, digits folded, and then compared normally; a badge found by neither is
  missing only while the parent is short of badges; the message says "could not be located" unless the
  text is really there; colour buckets go by hue. Extra app icons, live-data wraps and the
  `InputGroup` border are left as findings, and the reply says why.

Suites: regression, verify, bugs, routing, goal, document check, mirror and requirements, run after
the last change. Deployed to all 19 projects: `tf-build.sh`, `tf-verify-boot.sh`,
`tf-verify-screens.mjs`, `tf-mockup-parity.mjs`. Answered in TfLens's feedback file; it reads 0
open, 15 waiting to be re-checked, 30 closed.

---

## 2026-09-12 — TF-037 to TF-041, and what the framework is actually neutral about

Five more from TfLens's build and verify of 2026-09-11, fixed in one pass under YOLO. Each has a case
in `tests/regression/run.sh` that fails against the scripts TfLens has and passes now. Misses
`MISS-TechieFlow-20260912-01` to `-06`.

- **TF-037, a note read as the build's verdict** (`weak-check`). **Both halves were ours, made the day
  before.** The TF-035 fix prints a note when it clears scoped stylesheets, and `tf-verify-tests.sh`
  kept the FIRST line `tf-build.sh` printed: 975 passing TfLens unit tests were recorded as never run
  and 17 rows lost their only test. The same fix counted the lines of a log not yet written, and the
  shell's error about it became that first line. The reader now takes the line starting `PASS`, `FAIL`
  or `NOT-RUN`, and the line count is guarded by the file existing.
- **TF-038, a transparent border read as a drawn one** (`weak-check`). One rule now serves the three
  places that asked about borders: a border counts only with width **and** a colour that is not
  transparent. So `border: 1px solid transparent` is not a ring, not a badge, and never the source of
  an element's colour — which is how a page reset's `border-color` became a borderless icon's colour.
  13 of 15 findings on TfLens `/prices` came from these two.
- **TF-039, a table scrolling inside its card** (`weak-check`). The clip clause's fallback branch cuts
  each descendant by every ancestor that scrolls, the rectangle `tf-verify-screens` has used since
  TF-021.
- **TF-040, a chained run left the outer command unrecordable** (`weak-check`). The emitter compared a
  new record against the newest record only, so `*build-phase`, which chains `*verify` inside itself
  and finishes after it, could never record the 80 minutes it ran first. It now compares windows: a
  record is refused only when its window overlaps a live one's, and touching at a boundary is fine.
  The refusal names the record it collides with, and `tests/regression/run.sh tf_overlap` was updated
  to that wording.
- **TF-041, a document reported missing while on disk** (`weak-check`). The cross-phase rule reads
  `docs/<App>-Phases.md` from disk when it was not named on the command line, discarding findings
  about the document itself; the message now says "no Phases document is on disk". An agent following
  the old line would have written over the real file.

**The owner asked whether these fixes are prose or scripts, and whether they are tool-independent.**
Every one is a change to a script or a hook plus a case, never a paragraph; no task file gained a rule.
On neutrality, the answer has two halves and only one was good. The personas, tasks and shared rules
name no technology — now checked by `tests/mirror/run.sh`, which fails when a task names a language,
database, UI library, browser driver or host (one example naming .NET in `generate-html.md` was
neutralised). The scripts are another matter: `tf-build.sh` is .NET's, and the whole browser layer —
`tf-verify-env.sh`, `tf-verify-tests.sh`, `tf-verify-screens.mjs`, `tf-mockup-parity.mjs` — is
Playwright's, with no stack question behind either. That is a real limit of this version, now recorded
as an open item and as `MISS-TechieFlow-20260912-06` (`unsaid`).

Suites: regression 100 pass, verify 67, bugs 51, routing 42, goal 36, document check 12, mirror 19,
requirements 44 of 44 graded lines. Deployed to all 19 projects: `tf-build.sh`, `tf-verify-tests.sh`,
`tf-doc-check.py`, `tf-emit.sh`, `tf-mockup-parity.mjs` and the `generate-html` task with its mirror.
Answered in TfLens's feedback file, rows TF-037 to TF-041; it reads 0 open, 16 waiting to be
re-checked, 25 closed.

---

## 2026-09-11, night — TF-030 to TF-036: seven problems TfLens met in one build and verify

The owner pasted TF-030 and, mid-way, said YOLO. TfLens filed TF-031 to TF-036 while the first was
being fixed, so all seven were fixed in the same pass. Each one has a case in `tests/regression/run.sh`.
Every case was run against the scripts as TfLens had them (byte-identical in all 19 projects) and
failed, and it passes now. Misses `MISS-TechieFlow-20260911-12` to `-18`.

- **TF-030, a screen named only inside a requirement** (`weak-check`). TfLens's BRD-200 added "a
  **Price providers** screen" with no screens-table row, UI design entry or mockup, and the page was
  built and verified with no design. `*amend-docs` step 4 already said a new screen gets a row, but
  nothing checked it. `tf-doc-check.py` now reads every screen a requirement names, in the template's
  `*Screen:*` field or as `**<name>** screen`, and fails when no phase's Screens and flow table has it.
  The Stop hook (`guard-status-html.sh`, check 2c) refuses to end a turn that wrote a BRD or UI design
  while a screen lacks its row, its UI design entry or its mockup link. Measured before building it:
  those findings number zero across all 15 apps today. A broken mockup link was left out of the hook,
  because three projects carry placeholder links (`{screen}.html`) that would wedge an unrelated
  amendment. Making the checklist's "UI row without a mockup link" blocking was measured and dropped:
  412 old rows in ten projects. On TfLens's three BRDs with the Price providers row removed, the old
  check is silent and the new one names BRD-200. On every project's real documents, old and new agree
  finding for finding.
- **TF-031, `--base` never reached the browser tests** (`weak-check`). The config `tf-verify-env.sh`
  writes reads `BASE_URL`, and an existing config is repaired to read it first. `tf-verify-tests.sh
  --base` refuses to run the browser tests when nothing reads it, rather than testing whatever is on
  the default port.
- **TF-032, a sidebar the mockup hides on a phone** (`weak-check`). `tf-verify-screens` draws each
  mockup at each width. A control it shows at one width and hides at another is not owed where hidden.
  One it hides at every width (a closed dialog) is still owed. Proved on TfLens's real `misses.html` and
  `effort.html`: the sidebar is owed at 1280px, not at 390px.
- **TF-033, sign-in pressed the email field** (`weak-check`). The submit button first; never a text
  field.
- **TF-034, parallel builders stopped each other's apps** (`unsaid`). `tf-verify-boot.sh` writes
  `boot-<port>.json` and `app-<port>.log` per app, keeps `boot.json` as the latest start for the
  verdict, stops one app with `stop --port`, refuses a bare `stop` while two run, and stops a timed-out
  Windows-side start by its port.
- **TF-035, a locked file sent the build to the Windows side** (`weak-check`). `tf-build.sh` treats
  MSB3021/MSB3027 and "in use"/"access denied" as a lock: it waits, tries again, then says NOT-RUN. It
  never falls to another rung. On WSL a build that changes side clears `obj/**/scopedcss` first, with the
  side recorded in `obj/.tf-build-side`. The full suite caught a flaw in the first version: two builds
  in one second shared a log, and one read the other's lock. Each attempt now reads only its own lines,
  and the log name carries the process id.
- **TF-036, wrapped sentences read as overlapping** (`weak-check`). An inline element is compared by
  its line fragments. A real overlap between two wrapped inline elements is still reported.

Also fixed: five browser cases in the regression suite recorded a subshell's process id instead of
the server's, so every run left a web server behind; 22 were running, all from test folders, and were
stopped. The three browser cases that were skipped all day ran with Playwright borrowed from TfLens.
The whole suite: 91 pass, none fail, none skipped. The verify self-test: 67 pass, none fail; bugs 51 pass. Deployed to all 19 projects: `tf-doc-check.py`,
`guard-status-html.sh`, `tf-verify-env.sh`, `tf-verify-tests.sh`, `tf-verify-screens.mjs`,
`tf-verify-boot.sh`, `tf-build.sh`. Every copy was byte-identical to the old version beforehand, and all
20 are now the same. Answered in TfLens's feedback file, rows TF-030 to TF-036.

---

## 2026-09-11, evening, later — TF-029: a miss logged inside another command took that command's time

TfLens's analyst logged misses with `tf-log-miss.sh --fixed` at step 10 of `*amend-docs`. The logger
took its run record's start from the command marker, whatever command had written it. So the first
call wrote a `log-miss` run over the amendment's whole window and tokens (13:17:38 to 13:36:49). The
later calls' run records were refused for overlap, and then the amendment's own record was refused too.
TfLens voided the log-miss record and wrote the amendment's. The overlap rule (FR-72) shipped on
2026-09-10, and nobody checked it against the scripts that write their own run record in the middle of
another command. The same lines also read a marker of any age, where every other reader ignores one
older than 24 hours. `MISS-TechieFlow-20260911-11`, sorted `weak-check`.

- **Fix.** When the marker names any command but `log-miss`, the logger writes no run record, and its
  report says so: "Run record : none written — the running *<command>'s own record covers this time".
  A marker older than 24 hours is ignored. The miss and miss-fix records are unchanged.
- **Case.** `tests/regression/run.sh tf_029`: two misses logged under an `amend-docs` marker, then the
  amendment's record; and a `*log-miss` run under a three-day-old marker. Run against the old logger
  (byte-identical to the copy in all 19 projects), three of the four checks failed: a log-miss run over
  the window, the amendment's record refused, and a run recorded as starting three days earlier. All
  four pass now. The whole suite: 68 pass, none fail, 3 browser cases skipped.
- **Proof in a real repository.** This entry's own miss was logged inside a `framework-reset` marker
  in this repository. The logger wrote the miss and its fix, and no run record. A proof on a copy of
  TfLens's metrics files was refused by `guard-metrics.sh`, which blocks copying onto any
  `docs/metrics` path, a scratch copy included. It was not worked around.
- **Deployed** to all 19 projects; all 20 copies are identical, and TfLens's self-check passes.
- **Answered** with a TF-029 row in the 2026-09-11 Resolution status table of TfLens's feedback file,
  which now reads 0 open, 8 fixed upstream, 21 closed. Both copies are identical.
- **Also found.** The TF-028 edit to `WorkFlow-Context.md` had taken it to 3,024 words, over its 3,000
  cap, and the mirror self-test was not re-run after that edit. The item was shortened; 2,964 words.

---

## 2026-09-11, evening — TF-028: the feedback reader missed a closing line under a bare heading

TfLens closed eight re-checked entries and found that TF-013 still read "fixed" after `--close`
printed "TF-013 closed". Its heading was a bare `## TF-013`. The heading pattern in
`tf_feedback.py`, written this morning, used `\s` where it meant a space, and `\s` also matches a line
break, so a heading with no title took the next line with text as its title. After the close, that line
was the closing line itself, and the reader never saw it. This morning's session ran the reader on
TfLens's real file, and its listing showed TF-013's title as `**Severity:** major`. Nobody read it, and
the owner had to carry one more problem between the two repositories. `MISS-TechieFlow-20260911-10`,
sorted `weak-check`.

- **Fix.** Both heading patterns in `tf_feedback.py` now use `[ \t]`, so a heading is one line.
- **Case.** `tests/regression/run.sh tf_028`: a bare heading has no title, and a closing line under it
  counts. Both halves failed against the old reader and pass now. The whole suite: 64 pass, none fail,
  3 skipped (the browser cases; Playwright is not installed on this machine).
- **Proof on real files.** The old and new readers were run on all 24 feedback files in the 20
  repositories that carry the script. They agree on every entry except TF-013's title in the framework's
  stale copy of TfLens's file.
- **Deployed.** The fixed `tf_feedback.py` was copied into all 19 project repositories. All 19 copies
  were byte-identical to the old reader beforehand, and all 20 copies are now the same. TfLens's
  self-check passes with no findings.
- **Answered.** A TF-028 row in the 2026-09-11 Resolution status table of TfLens's feedback file, with
  a one-line re-check. The Summary now reads 0 open, 8 fixed upstream, 20 closed. TfLens's file was the
  complete one (it holds TfLens's eight closings), so it was copied over the framework's stale copy
  in `docs/`. The two are identical, and the owner has nothing to copy across.
- **Not proved in OpenCode.** No OpenCode run could finish here. Its default provider was unreachable,
  the account refused the OpenAI models, and the `opencode-go` models ran past four minutes without
  answering. The reader is plain Python with nothing specific to a harness, and it was run directly in
  TfLens.

---

## 2026-09-11, later — why TfLens called fixed problems open, and every entry answered

The owner asked whose mistake it was that TfLens reported TF-019 and TF-022 as open when the owner had
copied in the reply and updated the framework, and TfLens's agent had run the self-check first.
**Mostly the framework's**, found by reading what TfLens's agent read:

1. `tf-status-facts.py` wrote TfLens's PROJECT-STATUS line "TechieFlow: 62 open of 62". It counted
   every `###` heading in a feedback file as an entry and knew one closing format no file used, so it
   could never report anything fixed — every project's line read "N open of N" (TrBlazeUI "2 open of
   2" over 28 entries). `MISS-TechieFlow-20260911-04`, sorted `weak-check`.
2. `tf-selfcheck.sh` never read the feedback file, and `tf-phase.sh start` showed the agent only
   "self-check clean".
3. The reply of 2026-09-09 fixed TF-013 to TF-020 and answered only TF-018 onward, so TF-013 to TF-017
   read open in TfLens for two days. `MISS-TechieFlow-20260911-05`, sorted `unsaid`.

TfLens's agent then repeated the status line instead of reading the reply at the top of its own file —
real, and secondary.

**One reader**, `.tfcore/utils/tf_feedback.py` (CLI `tf-feedback.sh`): open, fixed upstream and not
yet re-checked, closed; it reads replies in the three shapes in use (a Resolution status table, the
TrBlazeUI team's quoted "✅ RESOLVED" block with "everything else is now fixed", ✅ closing lines) and
runs clean on all 26 feedback files across both workspaces. The status facts, the self-check, the
closing-message check and the document check all use it. The self-check lists every fix waiting to be
re-checked and `tf-phase.sh start` passes that list to the agent. `tf-feedback.sh --close <ID>
"<evidence>"` closes an entry (refused without evidence). The feedback rule in `tf-doc-check` refuses a
Summary whose counts disagree with the entries. `tests/regression` gains `feedback_state` (fails
against the script TfLens had: "3 open of 3" and "0 open of 0" on its fixture) and `replies_complete`,
which fails while a problem the suite holds a case for reads open in a `docs/*-TechieFlow-Feedback.md`
copy here. Maintenance contract 5b. FR-75.

**TF-025** — `tf-split-brd --add-missing` now counts every `BRD-N` on a status row or `*BRD:*` line as
tracked; on TfLens's row shape the old script appended 4 rows for 1 new item. **TF-026** —
`tf-verify-screens` reads `data-testid` only on elements, not in `<style>`, `<script>` or comments.
**TF-027** — the colour findings were not caused by the wrapper, as filed: TrBlazeUI writes colours as
`oklch()`, and the tool parsed those numbers as r/g/b, so every library-coloured tile read neutral;
the browser now converts the colour through a one-pixel canvas. An icon is "missing" only when the
paired parent carries fewer icons than the mockup's, never more reports than icons short. Cases
`tf_025`, `tf_026`, `tf_027`, the last two run in a real Chromium (TfLens's Playwright), each failing
against the old script. `MISS-TechieFlow-20260911-06` to `-08`.

**Phase UIDesign** (owner: "yes do that") — `app-phase-uidesign-tmpl.md`, screens plus "Where the rest
lives"; the `phase-pointer` rule now requires the link to the phase-1 document of the same kind. TfLens's
phase UIDesigns lose their 10 phase-1 findings. Day-1, `mockups.md`, the UIDesign template's notes,
Schemas §3.3, FR-73 and case `tf_024d`.

**Found while deploying** — `update-framework.sh` and both scaffolds tested "block already present?"
with `tr -d '\r' < .gitignore | grep -qE …` under `pipefail`; once grep stops early on a large file on
the Windows drive, the pipeline reports failure and the block is appended again. TechieBlog's
`.gitignore` holds it 50 times, TfLens's 30, a private project's 10. Reproduced on a copy of TechieBlog's file on
`/mnt/c` (old: 50 → 53 in three runs; fixed: 50, 50, 50). Existing duplicates are left for the owner.
`MISS-TechieFlow-20260911-09`, FR-76, case `gitignore_once`.

**TfLens's feedback file** was rebuilt here from TfLens's current copy (keeping TF-025 to TF-027 and
everything else TfLens wrote), with a new Summary and one Resolution status block answering all fifteen
fixed entries, and copied over TfLens's copy at the owner's request. Deployed to TfLens, then to the other 18 repositories at the owner's request:
all 18 updated with exit 0, no `.gitignore` gained a block (TechieBlog stayed at 50), and every one of the 19
passes its own `tf-selfcheck` with no findings.

## 2026-09-11 — TfLens's four entries, and a hand-off the owner could not use

The owner passed on TfLens's request to fix TF-019, TF-022, TF-023 and TF-024, with TF-022 first, and
asked whether the three mistakes in TfLens's hand-off could be stopped by a script rather than a
promise.

**TF-022 and TF-019 were already fixed**, on 2026-09-09, and TfLens's `.tfcore/` carried both fixes
byte for byte. Re-run on TfLens's own test results of 2026-09-09, the current parser grades REQ-UI-039
PASS (6 passed, 2 skipped) and REQ-UI-034 PASS (4 passed, 1 skipped). The FAILs in its checklist came
from the verify run made before the fix was deployed, and TfLens's verify at 09:24 today graded both
rows Verified. TfLens's hand-off called both open without reading the reply in its own feedback file,
which is the fourth mistake the new check below catches.

**TF-023.** `docs/Decision-TfLens-Duration-Parity-2026-09-09.md` said, in its table and in its
pasteable prompt, to add the four new duration counts to the per-phase key list as well as the
top-level one. `tf-metrics.sh` publishes them once, at the top of the phases block (line 947); each
phase's own block has exactly five keys (line 830). Both places now name the top-level list only.
`MISS-TechieFlow-20260911-02`, sorted `ignored`: the maintainer wrote it without reading the emitter.

**TF-024.** A phase BRD was graded against the whole-project BRD template, which asked for Scope,
Users and roles, Non-functional requirements, Context diagram, Constraints and Risks — the six
sections a later phase must not repeat — and called its pointer back to phase 1 a stranger. Day-1
itself told agents to write every phase from that template. New `app-phase-brd-tmpl.md` (Summary,
Screens and flow, Requirements, optional Non-functional, Development status, Where the rest lives);
`tf-doc-check.py` picks it for `{App}-P<n>-BRD.md` and gains the rule `phase-pointer` (the last
section must link to the phase-1 BRD). Day-1 greenfield and brownfield, the BRD template's notes and
Schemas §3.1 say so. The doc-check fixture's phase-2 BRD was rewritten in the new shape and its broken
twin now repeats Scope and points nowhere. On TfLens the two phase BRDs go from 20 findings to 6; the 6
are real (a Feature catalog section the reset removed, and section order). The TfLens "87" counted
template-shape findings across all its documents; the phase UIDesign files have the same kind of
problem (10 findings) and were not changed. `MISS-TechieFlow-20260911-01`, sorted `unsaid`. FR-73.

**The hand-off check.** TfLens's closing message was written in jargon, named two upstream problems
without saying what they touch, and said verify was pending with no line to paste; the rewrite still
called TF-019 and TF-022 open. All of it passed the Stop hook, which checked the status file and never
what the owner reads, and `tf-doc-check.sh` skipped the hand-off document as "not a TechieFlow
document name". New `.tfcore/utils/tf-owner-text.py` (+ `.sh`) and `.tfcore/standards/owner-words.txt`.
It checks five things: listed words and script-internal names, open upstream problems (a table row
saying what they affect and whether they block or break anything, plus the fixing prompt in a code
block), problems recorded as fixed upstream or closed that are described as open, commands still to
run with no line to paste, and a closing message with no next prompt. `guard-status-html.sh` check 5
runs it only on the turn that wrote PROJECT-STATUS — the turn that closed a command — on the closing
message and on every free-form `docs/*.md` that message names and this turn wrote. Claude Code hands
the Stop hook `last_assistant_message` (version 2.1.268, probed); the OpenCode plugin now fetches the
session's messages at idle and passes the same two fields.
Calibrated on TfLens's real texts: the first closing message fails four lines and the rewritten
document five, all real (one listed word, and the four entries described as open once this session's
reply recorded them fixed); the good fixture message fails none, and an ordinary later turn is left
alone. A word in quotation marks is exempt, because quoting a word to name it is not using it — found
when this maintainer's own closing message was run through the check. Proved in a real
session in each harness: Claude Code refused the stop and the model rewrote the message with the next
prompt in a code block; OpenCode sent the same five findings into the session, and the model answered
them correctly when it got a turn. **Limit:** an unattended `opencode run` exits at its first idle,
before the model can answer the nudge — the same limit the existing status nudge has.
`_owner-language.md` gains one line pointing at it. `MISS-TechieFlow-20260911-03`, sorted
`weak-check`. FR-74.

**Tests.** `tests/regression/run.sh` gains `tf_024` and `owner_handoff`; each fails against the
framework as TfLens has it and passes now. The duplicate baseline gains four deliberate copies (the
phase template's placeholder rows and day-1's parallel sentence): 26 → 30. All suites pass: mirror 18,
doc-check, regression, bugs 51, verify 67, goal 36, routing 42, installer 31 (on a Linux copy), and the
framework's own checklist grades 40 of its 74 lines, all passing.

**Not deployed.** Nothing was pushed to any project: TfLens had a session working in it during this one.
TfLens's feedback file carries the reply (Resolution status 2026-09-11). TF-025 to TF-027, filed there
the same morning, were not in the request and are untouched.

## 2026-09-10 — a tier gets a second choice, and a cost gets a meaning

Two questions from the owner, both about routing, both answered by things that did not exist.

**1. "What if the model's limit has been reached?"** Routing named one model per tier and had exactly
one answer: sleep until the reset. `MISS-TechieFlow-20260910-01`, sorted `unsaid`.

`routing.yaml` gains `fallbacks:` — an ordered list of models per tier per harness, comma-separated
on one line, the same flat shape as `tiers:`. A new script, `.tfcore/utils/tf-model-pick.sh`, owns
the question *"which model should this tier run on right now"*: it walks the chain and returns the
first model that is not on **cooldown**. A cooldown is written when a usage limit is hit and expires
by itself at the reset time the limit message stated. It lives at
`.tfcore/.session/model-cooldown.json`, **in the project**, and `cooldown_file:` in `routing.yaml`
moves it.

That location was the owner's correction to the first cut, which had put it in a per-machine
`~/.techieflow/` on the reasoning that a usage limit belongs to an account. The reasoning was true
and the conclusion was wrong: TechieFlow is installed per project through npm/npx and never at
machine level, and a setting the owner cannot change for one project alone is not configurable at
all. The account-wide behaviour is still available — point several projects at one `cooldown_file:`
— and the cost of the default is one wasted cycle per project, each discovering the same limit.

`tf-goal.sh` uses it at both places a run used to stop: the parsed usage limit, and the silent
OpenCode cycle whose provider refusal only its own log records (the 2026-09-06 incident that exits
5). Both now park the model, re-bind, and start the next cycle on the next model instead. Only an
exhausted chain sleeps, or exits 5. `tf-routing-bind.sh` asks the same question when it writes the
harness bindings, which is what stops the sub-agents failing behind a main agent that already moved
— the row that was in the guide's "when something is wrong" table with no fix behind it.

Three things are deliberately *not* claimed. Nothing switches a running turn's model; the choice is
made at launch, as routing always was. On Claude Code the 5-hour and weekly limits belong to the
account rather than the model, so a Claude-to-Claude fallback usually hits the same wall — the
supervisor discovers that honestly, parks that model too, and after one wasted cycle behaves exactly
as it did before. And `--no-fallback`, or a project that has not been refreshed yet, keeps the old
behaviour entirely.

**2. "How does a cost number differ by provider?"** It differed far more than the schema admitted.
`MISS-TechieFlow-20260910-02`, sorted `unsaid`. Read directly off this machine: `openai` is signed in
with **OAuth**, so OpenCode records `cost 0` for 1,614 messages on `gpt-5.6-sol` — true of the
marginal cost, false of the money, and indistinguishable from free. `opencode-go` is an API key and
records real dollars. `lmstudio` runs locally and has no bill. Claude Code is `null` throughout. One
column, four meanings.

Run and gate records now carry **`billing_mode`** (`subscription` | `metered` | `local` | `mixed` |
`unknown`), **`cost_source`**, and **`fallback_from`** — the last naming the tier model when a run
started while it was out of quota, so `routed:false` by choice reads differently from `routed:false`
by drift. All three are injected by `tf-emit.sh` and refused from a caller, like every other derived
field. The mode is resolved from OpenCode's own `auth.json` and model catalog, with a per-provider
override available in `routing.yaml` `billing:`; Claude Code is declared, because nothing in a
transcript says which plan paid for it. SCHEMA.md §2.5b.

**Where pricing belongs: not here.** The owner's second and third corrections, in one. Recording
*how* a run was paid for still left a subscription run — nearly everything the framework does —
with no money figure at all, so the first attempt computed one into every record. Wrong layer: the
framework's job is to record what it measured, and turning tokens into money is the reporting
tool's job, TfLens's as much as this one's. The stored `cost_list_usd` field was removed and the
same calculation now happens in `tf-metrics.sh` at report time, from the tokens already on the
stream, via one shared rate lookup (`tf-model-pick.sh rate`, models.dev catalog, overridable per
project with `.tfcore/rate-card.json`).

That is SCHEMA.md §8's existing rule — *derived metrics are computed, never stored* — applied to
money, and it pays immediately: **every run ever recorded is priced retroactively**, because the
tokens were always there. This repository's own history came out at $1,235 over 52 runs, $31.67 per
Verified requirement, from records written weeks before any of this existed. Under the stored-field
design exactly one record would have had a price. Correct a rate card and the whole history
re-prices, with no record ever having been wrong.

**And OpenCode Go is not a metered API key.** The owner pointed at <https://opencode.ai/docs/go>,
which settles two things. First, the Go plan reports token usage in full — the premise that a rate
card was needed to fill a gap there was wrong; `opencode-go/mimo-v2.5` alone had 405,640 output
tokens on this machine, alongside its cost. Second, Go is **$10/month with a $15–$60 monthly
allowance per model** and 5-hour / weekly / monthly thresholds, so the dollars it reports are
**allowance consumed, not an invoice** — and they are precisely the numbers that produce the limit
the fallback chain exists for. `billing_mode` gained a fifth value, `plan`, detected from the
provider name because an API key alone cannot tell a plan from a per-token bill, and the report
lists plan allowance **per model**, which is the level the limit actually applies at.

`tf-metrics.sh` now prints three money lines and never merges them: list price (computed here),
plan allowance used per model, and money billed over metered runs only — each saying what it
excluded, plus a separate line for a mixed window whose real dollars cannot be separated from the
part a subscription had already covered. Per-model figures are attributed only where the window ran
a single model: splitting one window's dollars by token share is arithmetic, not measurement.

**Rework cost per miss** gains a list-price figure — the first money-shaped number that has ever
worked on a Claude Code repair — and loses a wrong one: it had been averaging an OpenCode
subscription's measured `0.0` in as a *free* repair, which is the TF-005 defect of 2026-08-31
exactly, one column over.

**The fallback chains are filled in** from the Go model list the owner supplied: each tier drops
first to a different model on the same plan (the allowance is per model, so a sibling is usually
still there), then to a different provider (for when the whole plan is out). The guide gained a
step-by-step setup section (§2b), which the owner asked for.

**A third defect, found by running the new test.** `tf-metrics.sh --phases` crashed with
`UnboundLocalError` on any phase that touched no REQ and wrote no file, because `by_mode` was
assigned inside a branch and read outside it. That is every `metrics-report` and every render.
`MISS-TechieFlow-20260910-03`, sorted `weak-check`.

**And then the emitter was taught to refuse it.** Voiding a wrong record is a repair, and a
repair with nothing in front of it is a rule that has to be remembered — which is exactly how it
failed. `tf-emit.sh` now REFUSES a live `run` record whose `started` precedes the latest `ended`
of that app's live runs: the message names the record it collides with and the timestamp to use
instead, and nothing is appended. Voided and backfilled records are excluded from the comparison,
so the void-then-re-emit repair path still works — that is a case in the suite, not a hope.

Two traps found while building it, both by running it. A record with no `ended` used to fall back
to `ts`, which is the WRITE time, so every historical record emitted today would have collided
with the record written a second ago. And a self-contradicting record has its `ended` replaced by
the write time and marked with a null `duration_s`; that placeholder is not a measurement, so it
must not become a boundary or it blocks every later record for that app. Both are now excluded by
name, and the existing `tf_015` case is what caught the second one.

The one real overlap — two machines appending to one `merge=union` stream — is declared with
`--allow-overlap`. Deliberately a flag and not a fallback: the mistake it guards is easy to make
and impossible to see afterwards. FR-72, SCHEMA §2.7b, `tests/regression/run.sh tf_overlap`
(8 checks). `MISS-TechieFlow-20260910-04` is closed by a `miss-fix` record.

Fixing it also exposed a fixture that described an impossible timeline: `tests/routing/run.sh`
emitted four runs over one shared window. Four consecutive windows now, which is what a real
session looks like.

**The readable documents that had gone stale were corrected too.** The README said "no rate card
is ever applied" and How-It-Works said "the report never converts" — both true when written and
both untrue once the report started pricing runs; each now states the split between what a
provider billed, what a plan's allowance covered, and what a flat fee had already paid for. The
README's routing section gained the fallback chain and the two commands that show it.
`Adapter-Design.md` §5 is the 2026-08-19 design and is left as traceability, with a note at the
top naming the three things `routing.yaml` has gained since and pointing at the maintained guide.

**Deployed and proved in place.** `update-framework.sh` ran in all 19 repositories on this
machine; every one took the new scripts and had `fallbacks:` and `billing:` added to its own
`routing.yaml` without a existing line being touched. Three have routing enabled and regenerated 22 bindings each; the other sixteen keep their own `enabled:
false`. `tf-selfcheck` is clean in the ones spot-checked, and `tf-model-pick.sh chain` answers with
a real four-deep chain in each.

**And this session's own telemetry had to be corrected.** Two of its four run records were written
with start times the maintainer TYPED rather than measured, so each overlapped the record before
it — 42 minutes on one, nearly three hours on the other. That is `MISS-TechieFlow-20260909-06`
happening again, after the mechanism to correct it had been built, so it is sorted `ignored`:
`MISS-TechieFlow-20260910-04`. Both records were voided by name and re-emitted with a start derived
from two measured facts (the previous record's `ended`). Three voids now stand on this repository's
stream, each with its reason, and the report prints all three.

**Proved by running it.** New `tests/routing/run.sh`, 42 checks: the chain in order, a Claude alias
and a full model id treated as one model, an expired cooldown ignored, an exhausted chain saying so
instead of guessing, both harnesses' bindings moving, and the cooldown file defaulting into
`.tfcore` and moving when `routing.yaml` says so. On cost: an API key reads `metered`, OAuth reads
`subscription`, a monthly plan reads `plan`, a credential-less provider reads `unknown` rather than
being assumed billable; **no priced field is written to any record**; a caller's self-reported cost
is discarded; the report's price is checked as arithmetic, not as presence — the expected dollars
are computed inside the test from the rate card and the token counts and compared exactly — a
project rate card beats the catalog, an unpriceable model yields nothing rather than a zero, and
plan dollars are reported as allowance used per model while the money figure counts only the
metered run. `tests/goal/run.sh` gains three end-to-end cases and now runs 36. FR-70
and FR-71 added to the requirements, and `tests/requirements/run.sh` knows the new artefact. Guide
sections 9 and 10, Telemetry-Explained §5a, How-It-Works §2 (the owner's go-ahead, same day: the
routing cell had said "Currently disabled" since 2026-09-05).

---

## 2026-09-09 (second sitting) — the two the verifier got wrong

TfLens's decision request came back with five tooling entries, `TF-018` to `TF-022`. Three were
already fixed in the sitting below and were re-proved rather than re-fixed: `TF-018`, `TF-019` and
`TF-020` each hold under `tests/regression/run.sh` as it stands. The two that were new are both in
the **verifier**, and both have the same shape — a check that reported a defect where there was
none, which is the failure that teaches a reader to stop reading the report.

| | Fix |
|---|---|
| **TF-022** | `tf-verify-tests.sh` computed `ok = status in ("passed", "expected")`, so a **skipped** browser test took the same path as a failed assertion. `test.skip(!SEEDED, "needs the seeded dataset")` says the state does not exist in the data yet: it is not a pass and it is not a defect. TfLens carried `FAIL` on `REQ-UI-039` and `REQ-UI-034` where nothing was wrong, and under `build-phase` step 7 a `FAIL` re-enters FIX mode for up to five cycles against a clause no code can satisfy. `add()` has a third outcome now; a row whose clauses were **all** skipped is `NOT-TESTED`, which `tf-verify-verdict.py` reads as not measured — no gate record, no `Verified`. The unit path records a skipped test the same way instead of dropping the line, so the row shows its evidence rather than looking untested. `MISS-TechieFlow-20260909-05`. |
| **TF-021** | `tf-verify-screens.mjs` compared the box an element is **laid out** in, not the box it **paints** in. A table row 1166.9px wide inside a container reporting `clientWidth 492` reached x=1480 while its pixels stopped at x=805, so the card beginning at x=846 — inside the clipped-away region — was reported as overlapped. Every box is now intersected with the clip rectangle of each ancestor whose overflow is not `visible`, and overlap and off-screen are judged on that; zero-size still uses the element's own box, because a control scrolled out of view is not a collapsed one. The second half of the entry was the same tool measuring a Blazor Server screen **before its circuit painted** and reporting every anchored control missing while its own screenshot showed them: `--render-wait` (5000 ms) waits for the first render, and grades what is there when nothing appears. `MISS-TechieFlow-20260909-04`. |

**Both were proved the way the suite requires**: the fixtures were rebuilt from the measurements in
TfLens's own entries — a 492/1167 scroller with a card at x=846, a screen that paints at 2.5 s, a
playwright report carrying one passed and two skipped clauses — and each case was run against the
script as TfLens found it **before** the fix. `tf_021a` and `tf_022` fail there and pass here; a case
that passes both ways proves nothing and is not kept. Three assertions were added specifically so
the fixes cannot buy their quiet by going blind: a genuinely overlapping screen, a control that is
genuinely absent, and a real assertion failure all still fail.

`tf_021` needs a browser, so it runs where playwright resolves — a project has it at its root, and
`TF_PLAYWRIGHT_DIR` names one otherwise. Where it does not resolve the case prints `skip` and says
why: a case that could not run must never read as a case that passed.

**A numbering correction.** The guard-metrics defect found here last sitting had been filed in the
suite as `tf_021`, which collided with TfLens's screens entry. `TF-` numbers belong to the reporting
project's feedback file; ours is renamed `guard_reads`.

**One record on this repository's own `runs.jsonl` was wrong, and it was this session's — so the
framework grew the one thing it had no way to do.** The maintenance run record was hand-assembled
with a **guessed** `started` of `11:40:00`, where the session actually began at `16:31:54`: 18,674
seconds stored against a real nineteen minutes. Its own timestamps agreed with each other, so no
check could catch it, and the stream is append-only, so it could be neither edited nor deleted.
`MISS-TechieFlow-20260909-06`, sorted `ignored` — the rule that telemetry is emitted by script and
never assembled by hand was written and not followed.

**`kind: "run-void"` is the answer, and it is the §5.5.7 answer one stream over** (SCHEMA **§2.7**,
**FR-69**). A void names a run by the pair every run carries — `cmd` + `started` — and says why it is
wrong. Both records stay exactly where they are; every figure skips the named one; the count and the
reasons are printed beside the figures, because a smaller total offered without its exclusions is
just a different wrong number. `bash .tfcore/utils/tf-emit.sh --void-run <cmd> <started> "<reason>"`
refuses a void that names no run and a second void on the same run, and a void whose run never
arrived is reported as an orphan rather than silently dropped. There is deliberately **no corrected
figure**: a duration nobody measured cannot be recovered by asserting one, so the run leaves rather
than improves. The record above is now voided, and this repository's effort figures no longer carry
its five phantom hours.

**Two more found by the owner's questions about the two fixes above**, which is the argument for
explaining a change in plain words rather than summarising it.

*"When does the work get built, if the builder and the verifier both skip it?"* — Nothing skips it, and
the lifecycle is now pinned by a case: a `NOT-TESTED` row keeps its status and its percentage, is
never `Verified`, is not terminal, and so appears in the build list on every pass. But the status
document told the owner to run the verifier again, forever, for a row whose tests decline to run —
a loop that looks like progress. `tf-status-facts` now separates *built, waiting for a verify* from
*could not be measured here*, and for the second says what it actually needs: create the data,
change the acceptance line, or mark the row N/A. Only the owner can choose.

**And under that sat a real defect: every project's status document said it had never been
verified.** `tf-status-facts` read only the LAST LINE of `docs/.last-verify.json` — a reader written
for an append-per-line ledger no version of the verifier has ever produced. The verifier writes one
pretty-printed object, so the reader parsed the closing brace, threw, and fell back to `not-run`.
TfLens, with 69 of 73 rows Verified and an 86-line ledger, reported `last_verified_build: not-run`
and `last_verified_date: never`. Fixed, pinned by `tf_ledger`, and logged as
`MISS-TechieFlow-20260909-07` (`weak-check`: nothing exercised the reader against the writer's own
output).

*"Have you hardcoded a technology again?"* — One line, and it is gone. The render wait had a
Blazor-specific selector in it; it was also redundant, because the generic condition (a control the
mockup anchors appeared, or the document has text or a form control) already covers a painted error
banner. **The pre-existing hardcoding in the same file was generalised while the question was open**:
`#blazor-error-ui` was the only error banner the render check could see, so the check silently did
nothing on every other stack. It is now a LIST — `--error-selector` (repeatable), defaulting to that
id plus a neutral `[data-error-ui]` any project can put on its own banner — proved on three fixtures,
one per shape. The `--cdp` help no longer names a UI stack either. What remains stack-aware in the
verifier is detection, not assumption: `.sln`/`.csproj` discovery and the unit-test console
vocabulary in `tf-verify-tests.sh`, which is the same sanctioned pattern as
`tf-gitignore-audit.sh` reading the stack from the tree.

The regression suite now runs 43 assertions across thirteen defects and the self-check round trip. No task file, template, hook or
delivery script changed, so mirror parity and the two delivery routes are untouched.

## 2026-09-09 — the unhappy path

TfLens's framework-feedback file arrived carrying eight open entries, and the owner asked the
right question about them: the reset had run its scripts on real projects — TechieBlog, Xpenser,
MyDiary — so how did eight script defects still reach a consumer?

**The answer is that the reset proved the happy path.** The fixtures were freshly generated and
the real projects were finished, and every one of these eight defects needs a project that is
mid-flight and slightly broken: a checklist with a row that can never clear, a BRD that has been
amended once, a database that is down, a repo with IDE state in it, a metrics file with the
framework's own verdicts mixed into an application's. Testing on a completed app proves the app
is done; it does not prove the tool. Three of the eight scripts — `tf-build-list`,
`tf-gitignore-audit` and the metrics rollup — were invoked by **no test runner at all**.

**`tests/regression/` is the answer to that, and is the point of this entry.** One case per defect
a real project found, each built from the reporting project's own input, each required to fail
against the script as TfLens found it. 22 assertions. `MISS-TechieFlow-20260909-01`.

**The eight, all fixed and all proved by a case that failed first:**

| | Fix |
|---|---|
| **TF-013** | New hook `guard-verify-deps.sh`: a verify run may START a service the project defines, never CREATE one, and never repoint the app at another instance. TfLens ran a bare `docker compose up` through a `\|\|` fallback and then reported *"689/689 pass"* against a database nobody chose. A rule, not a paragraph (contract 3). |
| **TF-014** | `tf-gitignore-audit.sh` pruned every dot-directory from its walk — which is where per-developer state lives — and no stack listed `.vs/`. `SKIP_DIRS` is a name list again, `.vs/` and `.idea/` are audited whatever the stack, and a rule covering a *child* of an open parent (`/.vs/App.slnx`) is now reported, because that shape looks deliberate and is worse than no rule. |
| **TF-015** | `tf-emit.sh` now separates two faults that had shared a remedy: an `ended` slightly in the future is clamped and re-derived, but an `ended` that precedes its `started` contradicts itself, so the record carries **no duration at all** (`duration_unmeasured`) rather than an invented one — the old clamp would have "measured" a TechieBlog record at 1,515,038s. A supplied `duration_s` that disagrees with its own timestamps is replaced by them: that is where 13 of TechieBlog's 14 impossible records hid, behind plausible round numbers. On the read side every consumer of `duration_s` now goes through one `_dur()`, so the two readers of a stream cannot disagree about the same record. |
| **TF-016** | `*amend-docs` had no closing step, so a miss whose artifact is a document stayed open forever — 12 finished TfLens items showed as outstanding for up to two weeks. The step exists now, and so do the two doors it names: `tf-emit.sh --open-misses <App> --artifact-class doc` and `tf-fix-close.sh <App> --misses … --fix-cmd amend-docs`. **The first draft of that step named flags that did not exist**, which is the TF-006 defect exactly; it was caught by checking, which is why the case tests the door and not the sentence. |
| **TF-017** | `tf-split-brd.py`'s ledger regex required `**BRD-N**` immediately after the bullet, so it matched **0** of TfLens's 179 items — a real BRD carries `<a id="brd-N"></a>` there because §9 cross-links need it and `tf-doc-check` refuses a broken link. One optional group. TfLens also reported `tf-doc-check.py` as sharing the blind spot; **it does not** — it looks for the bold id anywhere on the line. Pinned by a case anyway, so the two can never be "aligned" in the wrong direction. |
| **TF-018** | A miss's own sentence (`what`) can be filled in later. The closed-vocabulary rule was a second lock on a door the never-overwrite rule already locked, and it blocked a legitimate correction. `FIELD_SINCE` gains its floor. `MISS-TechieFlow-20260909-02`. |
| **TF-019** | **The worst of the eight.** `tf-build-list` returned FIX over the failing rows alone, and a row can sit at `Needs re-verify` permanently — TfLens's `REQ-FN-067` and `-070` need a repository that emits `events.ndjson` and none exists — so the mode was pinned and the twelve rows a later `*amend-docs` added were never once printed. A pass trusting the working list would have met `build-phase`'s ending condition with twelve requirements at 0%. The list is now every open row, with the failing ones first, and the counts line asserts its own arithmetic. On TfLens's real phase-3 checklist: **22 rows, 51 terminal, 0 blocked, 73 total** — it balances; before, 14 rows were in no category a reader could see. |
| **TF-020** | `seg()` never read `req_class`, so the framework's own `FR` verdicts pooled into whichever application segment their records carried, raising its first-pass rate and diluting its escape rate with nothing on the output to show it. SCHEMA §3 had stated the rule; the rollup did not apply it. On this repo's own metrics the 41 FR records now sit in `framework-requirement` at **93% first pass** — which is the size of the flattery. |

**A ninth, found while verifying the other eight.** `guard-metrics.sh` blocked any `python`/`node`
command naming a stream, so it refused **reads** as well as writes, contradicting its own header
("Reading them is fine") and blocking verification of the fixes it protects. A guard that refuses
legitimate work teaches people to route around the guard. It now needs a write in the command as
well as the path; redirection, `tee`, `cp`/`mv` and an explicit write mode are all still refused.
`MISS-TechieFlow-20260909-03`.

**And the round trip itself — `tf-selfcheck.sh`.** Every one of the nine was found mid-build,
in an application's repository, and could only be fixed here: a switch between repos, a feedback
entry, a maintenance sitting, a re-deploy, each time. So the framework's own scripts now run
against a project's real files, on demand and at the top of `*build-phase`, and name the ones that
are broken **there**. A FAIL is a framework defect, never the project's — nothing in it grades the
application, and it writes nothing. `--report` prints the feedback entry ready to paste, because
the paperwork is half the trip.

It costs no delivery wiring (`.tfcore/utils/` is copied wholesale by both routes), no new command,
no new task file and no template. The only prose added anywhere is inside `build-phase.md` step 1,
which needed correcting regardless: it still said *"FIX means the verifier or a smoke failed rows:
build only those"* — the sentence TF-019 blamed, and wrong as of this session.

**It found two false alarms of its own before it found anything real**, which is the part worth
recording. Pointed at TfLens it reported the BRD reader as missing items; both were struck-through
requirements the ledger is right to skip. Pointed at TechieBlog it reported more, because it was
comparing bold *mentions* against *unique* items. Both were defects in the checker, not the
framework — fixed before it shipped, because a check that cries wolf is the one that gets skimmed,
which is what TF-012 cost. Across six deployed projects it now reports two findings, and both are
the same real thing: run records that end before they start, whose true start times are gone.

**The timestamps now win over a stored duration that contradicts them.** The emit-side half
of TF-015 stopped new impossible records; this is the read side, and it is what makes the
existing ones harmless. A run record carries a start, an end and a duration, and on a stream
written before the emitter checked them the third can disagree with the first two -- TechieBlog's
`refresh-status` started 20:05:00, ended 17:59:39, stored 600. Reading the stored number could
never catch that; only one of its fourteen bad records stored the negative that gave it away.

The duration is now derived from the record's own clocks whenever they can be read, and a record
whose clocks are impossible carries none at all. **What was dropped is published and printed**
(`duration_measured_n`, `duration_impossible_n`, `duration_absent_n`, `duration_recomputed_n`),
because a smaller total offered without its exclusions is just a different wrong number. On
TechieBlog: **33 of 46 records usable, 13 impossible, 4 recomputed** — 72.9 hours where the old
reading gave 79.0, and a median run of 41.6 minutes rather than 40.0.

**One correction caught before it shipped.** The first version reported all 30 of this repo's
own unusable records as "start after end". They are nothing of the kind: `started` equals `ended`
and no duration was ever written, which is a run that records no elapsed time. Neither reached a
figure before or after — but a reader given the wrong reason chases the wrong thing, so the two
are counted and worded apart.

**And the round trip is closed at step 0, not in five task files.** `tf-selfcheck.sh` was first
wired into `*build-phase`; the owner asked why only there, since defects had surfaced in
`*amend-docs` and `*verify` too. Every command already begins with `tf-phase.sh start`, so the
check moved into that one script: it now runs at the head of all 21 commands, and any command
added later, with **no task file mentioning it at all**. The line added to `build-phase.md` was
removed again — that file is now 50 words shorter than before this session. It never blocks; a
framework defect is reported and the command carries on, exactly as a library gap does.
`TF_SKIP_SELFCHECK=1` skips it, which is what the self-tests use.

**Deployed to 18 repositories** on 2026-09-09, every one on the machine that carries the
framework except TfLens (an agent was working there) and this repository. All 18 refreshed
without error and all 18 report a clean self-check afterwards.

**One thing the deployment itself showed.** TechieBlog's thirteen impossible run records made
the new check print a FAIL at the head of every command — permanently, because an append-only
stream cannot give them up. But by the check's own definition that is not a failure: no
framework script is broken there, the emitter refuses new ones and the reader already discards
them and prints how many. It is now reported as history on an information line, and the case
that used it as a "broken framework" fixture was retargeted onto an orphaned amendment, which is
a real defect and one that can still be put right. A warning that can never be cleared is how a
check earns being skimmed, which is exactly what TF-012 cost.

**Documents.** `TechieFlow-How-It-Works.md` gains **§4.0 Step 0**, and its "what surrounds every
command" diagram gains the node — the check is now the first thing that happens in every command, so
a document that described three wrapping mechanisms described the wrong shape. `WorkFlow-Context.md`
carries the date, twelve hooks rather than eleven, `regression` and `requirements` in the self-test
list, the self-check as a convention, and an open-items table with the `*amend-docs` row removed
(fixed) and two rows added: TfLens being one version behind, and the impossible records that cannot
be repaired and no longer need to be. §8 of How It Works was left exactly as it stands — those are
the pre-reset figures and they are the record, not a status.

**The streams were not edited, and the owner asked whether they could be.** They cannot: SCHEMA.md
§1 says append-only, never rewritten, never compacted, and §6 says a correction is applied at read
time. Nor is there anything to gain — the 13 records are already out of every figure, which is what
the read-time rule is for. Deleting them would break the one guarantee every consumer is built on,
and would erase the evidence that the defect happened, which is the opposite of what the miss log
exists to do.

**Two documents for the owner, neither of them an agent document.**
`docs/How-To-Save-A-Claude-Conversation.md` — the terminal is a repainted screen, so selecting from
it copies whatever is painted and long answers arrive with pieces missing and fragments fused
(`figuto`, `fouTfLens`). Claude Code also writes each conversation to disk exactly, so
`~/claude-export.sh` reads that and writes markdown into the project's `docs/chat-history/`. Its
`--list` prints the last thing the owner said in each conversation, which is how two windows open on
the same folder are told apart; `! bash ~/claude-export.sh` inside a window needs no telling apart at
all. The exporter is deliberately NOT in `.tfcore/` — it is a personal utility, no framework rule
depends on it, and it is not deployed anywhere.

`docs/Decision-TfLens-Duration-Parity-2026-09-09.md` — the reference now derives duration from a
record's own timestamps, and TfLens reproduces the old reading under a zero-tolerance parity gate, so
the change is automatically a change to what TfLens must do. The document states both honest
positions (follow, or diverge and declare it as `D-012` did), recommends following because a duration
taken from a number its own clocks contradict cannot be defended, names the five files and the two
commands in order — `*amend-docs` with the analyst first, because `BRD-179`/`REQ-FN-112` state the
old rule in their own words, then `*build-phase` with the flow-master — and carries a paste-ready
prompt with the reference's current figures as the acceptance test. Every file path, key name and
requirement id in it was checked against the TfLens tree before it was written.

**Proved, not asserted.** regression 22/22 · mirror 18/18 · doc-check all · bugs 51/51 ·
requirements 34 graded, 34 passed. `npm run test:install` reports 30 of 31, its one failure being
the documented Windows-mount false difference — verified here as identical content (same sha256)
and a differing mode bit only, 644 against 777. TF-019 and TF-020 were additionally run against
the real TfLens and TechieFlow trees, not only fixtures.

---

## 2026-09-08 — what the owner reads

The first task given to a project team after the reset (TfLens, `*amend-docs`) handed back an unshaped 244-line document full of framework shorthand, plus one new low-severity entry in its framework-feedback file. The owner read both and named four things. All four were the framework's, not the project's.

**1. The miss log was being rendered to HTML.** `tf-emit.sh` rebuilt `docs/<App>-Misses.md` after every miss and rendered a sibling HTML nobody opens — **20 of them across the estate**. The rendering rule already said only human-readable documents are rendered; only the checklist was named, so nothing enforced it. `tf-misses-md.py` no longer renders and deletes a stale copy it finds; `tf-render-html.py` refuses a miss log the way it refuses a checklist, identifying the document by content, not by suffix. The 20 files are gone. **FR-64**, checked by `fr_64`.

**2. "No rate card, ever" was wrong.** `TfLens-Metrics-Update-Prompt.md` §6 flattened a producer rule — no stream stores a priced figure — into a ban on what a reader may display, contradicting `Miss-Telemetry-TechieFlow.md`, which blesses TfLens's labelled read-time estimate in as many words. Corrected in place with the correction stated. Nothing in TfLens is struck.

**3. Feedback is never refused; it gets a shape.** The feedback template had no schema block and was never checked, and it did not mention framework feedback at all — which is why an entry could arrive at 481 words without ever saying whether the work was blocked. It now carries a schema: eight fields, **`Blocks: yes|no` as the first answer**, 250 words per live entry, a Summary that says what is blocked. A closed entry is exempt: it is the record. Both layouts are read, so no existing file has to be rewritten. **FR-66**, checked by `fr_66`.

**4. A decision for the owner is a document, not an argument in the terminal.** New document type, `docs/<App>-Decision-Request.md` (Schemas §3.12): plain English, options with their cost, a recommendation with its reason, and one block per decision to paste back. Rendered to HTML — it is written for the owner. Never read back by an agent. The command says one line naming the file and stops. A glossary section is refused, because a document that has to teach its own vocabulary before it can ask its question was written for the wrong reader. **FR-65**, checked by `fr_65`.

The language rule behind 3 and 4 is `.tfcore/tasks/_owner-language.md`, loaded by all four personas: everything the owner reads is plain, simple English — no coined terms, no framework shorthand, no word they would have to look up.

**5. The maintainer answered all of that with 825 words of prose in three files, and the owner caught it.** The maintenance contract already said *"a new rule is a script or a hook, not a paragraph"* — rule 3, stated since the reset, enforced by nothing. Logged as `MISS-TechieFlow-20260908-04`, sorted `ignored`; the four questions prescribe a hook or a script for `ignored`, so:

- The rule file was cut from **825 words to 376**, keeping only what applies when no particular document is being written and what no script can check. Everything about a document's shape moved to the template the writing agent already reads. Shared rules: **1,742 words before today → 2,118**, against the 3,000 cap.
- **FR-67 and `tests/mirror/dup-check.py`**: any sentence of 12 or more words appearing in two of the framework's live rule files fails `tests/mirror/run.sh`. 26 deliberate duplicates are baselined in `allowed-duplicates.txt` — the two day-1 variants, the personas' shared standing rules, the two library-feedback files; the 27th fails. Proven by planting one sentence in a task, a template and a document: it failed and named all three. A word cap stops one file growing; this stops the rule set rotting into copies that drift.
- The owner's own words on why a promised discipline is not a fix: *"shouldn't the framework do all these checks and implementation by itself rather than adding prose to the text rules"*. Correct, and it is now the standing answer to any framework change: **the check first, and prose only for what the check cannot reach, in exactly one place.**

The three documents a person reads carry the new rules in the fewest words that say them: two rows and eight words in `TechieFlow-How-It-Works.md` §2 and §4, three table rows in the README's "What it produces", one standing rule in the briefing. No new section anywhere; the duplication check confirms none of it is said twice.

**6. The framework's own checklist had been failing since the reset, and the maintainer called it "pre-existing" rather than his own.** The owner's correction — *"you are the only one working on this repo"* — is the whole of `MISS-TechieFlow-20260908-05`, sorted `ignored`. Both lines are now fixed and green:

- **FR-03, technology neutrality.** 20 lines across 7 files named a technology. The serious one was `handoff-phase.md`, which emitted `dotnet restore`, `dotnet build`, `dotnet run --project …` and `dotnet test` as **literal numbered deployment steps** — so a project on any other stack would have received .NET commands in the runbook handed to whoever deploys it. Those steps now read "the stack's build command", taken from the Architecture's stack table and `tf-build.sh`. The two shipped library sub-agents stay nameable where the name is the routing address; that exception is written into FR-03 rather than left implicit in a regex.
- **FR-34, every command leaves a record.** Five commands wrote none — `create-doc`, `create-deep-research-prompt`, `facilitate-brainstorming-session`, `generate-html`, `metrics-report` — so their time and tokens appeared in no report. **The check was itself too weak to see the fifth**: it matched the bare words "status gate", which `metrics-report.md` contained in the sentence *"Do not run the status gate"*. It now requires a real call. All five are wired to `_metrics-emit-gate.md`.

Both proven by breaking them again: planting `dotnet build` back into the handoff runbook fails FR-03 and names the line; removing the record step from `generate-html` fails FR-34 and names the file. **The framework's own checklist is 33 of 33 graded lines passing — the first time it has been green.**

**7. An audit for anything else the reset left behind.** Two misses, both `unsaid`, both now fixed:

- **`MISS-TechieFlow-20260908-06` — seven commands existed in one harness only.** Four on the architect (`*create-backend-architecture`, `*create-brownfield-architecture`, `*create-front-end-architecture`, `*create-full-stack-architecture`) and three on the analyst (`*create-project-brief`, `*create-competitor-analysis`, `*perform-market-research`), all BMAD inheritance, all routing through `create-doc` with a YAML template. They passed the mirror check because it reads **task files**, and these had none of their own. **The owner kept `*create-project-brief`** — the framework's own review calls it *"used regularly; the brief is the input to day-1"* — and removed the other six with their six templates. The kept one is now registered for OpenCode.
- **`MISS-TechieFlow-20260908-07` — those templates carry no schema block**, so anything they produced escaped `tf-doc-check.sh` entirely. Six are gone; `project-brief-tmpl.yaml` and `brainstorming-output-tmpl.yaml` remain and are the two that still need one.

**FR-68 and `tests/mirror/cmd-parity.py`** read all four personas in both command shapes — the analyst and architect's YAML list, the flow-master and verifier's markdown table — and require every command to have its own `techieflow:tasks:<command>` registration, because OpenCode addresses a task by its registered name and cannot alias. **A first, looser version of this check would have passed all seven of them**, since each line named `create-doc` and `create-doc` is registered: the defect was never a missing task, it was a command *name* living in one harness. Tightened, it then found five more aliases OpenCode could not reach — **`*verify` and `*metrics` among them** — now registered, so both harnesses offer identical names. 22 commands checked, all resolving.

Also corrected: the briefing described its own checklist as 63 lines (it is 68) and pointed at a TfLens document that had moved. Three earlier audit "findings" were bugs in the audit script itself, not the framework, and are recorded as such rather than as fixes.

**8. The brief became a checked document, and the leftovers went.** Closing the last two items on the audit list rather than reporting them:

- **`docs/<App>-Brief.md` now has a schema** (Schemas §3.14) and its own command. It replaced a 221-line inherited template whose twelve sections — executive summary, problem statement, goals and metrics, KPIs, post-MVP vision, expansion opportunities — produced a document nobody read and nothing checked, for what this framework's own review calls *"a one-page brief: product, users, must-do, out of scope"*. Five sections, 120 lines maximum, and one rule that matters: **"Must do" is a numbered list, not prose**, because day-1 turns each line into requirements. `*create-project-brief` is now a task of its own rather than an alias for `create-doc` plus a YAML file, so it runs the checker, renders for the owner, and emits a run record. A brief whose "Must do" is a paragraph is refused — proved in the fixture set, good and broken.
- **Leftovers removed:** `.tfcore/utils/techieflow-doc-template.md` (an 8.7 KB specification in the scripts folder that nothing called), `docs/TechieFlow-Telemetry-Guide.md` (superseded by `Telemetry-Explained.md`, still opening with a Codex banner) and `docs/TechieFlow-Enforcement-Gap.md` (a defect report from 25 August). The two references left dangling by those deletions were repointed at the document that replaced them; git holds the removed files.

Proven: `tests/mirror` 18/18 · `tests/doc-check` 12/12 with all three new document types in the fixtures, good and broken · `tests/bugs` 51/51 · `tests/requirements` 68 lines, 34 of 34 graded lines passing (FR-03 and FR-34 fixed the same day, see 6) · `npm run test:install` 30/31, the one difference a permission bit on a Windows mount. Deployed to all 19 projects and verified there. Misses `MISS-TechieFlow-20260908-01` (`ignored`), `-02` (`unsaid`), `-03` (`weak-check`), `-04` and `-05` (both `ignored`, both the maintainer's own), `-06` and `-07` (both `unsaid`).

---

## The reset (2026-09-04 to 2026-09-07)

The six sessions that shrank the framework are recorded in their own plan, one Done line each, not repeated here: `docs/TechieFlow-Reset-Plan-2026-09-04.md`. What each session produced:

| Session | Done | What came out of it |
|---|---|---|
| 1 — Understand it | 2026-09-04 | `TechieFlow-How-It-Works.md` corrected with the owner; defects D-1 to D-22; seven never-used commands marked for removal. |
| 2 — The framework's own requirements | 2026-09-04 | `TechieFlow-Requirements.md` (47 lines, now 61), `TechieFlow-Stack-Questions.md`, `TechieFlow-Stack-Defaults-DotNet.md`. |
| 3 — Templates become schemas | 2026-09-04 | Nine schema-backed templates, `tf-doc-check.sh`, size caps at day-1, `TechieFlow-Document-Schemas.md`. |
| 4a — Shared rules and the document phase | 2026-09-05 | 23,172 words of task prose down to 4,237; six scripts, two hooks. |
| 4b — Build phase and guides | 2026-09-06 | 15,649 words down to 2,373; the Large layout, the Phases document, the Deployment Checklist, `tf-goal.sh`. |
| 4c — Verification and bugs | 2026-09-07 | 17,552 words down to 2,230; twelve scripts; the seven commands removed from both harnesses. |
| 5 — Misses and telemetry | 2026-09-07 | Every miss carries whose gap it was; `docs/<App>-Misses.md`; `tests/mirror/run.sh`; `TechieFlow-Telemetry-Explained.md`. |
| 6 — Readable again, and deployed | 2026-09-07 | This file; the briefing cut to under 3,000 words; the README trimmed; the framework pushed to every project. |

Everything below predates the reset and is preserved as it was written.

---

## The 2026-08-28 review, as it stood at the top of the old briefing

> **Latest review (2026-08-28):** Claude-side review after the Codex and OpenCode passes. The mirror, hooks, script syntax and all `opencode.jsonc` refs are clean, but **`tf-goal.sh` never turned YOLO off** — the flag it writes survived every exit path, and this repo had been silently running with delete-prompts suppressed since a `tf-goal.sh` smoke test on 2026-08-24; fixed with a source-scoped exit trap and the stale flag cleared. Three more: an unescaped-backtick command substitution that *executed* `.codex/rules/techieflow.rules` on every Codex goal run, a Codex-only git policy that the 2026-08-28 (4) pass had applied to all three harnesses' shared preamble, and the stale loose `.claude/commands/generate-html.md` (left for the owner by the previous session) — which `update-framework.sh` ships to every app, so it is now regenerated verbatim from the canonical task. Then the owner rejected `cost_attribution:"none"` on the session's own miss records and was right: `tf-emit.sh` derived the cost divisor from `reqs_touched`, which is **empty in every `framework` and `docs` repo**, so a measured token window was thrown away as unattributable and the cost of a framework fixing its own misses was structurally zero. The divisor is now the number of misses a run closed, recomputed at report time — which re-costs the existing records without editing one. Also fixed the `claude`-launch permission-rule warning (`Bash(ls *.md …)` → `Bash(ls:*)`), and **propagated everything to all 19 repos**. See §5's newest entry. Earlier the same day: OpenCode-harness review regenerated the stale loose `/generate-html` wrapper (`.opencode/command/generate-html.md`) — it still taught the hand-authoring path TF-003 removed. The session ALSO edited the Claude twin `.claude/commands/generate-html.md`, which was outside its OpenCode-only mandate; **reverted byte-exact at the owner's instruction** and logged as a miss (`instruction-ignored`). The Claude wrapper's staleness is real but left for the owner — see §5's newest entry. Earlier the same day: the Codex adapter audit fixed nested-directory hook launch, the protected-document `apply_patch` deletion bypass, stale unattended CLI syntax, and contradictory Codex YOLO git wording; its exact persisted conversation token window is recorded directly on the four existing `miss-fix` records. See §5's newest entries.

---

## Maintenance log (newest first)

### 2026-09-07 — the checks built: framework coverage from 12 lines to 29, and three defects it found on the first run

The 28 requirement lines whose Check column described a script nobody had written now have one, or an honest reason they cannot. `tests/requirements/checks.sh` holds a purpose-built check per line, and the grader runs it: **29 of 63 lines graded, 27 passing, 34 ungraded** with the reason stated for each.

Ten lines gained a real check — technology neutrality, the banned document shapes, the `Verified` ledger guard, the root-litter guard, the yolo field, the review-record refusals, the schema's command vocabulary, the release order, the honest `ended`, and the database guard, most of them driving the hook directly and asserting both the refusal and the allowed case. Five more were repointed at the self-test whose planted defect already proved them, and three at the installer test.

**The first run found three defects that had been live for days.**

- **FR-03 fails.** The framework claims no persona or task names a technology, and the analyst and `build-phase` hardcode routing to the TrBlazeUI and TechieRag library agents. Left failing, because the fix is the owner's call: either library routing is a stated exception, or the tasks route by requirement prefix to whatever library agents a project has (`MISS-TechieFlow-20260907-18`).
- **FR-34 fails.** Four tasks wire no run record: `create-doc`, `generate-html`, `facilitate-brainstorming-session`, `create-deep-research-prompt`. This is the idea-stage gap D-13 named in Session 1; it is now a number instead of a paragraph.
- **The telemetry schema had never listed five command values its own tasks were writing** — `framework-reset` among them, 27 records across the estate. Added (`MISS-TechieFlow-20260907-17`, fixed).

A fourth, minor, stays open: the database guard reads the whole command line, so it refused a documentation edit and a read-only search because a migration tool's name appeared in the text (`MISS-TechieFlow-20260907-19`).

**Two documents were written for the work that follows.** `docs/AI-First-Playbook-Review-Prompt.md` is now version 3: it replaces version 2's "about 30 requirement lines, each with a way to check it" with "fewer lines, the grader built in the same session, and the ungraded count as the headline" — because version 2's wording is exactly how this framework acquired 28 checks that did not exist. And `docs/TfLens-Metrics-Update-Prompt.md` is a hand-over brief for the TfLens team: the five things now in the streams that its pages cannot show, and the three reader-side rules that change numbers it already publishes.

### 2026-09-07 — the framework graded against its own checklist for the first time

The owner rejected the reasoning in the metrics report, and was right. It said the framework had no first-pass rate because it had "no checklist of its own to verify". It has had one since Session 2: **`docs/TechieFlow-Requirements.md`, 63 numbered lines, each with a stated check**, named in every session restart prompt. The framework had been demanding of every application a verification it never performed on itself. Logged as `MISS-TechieFlow-20260907-16`, severity blocker, sorted `ignored` — the rule was written down and not followed.

**`tests/requirements/run.sh`** now grades it. A line is graded only when its own Check column names something runnable; that artefact is run and its exit status is the verdict. A line whose check is a fixture run, a review, or a script that was never built is reported **ungraded with the reason**, never guessed.

| | |
|---|---|
| Requirement lines | 63 |
| Graded, and passing | 12 |
| Ungraded | 51 — 28 describe a script nobody built · 14 need a fixture run · 5 need a review · 3 unbuilt candidates · 1 needs a non-Windows filesystem |

Those 28 are the real finding: the framework wrote down how it would check itself and then did not build the check. Five lines were repointed at the test that genuinely proves them (FR-14, FR-24, FR-26, FR-43, FR-44), and FR-26 gained a real check — the verify task, once 11,850 words, is now held under 4,000 and measures 964.

**Two reporting defects fell out of it.** `req_class` gained `FR` in the schema, deliberately and dated, so the framework's own lines can be graded without being pooled with an application's screens. And a gate record with no `attempt` was invisible to the first-pass rate, which reported **0% for twelve records that had all passed**; `attempt` is defined by the schema as a count over the stream, so it is now derived at read time when absent. Verified not to move any application's published figures: TfLens stays at 20% and 94%, Lekhak at 54%.

### 2026-09-07 — the reset measured: `docs/metrics/METRICS.md` written, and a phase's time was being under-reported

The framework had never written its own metrics report. Producing it found that the reset's cost was being under-reported by two thirds.

**A run with both timestamps and no `duration_s` was worth zero time.** Six of the reset's records predate that field, so the report summed time over seven runs while summing tokens over twelve: `framework-reset` showed **16h49m** where the same records already proved **55h57m**. The duration is now derived at read time from the record's own `started` and `ended` (or from `ts`, which the schema defines as the moment the record was written), and the report says how many of its minutes were derived rather than read. Logged as `MISS-TechieFlow-20260907-15`, fixed, and propagated to all 23 projects. The correction also moves the repository's REQ throughput from 1.86 to 1.83 an hour, which is the honest figure.

**A phase can now be broken down by mode**, so a reset reads session by session rather than as one 56-hour block. The framework's own numbers, at the close:

| | |
|---|---|
| The reset | 14 runs, 56h 30m, 7.9M output tokens, 308 files written |
| Where it went | the four Session 4 sittings took 43 of the 56.5 hours and 5.0M of the 7.9M tokens |
| Everything after Session 4 | 2h 05m across five sessions |
| Models | claude-fable-5-1 98% of output over 9 runs; claude-opus-5 2% over 4 |
| Misses | 121 logged, 33 open, 87 resolved, 1 will-not-fix |
| Whose gap, of the 66 sorted | check too weak 50% · never said 27% · said and ignored 23% |

That last row is the reset's own justification: **half of what the framework got wrong was a check too weak to catch it, not a rule nobody had written.** Turning prose into scripts was the right treatment.

Reported honestly rather than filled in: `gates.jsonl` is empty, so this repository has no first-pass rate, gate distribution or escape rate, and Session 6's own run record carries no token window and is excluded from every token figure instead of counted as zero.

### 2026-09-07 — the Codex adapter removed, and WORKFLOW.html dropped

Both on the owner's decision, closing D-14 (open since the Session 1 review) and `MISS-TechieFlow-20260907-10`.

**Codex.** The framework supported three harnesses on paper and two in practice. The adapter was frozen through the reset and is now gone: `.codex/` and `.agents/skills/` deleted here, the binder, the telemetry reader and the adapter hook deleted with them, and every Codex branch taken out of the goal supervisor, the harness resolver, the emitter's harness detection, the routing scripts, `routing.yaml`, three guard hooks, four templates, the user guide and the telemetry schema. Both delivery routes stopped deploying it and started **removing** it, so one propagation pass cleaned every project rather than anyone deleting folders by hand. The telemetry schema keeps `codex` as a **retired** `harness` value, because records written before today carry it and a reader must still understand them.

**WORKFLOW.html.** 227 KB, last revised before the reset, still teaching three commands removed in Sitting 4c, and force-deployed into every project. Everything it said is now in the README and the documents under `docs/`. Dropped, and removed from every project the same way.

**Across the estate:** 23 projects refreshed, all exit 0, and verified afterwards to hold no `.codex/`, no `.agents/`, no `WORKFLOW.html` and none of the three Codex scripts. **Checks:** FR-42's check is built as two greps in `tests/mirror/run.sh` — the shipped framework and the readable files may not say Codex at all, and no delivery script may carry a Codex code path — and the install test now seeds a retired adapter into a project and proves both routes remove it. **At the close:** mirror 15, doc-check 12, bugs 51, verify 67, goal 29; `test:install` 31 checks and `validate` 4, with the package down from 211 files to 204.

The eleven documents that describe the adapter's design keep their content under a banner saying it was removed, so the history stays traceable without misleading anyone.

### 2026-09-07 — main merged into dev: the npm installer brought back in step with the shell scripts

The owner merged `main`, which carries the distribution pipeline, into `dev`, which carries the reset. The validation workflow then failed five of thirty checks in `npm run test:install`, all of them the same shape: the installer had been written on `main` while the shell scripts were changing on `dev`, so the two routes no longer produced the same project.

- **`.claude/settings.json` differed in every install path.** The installer registered nine hooks; the shell scripts register fourteen. Missing were `guard-status`, `guard-metrics`, `guard-db` and `guard-build` on Bash, and `guard-metrics` on writes. A project installed from the package therefore ran without the guards that refuse a hand-edited telemetry file, a database write outside build and fix, and a backgrounded build in unattended mode. Logged as `MISS-TechieFlow-20260907-13`, severity blocker.
- **`.tfcore/standards/` never arrived** when a project was migrated from the old `.bmad-core` layout, because the installer's list of framework subfolders was written before Session 3 added that folder. The project came out with no coding standards file. Logged as `-14`.

Both are fixed in `scripts/install.mjs`. On a clean filesystem the suite now reads: validate 4 checks, `test:install` **30 checks, none failing**, and `npm pack --dry-run` shipping 211 files.

**A third difference is local only and not a defect.** Run on a Windows mount, the test reports `opencode.jsonc` as differing between the two routes. The content is identical; the executable bit is not. Every file under `/mnt/c` reports mode 777, so the installer marks the file executable while the shell route's `cp` keeps the existing 644. On ext4, which is what the workflow runs, both routes agree. The requirement now says to run the test on a normal filesystem.

**The rule that was missing.** Nothing in the maintenance contract said that a change to what a project receives has to go into both delivery routes, which is why the settings drifted through four sittings unnoticed. Added as FR-63, and as item 2b of the contract in `WorkFlow-Context.md`. The check already existed and did its job the moment the branches met.

### 2026-09-07 — Session 7: the Playbook review prompt, version 2, and the end of the reset

`docs/AI-First-Playbook-Review-Prompt.md` rewritten as version 2 (3,180 words), carrying the methods the reset proved: the keep-as-words / turn-into-a-script / delete table, the schema block with a budget as a target and a maximum, the four-question miss sort with its `sort` field, the acceptance-line form, the instruction budget per model tier, and the rule that a rule ignored twice becomes a script or is deleted. It carries a list of what went wrong in the seven sessions, and a section on what a corporate team changes: OpenCode has no blocking end-of-turn hook, a rule that depends on remembering fails faster with more people, the review gates have named humans, and onboarding is a deliverable rather than documentation.

**Version 1's central assumption was wrong, and measuring said so.** It told the review to look for TechieFlow's disease, prose rules outgrowing enforcement. The Playbook's shouted rules number 61 against TechieFlow's 622, and its ten phase documents average 357 words. The weight is elsewhere: the shipped verifier agent is **8,630 words** and the fifteen command files total **29,800**, so its verify path has the same shape as the 11,850-word file that caused 63 of TechieFlow's 128 recorded misses. And `verification/` holds **174 files and 196,498 words** of committed run evidence, 62 percent of the repository, keeping whole copies of an installed target — the thing TechieFlow bans by sweeping run material after seven days.

**Two misses against the maintainer, both about measuring** (11 and 12 of 2026-09-07). The first draft's folder counts were taken at the top level only, so 174 files and 196,498 words counted as zero and a wrong headline was written before the recount caught it; fixed, and the prompt now requires a file count printed beside every word count. Then the prompt's own Step 1, run through OpenCode on the Playbook as the plan requires, reported `verification/` as 120 files and 82,168 words because a shell glob skips dot-directories: 54 files and 114,330 words live under `.opencode/`. That is D-21 recurring, the rule that the framework's own tree is invisible to ordinary search, written down a fortnight earlier and still costing 58 percent of a folder's size. It stays open: the prompt now names it, but nothing enforces it.

### 2026-09-07 — Session 6: the repository made readable, and the framework deployed to all 23 projects

**The split.** `WorkFlow-Context.md` went from 48,593 words to 1,961: what the repository is, how the framework is used, the conventions, the repo map, the open items and the maintenance contract. Everything else — sixty dated entries and the 2026-06-12 audit register — moved into this file, unedited but for two heading numbers. `README.md` went from 16,963 words to 1,864: what it is, how to install it, the flow, the command table for both harnesses, what it produces, and where to read more. The machine setup (WSL, macOS, device hosts, MAUI, other platforms) became `docs/TechieFlow-Setup.md`, the permission model `docs/TechieFlow-Permissions-And-YOLO.md`, and the gotchas `docs/TechieFlow-FAQ.md`, each moved verbatim under a header saying when it was written.

**The deployment.** `update-framework.sh` ran against every repository carrying `.tfcore/` — **23 targets, three passes, all exit 0** — with no `tf-goal.sh` supervisor running. Each was followed by `tf-doc-check.sh --app <App> --warn` for the report and `tf-misses-md.sh` for the readable miss file; 24 such files now exist (TechieRag has two products). Every repository was then checked **by content** for the three script fixes below. No project's `opencode.jsonc` holds a dead `{file:}` reference any more, and the twenty projects still carrying a routing entry for `author-brd`, a command removed in Sitting 4c, lost that line; the three projects with routing enabled had their bindings regenerated.

**Four defects the session found in the framework, each logged, fixed and proven** (misses 05 to 09 of 2026-09-07):

- **FR-47 named a script nobody had written.** The rule said every public document names only public repositories, and claimed a grep to prove it. There was none, and a private project sat in the public README. Built as check 5c of `tests/mirror/run.sh`, reading the owner's private names from `~/.techieflow/private-names.txt` — a per-machine file that is in no repository, so the check cannot itself leak what it protects.
- **`tf-log-miss.sh` reported a refused record as logged.** The emitter refuses a value outside a closed vocabulary and appends nothing; the command printed "Miss logged" and an id that existed nowhere. It now prints "Miss NOT recorded", the emitter's reason, and exits 2.
- **The updater called dead registrations project content.** One repository's root `opencode.jsonc` still declared BMAD-era agents pointing at a folder deleted long ago. The audit read those as project-owned and preserved them, so OpenCode's whole config load failed there and the repository had no framework agents at all. `tf-opencode-audit.py` now treats a key as litter when it carries the framework's retired prefixes or when every `{file:}` it names is missing — a rule that survives the next rename. That repository's file was replaced and its old one kept as `.bak`.
- **A run record with no `ended` was accepted.** The guard replaced an `ended` that lied but did nothing about one that was absent, so such a run could never be costed. The emitter now fills it with the moment the record is written, exactly as the lying case does. Found on this session's own record, which was written before the fix and therefore carries no duration.

**Checks added:** three in `tests/mirror/run.sh` (the two readable files against their budgets, no removed command named in either, and FR-47) and two in `tests/bugs/run.sh` (the emitter's missing `ended`, and log-miss reporting a refusal). Every one was proven by planting the defect and watching it fail. **Requirements:** FR-62 added for the readable surfaces, FR-47's check rewritten to name the script that now exists. **Self-tests at the close:** mirror 12, doc-check 12, bugs 51, verify 67, goal 29 — 171 checks, none failing. The log-miss fix was run for real through OpenCode on the Xpenser copy with `openai/gpt-5.6-terra`, which reported the refusal correctly from the deployed copy.

### 2026-08-31 (3) — propagated to all 19 repos, and the propagation found a 4,635-file instance of the defect it was carrying the fix for

`update-framework.sh` run against every repo carrying `.tfcore/` — **19 targets, all exit 0.** Verified
afterwards that each one carries the four new scripts (`tf-assets.sh`, `tf-mockup-parity.sh` + `.mjs`,
`tf-gitignore-audit.sh`) *and* the updated `tf-metrics.sh`, `tf-emit.sh`, `tf-render-html.py`,
`verify-phase.md` and `SCHEMA.md` — checked by content, not by mtime. Every metrics stream in all 20
repos still parses. The only warnings in the 850-line log are the two pre-existing owner-owned
stale-layout files already tracked in §6.

**The dry run earned its keep, before anything was written.** On TfLens the gitignore audit reported the
stack as `dotnet, node` and proposed `dist/`, `build/`, `.next/`, `.nuxt/`, `.turbo/`. That was **wrong,
and it would have been wrong in nearly every repo**: `verify-phase` §1 runs `npm init -y` in every
project to provision Playwright, so a bare `package.json` sits in essentially every .NET repo the
framework has touched. Detecting Node from that file alone would have appended bundler rules to 19 repos
that build none of them — noise in a file the owner reads, and `build/` is a plausible real directory to
shadow by accident. `_is_real_node()` now requires actual evidence of a build: a `build`/`dist`/`bundle`/
`compile` script, or a bundler config on disk. `npm init -y`'s output — one `test` stub that echoes and
exits 1 — is correctly not a Node stack.

**15 of 19 repos were missing build-output rules entirely**, which settles the question TF-007 companion 1
left open (*"every project the scaffold has ever created is likely to carry this"*). They have them now.
Two repos already had them; two are docs-only with no stack to detect.

**`TrSetup` carries 4,635 TRACKED build-output files** — 2,957 under `bin/`, 1,678 under `obj/`, across
four projects. This is the same defect TfLens reported at 1,962 files, in a repo nobody had looked at,
and it is **the whole reason the audit checks tracking and not just rules**: TrSetup now has correct
ignore rules and they are **completely inert**, because a tracked file is never ignored. The audit
printed the exact per-directory un-tracking commands. **Owner action — this framework does not run
version control, so the last step is not ours to take.**

### 2026-08-31 (2) — effort per phase: the metrics answer "what did each phase cost", and two of the three fields were already there

Owner question: *can the metrics we already capture tell us effort, time and tokens per phase — with
which model, how long, and how many subagents?* **Mostly yes, and it is worth being precise about which
parts were already true**, because two of three were.

- **Already there since 2026-08-20:** `cmd` (the phase), `started`/`ended`/`duration_s`, the four token
  counters, `model`/`models`, `tier`/`tier_model`/`routed`, `harness`, `mode`, `attempt`,
  `files_written`, `reqs_touched`, `cost_usd` (OpenCode only). **What was missing was an aggregation** —
  nothing grouped by `cmd`.
- **Genuinely missing, now added (SCHEMA §2.6):** `subagent_runs`, `tokens_out_subagents`,
  `model_tokens_out`. All three are **measured by `tf-emit.sh` from the harness's own store** — the
  subagent transcripts beside the parent's on Claude, the child sessions in `opencode.db` on OpenCode —
  never self-reported. `subagents` (a list an agent types) stays and says *which kinds*;
  `subagent_runs` says *how many actually ran*, and **where they disagree the measured one is right**.
  A transcript with no output inside the run's window is excluded, so a later phase cannot inherit an
  earlier one's fan-out.
- **`tf-metrics.sh --phases`** (and a `phases` block in `--report --json`) is the aggregation:
  per-`cmd` wall clock, tokens, per-model output **split**, fan-out, routing drift, dollars per harness.

**The provenance rule arrives on a fourth axis, and it is the whole design.** Fan-out is only visible on
a `tokens_scope:"tree"` record — a `main` window never read the subagent transcripts, so its `0` means
*not observed*, not *none ran*. Every fan-out figure is tree-only with the exclusion printed, split two
ways because they are two different facts: **"we did not look"** vs **"we could not have looked"** (the
field postdates the record). Token figures likewise exclude runs with no window rather than averaging
them in as zero — the TF-005 defect one stream over.

**Deliberately still unavailable:** per-feature / per-REQ cycle time (a standing §0 non-goal — the unit
is the run, and splitting one window across the REQs it touched is arithmetic, not measurement),
per-subagent detail, and dollars on Claude/Codex.

Consumer design record: **`docs/Phase-Effort-Telemetry-TfLens.md`** — the oracle contract, the parity
keys, the three denominators, and a `/effort` page design whose first rule is that it must look correct
at `observed_n = 1 of 13`, because that is what it will show first.


### 2026-08-31 (1) — TfLens's seven open entries closed: two new gates, a divisor rule, and two defects found in the fixing

**All seven open TfLens entries fixed** (`TF-005`, `TF-007`, `TF-008`, `TF-009`, `TF-010`, `TF-011`,
`TF-012`), plus the two owner questions that block had been carrying since 2026-08-27. Consumer-side
record and per-entry verification recipes: `docs/TfLens-TechieFlow-Feedback.md`, the 2026-08-31
resolution block.

**Two new gates, because three defect classes in three days passed every gate and were caught by a
human.** That is the finding, not the individual bugs: *every gate asserted something true about the
screen, and none of them asserted the thing that was wrong.* The gate set measured whether a screen was
**alive**, never whether it was **right**.

- **`assets` (§4a2, `tf-assets.sh`)** — parses what a page *declares* (`<link rel=stylesheet>`,
  `<script src>`, preload/modulepreload/icon, honouring `<base href>`) and asserts a 200 with a
  non-empty body for each. TF-007's escape was a build at 140/143 `Verified` shipping an unstyled
  `/login`: the Blazor scoped-CSS bundle 404ed and **no gate could have caught it** — acceptance passes
  because an unstyled page behaves correctly, and visual-truth passes because *partial breakage
  overlaps, complete breakage stacks neatly.* Dependency-free (python3 stdlib), ~100 ms on a healthy
  page, same-origin by default so a flaky CDN cannot cry wolf.
- **`mockup-parity` (§4b2, `tf-mockup-parity.sh`)** — eight structural classes at 1280 and 390, never
  pixel-wise, plus `document.scrollHeight <= clientHeight + 2`. TF-008's escape was a checklist reading
  145 `Verified` over an app with structural drift on 13 of 14 screens. **§4b's prose "mockup diff"
  bullet was deleted, not amended**: it had shipped for months and caught none of it, which is why this
  is logged as a `wrong-behaviour` miss rather than only a gap.

**The mockup gate is built around the three ways the consumer's own implementation failed**, which is
the more useful half of the feedback:

- **`stroke` (TF-009)** — a dashed grey border and a solid grey border are the same semantic *colour*
  bucket, so an estimate tile shipped styled exactly like the measured one beside it. `border-*-style`
  quantised to `none`/`solid`/`dashed`, plus `border-width: 0` vs a visible rule.
- **Coverage and `UNGRADEABLE` (TF-011)** — the gate's depth is bounded by what both sides anchor, so
  **the less of a screen it could see, the cleaner its verdict looked.** That produced a real false
  statement upstream: "10 PASS / 2 FAIL / 0 findings" with eight UI rows written `Verified` while a
  screen was visibly wrong. Every screen now publishes `{compared, content_graded, app_controls,
  mockup_anchors}` and returns **`UNGRADEABLE`**, never `PASS`, when no clause reaching *inside* a
  container fired. The floor counts comparisons that could have produced a finding, **not anchors** —
  the consumer was explicit that an anchor ratio is the wrong measure and was right. The walker now
  descends any anchored subtree (card, column, grid, `<dl>`, list) rather than tables only, which alone
  found both defects a human had found by eye.
- **sr-only (TF-012)** — the `clip` clause counted screen-reader-only text as overflow and failed 8 of
  10 screens identically. **A finding that appears on every screen always is the most expensive failure
  a gate can have**, because it trains a reader to skim the whole report — and shipping the deeper
  walker without this fix would have made it worse, not better. Visually-hidden elements are skipped
  and excluded from an ancestor's overflow measurement, in `clip`, `wrap` and `token`.

**`TF-005` became a schema rule rather than a one-line fix.** `analyse_misses` averaged an unrecorded
`tokens_out` as zero, so an unmeasured repair counted as a free one — wrong in the direction that
flatters the framework. The divisor now excludes them and **publishes itself** (`_n` keys, SCHEMA
**§5.5.8**): *every mean over an optional field divides by the records that carry it, and the excluded
records are counted and reported.* Publishing the denominator is what dissolved the consumer's
unwinnable choice between matching the reference and being correct; their `DECISIONS.md` D-012
divergence can now be retired.

**`TF-010`** — `render-workflow-docs` §5 mandated a "NEXT COMMAND TO RUN" box that `tf-render-html.sh`
never emitted, and the only workaround was overwritten by the next render. The tell was `--cta-bg`: a
shell variable defined in both palettes and consumed by nothing — the fingerprint of a feature dropped
when hand-authoring moved into the script under TF-003. The renderer emits it now, and the Output
Checklist item is finally falsifiable by a grep.

**`TF-007`'s two companions also shipped.** `tf-gitignore-audit.sh` (wired into both scaffolds,
`update-framework.sh` block 8b2, and a new **day-1 §5b** in both variants) detects the stack **from the
tree**, adds the build-output rules, and reports build output that is **already tracked** — the half
that matters, because a tracked file is never ignored whatever the ignore file says. It contains **no
git**: it parses `.git/index` directly and prints the un-tracking commands for the owner. And
`_smoke-test-policy.md` gained *"if the harness cannot reproduce a construct's failure, the harness
cannot sign it off either"*.

**Two defects found while fixing the above — both ours, neither reported by the consumer.**

1. **`tf-emit.sh` validated the `miss-amend` allowlist meticulously and a `miss` record's own enums not
   at all.** Found by making exactly that typo while logging these entries: an invalid `miss_class`
   landed permanently on an append-only stream, invented a category in every distribution built on it,
   and **could not be corrected** — `miss_class` is not amendable and constraint 5 forbids editing the
   file. The emitter now refuses any value outside the closed vocabularies and prints why (SCHEMA
   **§5.5.7b**). *Two lines written during this session — that malformed record and a test record that
   leaked onto the live stream — were removed rather than left, because neither was ever a fact and a
   fabricated measurement on a stream whose purpose is honest measurement is worse than the deletion.
   Flagged for the owner rather than done silently.*
2. **`analyse_misses` honoured a stored `cost_attribution:"sole"` and skipped the report-time recount —
   in the headline column.** The emitter stamps attribution one record at a time, so a run closing nine
   misses writes `sole`, `shared:2` … `shared:9`; the **first** is `sole` because at that instant it was
   the only miss closed. The recount §5.5.3 exists to perform then short-circuited on it, so **one whole
   multi-miss window was reported as the measured cost of a single repair, once per multi-miss run,
   silently and upward.** On this repo it inflated `cost_sole_n` 2→3 and produced a
   `tokens_per_miss_measured` of 99,974 where the honest answer is *insufficient data (n=2)*.

**Constraint 1 narrowed — the consumer was right, twice.** `_metrics-emit-gate.md` said `tf-metrics.sh`
was flatly "owner-run" while the script's own header, `has_commit_hook()`'s docstring and
`metrics-report.md` §1 all said `--report` is agent-safe. It now reads: **owner-run in `--backfill-*`
modes only**; `--report` / `--rollup` / `--phases` are agent-safe. A consuming agent had twice declined
to run a procedure it was entitled to run.

### 2026-08-28 (6) — Claude-side review after the Codex + OpenCode passes: a stale YOLO flag had left this repo unattended-permissive for four days

Owner asked for a Claude-side verification after the Codex and OpenCode sessions, on the reasoning that those sessions had not touched Claude files but shared files could still have drifted. **Clean:** the `.tfcore/` → `.claude/commands/TechieFlow/` mirror is byte-identical for every agent and task (`diff -rq`, no output); all 8 hook scripts named in `.claude/settings.json` exist and parse; every framework `.sh` passes `bash -n` and every `.py` compiles; all 31 `opencode.jsonc` `{file:}` refs resolve; every public task and agent is registered (only the three `_`-prefixed shared rules are unregistered, correctly — they are includes, not commands); `block-git.sh` behaves correctly on all four verdicts. **Four defects, all fixed:**

**1. `tf-goal.sh` never turned YOLO off — the flag outlived the run (the serious one).** Line 345 writes `.tfcore/.session/yolo.json` via `tf-yolo.sh on --source goal`, and **no exit path removed it** — not goal-done, not max-cycles, not `--dry-run` (which exits *after* the flag is written), not Ctrl-C. `block-git.sh` line 40 treats that file's mere existence as YOLO. So a goal run silently leaves the repo in YOLO **forever**: `rm`/`rmdir`/`sudo` stop prompting, read-only git opens, and nothing on screen says so. This repo had been in that state since **2026-08-24T12:49Z** — the flag found on disk was `{"source":"goal","goal":"test goal"}`, a leftover from that day's `tf-goal.sh` smoke test, so **every interactive Claude session here for four days ran with delete-prompts suppressed**.

A scan of the other repos then showed it was not one repo's accident: **`AppManager` (goal, 2026-08-24), `TechieBlog` (agent, 2026-08-22 — six days), `TfLens` (agent, same day), `TrBlazeUI` (yolo, 2026-08-25)** were all still flagged on. That breadth exposed a **second, larger root cause**: `tf-yolo.sh done` — the sentinel `_yolo-mode.md` §Completion prescribes as the **last action of every run**, and which line 58 tells the agent to write even in a plain interactive `*yolo` — wrote the outcome file and **left the flag alone**. So nothing in the whole framework ever turned YOLO off except the owner typing `off` by hand. The well-behaved path leaked exactly as badly as the crashed one.

Three fixes, layered so each covers the case below it: (a) **`tf-yolo.sh done` now clears the flag** — the grant ends with the goal, and the supervisor reads `goal-done.json`, never the flag, so nothing stops early; (b) **`tf-goal.sh` clears its own flag on every exit path** — `clear_goal_yolo()` + `trap … EXIT INT TERM`, removing it **only when `"source":"goal"`** so a hand-set `*yolo` is never clobbered (this also stops `--dry-run`, which exits *after* the flag is written, from leaving one behind); (c) for a session killed before either runs, the on-disk flag **expires after 24 h** (`TF_YOLO_TTL_HOURS`, `0` disables) in `tf-yolo.sh`, `block-git.sh`, **and** `.opencode/plugin/techieflow.js`, so the two harnesses cannot disagree. Age comes from the file's mtime via `find -mmin` rather than parsing the ISO `since` field, because `date -d` does not exist on macOS and this repo is dual-homed. **`TF_YOLO=1` is checked first and never expires**, so a multi-day `tf-goal.sh` run sleeping through usage-limit windows is untouched. Verified end to end: fresh `on` allows read-only git; `done` clears it and the hook blocks again; a 30 h-old flag is ignored by both the hook and `status` (which now says `OFF (flag EXPIRED …)`) while `TF_YOLO=1` still wins; git writes stay blocked throughout. `_yolo-mode.md` documents all three (mirrored). Existence-means-on was never the bug — it is the documented contract and `off` always worked; **nothing ever called it**.

**2. `tf-goal.sh` line 151 executed a rules file instead of naming it.** The Codex policy note appended `` `.codex/rules/techieflow.rules` `` inside a **double-quoted** assignment — unescaped backticks are command substitution, so every Codex goal run tried to *run* the rules file (`syntax error near unexpected token 'newline'` to stderr) and substituted empty, shipping the agent a note reading "CODEX POLICY NOTE:  forbids every git/gh command". Survived `bash -n` because it is valid syntax, just not the intended one. Backticks escaped.

**3. The 2026-08-28 (4) Codex pass applied Codex's git policy to all three harnesses.** `PREAMBLE` (lines 128–139) is shared by claude/opencode/codex — the Codex-specific note is appended separately at 148–152, which is the right seam. The permissions line had been rewritten to *"Every git/gh command, including read-only diagnostics, is blocked in every mode"*, which is true only under Codex (`TF_STRICT_GIT=1`, set solely by `codex-adapter.py:72`). Under Claude and OpenCode read-only git **is** allowed in YOLO — per `block-git.sh`, `tf-yolo.sh`'s own ON banner, all four agent personas, `_status-update-gate.md`, `user-guide.md`, and README §12a — so the preamble was telling Claude goal runs to avoid something the harness permits. Restored to harness-neutral wording that defers to the per-harness note below it.

**4. The loose `/generate-html` Claude wrapper — the item 2026-08-28 (5) correctly left for the owner.** Confirmed stale (zero references to `tf-render-html.sh`; still the pre-TF-003 hand-authoring path). It is not merely a local command: `update-framework.sh` line ~400 force-overwrites `.claude/commands/*.md` in **every app** from this copy, so the drift shipped everywhere. Regenerated as *Claude header + the canonical `.tfcore/tasks/generate-html.md` body embedded VERBATIM* (verified byte-identical), matching how the OpenCode twin was fixed; the header now also warns that this file propagates.

**Field evidence for the `done` root cause, found while clearing the flags.** `TechieBlog`, `TrBlazeUI` and `TfLens` each hold a `goal-done.json` sentinel — written 35 min, 49 min and 4 h 04 min after their respective YOLO flags, the last being a full `*handoff-phase` completion summary. All three agents did exactly what `_yolo-mode.md` §Completion prescribes, ran `tf-yolo.sh done complete "…"` with a real summary, and the flag stayed on regardless, for 146 h, 72 h and 6 h. **Three for three: every repo that finished its run correctly still leaked.** The compliant path leaked as badly as the crashed one — which is the whole argument for fixing it at `done` rather than only at the supervisor. All five flags are now cleared (`TfLens` last, at the owner's instruction once its sentinel confirmed the run had finished).

**Recorded on the miss stream** (framework repo — no checklist to demote, so records only, per `log-miss.md` §4): **MISS-14** the unclosed YOLO grant (`partial-implementation` / `src` / **major** / `missing-checklist-item` — nothing ever specified that the grant must end with the run; `origin_confidence: unknown`, as no `runs.jsonl` records exist for the 2026-08-21/24 sessions that wrote this code); **MISS-15** the backtick command substitution and **MISS-16** the Codex policy in the shared preamble (both `wrong-behaviour` / `src` / minor, both **`linked`** to the Codex adapter review's run `2026-08-28T13:01:24Z`, `gpt-5.6-sol` — the maintenance log's 2026-08-28 (4) entry names *"stale unattended CLI syntax"* and *"contradictory Codex YOLO git wording"* as that review's own fixes, which is what pins the attribution rather than a guess between two candidate runs); **MISS-17** the stale Claude `/generate-html` wrapper (`partial-implementation` / `config` / major / `insufficient-verify-method`, matching its OpenCode twin MISS-12's classification). MISS-17 is logged as its own record rather than collapsed into MISS-12 because MISS-12 had already been closed `Verified` while half the defect — the twin that `update-framework.sh` ships to **every** app — was still live. All four closed `miss-fix` / `Verified` against this session's `fix-issues` run; `cost_attribution: none` on all four, correctly, since a framework repo has no REQs for the window to attach to. MISS-16's `missing-checklist-item` is now actually answered: `tf-goal.sh` carries a comment above `PREAMBLE` stating that it is harness-neutral and that per-harness claims belong in the block below — the rule existed only as a code seam before.

**Then the owner rejected `cost_attribution:"none"` on those four records — and was right (MISS-18).** The fix run had a real measured window (`tokens_scope:"main"`, 71,767 output tokens, 10.2 M cache read, `claude-opus-5`) and had been spent on those four misses and nothing else, so calling it unattributable discarded a measurement the stream had already taken. The cause was one unhandled branch: `tf-emit.sh` derives the divisor from the fix run's `reqs_touched`, and **a `framework` or `docs` repo has no REQs at all**, so `len(touched) == 0` fell through to `else: "none"`. That contradicts §5.5.3's own definition of `none` — *"tokens_scope was none, or fix_run_id matched no run record"* — neither of which was true. **The cost of a framework fixing its own misses was structurally zero, permanently.** Exactly the blind spot shape of the `project_type:"framework"` defect fixed earlier the same day: a derivation keyed on something apps have and the framework does not. It also explains why the Codex session had hand-written `cost_attribution:"shared:4"` on its own records, in violation of constraint 10 — the derived field was wrong, so it was overridden by hand rather than fixed at source, which is precisely the "attribution is looked up, never typed" principle inverted.

Where `reqs_touched` is empty the divisor is now **the number of distinct misses that run closed** (`miss_id`s sharing the `fix_run_id`). That count is not knowable at emit time — an append-only stream writes one `miss-fix` at a time, so a run closing four stamps `sole`, `shared:2`, `shared:3`, `shared:4` and only the last is right — so **`tf-metrics.sh` recomputes it per `fix_run_id` at report time** and does not trust the stored value (§8: derived metrics are computed, never stored). That is what makes the fix retroactive: **no record was edited and nothing was backfilled**, yet all four now read `shared:4` (≈17,942 output tokens per miss), because the divisor was countable from the stream all along. `--report` prints a `recovered` line naming how many windows the corrected derivation reclaimed, so the jump reads as a fixed derivation rather than as work suddenly costing more. Logged as **MISS-18** — `partial-implementation` / `src` / **major** / `missing-checklist-item` (§5.5.3 enumerated three cases and never said what an empty `reqs_touched` means), **`found_by: owner`** — the only miss in this session the owner caught rather than the review.

**Propagated to all 19 repos.** `update-framework.sh` run against every repo carrying a `.tfcore/`; all 19 succeeded and were verified to carry all six changes (`tf-yolo.sh` expiry, `tf-goal.sh` trap, the regenerated `/generate-html` wrapper, `tf-emit.sh` cost derivation, `tf-metrics.sh` recomputation, the OpenCode plugin's TTL). Two pre-existing legacy-pointer warnings surfaced and were **not** touched, being owner-owned content the script deliberately never edits: the two `AI-First-Development-*.html` files in `AI-First-Playbook-Source-PRIVATE`, and `docs/TechieFlow-TrBlazeUI-Feedback.md` in `TrBlazeUI`, all still naming `.bmad-core` / `/BMad:` / `bmad-master`.

**Also fixed, owner-reported:** the `claude` CLI was printing a permission-rule warning on every launch here — `.claude/settings.local.json` carried `Bash(ls *.md *.slnx global.json)`, whose `*` sits *before* more command text and therefore also matches inserted options. Replaced with `Bash(ls:*)`. A scan of the other 118 allow rules found no second instance of that pattern.

### 2026-08-28 (5) — OpenCode-harness review: the loose `/generate-html` wrapper still taught the hand-authoring path TF-003 removed

Reviewed every OpenCode surface after reading this file end to end: `opencode.jsonc` (all 31 `{file:}` refs resolve; every public task registered — only the four `_`-prefixed shared includes are unregistered, by design), the `.claude/commands/TechieFlow/` mirror (byte-identical to `.tfcore/tasks/` + `agents/`, `diff -rq` clean), `.opencode/plugin/techieflow.js` (guard bridge, YOLO `permission.ask`, session telemetry, stale-HTML nudge — all consistent with the documented behaviors), the 19 `.agents/skills/techieflow-*` wrappers (thin pointers at the canonical tasks, generated by `tf-codex-bind.py` — no drift possible), and the two NuGet persona copies in `.opencode/command/` (both carry the 2026-08-15 Docker NuGet preflight; library-owned, not edited).

**One real defect:** the loose `/generate-html` wrapper `.opencode/command/generate-html.md` was a stale pre-2026-08-27 copy. The 2026-08-27 TF-003 pass rewrote §2 of the canonical task to mandate `bash .tfcore/utils/tf-render-html.sh` and to forbid hand-authoring, and re-synced the `.claude/commands/TechieFlow/` mirror — but nobody regenerated the *loose* wrapper that embeds its own copy of the task body. It still read *"Use the Write tool to create the sibling HTML"* and carried the full 8-step hand-authoring recipe. Because `/generate-html` is a top-level OpenCode command, an owner typing `/generate-html docs/X-UsageGuide.md` would have steered the agent straight back into the 75–80k-token hand-authoring path TF-003 removed — while `opencode.jsonc`'s registered `techieflow:tasks:generate-html` (a `{file:}` ref, always current) pointed at the renderer. Two doors into the same command, opposite doctrine.

**Fix (OpenCode only, per the session's mandate):** the wrapper regenerated as *per-harness header + the canonical task body embedded VERBATIM* (verified byte-identical after the header via `diff`). The header keeps its frontmatter `description` + the plain-paths (no `@`) note; the old OpenCode-specific rewrite of the invocation examples was dropped — the canonical task body itself now documents both harnesses' forms, and that local rewrite is exactly what made the wrapper look maintained while its §2 rotted. The header now states plainly: *this file embeds `.tfcore/tasks/generate-html.md` verbatim — regenerate it whenever that task changes; do not edit the embedded body here.* No `.tfcore/` file changed, so no mirror re-sync was needed and `update-framework.sh` propagation is unaffected (the loose wrapper is framework-source, not a deployed artifact).

**Session miss, reverted:** the session ALSO regenerated `.claude/commands/generate-html.md` (the Claude twin, same staleness) — outside its OpenCode-only mandate. The owner ordered it reverted; restored byte-exact (the pre-edit diff fully determined the original, and the post-revert diff against the canonical task reproduces the original three hunks exactly). **That wrapper's staleness is real and remains OPEN** — it still teaches the hand-authoring path — but fixing it is the owner's call (or a Claude-side session's), not something an OpenCode-scoped session does unilaterally. The overreach is logged in the framework's own miss stream (`instruction-ignored`; see `docs/metrics/misses.jsonl`) at the owner's instruction, via `*log-miss`'s record-only path (§4 carve-out — no checklist in this repo). **Owner action:** restart any open OpenCode session to load the refreshed wrapper; decide separately when/how to fix the Claude twin.

### 2026-08-28 (4) — Codex adapter review: nested-directory hooks and protected-file deletion fixed

Reviewed the implemented Codex adapter against installed `codex-cli 0.150.1` and the current official Codex manual. Two implementation defects and two documentation inconsistencies were confirmed. **Hook launch path:** `.codex/hooks.json` invoked `python3 .tfcore/hooks/codex-adapter.py ...`; Codex runs hook commands with the session cwd, so every hook failed when a session started in a nested project directory. Each command now resolves the repository root before launching the adapter, matching the official hook guidance. **Protected delete bypass:** `codex-adapter.py` parsed only `*** Update File:` and `*** Add File:` sections; an `apply_patch` containing `*** Delete File: PROJECT-STATUS.md` or `*-Checklist.md` skipped both guards. Delete sections are now parsed and those canonical protected documents are denied directly. **CLI/docs:** `CodexChanges.md` still showed the rejected `codex exec --ask-for-approval never` form even though `tf-goal.sh` had already moved to `-c approval_policy="never"`; the example is corrected. **YOLO policy:** the goal preamble allowed read-only git while its Codex continuation note and the repository-wide policy forbade every git/gh command; it now states one policy consistently. Syntax, JSON/TOML parsing, nested-cwd hook launch, git-command denial, protected-delete denial, and non-protected patch allowance were re-tested. Hook-definition hashes changed, so owners must review/trust the refreshed hooks after deploying them.

### 2026-08-28 (3) — TfLens TF-005: the append-only rule named a remedy the stream did not implement (+ TF-004)

**Reported by the TfLens team, and the diagnosis was theirs, not mine.** They also corrected their own first draft of it, which is worth recording: the entry originally read as *"`log-miss` omits `why_missed` while the emit gate requires it"*, and that is false — `log-miss.md` carries the field in four places. The timeline settles it: their `*log-miss` run finished at **07:13:02**; `update-framework.sh` added `why_missed` at **07:17:47**. **A field that does not exist yet cannot be omitted**, so neither the task nor the agent missed anything, and their `instruction-ignored` self-diagnosis was withdrawn correctly. (Filed as TF-005 rather than TF-004 — that id was already taken.)

**What they actually hit is real, general, and was a defect in a *rule* rather than in a field.** `_metrics-emit-gate.md` constraint 5 says *"if a record is wrong, the correction is a **new record**, never an edit"* — and `misses.jsonl` had **no record kind that could carry a correction**: `miss` opens, `miss-fix` closes, and re-emitting a `miss` is barred by the §5.5.4 collapse rule (and would have double-counted, which is exactly what collapse exists to prevent). So a field left `null` was **unreachable**: leave it empty forever, or break constraint 5. The only way to give the framework the `why_missed` it now asks for was to violate the rule that protects the stream. They presented the conflict instead of deciding it, and the owner authorised a two-line in-place edit as a one-off.

**Fixed with a third record kind, not with a licence to edit.** `kind:"miss-amend"` (**SCHEMA §5.5.7**) + `bash .tfcore/utils/tf-emit.sh --amend <miss_id> <field> <value>`:

- **It may set a field that is `null`; it may never overwrite one that is not** — including a value an earlier amend set. That single invariant is what keeps it inside append-only *in substance* and not merely in form: it completes a record rather than altering a fact, every earlier state of the stream stays true, and a reader that ignores `miss-amend` records entirely still sees nothing false — only less.
- **The boundary that makes an amend safe, and the part worth remembering: a judgement may be completed, an observation may not.** `why_missed` is a classification a reader can still make honestly next week. `found_gate` is a fact about a run that is over — which is §3.5's *"never backfill the old records with a verdict they never had"* seen from the other side. Everything the emitter derives (`origin_model`/`origin_harness`/`origin_confidence`, `cost_attribution`, every token/cost field) is **excluded outright**, so the kind can never become a back door onto attribution or cost. Allowlist today: `why_missed` alone; the extension rule is written down so the next field is a one-line change rather than a re-argument.
- **Two doors, one enforcement.** `--amend` validates and appends; a hand-written `miss-amend` piped onto the stream faces the identical checks in `enrich_miss()` and is **dropped** if it fails them. Refusals **print** rather than failing silently (an agent that believes it recorded a correction and did not is worse off than one told no), and everything still exits 0 — telemetry has no veto, and neither does a refused amend.
- **Their cheaper alternative was taken as well, not instead.** `tf-metrics.sh` gained **`FIELD_SINCE = {"why_missed": "2026-08-28"}`** beside the existing `LATE_GATES` table: a miss written before an optional field existed leaves that field's denominator and is **reported separately**. The two fixes cover different cases — the amend path handles records where the answer is still known; the floor handles records nobody can honestly assess any more. Without the floor, every future optional field would make the practice look worse the day it ships.
- **Constraint 5 was rewritten to name *which* new record carries which correction** (a later `gates.jsonl` verdict supersedes; `miss-fix` closes; `miss-amend` completes) **and to say plainly: if none of them fits, stop and report it as a framework defect rather than editing the file.** That is precisely what TfLens did, and it is the behaviour to keep — the rule was fixed because someone refused to quietly work around it.

**Verified end to end** on a scratch repo: fills a `null` ✓ · refuses an overwrite ✓ · refuses a second amend of the same field ✓ · refuses a value outside the vocabulary ✓ · refuses a non-amendable field (`origin_model`) ✓ · refuses an unknown `miss_id` ✓ · a hand-written overwrite on the piped path is dropped, stream unchanged ✓. Reader side: amendments folded before counting, orphan amends counted and never applied (including a merged-stream `origin_model` amend), `2 of 2 assessed` with the pre-field record excluded and stated, and the escape warning still firing — now naming `--amend` as the remedy — for an escape that *could* have carried the field. Regression: normal `miss` / `miss-fix` emit, `--next-miss-id`, `--open-miss` and this repo's own `--report` all unchanged.

**Also fixed the same pass — TF-004 (Low).** `tf-render-html` refused **any** file ending `-Checklist.md`, including a human deployment runbook the owner had asked for by name. The §0 ban is about `docs/{AppName}-Checklist.md`, the agent's Requirements Status document — a deployment, release or QA checklist merely shares the word. The false positive matters more than it looks: the workaround is a rename round-trip, and the *easy* wrong answer is to hand-author the HTML, which is the exact path TF-003 removed. Now **content-identified** (their own preferred option): the name must match **and** the file must carry `## Requirements Status` or the template's `SINGLE SOURCE OF TRUTH` marker. Verified against TfLens's real checklist (still refused, exit 2) and a runbook fixture (renders).

**Files:** `tf-emit.sh` (`--amend`, `_AMENDABLE`, `_amend_ok()`, drop-on-refusal in the append loop, header) · `tf-metrics.sh` (`AMENDABLE_FIELDS`, `FIELD_SINCE`, amendment folding, `_eligible()`, four new keys, report block) · `tf-render-html.py` (`is_requirements_checklist()`) · SCHEMA §1/§5.5/§5.5.6/**§5.5.7**/§8 · `_metrics-emit-gate.md` (constraint 5 + the writer table + the `why_missed` block) · `log-miss.md` (complete an open record instead of discarding what the owner just said) · `metrics-report.md` + template §5 · `install-metrics.sh` (generated `docs/metrics/README.md`) · `WORKFLOW.html` §17 (new subsection, rev 2) · `README.md` §17b · `docs/TechieFlow-Telemetry-Guide.md` §3.5 **+ `.html` re-rendered** · the three `docs/Miss-Telemetry-*.md` design records · `docs/TfLens-TechieFlow-Feedback.md` (resolution section; TF-004/TF-005 marked fixed) · Claude mirror re-synced byte-identical (`diff -rq` clean for `tasks/` and `agents/`).

**Deployed to all 19 WSL repos the same day** — TfLens first at the owner's instruction, then the remaining 18 in two batches. All rc=0, all reached "Framework updated"; a per-repo audit confirms `--amend` in `tf-emit.sh`, `FIELD_SINCE` in `tf-metrics.sh`, SCHEMA §5.5.7, `is_requirements_checklist()` in `tf-render-html.py`, the amend text in `_metrics-emit-gate.md` + `log-miss.md`, a byte-identical Claude mirror and a seeded `misses.jsonl` in **all 19**. Live smoke in TfLens: the deployment runbook that TF-004 blocked **renders** (37.7 KB, 13 H2) while `TfLens-Checklist.md` is still refused with exit 2, and `--amend` on their `MISS-TfLens-20260828-01` correctly **refuses** because the in-place edit already set the field. Refusal path re-checked in three more repos: exit 0, nothing appended. Two pre-existing advisories unchanged and deliberately not auto-edited (AI-First-Playbook-Source-PRIVATE and TrBlazeUI carry owner-authored files referencing the legacy layout).

**Both defects were logged as misses in the framework's own stream** — at the owner's prompting, and the prompt was fair: the whole point of the miss stream is that a defect becomes a record rather than a maintenance-log paragraph, and a framework's own misses count exactly as much as an app's. `MISS-TechieFlow-20260828-05` (TF-005 — `spec-contradiction` / `architecture` / major / `why_missed: missing-checklist-item`: nothing in the design's acceptance said *the correction path the doctrine promises must exist for this stream*) and `-06` (TF-004 — `wrong-behaviour` / `src` / minor / `insufficient-verify-method`: the 2026-08-27 renderer validation did check "checklist refused", but only against the canonical checklist, so no check could have caught the over-broad suffix match). Both `found_by:"library-feedback"` — the first records to use that value, and the consumer-feedback loop is now a measurable source. Both closed `Verified` via `--fixed`. **Attribution came out `unknown` on both, deliberately:** the framework's own maintenance sessions are not phase runs, so `runs.jsonl` had nothing to link to; naming a `build-phase` that never ran would have been an invented attribution, and the emitter nulled the model instead. Record-only path (no checklist, no `PROJECT-STATUS.md` in this repo) — the §4 carve-out written for exactly this case, exercised for the first time.

**Doc audit after the fix, since a third record kind invalidates prose written for two:** `Miss-Telemetry-TfLens.md` gained the `miss-amend` dedupe key, a third table + index + purge in §3.3, read-time folding in `RebuildAsync`, and six new amend-folding tests plus an eligibility-floor test in §3.8; `Miss-Telemetry-AI-First-Playbook.md`'s `playbook-miss.mjs` row gained `amend`; `Miss-Telemetry-TechieFlow.md` §4.2 and §6 now say plainly that the design shipped three kinds and that an amend is **not** a licence to edit. `docs/TfLens-TechieFlow-Feedback.md` gained a **"What changes on YOUR side"** pick-up list (drop the rename round-trip; their two records need nothing because an amend cannot overwrite; the three-kind parser, read-time folding, `FIELD_SINCE`, the two open-predicates and the four new parity keys when they build `/misses`) and was **copied into `/mnt/c/1MyCode/TfLens/docs/`** so the team reads it where they work — the two copies were byte-identical beforehand, so nothing of theirs was overwritten.

**Owner action:** the **Mac clones** still need `update-framework.sh <repo>` — the deployment above covered the Windows/WSL side only, and `.tfcore/` is gitignored in app repos so a pull does not carry it. Restart any open Claude Code session in a refreshed repo so the new task definitions load.

### 2026-08-28 (2) — rollout begun, and the rollout found a classification bug: every greenfield project was born `docs`

**The framework now measures itself.** The owner ran `install-metrics.sh .` and `tf-metrics.sh --backfill-commits .` here: `project_type: framework` resolved structurally (nothing written to `core-config.yaml`, per the carve-out in the entry below), the `pre-commit` hook installed, and **30 commit records reconstructed back to 2026-06-25** — the repo's whole history, which had been in the log all along and never asked for. With the `SessionEnd` hook already collecting (11 sessions, 2.25M tokens), all five streams are live in this repo.

**Worth restating because it was mis-scoped once already:** four of the five streams need **no version-control hook at all** — `runs`/`gates`/`misses` come from `tf-emit.sh` in the phase tasks, `sessions` from the `SessionEnd` hook (a harness hook, not a VCS one). Only `commits.jsonl` uses `.git/hooks/pre-commit`, and only for commit volume and cadence; nothing in the miss data depends on it. And even that hook is optional — `--backfill-commits` reconstructs the identical records perfectly at any time. Added to the Telemetry Guide FAQ.

**Then TfLens was refreshed first, and its report exposed a real defect.** TfLens was classified **`project_type: docs`** while carrying **225 gate records including visual gates** — a type whose own definition in SCHEMA §1 says gates cannot fire, and whose figures never pool with the apps it belongs beside (§6). Not a one-off: `scaffold-greenfield.sh` runs `install-metrics.sh` **at scaffold time**, when a greenfield repo is by definition docs-only (day-1 documents exist, `src/` does not). `detect_type()` correctly answers `docs`, writes it, and "auto-detected once, then never re-guessed" freezes it. **Every greenfield project is born `docs` and stays there until somebody notices.** A survey of all 20 instrumented repos found TfLens the only casualty so far — the others are brownfield or were refreshed after their source existed — but the hazard fires 100% of the time on the owner's primary flow.

**Fix, deliberately narrow:** `install-metrics.sh` now re-examines **`docs` alone** on a later refresh, and **only upgrades**. Once real heads or a published package appear, the tree has answered a question that was unanswerable at scaffold time. `app`/`library`/`framework` are never re-guessed, `--type` always wins, and a genuine docs repo never grows a head so it is never touched (verified against Sevak: untouched; TfLens: `docs` → `app`).

**The half of it that must NOT be "fixed":** the 225 records already written keep `project_type:"docs"`. The streams are append-only and corrections happen at **read time**, never by rewriting history (§6) — so a reclassified project legitimately appears under **both** segments, which §6 forbids pooling. Silently, that makes one project look like two with no clue why. `tf-metrics.sh --report` now **states the split** whenever a repo's current classification disagrees with the classification on its own records, and says to read each segment as a *period* of the project rather than the whole of it. Verified: prints for TfLens, silent for TechieBlog.

**TfLens refresh result:** `log-miss.md` deployed, `misses.jsonl` seeded, Codex adapter regenerated (9 agents / 19 skills), Claude mirror byte-identical, `opencode.jsonc` refreshed (old → `.bak`), classification upgraded `docs` → `app`. Its own report now reads `TfLens app · gates 225 · runs 6 · sessions 6 · commits 9 · misses 0`.

**Also demonstrated in passing:** `block-git.sh` refused a `bash` heredoc that merely *contained* the word "git" while writing this documentation, and its message named the right remedy (use Write/Edit, which is the standing tool-preference rule anyway). The guard is behaving exactly as designed — including its deliberate over-broad matching.

### 2026-08-28 — MISS TELEMETRY: a fifth stream that records what an agent missed, who missed it, and what fixing it cost

**Owner-reported, and the sharpest framing of it yet:** *"the AI agent in the build phase misses the requirements — not only build, even design phase or any other phase — and there is no way to document those problems, and no way to identify how many tokens or how much money is spent on fixing those misses."*

**The gap, stated precisely, because three of the four questions were nearly answered already.** `gates.jsonl` answers "did REQ-X fail" and `gate:"escaped"` answers "did anything catch it". Neither answers **which phase introduced it**, and nothing at all answered **what the repair cost**. Four concrete holes:

1. **`gates.jsonl` only fires at verify.** It is written by `verify-phase` §6a and `triage-issues` §6a. A miss found during `*build-phase` — the builder reads the checklist and discovers the BRD never specified the export screen — produced **no record of any kind**. Design-phase misses were invisible end to end, which is exactly the case the owner named.
2. **`escaped` is a detection axis, not an attribution one.** It says "no gate caught it", never "which phase let it through". That design is right and is untouched.
3. **There was no unit of work called "a miss."** `gates.jsonl` is a *verdict* stream — one record per REQ per verify run, append-only. A miss has a lifecycle across runs, and bolting lifecycle state onto a verdict stream means editing records, which SCHEMA §6 and `_metrics-emit-gate` constraint 5 forbid outright.
4. **Cost was per-run and unsplittable.** `tf-emit.sh` enriches a run with the token window between `started`/`ended`; that window belongs to the *run*. A `fix-issues` run touching five REQs produced one number for all five, and nothing apportioned it.

**The fix: `docs/metrics/misses.jsonl` (SCHEMA §5.5)** — the first stream carrying **two record kinds**, `miss` (opened) and `miss-fix` (closed), linked by `miss_id`, so a lifecycle is expressed without ever rewriting a record. §1's `kind` rule was amended deliberately from "must match the stream file" to "must be one of the kinds the stream file declares".

**Three design moves carry the whole thing, and each removes a judgement from the agent rather than trusting it:**

- **Attribution is looked up, never typed.** An agent supplies `origin_phase`, `origin_agent` and `origin_run_id`; `tf-emit.sh` resolves `origin_model` / `origin_harness` / `origin_confidence` from the matching `runs.jsonl` record and **forces the model to `null` when the lookup fails, overwriting whatever was supplied.** Same rule as `harness` (a shared task template cannot know it), sharper consequence: a per-model miss rate built from guesses is a routing decision made on invented evidence, and nothing in the output would reveal it. `origin_confidence` (`linked` / `inferred` / `unknown`) became the **third provenance separation** in §6.
- **Cost is copied, never computed — and never silently apportioned.** A `miss-fix` carries only `fix_run_id`; the emitter copies that run's already-enriched window and derives **`cost_attribution`** from its `reqs_touched`: `sole` (the run fixed one REQ — a real measurement), `shared:<n>` (equal division — arithmetic, not measurement), `none` (no window; a miss fixed inline cannot be costed, and is printed as such rather than dropped). `tf-metrics.sh` prints measured and apportioned as **separate columns and has no code path that blends them**.
- **One defect is one miss.** `--open-miss <REQ>` is the collapse check (§5.5.4): a REQ that fails three verify passes collapses onto the open record unless the `miss_class` changes. Without it the miss count would measure retry patience, not quality.

**The money question, answered honestly and written down so it stops being re-derived:** OpenCode reports **real provider dollars**; **Claude Code and Codex carry `cost_usd: null` permanently** — no cost source exists on either, and no rate card is applied anywhere in this framework to make a dollar figure appear. Tokens are the honest figure everywhere else. (TfLens already owns the labelled-estimate path for pricing tokens; that stays a read-time concern and never enters a stream.)

**Six front doors, ordered by volume:** `verify-phase` §6a (every failing gate also opens a miss — the zero-effort majority) · `build-phase` **§4a, new** (specification gaps: `miss_class:"unspecified-gap"`, the design-phase capture that had no home) and its FIX-mode close · `triage-issues` §6a (`found_by:"owner"`/`"production"`, alongside the unchanged `escaped` record) · `fix-issues` §6a (the `miss-fix` writer; run record emitted **first** so the window exists to copy) · `amend-docs` §7a (only when the docs *should* have said it — a change of mind is scope arriving late, not a miss) · and the **new `*log-miss` command**.

**`*log-miss {App} "<what was missed>" [--fixed]`** (`.tfcore/tasks/log-miss.md`) is the 20-second front door and the direct answer to *"there is no way to document the issues"*. `*triage-issues` boots the app and reproduces before it writes a word — right for UAT triage, far too heavy for one sentence — so one-line misses became a chat message, then a Remark if the owner was patient, then nothing. **An unrecorded miss is the entire problem.** `*log-miss` classifies, attributes, writes the record *and* the checklist line (demotion with a dated `⚠ miss` remark, or a new `Planned` row with acceptance), and never boots, reproduces, or touches `src/`.

**A latent defect found and fixed on the way in: the framework repo could not classify itself without corrupting every app made from it.** `install-metrics.sh` detects `framework` correctly, but writing `metrics.project_type: framework` into `.tfcore/core-config.yaml` would have been fatal — the scaffolds copy `.tfcore/` with `rsync -a --ignore-existing`, so that value lands verbatim in every new app, and an existing classification always wins over the heuristic. Every app scaffolded afterwards would have been silently misclassified as `framework`, and pooled wrongly in every segmented figure. Fix: the framework is detected **structurally and authoritatively** — `scaffold-brownfield.sh` beside `.tfcore/tasks/` is the framework template and nothing else can be — checked ahead of `core-config.yaml` in `tf-emit.sh` `_project_type()` and `tf-metrics.sh` `project_type()`, with `install-metrics.sh` now writing nothing in that case and saying why. Verified: a fresh non-framework repo still classifies normally (`docs` on a skeleton with no `.csproj`), and this repo now reports `framework` with its `core-config.yaml` untouched.

**Files:** SCHEMA §0/§1/§5.5/§6/§8/§11 · `tf-emit.sh` (+`misses` stream, `--next-miss-id`, `--next-fix-attempt`, `--open-miss`, `enrich_miss()`) · `tf-metrics.sh` (+`analyse_misses()`, `print_misses()`, the two exclusions enforced in code) · `install-metrics.sh` (fifth stream + the framework carve-out) · `_metrics-emit-gate.md` (constraint **10**) · `verify-phase` / `build-phase` / `triage-issues` / `fix-issues` / `amend-docs` · new `log-miss.md` · `flow-master.md` (command, help, deps, REQUEST-RESOLUTION, a "A MISS IS A RECORD, NOT A SENTENCE" core principle) · `metrics-report.md` + its template (new §5) · `opencode.jsonc` · `tf-codex-bind.py` (regenerated: 9 agents, 19 skills) · Claude mirror re-synced byte-identical · `WORKFLOW.html` §17 + TOC + quick-refs + FAQ · `README.md` §7.13 + §17/§17a · `docs/TechieFlow-Telemetry-Guide.md` §3.5. `.gitattributes` needed **no** change — all three scripts already manage `docs/metrics/*.jsonl text eol=lf merge=union`, which covers the new file by glob.

**Verified end to end** on two throwaway repos: id issue → collapse check (open, then silent on re-verify, then empty after a `Verified` close) → `shared:3` vs `sole` derived correctly from `reqs_touched` → a fabricated `origin_model` overwritten by the looked-up one → an unlinked origin downgraded to `inferred` with the model nulled → the report refusing every figure under n=3 and printing both exclusions with the numbers they bound.

**Design records (not online — in `docs/`):** `docs/Miss-Telemetry-TechieFlow.md` (this work), `docs/Miss-Telemetry-TfLens.md` (the sixth report page, the two-kinds parser change, the apportioned-cost result type), `docs/Miss-Telemetry-AI-First-Playbook.md` (the team edition — OpenCode-only so real dollars throughout, `misses.ndjson` durable and committed rather than inside the rotatable `events.ndjson`, `found_phase_gate` per SCHEMA §11, `actor` aggregate-only, and its **`why_missed`** field flagged as a candidate to port back here). **Neither TfLens nor the Playbook is implemented** — this session covered the framework only; TfLens ignores stream files it does not know, so there is no coordination window.

### 2026-08-27 — python3 made a hard prerequisite, and the OpenCode/Codex claims VERIFIED against the real binaries (one broken flag found)

Owner hit *"Python not present"* running a scaffold on the Mac, and asked — fairly — whether the OpenCode and Codex work had actually been checked against those products rather than against this repo's own prose. **It had not been.** Everything about OpenCode merge order and dead `{file:}` refs came from DECISIONS.md 2026-08-19/20, repeated on trust. Both tools are installed locally (opencode **1.18.19**, codex-cli **0.149.1**), so it was verifiable, and now is.

**(a) python3 is a HARD prerequisite in all three scripts.** It was only ever a soft `|| echo "⚠ … (python3 required)"` after `tf-codex-bind.py`, so a Mac scaffold without python3 **completed looking successful** while leaving the repo with no Codex bindings and — worse — no working guard hooks, which fail OPEN by design. Now `tf_ensure_python3()` in `scaffold-greenfield.sh`, `scaffold-brownfield.sh` and `update-framework.sh` detects it and installs via the platform's own package manager: `brew` on macOS (with `xcode-select --install` / python.org guidance when Homebrew is absent), and `apt-get`/`dnf`/`yum`/`pacman`/`zypper`/`apk` on Linux. Prints the exact command before running it; `TF_NO_INSTALL=1` reports only; a still-missing python3 **aborts** rather than continuing into a silently unguarded repo. Branch selection tested for macOS-with-brew, macOS-without-brew, Linux-with-apt, and the refusal path.

**Deployed to the two broken repos the same day.** `update-framework.sh` run on **AstroLyfe** and **TrBlazeUI**: both root `opencode.jsonc` files audited `refresh` (no project-only content), replaced from the template, old files kept as `opencode.jsonc.bak`; `.claude/settings.json` refreshed to the current guard set on both. **Verified fixed with the real binary** — `opencode debug config` now loads cleanly in both (exit 0), returning all six agents (`flow-master`/`flow-analyst`/`flow-architect`/`flow-verifier`/`trblazeui`/`techierag`) and 61–62 commands, with the `git commit*`/`push*`/`add*`/`rm*` denies armed. Before the run both failed outright on `bad file reference`.

*Second follow-up — a regression I introduced and caught here:* the new diagnostics used `printf | grep | while`, and this script runs under `set -euo pipefail`, where a grep that matches nothing fails the pipeline and **aborts the whole script**. So on any repo with no dead refs (i.e. every healthy one) `update-framework.sh` exited 1 right after the opencode step, silently skipping everything below it: the Codex adapter, `.agents/skills/`, WORKFLOW.html, the `.gitignore` block, metrics and `.gitattributes`. It looked like a clean run because the visible output ends with an ordinary line. Fixed by collecting the diagnostic lines into variables with `|| true` and looping over a here-string — no grep in a bare pipeline. Guarded both ways: healthy repo → rc=0, reaches "Framework updated", Codex step runs; repo with dead refs → rc=0 and the RESOLVED line. **Lesson for this file: `grep` in a pipeline is unsafe under `pipefail`; assign with `|| true` first.**

*Follow-up fix from watching that run:* the dead-`{file:}` warnings printed **after** the refresh line, because the audit inspects the file as it was before the step — so a successful repair read on screen as "still broken". They are now reported as `✔ N dead {file:} ref(s) RESOLVED by the refresh` when the file was just replaced, and only as live `⚠` warnings when it was preserved; the bare-`bash:allow` warning is likewise suppressed once the file is gone. Verified both ways (a repo now current → silent; a staged copy of AstroLyfe's old file → the RESOLVED line).

*Renderer bugfix caught by a post-deploy smoke test:* `tf-render-html.sh --out=DIR` failed with a bare `ENOENT` when the target directory did not already exist — it wrote the file without creating the path. `--out` now `makedirs(exist_ok=True)`; the default sibling-of-source path is unchanged. Verified both (nested new dir, and default). Redeployed to all 19.

**Rolled out to every managed repo (19 total).** After AstroLyfe and TrBlazeUI, the remaining **16** were dry-run then updated: all rc=0, all reached "Framework updated". Seven carried a stale root `opencode.jsonc` (AppStudio, TrSetup, TrStudio, XVault, SpinSins, TechieBlog, TrTools) — every one audited `refresh` (no project-only content), replaced from the template, old file kept as `opencode.jsonc.bak`; all seven now byte-identical to the template. The other nine (AI-First-Playbook-Source-PRIVATE, AppManager, CmpTools, DataExtractor, DataStudio, Lekhak, Sevak, TrGoalMan, Xpenser) have no root file and were unaffected by that step. Verified afterwards: all 19 carry `tf-render-html.sh`, the `tf-goal.sh` `approval_policy` fix, `tf-opencode-audit.py` and 18 Codex skills; a sweep of every root and framework-owned `opencode.jsonc` across all 19 found **zero** dead `{file:}` refs; and a live `opencode debug config` in TechieBlog loads clean (9 agents, 61 commands, git/gh denies armed). One pre-existing advisory left alone: the Playbook source's own `AI-First-Development-*.html` still reference the legacy BMAD layout — owner-authored content the script deliberately does not edit.

**(b) OpenCode — all three load-bearing claims CONFIRMED on 1.18.19**, via `opencode debug config` / `debug agent`:
- **`.opencode/opencode.jsonc` wins over the root file on conflicting keys.** Conflicting `model`, `permission.bash["git *"]` and `agent.shared.description` all resolved to the framework copy. It is a *deep* merge — `agent.shared.model`, set only in the root file, survived. `instructions` arrays concatenate (root first); `agent` maps merge. So the 2026-08-20 §5 claim holds, and yesterday's root-`opencode.jsonc` refresh rests on verified ground.
- **A dead `{file:}` ref hard-fails the ENTIRE config load.** `Error: Configuration is invalid … bad file reference … does not exist`, exit 1 — the valid agents and commands in the same file are lost with it. Reproduced in the two real repos: **AstroLyfe and TrBlazeUI genuinely fail to load their OpenCode config today.** That was asserted yesterday; it is now demonstrated.
- **A bare agent-level `"bash": "allow"` really does void the root denies.** `debug agent` prints the resolved rule list in order: the `loose` agent gets root's `* allow / git * deny / gh * deny` followed by its own `* allow` **appended last**, so last-match-wins makes `git commit` allowed. The `strict` agent, which repeats the full deny map, ends on `git * deny`. The template's "every agent repeats the full deny map" rule is necessary, and `tf-opencode-audit.py` targets exactly the right shape.

**(c) Codex — mostly confirmed, and ONE REAL DEFECT found.**
- **Project-level `.codex/` is genuinely supported.** The binary documents *"Project `.codex/config.toml`: settings for a trusted repository, including sandbox, MCP, hooks, model, and reasoning defaults"*, carries a `ConfigLayerSource::Project` variant, and — decisively — `~/.codex/config.toml` holds a `[hooks.state]` registry keyed by project path: `"/mnt/c/3AIGenCode/TrBlazeUI/.codex/hooks.json:pre_tool_use:0:0"` with a `trusted_hash`. So Codex discovers the framework's per-repo hooks file, hashes each hook **per event**, and gates it on trust. The `hooks` feature flag is enabled by default. PascalCase event names in `hooks.json` are normalised to snake_case — all four of TrBlazeUI's (`PreToolUse`/`SessionStart`/`SessionEnd`/`UserPromptSubmit`) registered cleanly. The framework's "trust this repository and review `/hooks`" instruction is exactly right: an untrusted hook silently does not run (confirmed — a probe hooks.json in an untrusted scratch project never fired).
- **DEFECT: `--ask-for-approval` is not a `codex exec` flag.** `tf-goal.sh` invoked `codex exec --json --sandbox workspace-write --ask-for-approval never` at line 177 (the goal loop) and line 314 (the limit probe). On 0.149.1 that is `error: unexpected argument '--ask-for-approval' found`, **exit 2** — so the entire Codex YOLO/goal path has never run, and the probe would have reported Codex unavailable. Corroborated by `.tfcore/.session/goal.log`, whose 2026-08-24 Codex run logged its start line and nothing after it. The real flag set is `--sandbox`, `--json`, `--skip-git-repo-check`, `--approve-for-me`, `--dangerously-bypass-approvals-and-sandbox`. **Fixed to `-c approval_policy="never"`**, verified end-to-end: a real `codex exec` run returned `thread.started` → `turn.completed`, exit 0. Corrected in `tf-goal.sh` (both call sites + the "verified flags" header comment), README §12a and WORKFLOW.html. The header comment claimed these were *"verified flags — docs/Capability-Matrix.md"*; they were not.
- **OPEN, needs a live check: is `Stop` a valid Codex hook event?** The framework's generated `hooks.json` declares five events including `Stop`, but the canonical serialized event-name list in the 0.149.1 binary is exactly ten and **`stop` is not among them**: `pre-tool-use, permission-request, post-tool-use, pre-compact, post-compact, session-start, session-end, user-prompt-submit, subagent-start, subagent-stop`. `StopCommandOutputWire` and *"Stop hook exited with code 2…"* do exist in the binary, but that module also carries heavy Claude-Code migration strings, so they may belong to the importer rather than to Codex's own event set. TrBlazeUI's trust registry predates the Stop hook and cannot settle it. **Not changed on a guess.** Repro for whoever settles it: run Codex once in an updated repo, approve `/hooks`, then check whether `[hooks.state]` gains a `…hooks.json:stop:0:0` entry alongside the other four. If it does not, the `guard-status-html.sh` Stop analogue is inert under Codex and needs the OpenCode-style fallback. Codex's own `permission-request`, `post-tool-use`, `pre-compact`/`post-compact` and `subagent-start`/`subagent-stop` events are unused by the framework and may be worth adopting.

### 2026-08-27 — TfLens framework feedback closed out (TF-001/002/003) + root `opencode.jsonc` finally refreshes

Owner forwarded `docs/TfLens-TechieFlow-Feedback.md` (three entries, reproducible, with suggested fixes) and separately asked why `update-framework.sh` never updates the root `opencode.jsonc`. Four defects, all real, all fixed here.

**(0) Root `opencode.jsonc` was preserved unconditionally — and the thing it was preserving does not exist.** The 2026-08-20 two-file split demoted the root file to "project-only keys (extra agents, MCP, LSP), preserved, never refreshed". Surveyed all 10 apps that carry one: **not one defines a project agent, a project command, or an `mcp`/`lsp` block.** Nine hold a **138–154 line** copy of a template that is now **925 lines**; all nine are missing the `trblazeui`/`techierag` agent blocks entirely; and **AstroLyfe + TrBlazeUI still wire `build-ui-phase` / `build-rag-phase` / `build-functional-phase`** — commands dissolved 2026-06-26, whose `{file:}` refs point at deleted task files. A dead `{file:}` ref **hard-fails OpenCode's entire config load**, so those two apps have been silently loading *no* framework agents or commands, and the §6 staleness check never caught it because it only ever looked for the six trimmed *stock agent* names. The preserve rule protected nothing and rotted everything. Now: the root file **refreshes like `.claude/settings.json`** — replaced (old → `opencode.jsonc.bak`) when the audit finds nothing project-owned, preserved with the project-only keys *named* when it does, and every dead `{file:}` ref reported whatever the verdict. New `.tfcore/utils/tf-opencode-audit.py` does the analysis **on the parsed config**. Verified across all 10 apps + three fixtures (project agent / `mcp` block / genuine bare `bash:allow`).

**Also killed a false positive I had relayed to the owner as real.** The old bare-`"bash": "allow"` warning grepped the **raw** file — and the template's own comment says *``never collapse it back to `"bash": "allow"` ``*, so the check matched its own documentation and fired on every correctly-configured app, never on a defect. **Third** false-positive check in this script traced to reading the wrong artifact (cf. 2026-08-24's two). The audit now inspects `agent.<name>.permission.bash` as a parsed value.

**(1) TF-001 — `tf-metrics.sh` never de-duplicated `sessions.jsonl` (High).** `dedupe_commits()` existed; there was no session equivalent, so records were read straight through. Sessions duplicate for a reason unrelated to union merge: the OpenCode plugin appends a **cumulative** snapshot at every root-session idle (SCHEMA.md §4), so one session legitimately produces several records and only the largest is complete. `dedupe_commits`'s closing paragraph — *"Only commits need this… runs/gates/sessions … a union merge cannot manufacture a second copy"* — was **correct about union merge and wrong as a conclusion**: it reasoned about one duplication source and concluded there were none. Result: session counts and every token total derived from them were **overstated**, silently, growing with how much OpenCode work a repo had recorded, and feeding the headline `tokens_per_verified_req`. Added `dedupe_sessions()` (highest `output_tokens` per `session_id`, ties on latest `ts`, **per repo** like commits), wired at the `analyse()` call site, surfaced as `session_duplicates_collapsed` in `--json` and in the printed report. Scope-corrected the `dedupe_commits` docstring **and** SCHEMA.md §5. Verified on this repo's own stream (the exact duplicate TfLens cited — 10 records → 9 sessions) plus 5 unit assertions covering max-wins, the ts tie-break, singleton passthrough, null key and null `output_tokens`.

**(2) TF-002 — `tf-perf.sh` measured the login redirect and reported it as page load (Medium).** No cookie/auth option existed, so on a gated app every route answered `302 → /login` and it reported **`p95 = 4.1 ms`**: the speed of being turned away at the door. The redirects were in `non_200`, but nothing marked the latency meaningless. Added repeatable **`--header 'K: V'`** and **`--cookie 'k=v'`** pass-through, first-class **`redirects` / `redirect_rate`** per level, and — the important half — an **all-3xx run is now a refusal**: `status:"redirected"`, **exit 4**, no latency figure emitted, with a hint naming the flags. A mixed run still measures and flags. `verify-phase` §4c documents the flags, the exit code and `PERF-UNMEASURED (auth wall)`. Verified against a purpose-built gated server: no auth → exit 4; `--cookie` → `status:ok`, 24 samples, 0 redirects; `--header` equivalent; mixed paths → measured with `redirect_rate: 0.5`.

**(3) TF-003 — `*generate-html` had no renderer; the model hand-authored every page from a 494-line spec (High).** Confirmed: `.tfcore/utils/` held ten scripts and none produced HTML, and both render tasks explicitly forbade the cheap path (*"Use the Write tool — never bash heredocs"*). **On the regression question the owner raised: it was a gap, not a regression** — no task referenced a missing script and no dangling call site existed, so nothing was removed; the tasks were written around hand-authoring from the start. Cost was ~300 KB of HTML ≈ **75–80k output tokens per phase**, mandatory on every phase via `_status-update-gate.md` item 8 + the `guard-status-html.sh` Stop hook, non-reproducible run-to-run, and silently truncatable at 130 KB. Shipped **`.tfcore/utils/tf-render-html.sh`** (+ `tf-render-html.py`), dependency-free (Python 3 stdlib — the reference machine has no pandoc/node/python-markdown). **The spec stays the source of truth in the strongest sense: the script extracts §2 CSS, §3's theme script and §7 JS out of `html-render-shell.md` at render time**, so a rendered page cannot drift from the shell. Implements §1 slugs with dedupe, §4 heading anchors *and* hand-written `<a id="…"></a>` anchors preserved verbatim, §5 mermaid toolbar, §5.5 label self-check, §6 escaped code, §6b agent-note strip, §7 JS, §8 inline + sidebar TOC (sidebar only above 6 H2s), and **refuses `*-Checklist.md` with exit 2 — that ban is now mechanical**. Both render tasks and the status gate now invoke it. Validated on four real TfLens documents (BRD 134 KB / 18 H2 / 10 diagrams, DevGuide 146 KB, UsageGuide, PROJECT-STATUS): every H2/H3/H4 carries an id, **zero dead TOC anchors**, 10 `.diagram` wrappers for 10 `pre.mermaid`, no hardcoded copy buttons, checklist refused. The §5.5 checker went through two false-positive rounds before it was trustworthy — it flagged parens *inside* correctly-quoted labels, then sequence-diagram message text (legal free-form per rule 8) — and now scans flowcharts only, after stripping quoted spans; positive control still catches `A[Order Service (v2)]` and a reserved `end` node id.

**Not changed, deliberately:** `_metrics-emit-gate.md` constraint 1 still calls `tf-metrics.sh` flatly "owner-run" even though the script's own `has_commit_hook` docstring says *"never a git call, so `--report` stays agent-safe"* and only `--backfill-*` touches git. Narrowing a safety rule is the owner's call, not an agent's — flagged, not edited.

### 2026-08-27 — The framework tree is invisible to agent file-search, and nothing ever said so (owner-reported, via TfLens)

Owner reported that the TfLens team hit this: a `*verify all` run declared `tf-metrics.sh` **"not present anywhere in this tree"**, and a later run found it at `.tfcore/telemetry/tf-metrics.sh` — where it sits in every installation. The framework, not the app, was at fault.

**Root cause — two independent filters stack, and both are ours.** `.tfcore/` (and `.claude/`, `.codex/`, `.opencode/`, `.agents/skills/`) is a **hidden dot-directory**, so ripgrep — which backs the agents' Grep tool — skips it by default; it is *also* in the managed `.gitignore` block the scaffolders write into every app (2026-07-05), so ripgrep's gitignore handling skips it again. Reproduced in TfLens: `rg --files -g '*tf-metrics*'` → nothing; **`rg --hidden` → still nothing** (`--hidden` alone is not enough in an app repo); `rg -uu` → found. `git ls-files | grep -c tfcore` → **0**, so `git grep`/`git ls-files` are blind too. In *this* repo `--hidden` alone suffices, because the framework source is tracked here — which is exactly why the gap was never noticed from the framework side.

**The framework was steering agents into it.** `app-claude-md-tmpl.md`'s tool-preference table told agents to use **Glob** to find files by pattern and **Grep** to search contents — the two tools that silently cannot see `.tfcore/`. A grep of `.claude/`, `.tfcore/` and `docs/` confirmed **no guidance anywhere** about hidden/ignored framework paths. Undocumented, and actively mis-steered.

**Why it is not a cosmetic search failure.** The false negative propagated into the ledger and became fact: TfLens's `docs/TfLens-BRD.md` §"F-PARITY" row asserted *"no parity run has ever passed and `tf-metrics.sh` is absent from this tree"*, and `REQ-FN-063` was stamped **⚠ NOT VERIFIABLE IN THIS ENVIRONMENT**, which by its own BRD §13 zero-tolerance rule made every figure in the app NOT QUOTABLE. An acceptance gate was closed by a search-tool default. Same family as 2026-08-25's third artifact-litter recurrence, where an ignore pattern hid the evidence from `git status`.

**Fix — canonical rule in the surface that actually propagates.** `AGENTS.md` and `CLAUDE.md` are written **once at day-1 and never refreshed by `update-framework.sh`**, so a templates-only fix would have reached new apps and none of the 14 existing ones. The rule therefore lives under `.tfcore/`, which *is* force-synced every run:
- **`.tfcore/tasks/_status-update-gate.md`** — new section §"The framework tree is INVISIBLE to search" (canonical): both filters named, `rg -uu` given, existence confirmed by **reading the literal path** and never by searching a filename, a hard bar on writing "not present in this tree" into a verdict/Remarks cell/BRD row/blocker without having tried the path, and the real remedy when a file *is* absent (fresh clone → `update-framework.sh <repo>` once per machine; never reimplement). Reaches 12 tasks/agents as a shared include.
- **`.tfcore/tasks/verify-phase.md`** — restated at the verdict list (the task that produced the bad verdict): *a missing file is never a verdict until you have read its literal path*, with the propagation consequence spelled out.
- **`.tfcore/tasks/_metrics-emit-gate.md`** — pointer on constraint 1, beside the existing `tf-metrics.sh` mention.
- **Templates** (new apps only, by design): `app-agents-md-tmpl.md` gains **Hard rule 3** (window-binding moves to 4); `app-claude-md-tmpl.md` gains a table row plus a paragraph correcting the Glob/Grep steer that caused it.
- All three `.tfcore/tasks/` edits mirrored byte-identically to `.claude/commands/TechieFlow/tasks/`; full-tree `diff -rq` clean for both `tasks/` and `agents/`.
- Documented in `WORKFLOW.html` §15 (new first FAQ entry) + README §15 mirror; WORKFLOW "Last revised" → 2026-08-27.
- **Dead anchor fixed while in there** (owner asked): `href="#verify"` was used by the 2026-08-10 artifact FAQ entry but **no `id="verify"` existed anywhere in the file** — the link had never resolved. Added the id to `<h4>Verify loop (until green)</h4>` in §7 (the canonical verify step; §7.9–7.12 already carry h3 ids, so this matches the file's convention) rather than repointing the link at a section, and re-aimed the new FAQ entry's verify link there too. A whole-file `href`-vs-`id` sweep now reports **zero** dead anchors.

**Deliberately NOT done:** the `.gitignore` block was not touched — it is load-bearing, and un-ignoring the framework in app repos would re-open what 2026-07-05 closed. **No hook**, either: unlike the git ban or the status shape, "an agent concluded a file is absent" has no tool-call signature to intercept, and ripgrep's hidden-file skip is not controllable per-repo (an `.ignore` whitelist defeats the gitignore filter but not the hidden one). This is a prose rule by necessity — worth remembering against the 2026-08-25 finding that prose-only rules are the ones that fail.

**TfLens was left untouched at the owner's instruction** (agents are working in it). Its two false statements — `docs/TfLens-BRD.md` F-PARITY row and `docs/TfLens-Checklist.md` REQ-FN-063 — are still on record there and are the owner's to clear. Note for whoever does: `tf-metrics.sh --report`/`--rollup` contains **no git call** (the script says so itself at the `has_commit_hook` docstring — *"never a git call, so `--report` stays agent-safe"*); only `--backfill-*` uses git. So BRD §13's parity procedure looks runnable in-session. **Left as an open question rather than a change** — `_metrics-emit-gate.md` constraint 1 still describes the script as flatly "owner-run", and narrowing that is the owner's policy call, not an agent's.

**Owner action:** `update-framework.sh <repo>` per app **per machine** to deploy the task rules. Existing apps' `AGENTS.md`/`CLAUDE.md` will not gain the hard rule (never refreshed) — the `.tfcore/` task rules cover them; regenerate those two files at day-1 or by hand if you want the rule in the always-loaded layer too.

### 2026-08-26 — Expired run material is swept automatically (`sweep-artifacts.sh` SessionStart hook)
Follow-up to 2026-08-25: `guard-artifacts.sh` fixed *where* run material lands but nothing ever removed it — Playwright wipes only its own `outputDir`, so TechieBlog had 1.1 GB under `tests/.artifacts/` (a 686 MB `harness/cluster-e`, a 259 MB `verify-host.log`, a dozen per-cluster dirs) plus 101 MB of `.verify/*.log`, most of it two weeks stale. Swept manually, then baked in: **`.tfcore/hooks/sweep-artifacts.sh`** — a **SessionStart** hook with no veto — deletes files under `tests/.artifacts/` and `.verify/` older than the retention window (default 7 days; `artifactRetentionDays:` in `core-config.yaml` or `TF_ARTIFACT_RETENTION_DAYS`; 0 disables), prunes emptied dirs, and removes banned repo-root legacy dirs (`test-results*/`, `scripts-*/`, `playwright-report/`) at any age. Age-per-file rather than age-per-dir so a run in flight and a mixed-age `harness/` are safe; symlinks never followed; nothing outside the two roots considered; throttled to once/hour via `.tfcore/.session/sweep.stamp`; `TF_SWEEP_DRY_RUN=1` previews. Wired in the canonical settings (`update-framework.sh`, both scaffolds, this repo), Codex (`codex-adapter.py session-start`, skipped on the UserPromptSubmit re-fire) and OpenCode (plugin, first root `session.created`). Summary line is surfaced into the session. 13/13 matrix in a scratch project, incl. symlink-escape and no-`python3` fail-open.

### 2026-08-25 — TrBlazeUI 2.0.3 published; the framework's Codex compat wrapper would have blocked its native agent in every app (fixed via the package's ownership marker)

Owner asked whether the TrBlazeUI team's updates (`docs/TechieFlow-TrBlazeUI-Feedback.md`, `docs/TechieFlow-Library-Persona-Propagation.md`) needed framework changes. **Yes — one blocking one.**

**Publication verified from the real feed, not the library repo.** Per owner instruction the version was read from the NuGet source in the user-level `%APPDATA%\NuGet\NuGet.Config` (`TrBlazeUI` = `https://nuget.pkg.github.com/techierathore/index.json`) via `dotnet.exe package search --configfile`: **2.0.3 is published** there (nuget.org still has only 2.0.0; `TrBlazeUI/Directory.Build.props` says 2.1.0 and `2.1.0-ci.*` builds also exist on the feed — the repo version is NOT the published version, which is why the feed is the right oracle). Downloaded the nupkg and inspected it: `buildTransitive/TrBlazeUI.Components.targets` carries the Codex block with the ownership marker, `skills/codex-trblazeui.toml` ships, `skills/claude-code-trblazeui.md` has 0 BMAD hits. So TR-001, TR-002 and TR-003 are all closed in a published package.

**The blocking defect.** 2.0.3's target deploys `.codex/agents/trblazeui.toml` only when the file is **absent OR `.trblazeui/.codex-agent-package-owned` exists**; anything else is preserved as consumer-owned. `.tfcore/utils/tf-codex-bind.py` wrote its compat wrapper to exactly that path on every scaffold/update, with no marker. Confirmed on TechieBlog (wrapper present, no marker). Net effect: in every Codex-bound TechieFlow app the package would have looked at the wrapper, called it consumer-owned, and **never deployed the native agent** — TR-003's "confirm discoverable" step could never go green. The reverse also held: had the package landed first, the next `update-framework.sh` would have overwritten the package copy with the wrapper.

**Fix (`tf-codex-bind.py`, single source of truth — no mirrors).** `trblazeui`/`techierag` are now `COMPAT` workers: (1) the wrapper is written only when the target is absent or is still the framework's own wrapper (detected by `description = "TechieFlow <lib> role."`); a package-/consumer-owned file is never touched and the run prints `kept library-owned .codex/agents/<lib>.toml (compat wrapper retired)`; (2) when the wrapper IS written, the marker (`.trblazeui/.codex-agent-package-owned` = `TrBlazeUI.Components`, `.techierag/…` = `TechieRag`) is planted alongside so the package is allowed to replace it. The wrapper therefore self-retires per repo on the first 2.0.3 build. Verified on a staged fixture through all three states: absent → wrapper + both markers; own-but-stale wrapper → refreshed; packaged toml dropped in (from the real nupkg) → preserved, count drops 9→8 with the "kept" line. Regenerated this repo's own `.codex/agents/*.toml` — it had been stale since 2026-08-24 (still pointed at legacy `.claude/trblazeui.md`).

**Docs/comments brought in line:** README file tree (`.claude/commands/<lib>.md`, new `.codex/agents/` rows), stale header comments in `scaffold-greenfield.sh` and `update-framework.sh` that still named `.claude/<lib>.md` as the NuGet path, the propagation doc (new "Ownership-marker contract" section, publication status, per-app step, and the requirement that TechieRag use the same marker path so no per-library special case is needed), the feedback file (publication verified, framework side done).

**Owner action per app:** `update-framework.sh <repo>` (plants the marker) **then** `dotnet build` against 2.0.3, then confirm `.codex/agents/trblazeui.toml` reads `description = "Expert .NET and Blazor specialist …"`. Order matters — a build before the update leaves the marker-less wrapper in place and the package skips. **TechieRag:** TR-RAG-002/003 still open; when it ships, it must use `.techierag/.codex-agent-package-owned`.

### 2026-08-25 — Two prose-only rules made mechanical: root artifact dirs (`guard-artifacts.sh`) and stale `PROJECT-STATUS.html` (`guard-status-html.sh` Stop hook)
Framework ticket from TechieBlog (`docs/TechieFlow-Enforcement-Gap.md`). Every TechieFlow rule with a hook held; both rules without one failed repeatedly — the artifact-location rule for the **third** time (ten root `test-results-*` dirs, 14 MB, hidden from `git status` by the very ignore pattern the rule was written to prevent), the same-turn HTML re-render twice in a row (owner read a 4h40m-stale page). **(1)** `.tfcore/hooks/guard-artifacts.sh` — PreToolUse `Bash`: blocks `--output`/`--output-dir` at a root-level `test-results*`/`scripts-*` or `mkdir` of one; bare `-o` deliberately unmatched. **(2)** `.tfcore/hooks/guard-status-html.sh` — the framework's first **`Stop`** hook: refuses to end the turn while the `.html` is older than the `.md` or missing; honours `stop_hook_active`. **(3)** Wired everywhere the canonical settings live: `update-framework.sh` heredoc, both scaffolds, this repo's `.claude/settings.json`; Codex via `codex-adapter.py` (`pre-tool` runs the artifact guard, new `stop` mode) + `.codex/hooks.json` `Stop`; OpenCode via the plugin (bash guard in `tool.execute.before`; Stop analogue = one-shot `client.session.prompt` nudge on root `session.idle`, since OpenCode has no blocking Stop hook). **(4)** Both rules now announce their hook in the prose (`verify-phase.md` §1, `_status-update-gate.md` §8) so a block reads as the policy working, not an obstacle to reword around. Both hooks fail open without `python3`. Known gaps unchanged from the ticket §8: Playwright-*library* scripts and shell redirects/`cp`/`fs.writeFileSync` into a root dir are not matched; the Stop hook checks mtime, not content. Hooks load at session start — verify in a fresh session; sweep existing litter first.

### 2026-08-24 — The NuGet persona shim could overwrite a fresh persona with a stale one (latent; found auditing the library repos)

Owner asked whether the routed-wrapper defect (next entry) required changes in the **TrBlazeUI / TechieRag repos**. Answer: **no** — read `src/TrBlazeUI.Components/build/TrBlazeUI.Components.targets` directly and it deploys `skills/claude-code-trblazeui.md` → `.claude/commands/trblazeui.md` (line 46), plus `.opencode/command/` and `.trblazeui/TrBlazeUI-AI-Reference.md`. TR-001/TR-RAG-001 are genuinely resolved at source; the framework was the only broken side. (TechieRag's repo is Mac-only, not verifiable from WSL; its feedback file records the same resolution.)

But auditing that turned up a **second framework-side defect in the same family**, in `update-framework.sh` §5. The shim was written when the libraries deployed to `.claude/<lib>.md`, and it `cp`-ed that file over `.claude/commands/<lib>.md` **unconditionally**, its comment asserting the root file is "authoritative". Since 2026-07-04 the opposite is true: `.claude/commands/<lib>.md` is what `dotnet build` writes. So in any repo still holding a pre-2026-07-04 legacy file, every `update-framework.sh` run would silently overwrite the **fresh** persona with the **stale** one — the exact inverse of the wrapper bug, and worse, because it destroys a good file rather than failing loudly.

**Not currently firing:** surveyed all 16 WSL `.tfcore` repos — **zero** hold a legacy `.claude/<lib>.md`, so the block has been a dead no-op and no persona was ever clobbered. It was one restored old clone (or an un-rebuilt machine, or a Mac clone I could not survey) away from re-arming.

**Fix:** the shim is now **legacy rescue only** — it fills a gap (`.claude/commands/<lib>.md` absent, which is the case it was written for) and never overwrites. When both exist and differ it keeps the `commands/` copy and prints a note that the legacy file is dead weight; when they match it stays silent. Verified all three branches on staged fixtures: gap → shimmed; differing → `FRESH-NUGET` survived where the old code would have written `LEGACY-STALE`; identical → quiet. Real repos unchanged (0 shim lines, 0 warnings). The stale premise in the block comment is corrected in place rather than left to mislead the next reader.

**Still genuinely open on the library side, unrelated to any of this:** TR-002/TR-RAG-002 (source fixed 2026-07-04, **packages not yet republished**) and TR-003/TR-RAG-003 (neither package ships a native Codex persona `.codex/agents/<lib>.toml`; the framework wrapper is the bridge until they do). *Superseded 2026-08-25 for TrBlazeUI: 2.0.3 is published and closes TR-002 + TR-003 — see the 2026-08-25 ownership-marker entry. TechieRag's two remain open.*

### 2026-08-24 — `update-framework.sh` warned about `opencode.jsonc` on every correctly-configured app (stale check, owner-reported)

Owner reported `update-framework.sh` "giving error in updating opencode.jsonc". Reproduced immediately: two `⚠ opencode.jsonc is missing …` warnings (build-invocation ladder, operating contract) on **8 of 12** app repos. Nothing was failing — the run completed and wrote everything correctly. They were **false positives**, and their advice was harmful.

**Root cause — a check that outlived the 2026-08-20 two-file split.** Before that split the root `opencode.jsonc` WAS the framework's OpenCode config, so auditing it for the two mandatory instructions was right. The split moved framework config into the framework-owned `.opencode/opencode.jsonc` — refreshed every run, and it **wins over the root file on conflicting keys** (DECISIONS.md 2026-08-20 §5, runtime-verified 2026-08-19 §7f). The root file was demoted to project-only keys (extra agents, MCP, LSP) and is explicitly *preserved, never refreshed*. The two checks at §6 were never updated, so they kept auditing the root file for content that had moved.

**The signal was inverted.** Both checks are guarded by `[[ -f opencode.jsonc ]]`, so the four repos with **no** root file (Xpenser, AppManager, Lekhak, Sevak) were silent, while the eight with a properly maintained per-project root file all warned. Having the file right is what triggered it. Worse, the printed remediation — "copy the current template's instructions entry" into the root file — would duplicate framework config into the one file the script guarantees it will never refresh, so it would rot silently while the framework copy (which wins anyway) moved on.

**Fix:** the checks now audit the file that must actually carry the instructions — the deployed `.opencode/opencode.jsonc` on a real run, `$TEMPLATE/opencode.jsonc` under `--dry-run` (what would land). The root file is no longer inspected for framework content. Reworded to say plainly that a hit is a **framework** defect to report, never something to patch in the app. Verified both directions: 0 warnings across all 12 repos, and the detection still fires per-instruction against a deliberately regressed config (removed the ladder line → ladder warned, contract stayed silent). The third §6 check (root file wiring the trimmed `dev/pm/po/qa/sm/ux-expert` agents) is **kept** — a `{file:}` ref to a deleted agent hard-fails the whole config load, so that one is still a real hazard. Scaffolds never carried these checks. Cosmetic/diagnostic only; no deployment behavior changed.

### 2026-08-24 — Routed library-persona wrappers pointed at a path `dotnet build` stopped writing (framework defect, owner-reported)

Owner hit this in TechieBlog: **both** routed sub-agents dead-stopped before doing any work, reporting that TrBlazeUI "is not deployed" and that a full rung-#4 build did not create the file. Nothing was wrong with TechieBlog — the framework generated an unusable wrapper, and its remediation advice was a dead end that no amount of rebuilding could satisfy.

**Root cause — a 2026-07-04 fix the generators never learned about.** Back then the libraries deployed their Claude persona to `.claude/<lib>.md`, and the framework shim-copied it to `.claude/commands/<lib>.md` so the slash command would resolve (TR-001 / TR-RAG-001). Both libraries then took the *suggested fix* and changed their MSBuild targets to write `.claude/commands/<lib>.md` **directly**; the framework's shim became the documented harmless no-op. But the shim only ever runs one direction — `.claude/<lib>.md` → `.claude/commands/<lib>.md` — so in any app that added the package after that change, the legacy root path is **never created by anything**. The routed wrappers, written 2026-08-20, hardcoded exactly that legacy path with no fallback. `dotnet build` writes the persona to the one place the wrapper does not look, so "run dotnet build" could never resolve it.

**Scope — all three harnesses, both libraries** (the symmetry means TechieRag apps fail identically; the owner asked, and the answer is yes):
- `.tfcore/utils/tf-routing-bind.sh` `SUB_BODY` → the generated `.claude/agents/{trblazeui,techierag}.md`.
- `.tfcore/utils/tf-codex-bind.py` `WORKERS` → the generated `.codex/agents/{trblazeui,techierag}.toml` (same stale path, one weaker fallback).
- `opencode.jsonc` sub-agent prompts → correct primary path, but a stale single fallback.

**Fix:** every generator now emits an ordered resolution chain and uses the FIRST path that exists — `.claude/commands/<lib>.md` (current deploy target) → `.claude/<lib>.md` (legacy) → `.<lib>/<Lib>-AI-Reference.md` (the packaged reference doc, which the package has always deployed); Codex also consults `.opencode/command/<lib>.md`. Only when **none** resolves does the agent report non-deployment, and that advice is now truthful. Verified end-to-end by binding a throwaway repo with `enabled: true` staged as a modern app (persona in `.claude/commands/` only, no legacy root file) and reading back all three generated wrappers. No mirrors exist for `.tfcore/utils/`, so these are the single source of truth.

**Not a library defect** — TrBlazeUI and TechieRag did what the framework's own feedback asked; no new TR-*/TR-RAG-* issue was filed. Only bites apps with `routing.yaml enabled: true` (ships `false`). **Owner action:** `update-framework.sh <repo>` per routed app to regenerate the wrappers; the owner's in-session workaround (pointing the agents at the real path) is no longer needed.

### 2026-08-24 — Codex documentation and command references synchronized

- Follow-up correction: the first pass missed the two library-owner feedback files. `docs/TechieFlow-TrBlazeUI-Feedback.md` now carries open issue TR-003 and `docs/TechieFlow-TechieRag-Feedback.md` carries TR-RAG-003, requiring each NuGet source repo to package a native `.codex/agents/{library}.toml` persona. `docs/TechieFlow-Library-Persona-Propagation.md` now records the source paths, consumer destinations, ownership/preservation rule, and clean-consumer Codex validation. The framework-generated wrappers remain the compatibility bridge until both libraries are republished.
- Updated the two primary human workflow surfaces, `README.md` and `WORKFLOW.html`, so Codex is documented alongside Claude Code and OpenCode instead of appearing only in an adapter callout.
- Added the complete Codex workflow vocabulary (`$techieflow-day1-*`, BRD/design, build/verify, issue, guide, handoff/recovery, render, metrics, and YOLO skills) plus the unattended `tf-goal.sh --harness codex` command and its resumable `codex exec --json --sandbox workspace-write --ask-for-approval never` behavior.
- Documented scaffold/update ownership for `.codex/` and `.agents/skills/`, repository trust and `/hooks` inspection, model-tier bindings, and the Codex-specific safety boundary: all agent-issued `git`/`gh` commands stay forbidden in every mode, including YOLO reads. Claude Code and OpenCode behavior was not changed.
- Updated the HTML title/footer and kept the framework context log as the durable record of this session. This was a documentation synchronization pass; it did not alter runtime behavior.

### 2026-08-24 — Codex third-harness adapter implemented

Implemented the plan in `CodexChanges.md` additively. New native surfaces:
`.codex/config.toml`, `.codex/agents/*.toml`, `.codex/hooks.json`,
`.codex/rules/techieflow.rules`, and 18 thin workflows under `.agents/skills/`.
`tf-codex-bind.py` generates agents and skills from canonical `.tfcore` content;
`codex-adapter.py` translates native hook payloads into the existing git/status/
verify guards and writes session pointers; `tf-codex-telemetry.py` consumes
authoritative `codex exec --json` usage. Harness detection, routing, model/effort
binding, telemetry, YOLO goal supervision, scaffolders, and updater now accept
Codex. Project config is preserved on update; framework hooks/rules and generated
agents/skills refresh. Claude Code and OpenCode files and invocation paths were
not replaced. Codex requires repository and hook trust, literal legacy commands
map to skills, main-thread phase routing remains advisory, and full local device
verification is not promised from Codex cloud.

### 2026-08-21 — Advisory escalation policy added to model routing (ported from the AI-First Playbook)

`.tfcore/routing.yaml` gained an `escalation:` block (shipped `fix-issues: after_attempts: 2, tier: frontier`): "if the same REQs have been through `fix-issues` twice without reaching `Verified`, launch the third run on frontier". **Advisory only, applied at launch** — neither harness can switch a running turn's model, and the framework does not pretend to (DECISIONS.md 2026-08-21, mirroring the Playbook's rejection of a runtime auto-escalator). Mechanics: `tf-routing.sh status` prints the policy beside each phase's base tier; new `tf-routing.sh set-escalation <phase> <attempts> <tier>` edits the block (no re-bind — escalation generates no binding); `tf-emit.sh` now stamps `attempt` on `runs.jsonl` records that touch REQs (`1 +` prior non-backfilled runs of the same `cmd` with overlapping `reqs_touched`; batch-aware; backfilled/REQ-less records untouched — SCHEMA.md §2.5, distinct from the per-REQ gate `attempt` of §3.1) and exposes `tf-emit.sh --next-run-attempt <cmd> <REQ>...` as the launch-time read. Docs: Routing Guide §6.4 (md + html), README/WORKFLOW.html §17b paragraphs. Additive; routing stays `enabled: false`; `tf-harness.sh`/`tf-routing-bind.sh` parsers are section-gated and ignore the block (verified); `update-framework.sh` preserves deployed `routing.yaml`, so existing apps get the block only via `set-escalation`. No task template changed. Not yet propagated to app repos (`utils/` rides the next `update-framework.sh` run).

### 2026-08-20 — OpenCode guard bridge implemented; agent-permission hole fixed; WSL OpenCode verified live

The 2026-08-19 design's UNVERIFIED items were probed against the **deployed** WSL OpenCode 1.18.18 binary (the source checkout is reference-only) — all confirmed (DECISIONS.md 2026-08-19 §7) — and the *breaks*-class fixes were then implemented and live-tested. (1) **NEW: `.opencode/plugin/techieflow.js`** (tracked; auto-loaded by OpenCode with no npm install): translates `bash`/`edit`/`write` tool calls into the Claude-shaped stdin JSON the unchanged `.tfcore/hooks/` guards parse — guard exit 2 → `throw` blocks the call with the guard's own message (verified live: a git command got `block-git.sh`'s text; a `Verified`-cell write without a same-day ledger got `guard-verify.sh`'s text; fires inside `task` subagent sessions too); injects `TF_HARNESS`/`TF_SESSION_ID`/`TF_PROJECT_DIR` via `shell.env`; emits `sessions.jsonl` snapshots with **real `cost_usd`** + child-session rollup on root `session.idle` and writes the pointer `.tfcore/.session/opencode.json` (new gitignore line). Closes Coupling-Points H-1/H-2. (2) **P-0 fixed in `opencode.jsonc`**: OpenCode permission evaluation is last-match-wins and agent rules append after root rules, so the six agents' bare `"bash": "allow"` had **voided the git/gh denies** — every agent now repeats the full ordered deny map (verified: rule order via `opencode agent list`; `git status` under `--agent flow-master` rejected). The config's "compound forms are NOT matched" comment was wrong (tree-sitter decomposition proven) and was replaced with the two real footguns. (3) `tf-emit.sh` harness detection now honors `TF_HARNESS` first — the plugin must pass `CLAUDE_PROJECT_DIR` for the guards, which had mislabeled OpenCode emits as `claude-code`; additive, Claude path unchanged. (4) SCHEMA.md §4's "sessions is Claude-Code-only" gap note replaced with the plugin mechanism + the cumulative-snapshot dedupe rule. Deployment findings folded into OpenCode-Deployment-Guide §0: the large-repo hang is a `/mnt/c` 9p pathology (5-min timeout in the snapshot subsystem) not a Bun-in-WSL crash (same repo on ext4: 30s); WSL `opencode` resolves to the crash-prone Windows npm shim unless `~/.opencode/bin` leads PATH; the `opencode-go` auth key is portable. **Not yet done:** D-1 propagation to apps via `update-framework.sh`, framework-owned `.opencode/opencode.jsonc` split, S-1 vocabulary edits, routing.yaml. Git ban held throughout — the owner commits.

### 2026-08-20 (fourth pass) — every remaining design requirement closed; the harness-adapter design is fully implemented

(1) **Per-run telemetry (T-3):** new `.tfcore/hooks/session-pointer.sh` (SessionStart + UserPromptSubmit → `.tfcore/.session/claude-code.json`; wired in settings.json + all three scripts); `tf-emit.sh` gained `enrich_run()` — runs/gates records carrying `started`+`ended` are enriched with `tier/tier_model/model/models/routed/tokens_*/cost_usd/tokens_scope` from the harness's own store (Claude transcript window, scope `main`, cost always null; OpenCode `opencode.db` session-tree window, scope `tree`, real cost; fallback `none` — tokens never estimated). Live-tested on both real stores; SCHEMA §2.5 documents it. (2) **Routing bindings:** new `.tfcore/utils/tf-routing-bind.sh` — from `routing.yaml` `enabled: true` it generates Claude `/tf:<phase>` wrappers (`model:`/`effort:`) + `.claude/agents/tf-*.md`/`trblazeui`/`techierag`, and OpenCode `.opencode/opencode.json` (verified against the deployed binary: config files validate standalone, so command entries are complete; model-only agent entries deep-merge keeping prompt/permission). Manifest-driven: disabling removes exactly the 23 generated artifacts (round-tripped). `update-framework.sh` runs it per app. Flipping the experiment on is now a one-line edit in an app's routing.yaml + one `update-framework.sh` run. (3) **Context layer (C-1):** new `app-agents-md-tmpl.md` — day-1 writes the CONTENT into a committed `AGENTS.md`; `CLAUDE.md` became a thin gitignored `@AGENTS.md` wrapper with the Claude-only sections; both day-1 tasks updated. (4) **The rest:** evidence-discipline doctrine into `_smoke-test-policy.md` (C-2); `rm/rmdir/sudo: ask` in root + all six agent maps (P-1); `@`-sigil dual-form notes at five sites (I-1); ladder paths `$HOME`-ified (E-2); `*agent` transform left harness-specific by design (A-1); cosmetics N-4/5/7/9 fixed, N-1 kept-dual-form, N-3/N-8 acknowledged stale. Coupling-Points now shows every row FIXED/RESOLVED; Adapter-Design and Telemetry-Hooks carry final implementation-status headers. Propagated to all 18 repos, per-repo verified. A fifth-pass probe round then closed the UNVERIFIED list too: Claude `SubagentStop` carries `agent_transcript_path` at a deterministic `…/<session>/subagents/agent-*.jsonl` path → `tf-emit.sh` now globs it hook-free and Claude runs report `tokens_scope:"tree"` (live-tested); OpenCode routed-command model verified persisted on the session row; two `task` calls in one message verified CONCURRENT (35ms apart, ~6s overlap). The interactive-TUI sliver was then closed by the owner's own TUI test: the routed command's model STICKS for the session (the TUI does not re-impose its selection) — Adapter-Design §5.1/§5.4 corrected, rule surfaced in README/WORKFLOW §17b. Nothing in the design remains unverified. Also added: `.tfcore/utils/tf-routing.sh` (status|on|off|set-tier|set-model|bind — the one-command routing control) and README §17b + WORKFLOW.html §17b rewritten as task-oriented owner guides around it; routing enabled live on TechieBlog (pilot) with the first routed phase measured at $0.036 on the economy tier. On owner feedback ("docs still not clear; routing config too hard"), two dedicated owner guides were then authored: **`docs/TechieFlow-Routing-Guide.md`** (+`.html` per the shared render shell — complete phase AND persona/subagent tier tables, per-tier change recipes with examples for every tier, TUI visibility walkthrough incl. the verified default-agent-never-routed and model-sticks behaviors, under-the-hood file list, tuning loop, troubleshooting table) and **`docs/TechieFlow-Telemetry-Guide.md`** (+`.html` — the three questions, all four streams with annotated example records, how model/tokens/cost land on run records, reading `*metrics` output with real TechieBlog numbers, the trust rules, wiring table, FAQ). README §17/§17b slimmed to summaries linking the guides; WORKFLOW.html §17/§17b gained framework-repo guide pointers (propagated ×18); `tf-routing.sh status` now prints WHERE-YOU-SEE-IT guidance itself. Also observed: intermittent `opencode run` init hangs, recovered on retry — set `autoupdate: false` per the deployment guide. Git ban held — the owner commits.

### 2026-08-20 (third pass) — S-1 vocabulary fix, routing.yaml + tf-harness.sh shipped (OFF), docs aligned

(1) **S-1:** the three mandatory fan-out sites (`build-phase.md` §3 flow-master clusters, `verify-phase.md` §4 test-writer spawn, `fix-issues.md` §4 data/logic route) now name both harnesses' mechanisms — "`tf-builder`/`tf-test-writer` if the harness registers it, otherwise the harness's general subagent (Claude `Agent`/`general-purpose`, OpenCode `task`/`general`)" — and `SCHEMA.md`'s `runs.subagents` enum gained `general` + the `tf-*` names; mirrored byte-identical to `.claude/commands/TechieFlow/tasks/`. (2) **Routing, declared but OFF:** `.tfcore/routing.yaml` (three tiers with per-harness model ids, the full Adapter-Design §5.6 phase map, subagent tiers, effort map, `enabled: false`) + `.tfcore/utils/tf-harness.sh` (`detect|root|enabled|tier|model|effort|invoke|session` — all subcommands tested on both harness identities). `update-framework.sh` deploys `routing.yaml` once then PRESERVES it (per-project, like `core-config.yaml`); flipping `enabled: true` alone deliberately changes nothing — the harness bindings (Claude `/tf:<phase>` wrappers + `tf-*` agents, OpenCode `model` fields) are the enable-time step, not yet built. (3) **Docs aligned:** README §0 + WORKFLOW.html §0 gained "OpenCode in WSL — the primary path" with the Docker sections marked FALLBACK ONLY; `build-invocation-ladder.md` §E + `opencode-operating-contract.md` runtime classification updated; `TechieFlow-OpenCode-Gaps.md` supersession pointer; `Adapter-Design.md`/`Telemetry-Hooks.md` implementation-status headers; Coupling-Points S-1 → FIXED. All propagated to the 18 WSL repos (routing.yaml deployed `enabled: false` everywhere, tf-harness.sh answering, S-1 wording in canonical + mirror). One session slip caught and corrected: an earlier relative-path mirror copy had run in the wrong cwd (TechieBlog) — harmless there (same-content no-op), redone with absolute paths in the framework repo. Git ban held — the owner commits.

### 2026-08-20 (second pass) — D-1 propagation: the OpenCode bridge now deploys to every app

`update-framework.sh` §3c and both scaffolds' §4b deploy the bridge: `.opencode/plugin/*.js` (always refreshed) + a framework-owned `.opencode/opencode.jsonc` (transformed copy of the template's root config, always refreshed; OpenCode merges it AFTER the project's root `opencode.jsonc`, so the framework wins on conflicting keys — the root file stays preserved for project-specific agents/MCP/LSP, with a stale-`"bash": "allow"` warning). Trap caught by live verification, now baked into all three scripts: **`{file:...}` refs resolve relative to the config file's own directory** (and one bad ref hard-fails the whole config), so the deploy rewrites `./.tfcore/` → `../.tfcore/`. Ran on all **18** `.tfcore`-bearing repos under `/mnt/c/3AIGenCode` + `/mnt/c/1MyCode`; live-verified in TechieBlog: six framework agents load from the deployed config, flow-master's `git status` is blocked with `block-git.sh`'s own message via the deployed plugin, and a `sessions.jsonl` record landed with `app:"TechieBlog"`, `harness:"opencode"`, real `cost_usd`. Apps commit none of it (`.opencode/` sits in the managed `.gitignore` block). Also this pass: `~/.bashrc` gained `export PATH="$HOME/.opencode/bin:$PATH"` so WSL `opencode` resolves to the native Linux binary instead of the Windows npm shim. Coupling-Points D-1 marked FIXED. Remaining from the design: S-1 vocabulary edits, routing.yaml, Claude-side session pointer.

### 2026-08-19 — Harness-adapter design session (investigation + written design only; nothing implemented)

The owner asked where TechieFlow encodes Claude-Code-specific assumptions as framework logic, for the smallest abstraction that fixes them, for per-phase model routing, for the telemetry hook points, and whether OpenCode should move from Docker to WSL. Five new documents under `docs/` + a DECISIONS.md entry (2026-08-19): **`docs/Capability-Matrix.md`** (side-by-side matrix, every OpenCode row cited to the 1.18.18 source `file:line`, every Claude row to a docs URL, UNVERIFIED marked), **`docs/Coupling-Points.md`** (itemised, by severity; §0 is the six-step shortest path), **`docs/Adapter-Design.md`** (the "harness profile": guard bridge via a local `.opencode/plugin/techieflow.ts` that shells out to the *existing* guard scripts; framework-owned `.opencode/opencode.jsonc`; `.tfcore/routing.yaml` + `tf-harness.sh`; three vocabulary edits; per-phase routing via commands and subagents in both harnesses; starting tier map with the builders-on-standard challenge to the owner's hypothesis), **`docs/Telemetry-Hooks.md`** (per-run model/tier/tokens window on both harnesses; `sessions.jsonl` for OpenCode with real cost; additive schema fields), **`docs/OpenCode-Deployment-Guide.md`** (recommendation: run OpenCode in the same WSL distro as Claude Code; Docker demoted to fallback). Key factual corrections surfaced: OpenCode **does** load local plugin files without npm install (supersedes DECISIONS.md §3b's premise); OpenCode's bash permission parses compound commands with tree-sitter (the "compound forms not matched" comment in `opencode.jsonc` is probably wrong — UNVERIFIED at runtime); OpenCode ignores `CLAUDE.md` whenever an `AGENTS.md` exists up the tree; Claude skill/command `model:` is turn-scoped. **No framework file other than this one and DECISIONS.md was modified.** The git ban stopped the session from committing — the owner commits.

### 2026-08-15 — OpenCode Docker verification prerequisites fixed

Containerized OpenCode on Windows is a Linux container, not WSL: it cannot execute `cmd.exe` through Linux interop. The owner keeps `Dockerfile` and `opencode-docker.cmd` in `%USERPROFILE%\\.opencode-docker-config`, builds the reusable `my-opencode-dotnet` image once with `docker build --pull --no-cache -t my-opencode-dotnet .`, and invokes the launcher from `PATH` in each app folder. The image uses the Debian .NET 10 SDK and deliberately installs no MAUI workloads. Standard .NET apps build/test in the container; Windows MAUI Blazor Desktop builds go through the SSH-backed `/usr/local/bin/winrun` wrapper to the Windows host, while mobile/iOS/Mac Catalyst work runs natively on a Mac. `WORKFLOW.html` and `README.md` document the Windows OpenSSH setup, Docker environment variables (`TF_WINDOWS_SSH_HOST`, `TF_WINDOWS_SSH_USER`, and `TF_WINDOWS_APP_PATH`), and the limitation that an unavailable bridge makes only the Windows head `STATIC-ONLY`.

The OpenSSH setup was clarified after `Add-WindowsCapability` appeared to hang at `Operation [Running]`: that command is a Windows servicing/Windows Update operation, not Docker/OpenCode, and the original pasted block obscured that the following commands had not started. `WORKFLOW.html` and `README.md` now run the capability check/install separately, skip an already-installed capability, make the firewall/key setup retry-safe, and document Ctrl+C plus DISM/Optional Features diagnostics after roughly 10 minutes. The bridge is explicitly optional for projects that do not require a Windows-host build.

The key setup was then tested interactively. A missing `authorized_keys` file caused a harmless `Select-String` path warning, but exposed that matching the literal filename `opencode-docker` is incorrect because OpenSSH public-key lines contain the key and comment, not the source filename. Both guides now compare the complete public-key line and handle a missing file without emitting an error.

For copy/paste reliability, the normal-user key setup in both guides is now one PowerShell line: it creates the directory and `authorized_keys` explicitly, generates only when the private key is absent, and appends only when the complete public key is absent.

The SSH verification then exposed the Windows OpenSSH Administrator distinction: administrator accounts use `%ProgramData%\\ssh\\administrators_authorized_keys`, not the profile `authorized_keys`. Both guides now explain that a password prompt is not expected for the empty-passphrase bridge key, check the Administrators SID, and provide the secured administrator-key path when applicable.

The verification step now sets `BatchMode`, `PreferredAuthentications=publickey`, and `PasswordAuthentication=no`, so a setup error produces `Permission denied (publickey)` instead of confusing a new user with a Windows or VPS password prompt. `README.md` also separates elevated host setup from normal-user key setup rather than placing them in one copy-paste block.

The first Docker image build completed successfully but Docker linted `ENV TF_WINDOWS_SSH_KEY` as a possible secret. It is only a container path, not credential material; the declaration was removed from `docs/Dockerfile` because the launcher and expanded command already pass the path explicitly, eliminating the false-positive warning on the next rebuild.

The first containerized build-phase run exposed two stale/incorrect assumptions. The build ladder classified plain Linux Docker as generic native Linux instead of selecting its explicit §E bridge path, and it treated a mounted Windows NuGet.Config as usable even though Windows commonly stores its password with DPAPI encryption that Linux cannot decrypt. The ladder now detects Docker by `/usr/local/bin/winrun` plus `TF_WINDOWS_APP_PATH`, probes `winrun "dotnet --info"`, never checks for `maui-tizen`, and marks only the Windows head static-only when the bridge really fails. `opencode-docker.cmd` now mounts `%USERPROFILE%\\.opencode-docker\\nuget`; private-feed users must create that user-level config with a Linux-readable credential, never a repository PAT.

OpenCode-specific loading was also strengthened: `opencode.jsonc` now loads the build ladder as a global instruction, the build/day-1/verify tasks use `winrun` for Docker Windows heads instead of hardcoded `cmd.exe`, and the updater warns when an existing app's preserved `opencode.jsonc` lacks the ladder instruction. Existing apps must refresh that preserved config and restart OpenCode; otherwise the old agent session can continue selecting direct Linux builds.

OpenCode now also loads `.tfcore/templates/v4custom/opencode-operating-contract.md`. This OpenCode-only contract makes Docker bridge selection mandatory and defines `*build-phase` completion as build → self-smoke → inline verify → Checklist verdicts → PROJECT-STATUS/HTML → telemetry, rather than stopping at a green compiler. The updater warns when an existing preserved `opencode.jsonc` lacks this instruction. Claude Code does not load this file and its settings/permissions remain unchanged.

The next Docker run showed that the TechieRag/TrBlazeUI personas could still summarize “authenticated package access unavailable” without proving which NuGet failure occurred. The Docker launcher now exposes `NUGET_CONFIG_FILE=/root/.nuget/NuGet/NuGet.Config`; the OpenCode contract and both OpenCode-only library personas require `test -s`, `dotnet nuget list source --configfile`, and an explicit restore before reporting a block. They distinguish missing mount, missing source, and HTTP 401, and never fall back to Windows `C:\...` sources. Claude personas are untouched.

The first real Docker bridge probe then found the launcher defect: Docker Desktop's read-only `/root/.ssh` bind mount exposed the private key as mode `0777`, and OpenSSH rejected it; the same mount could not receive `known_hosts`. `docs/Dockerfile` now makes `winrun` copy the key to writable `/tmp/opencode-docker/opencode-docker`, chmods that copy to `0600`, and maintains host trust in a writable `/tmp` file. This is Docker-only launcher behavior; the Claude Code setup and its `.claude` files are not replaced.

NuGet authentication is now documented as user-level configuration, never a repository PAT: Windows `%AppData%\\NuGet\\NuGet.Config`, macOS/Linux `$HOME/.nuget/NuGet/NuGet.Config`, and the Docker read-only mount at `/root/.nuget/NuGet`. The TechieRag and TrBlazeUI personas no longer instruct agents to create credential-bearing project configs; they use project `nuget.config` only for non-secret source mapping.

Added `docs/TechieFlow-Library-Persona-Propagation.md`, which records the exact source files in the TrBlazeUI and TechieRag repositories, their `.targets` deployment mappings, and the consumer `.opencode/command/*.md` paths. This prevents framework snapshots from being mistaken for the NuGet package source of truth.

### 2026-08-13 — OpenCode-harness audit: 8 gaps fixed; the OpenCode mirror is gone for good; mirror parity is now Claude-only

A full audit of the OpenCode harness against the OpenCode 1.18.18 binary (evidence + fixes: `docs/TechieFlow-OpenCode-Gaps.md`) found and closed 8 gaps. The durable rule changes:

- **`.opencode/command/TechieFlow/` mirror deleted** — OpenCode registered those files as undescribed phantom *commands* (`TechieFlow/agents/flow-master`, `TechieFlow/tasks/*`), never as agents. OpenCode loads agents/tasks from `opencode.jsonc` `{file:./.tfcore/...}` references; the scaffold/update scripts no longer deploy the mirror, and §7 rule 1 now forbids re-creating it. **The byte-identity constraint between the two harness mirrors is ended** — Claude Code's `.claude/commands/TechieFlow/` mirror stays mandatory and byte-identical to `.tfcore/`.
- **`opencode.jsonc` gained a root `permission.bash` block denying git/gh** (OpenCode has no settings-level hooks; this is the mechanical "GIT IS MANUAL" gate there), replaced every deprecated `tools` block with `permission`, and registered `trblazeui`/`techierag` as `mode: all` agents with **inline prompts** (`{file:}` refs to NuGet-deployed personas hard-fail the whole config when absent). Their `.opencode/command/*.md` wrappers now carry only `description` + `subtask: true` + `agent:` — the only frontmatter keys OpenCode commands honor.
- **`instructions` now includes `AGENTS.md`** (tolerated when missing), and day-1 §7.2 emits a harness-neutral `AGENTS.md` at the app repo root — OpenCode auto-loads it, never `CLAUDE.md`.
- **Invocation references are dual-form** across `.tfcore/` (`/TechieFlow:agents:<x>` … `(OpenCode: /flow-<x>)`); the Claude-side mirror keeps the same dual-form text (harness-neutral prose).
- Verified post-fix: `opencode agent list` = 6 registered agents; `opencode debug config` = 29 commands, zero phantoms, git/gh denied. Claude side verified untouched: `.claude/settings.json` + hooks intact, agents mirror `diff`-clean.

### 2026-08-11 — the `commits.jsonl` design was answered instead of fixed; the hook now reconciles from `pre-commit`, and `.gitattributes` pins LF

**The owner pushed back on the 2026-08-10 answer, and was right to.** That entry established that an empty `commits.jsonl` is the seeded-then-waiting state and closed the item as *by design*. The owner's reply: he codes the same repos on more than one machine, so *"since we are not checking it into repository it would be a pain for me to collect data from them"* — and *"I think this feature increases the friction in data collection."*

The previous answer was correct about the mechanism and wrong about the question. `docs/metrics/` **is** tracked, so nothing is literally unversioned. But the *data* still failed to arrive, for three reasons that only bite on a multi-machine setup, and all three came from the hook appending exactly one record:

- **The newest record is always uncommitted.** `post-commit` fires after the commit is sealed, so its line lands in the *next* commit. Stop working on that machine and it is never pushed at all. The tree is also never clean — commit, and the file is dirty again immediately, forever.
- **A clone with no hook records nothing, silently.** `.git/hooks/` is not part of the repository, so every clone needs its own. The four Mac clones here (`AppStudio`, `TrSetup`, `TrStudio`, `TechieRag`) have `.tfcore/` from 2026-07-11 but no `docs/metrics/` and no `post-commit` — they have simply never been refreshed since telemetry landed, and nothing anywhere said so.
- **Commits made on the other machine were invisible here**, and vice versa. Two half-histories, neither complete, and merging the files by hand is how an append-only log loses records.

**The fix: the hook reconciles instead of appends.** On every commit it now writes a record for **every** commit reachable from HEAD that the stream does not already carry, skipping on `sha` — the same operation as `--backfill-commits`, which it delegates to (`--limit 500 --quiet`), falling back to the old pure-bash single-record path only when `python3` is absent. So after a pull, the next commit on *any* machine backfills everything the other one did. `git log` is itself an append-only log that push/pull already replicates everywhere; the stream was only ever a projection of it, and now it is maintained as one.

**The git ban is untouched.** This is still the owner's own `git commit`, still nothing added to the commit being made, still no agent path near it. `pre-commit` + `git add` — the "obvious" fix for the lag — stays rejected for the same reason as before. Reconciling from the log gets the completeness without putting version control inside an automated path.

**Two supporting changes so the gap cannot hide again:**

- `tf-metrics.sh --report` now prints **`⚠ no post-commit hook in THIS clone of: <app>`** — a filesystem read, never a git call, so it stays agent-safe. `metrics-report.md` tells the agent to surface it in §5 "What is missing" and explicitly **not** to act on it (installing is a refresh; backfilling is git). This is the one telemetry gap the owner could not see by reading the files.
- `tf-emit.sh` accepts a **JSONL batch** on stdin, not just one object, and resolves `project_type`/`harness`/`app` once per batch. Before this, a first reconcile of 400 commits meant 400 bash+python startups inside `git commit`. Single-object and pretty-printed input behave exactly as before; a malformed line is dropped on its own and the rest of the batch still lands.

**The second reported issue — GitHub on Windows warning "This file uses 'LF' line endings, but Git is configured to convert them to 'CRLF' the next time the file is checked out."** Same root cause as the 2026-07-11 incident, one layer out: the **framework repo** pinned `* text=auto eol=lf` back then, but **app repos never got the same treatment**. TrSetup / TrStudio / TechieRag carry the stock Visual Studio `.gitattributes` (`* text=auto`, nothing else); AppStudio has none at all. `text=auto` normalizes the committed *blob* to LF and still lets `core.autocrlf=true` smudge the *working tree* to CRLF on checkout — file on disk and file Git will next write disagree, and Git says so. On a `.jsonl` appended to by machine that is worse than cosmetic: mixed line endings inside a log.

The 8d `.gitattributes` block in all three scripts (added 2026-08-10 with `merge=union` only) now manages four lines:

```
* text=auto eol=lf
*.bat text eol=crlf
*.cmd text eol=crlf
docs/metrics/*.jsonl text eol=lf merge=union
```

`eol=lf` pins the **working tree**, which is the half `text=auto` never covered. `*.bat`/`*.cmd` are pinned back to CRLF — the Windows command processor requires it. The telemetry line is named explicitly as well as covered by `*` because it has to carry `merge=union` anyway. The legacy un-pinned `docs/metrics/*.jsonl merge=union` line (and its managed comment) is **removed** rather than left to shadow the new one — the only time this block edits an existing line. Verified idempotent across four repo states (no file / VS default / legacy line / legacy line with CRLF): re-runs report "already present", dry-run previews correctly, and the owner's own entries are never touched. `tf-emit.sh` also opens the stream with `newline="\n"` so a native-Windows python3 cannot write CRLF into it.

**Owner actions** (agents cannot do either — git is manual): run `update-framework.sh <repo>` per app repo **on each machine you use it from**, then once per repo `git add --renormalize . && git commit` so the committed blobs match the new rules. The scripts print that reminder when they add the block. The framework repo's own `.gitattributes` gained the `*.bat`/`*.cmd`/telemetry lines and needs the same one-time renormalize.

**Propagated to the four Mac repos, and the backfill proves the point.** The owner confirmed the Mac clones carry current code and asked for both the refresh and the backfill. All four (`AppStudio`, `TrSetup`, `TrStudio`, `TechieRag`) took the refresh cleanly: agent-artifact ignore entries added, `docs/metrics/` seeded, the reconciling `post-commit` installed, the four-line `.gitattributes` block written. `--backfill-commits` then recovered **64 commit records** that had been sitting in the logs all along — AppStudio 32 (back to 2025-12-15), TechieRag 22 (back to 2025-12-30), TrSetup 6, TrStudio 4 — LF-only, chronological, and enough for a commit-cadence figure in every repo. Nothing was "collected"; the history was already replicated, and the stream simply had never been asked for it. `--report` now shows no missing-hook warning on any of the four. (`subject_prefix` is `null` throughout — the owner does not use conventional-commit prefixes, which costs nothing but that one field.)

Run under an explicit owner instruction, and worth naming: `--backfill-commits` is documented **owner-run-only** because it invokes git. It is read-only (`git log`, `rev-parse` — no commit, tag, or mutation) and the owner asked for it directly. The doctrine stands; this was a delegation, not a loophole.

**Still not propagated:** the nine active app repos on the Windows machine (`/mnt/c/1MyCode`, `/mnt/c/3AIGenCode`) are unreachable from the Mac. The owner will refresh them there.

**The owner's follow-up found the hole in the reconcile design — duplicate shas — and it is now closed.** Asked *"won't I miss the last line added to `commits.jsonl` when I pull on a different machine?"*, the answer is no: that line describes a commit, the commit itself is pushed, and the other machine's reconcile rebuilds the record from `git log`. But the question exposed the symmetric case nobody had traced. Machine A records commit `N` locally; if that line is not yet pushed when B pulls `N` and reconciles, **both machines now hold a genuine record of `N`**, and `merge=union` — whose entire purpose is to never drop a line — keeps both. `--backfill-commits` skipped duplicate shas, but **`analyse()` did not**, so `commits`, `active_days` and `commits_per_active_day` would have drifted upward exactly in the multi-machine case the day's work was meant to serve. Union merge and de-duplication are two halves of one trade and only one half had been built. New `dedupe_commits()` collapses commit records on `sha` **per repo** (two repos may legitimately share a short sha), the report prints how many it collapsed rather than silently correcting, and only `commits` needs it — `runs`/`gates`/`sessions` describe events that happen on one machine and cannot be independently reconstructed, so union merge has no way to manufacture a second copy. Verified against a stream with a planted duplicate (4 lines → 3 counted, note printed) and against all four live repos (no change). Documented in SCHEMA §5, README §17, and two new WORKFLOW §15 FAQ entries — including the practical wrinkle that `commits.jsonl` always carries one pending line, so git refuses to pull when that file also changed upstream: commit the one-line diff first.

**Then the owner named the thing the reconcile fix had not touched, and the hook moved to `pre-commit`.** *"The wrinkle you are saying is exactly the issue I am saying — when I commit, a new line is added to the file after commit."* Correct, and the advice that came with the earlier fix (*"commit the one-line diff first, then pull"*) was circular: committing to clear the pending line creates a commit whose record is then pending in turn. `post-commit` cannot put its line inside the commit it describes, so **the working tree was never clean, permanently, with no reachable state where it was** — and on a repo worked from two machines that also blocked `git pull` every time the file had changed upstream. The 2026-08-08 design called this "the one-commit lag" and filed it as a caveat. It was a defect wearing a caveat's label; the lag is one commit either way, but "your tree is never clean" is not a lag.

Offered three options (pre-commit + stage · untrack it as a derived cache · leave it), the owner chose **pre-commit + stage**, which keeps the stream in the repo — the thing he asked for at the start — while making the tree clean. New `.tfcore/telemetry/pre-commit` reconciles from the log exactly as before, then `git add`s the one file so records ship *inside* the commit. `post-commit` is deleted from the framework, and `install-metrics.sh` **removes** an installed one (identified by the template's marker, so a hook the owner wrote is never touched) — `rsync --delete` on `.tfcore/telemetry/` retires the deployed template copies on the next refresh.

**This reverses a documented decision, so the risk it was rejected over is bounded rather than waived.** DECISIONS.md §3 had explicitly rejected `pre-commit` + `git add` as "putting version control inside an automated path"; that entry is now revised in place with both halves of the reasoning rather than rewritten. The bounds: it stages **exactly one path** (`docs/metrics/commits.jsonl` — never a directory, never `-A`, so it cannot pull source into a commit); on a **partial commit** (`git commit -- <paths>`, detected via `GIT_INDEX_FILE`) it writes the record and does **not** stage, so it can never add a file to a commit deliberately scoped down; and **every path exits 0**, because a pre-commit hook exiting non-zero *aborts the commit* and telemetry has no veto. Everything it skips — merges (git runs `pre-merge-commit` instead), `--no-verify`, rebase, cherry-pick, partial commits — is picked up by the next ordinary commit's reconcile, so skipping is never losing. Constraint 1 is untouched: *agents* still never run git, `block-git.sh` is unchanged, no agent path reaches the hook. What actually moved is the narrower habit that the framework's own git usage stays read-only — which was never a stated constraint, only an artifact of the post-commit design. `install-metrics.sh` also **never replaces a pre-commit hook it did not write** (unlike the old post-commit path, which backed up and replaced): losing someone's lint gate to a telemetry install is a worse outcome than not collecting commit records, so it warns and tells you how to chain instead.

Redeployed to all four Mac repos: `post-commit` removed, `pre-commit` installed, stale template swept, `--report` clean on every one.

**A classification limitation surfaced by the refresh, deliberately not "fixed".** `install-metrics.sh` auto-detected `TechieRag` as `project_type: app`, not `library` as SCHEMA §1 lists it. The detector is not wrong — the repo now hosts **two** products: the packable `src/TechieRag*` libraries *and* `apps/TechieDesk`, a head with screens, each with its own checklist (`docs/TechieRag-Checklist.md`, `docs/TechieDesk-Checklist.md`). `detect_type` takes `head -1` of the checklists, lands on TechieDesk, finds an executable head and says `app`. Since TechieDesk genuinely can fail the visual gate, `app` is the defensible value for the repo *as a whole* — `library` would claim a gate can never fire when it can. The real limitation is that `project_type` and `tf-emit.sh`'s `app` inference are both **per-repo, one value**, and this repo breaks the one-checklist-per-repo assumption: with two checklists present, `tf-emit.sh` falls back to the directory name, so every record here is stamped `app:"TechieRag"` even when the work was TechieDesk's. Left as-is and logged rather than patched — splitting the repo, or teaching telemetry about multi-product repos, is the owner's call, not a side effect of a line-endings fix.

**Also updated:** `SCHEMA.md` §5 (reconcile table, the `branch` field's honest limitation — a reconciled record carries the reconciling clone's branch, because `git log` does not retain per-commit branch membership, `merge=union` note) · the generated `docs/metrics/README.md` (new "Working on more than one machine" section, replacing the "it will sit empty indefinitely" paragraph) · `README.md` §17 (new "Working across several machines" subsection) · `WORKFLOW.html` (§15 two new FAQ entries — multi-machine collection, and the CRLF warning verbatim; §17 lag panel + a new multi-machine panel) · `DECISIONS.md` (the one-commit-lag decision revised in place, not overwritten) · `docs/TechieFlow-Telemetry-Runbook.md` · `metrics-report-template.md`.

### 2026-08-10 (3) — the artifact rule extended to the harness: `scripts-cluster-*` was the same defect one layer up

**The owner asked why `scripts/` and `scripts-cluster-*` folders were still appearing after the morning's artifact fix.** Investigation split the question in two, and only one half was a bug.

**`scripts/` (no hyphen) is legitimate and must never be touched.** Five repos have one: TrBlazeUI (`release-*.sh`, `run-demo.sh`), TechieExtensions (`create-release.ps1`, `setup-dev.ps1`), TechieCode (`test-cross-platform.ps1`, `test-performance.ps1`), TechieBlog (`Rename-Project.ps1` + its `.sh`, dated January 2026 — it predates the framework), and TrSetup (empty, a leftover from REQ-FN-034 deleting `publish.*`/`preflight-gate.*`). `document-project.md:166` even documents `scripts/` as a normal repo convention. Not litter.

**`scripts-cluster-*` was real, and it was the morning's own fix leaking.** TechieBlog alone had four — `scripts-cluster-b|f|g|i/`, dated 2026-08-09 — each holding a hand-written `smoke-cluster-*.mjs` (plus a `cleanup-cluster-i.mjs`) written by a §4/§4a role-cluster fan-out. The entry above diagnosed the original bug precisely — *"the doctrine was applied to the name the tool defaults to, not to the names the agents actually invented"* — and then fixed it by banning one more literal name family. So the ARTIFACT-LOCATION RULE pinned where the **tools write** and said nothing about where an agent puts the **scripts it authors**; the fan-out stopped creating `test-results-cluster-a/` and created `scripts-cluster-b/` instead. Same defect, different noun, four more untracked folders.

**Two findings that make this worse than a naming slip:**

- **The `outputDir` pin could never have reached these scripts.** They do `import { chromium } from 'playwright'` — the **library**, not the test runner. `playwright.config.ts` is never loaded, so `outputDir` does not apply and nothing wipes what they write. `scripts-cluster-b/smoke.mjs:10` hardcodes `const SHOTS = '/mnt/c/1MyCode/TechieBlog/test-results-cluster-b'` and `mkdirSync`s it — an absolute path to a banned directory, created by a script the ban's enforcement mechanism cannot see.
- **TechieBlog's `.gitignore` is the archaeology of chasing names**: a one-off `test-results-blogapp/` line from an earlier round, then the managed block with `tests/.artifacts/` + `test-results-*/` appended below it. Neither covered `scripts-*`.

**The fix — a rule about the class of thing, not the filenames.** `verify-phase.md` §1's rule now opens on *everything this run generates that is not a deliverable — what the tools output **and** what you write to drive them*, both under `tests/.artifacts/`, with an explicit instruction not to reason by the letter of the list (*any* new root-level `<name>-<slug>/` for a fan-out is the same defect). New bullets: **harness scripts go in `tests/.artifacts/harness/`**, named per cluster *inside* the folder; the project's own `scripts/` is off limits in **both** directions (never write a harness into it, never delete it); a promoted harness stops being scratch and becomes a real spec under `tests/verify/`; and a library-driving script must place its own captures under `tests/.artifacts/` and **never hardcode an absolute path**. §1's gitignore list and sweep, and §7 teardown, extended to `scripts-*/` — with the hyphen and root-anchor requirement stated at every site, plus a "if it's plainly not a run harness, report it and leave it" escape so the sweep can't eat something real. `_smoke-test-policy.md` + `build-phase.md` §6 bound identically.

**Ignore entry is `/scripts-*/`, deliberately** — leading slash so it matches only a root-level directory, hyphen required so the tracked `scripts/` can never match. Added to `GI2_LINES`/`GI2_PATS` in all three scripts (legacy-only, like the `test-results` pair: a compliant run writes none of them).

**Swept + propagated.** TechieBlog's four dirs deleted (backed up to the session scratchpad first); a full `maxdepth 2` scan of both repo roots confirmed no other app had any. 3 tasks mirrored ×2 (byte-identity verified), all three scripts `bash -n` clean, `update-framework.sh` re-run across all 9 `.tfcore` repos — each reported `added agent-artifact entries: /scripts-*/`, and TrBlazeUI/TechieBlog were spot-checked to confirm their real `scripts/` survived. WORKFLOW.html (§gitignore paragraph + a new one on the harness half + the FAQ entry, retitled to include the `scripts-cluster-b/` symptom) + README §mirrors updated.

### 2026-08-10 (2) — §4c, the performance gate: speed becomes gradeable, but only against a budget someone declared

**Where this came from.** While clearing the artifact litter (entry below), the throwaway dirs turned out to contain a hand-written load harness (`loadharness.py`, `ab.sh`) an agent had built from scratch to grade TechieBlog's REQ-NFR-001. That is the tell: §4a proves the data is present, §4b proves the screen is usable, and **nothing covered speed** — a page rendering every control perfectly in nine seconds passed every gate the framework had. An agent needing to invent tooling mid-verify is a missing framework feature, not a clever agent.

**The design constraint that shaped everything: this gate must not cry wolf.** A perf number on a dev box — WSL→Windows networking, sibling build agents, tiered JIT — is noisy. A gate that fails REQs on noise teaches the owner to ignore verdicts, and that costs far more than the defects it would have caught. Every decision below follows from that:

- **It never invents a budget.** §4c grades a REQ **only** if its acceptance criteria carry a machine-read line: `perf-budget: <p50|p95|max> <ttfb|load> <= <N>ms [@ concurrency <N>]`. No line → the gate does not run, `perf` is omitted from `gates_run`, nothing is reported. A REQ whose prose says "should be fast" is explicitly **not** gradeable — the run flags it in §8 as needing a number in the BRD, and moves on. Picking a sensible-sounding threshold would be the framework inventing a requirement.
- **Three bands, and the middle one is the point.** ≤ budget → `PERF-OK`. > budget but ≤ budget × 1.25 → `PERF-MARGINAL`, a dated remark that **never blocks `Verified`**, so drift is visible before it is a failure. > budget × 1.25 → `PERF-FAIL` → `Needs re-verify`.
- **Four refusals to grade**, each producing `PERF-UNMEASURED` with the reason: Debug build (no steady-state JIT — not evidence), `weak` sample (<20 behind the p95), any error or non-200 during the run (contaminated distribution, and the failure belongs to `acceptance`), visibly contended host.
- **MAUI native heads are not perf-gated at all.** The harness speaks HTTP; an Appium screen has no URL, and launch/frame timing is a different discipline. Same doctrine as `⚠ STATIC-ONLY` — unmeasured is unmeasured, never passed.

**New file `.tfcore/utils/tf-perf.sh`** — sibling of `tf-emit.sh`, python3-only, no new dependency. Samples TTFB (time to the first body byte) and full load over a declared path set at graded concurrency; discards warm-up requests; reports **p95, never the mean**; emits a `per_path` breakdown so the slow page is identifiable rather than just the slow screen; flags `weak` under 20 samples; stamps `build_config` and a machine fingerprint. **It produces numbers and never a verdict** — it does not read budgets, touch a checklist, or emit telemetry. A measurement tool that also judges is one you cannot audit when a number looks wrong. Exit codes: 0 measured · 2 unreachable · 3 bad args. Verified end-to-end against a synthetic server with injected 10/50/250 ms delays: measured p95s tracked the injections, `per_path` isolated `/slow`, and all three bands plus all four refusals fired correctly.

**Telemetry — the part that needed the most care.** `gate` gained `perf` (execution order now `build` → `acceptance` → `render` → `visual` → `perf` → `standards`; first-failing-gate semantics unchanged, so a REQ already `VISUAL-FAIL` still records `visual`). `failure_class` gained `slow-ttfb` / `slow-load` — **naming the metric only; the measured milliseconds are never emitted**, because a latency figure is a property of one machine on one day and these streams are pooled across hosts and months.

The real hazard is subtler and is now handled in code, not just prose: **a gate added mid-stream is structurally understated in the raw distribution.** Every record written before 2026-08-10 had zero chance of recording `perf`, and most records after it still will not run the gate. A `Counter` over `gate` therefore says almost nothing about how good the perf gate is. New **SCHEMA §3.5** states the correct denominator — `failures with gate="perf" ÷ records with "perf" in gates_run` — and `tf-metrics.sh` now carries a `LATE_GATES` table and prints coverage beside the count (`perf gate: ran on N records, caught M -> X%`, or `not yet run on this data (gate added 2026-08-10)`), with an explicit line that the share in the distribution above is **not** that rate. This is the same reasoning as the live/backfilled provenance rule arriving by a different route: a gate that ran on 6 of 400 records did not fail to catch things, it was not asked. Verified against synthetic data covering both branches and re-checked against TechieBlog's real 127-record stream (no regression; `MIN_N = 3` honored).

**A design bug the first real test caught — and the rule that replaced it.** The gate's original precondition list said *"`errors > 0` or any `non_200` → `PERF-UNMEASURED`"*, reasoning that failures contaminate a latency sample. Running it against TechieBlog's REQ-NFR-001 at `@ concurrency 100` produced **321 of 500 requests timing out** — and the gate would have shrugged and recorded *not measured*. That is exactly backwards: **requests timing out under load IS the perf result**, and a budget written `@ concurrency 100` is precisely a claim that this does not happen. The blanket rule made the gate useless at the concurrency levels it exists for.

Replaced with a rate-based branch, since only the rate separates the two situations: **`error_rate` ≥ 0.10 with timeout/connection error kinds → `PERF-FAIL`, `failure_class:"timeout"`** (the app did not serve the declared concurrency; report the completed/attempted split and label the p95 as survivors-only); **0 < `error_rate` < 0.10 → `PERF-UNMEASURED`** (a handful of failures means the sample is contaminated, not that the app is overloaded); **any `non_200` → `PERF-UNMEASURED` regardless of rate** (a 404 is a wrong path set, a 5xx belongs to the `acceptance` gate — neither is a latency verdict). A load-shed run can be both `weak` and a genuine `PERF-FAIL`; the load-shed verdict wins, because it does not depend on the latency distribution being trustworthy. `tf-perf.sh` now emits `attempted` and `error_rate` so the branch is mechanical rather than eyeballed, and `failure_class` gained **`timeout`** (SCHEMA §3.3 + the §6 status-mapping table, which now has separate PERF-FAIL rows for *slow* and *load shed*).

**Also edited:** `verify-phase.md` §0 (capture `perf-budget` into the working list) · §4c (new) · §5 · §6 verdict list + status-mapping table (`PERF-FAIL` / `PERF-MARGINAL` / `PERF-UNMEASURED` rows) · STRICT GATE clause (widened *only* for budget-carrying REQs) · §6a (`gates_run` honesty, verdict→record mapping, and the explicit rule that **`PERF-MARGINAL`/`PERF-UNMEASURED` are never emitted as failures** — a warning in a stream that counts catches would corrupt the one number the gate exists to produce) · §8 report line · Key principles · `_smoke-test-policy.md` (smoke may measure, may never write a perf verdict — ceiling stays `Implemented`) · `verifier.md` persona (two new core principles) · `split-brd.md` + checklist template (copy the budget line **verbatim**, never synthesize, never drop) · BRD template §11 (the grammar, as an agent-facing HTML comment, with "do not invent a budget" stated where it will be read).

Wired per the contract: 3 tasks + 1 agent mirrored ×2 (byte-identity verified), `.tfcore/utils/` already rsyncs to apps, no new command so `opencode.jsonc` is unchanged, WORKFLOW.html §7 + cheat-sheet + quick-ref + README mirrors, propagated to all 9 app repos.

### 2026-08-10 — Test artifacts confined to `tests/.artifacts/`; the empty `commits.jsonl` explained; the team edition linked

Three owner-reported items from one review pass. Two were questions with a documentation answer; one was a genuine defect.

**1. The artifact-litter defect — repo roots filling with screenshot dumps.**

The owner found directories named `test-results/`, `test-results-cluster-a/` … `-cluster-l/`, `test-results-tr054/`, `test-results-blogapp/` piling up at app repo roots, uncommitted and unignored. Two independent faults stacked:

- **The framework never pinned Playwright's `outputDir`.** `verify-phase.md` §1 said only *"ensure a minimal `playwright.config.ts` exists … If absent, create one with testDir/use/reporter"* — no `outputDir`, and no instruction to touch a config that already existed. Playwright's default is a repo-root `test-results/`, so that is what every project got, and a project whose config predated any change kept getting it forever.
- **Fan-outs invented suffixed siblings, which the ignore pattern could not match.** §4/§4a fan out by role-cluster; agents gave each cluster its own output directory via `--output test-results-cluster-x`. `test-results/` does **not** match `test-results-cluster-a/` — so every one of them landed untracked in the owner's commit view, and they accumulated one directory per run with nothing ever cleaning them up (Playwright only wipes the *configured* `outputDir`). TechieBlog reached fourteen.

The framework had the right doctrine already ("any machine-generated file a task introduces gets its `.gitignore` entry in the same step") and still lost, because the doctrine was applied to the *name the tool defaults to*, not to the *names the agents actually invented*. The fix is therefore a location rule, not another ignore pattern — patterns chase names, a pinned `outputDir` removes the choice:

- `verify-phase.md` **§1** — pins **`outputDir: './tests/.artifacts/test-results'`** in a full canonical config block, and now says *create if absent, **edit if present and unpinned*** (the old "if absent" wording is why existing projects never self-healed). Adds the hard **ARTIFACT-LOCATION RULE**: no repo-root `test-results/` or `test-results-<slug>/` sibling, ever; no `--output test-results-…`; isolation for a parallel run is permitted **only** as the subfolder `--output tests/.artifacts/<slug>`; and the statement of what these files are for — *failure evidence with a session lifetime*, cited by path in a §6 Remark during this run, never work product, never committed, not expected to survive the next run. Plus a one-time sweep: delete any repo-root `test-results*` directory found (root-level, name-matched only — `tests/`, `docs/screenshots/` and everything else are off limits).
- `verify-phase.md` **§3b / §5 / §6 / §7 / §8** — Appium captures land in the same place (the rule is driver-independent); §5 forbids a bare `--output`; the ledger + report evidence paths updated; **§7 teardown** must leave no artifact directory outside `tests/.artifacts/` (and must NOT delete `tests/.artifacts/` itself — the paths cited in §6 Remarks have to still resolve for the owner reading the report today).
- `_smoke-test-policy.md` + `build-phase.md` §6 — bound by the identical rule, so a self-smoke cannot reintroduce what the verifier stopped doing.
- All three scripts' ignore block (`GI2_LINES`/`GI2_PATS`) — gained `tests/.artifacts/` and the `test-results-*/` glob. **The bare `test-results/` and the glob are LEGACY-ONLY entries now**; a compliant run writes neither, and they exist purely to keep old trees quiet.

**What is deliberately NOT swept up:** `docs/screenshots/<APP>/` — the DevGuide's reviewed screen captures — are human work product, TRACKED on purpose, and untouched by any of this. The distinction that matters: a screenshot the owner reviewed and a doc references is a deliverable; a screenshot Playwright took because an assertion failed thirty seconds ago is a log line that happens to be a PNG.

**2. `commits.jsonl` empty in every repo — BY DESIGN, not a bug.**

Verified rather than assumed: `.git/hooks/post-commit` is installed in all nine app repos, and the stream demonstrably works — TechieBlog, the only repo actively committed to since telemetry landed, carries real records while every other repo sits at 0 bytes. That is the seeded-then-waiting state, not a failure. `install-metrics.sh` seeds all four streams so every repo has the same shape and no writer has to test for its file's existence; each then fills only when its own event occurs, and `commits.jsonl` is written **solely by the owner's own `git commit`** — no agent path can reach it (agents cannot run git at all). Empty files should be committed with everything else, so the first real record is a one-line diff rather than a file appearing from nowhere. Documented in three places a reader might land: the generated `docs/metrics/README.md` (inside `install-metrics.sh`), README §17, and a new WORKFLOW §15 FAQ entry.

**3. The team edition is now linked from here.**

The [AI-First Development Playbook](https://github.com/techierathore/AI-First-Playbook) already linked *back* to TechieFlow as the solo edition; the link was one-directional. Added README **§18 "Team edition — the AI-First Playbook"** — a solo-vs-team comparison table (unit of work: the run vs the feature; 5 compressed phases vs 10 steps/4 gates; Claude Code + `.tfcore/` vs OpenCode + BMAD personas; what each carries that the other doesn't) and a "which one do you want?" note — plus a header blockquote so the relationship is visible without scrolling. Mirrored to WORKFLOW.html §18 + its TOC. Also corrected the §3 repo-map line, which still claimed "16 sections" after §17 was added on 2026-08-08.

### 2026-08-08 — Development telemetry: the framework now keeps the evidence it was already producing

**The problem.** Every `*verify` run applied four separately-named gates (acceptance, §4a data-render, §4b visual-truth, standards-grep) to individually-identified requirements and wrote verdicts into the one checklist's Requirements Status table, plus `docs/.last-verify.json` as a run ledger. Then the next run overwrote the ledger, the table was mutated in place, and the history was gone. The framework could not answer three basic questions about any project built with it: **first-pass rate**, **gate catch distribution**, **escape rate**. Implemented from `docs/TechieFlow-Telemetry-Runbook.md`.

**The data model.** Four append-only, schema-versioned JSONL streams per app repo, under **`docs/metrics/` — TRACKED by version control on purpose**, since this is the one thing the framework cannot reconstruct after the fact (verified: no pattern in either managed `.gitignore` block catches it, and all three scripts now assert that at deploy time):

- **`gates.jsonl` — the primary stream.** One record per REQ verdict per verify run. Its `gate` field is **the FIRST gate that failed** (`build` → `acceptance` → `render` → `visual` → `standards`, in execution order — recording a later one would inflate the visual gate's apparent catch rate), `null` on a pass, or **`escaped`** when `*triage-issues` logs a defect a human found after every gate passed it. That one field produces both the gate catch distribution and the escape rate. `attempt` is *derived* by counting prior live records (`tf-emit.sh --next-attempt`), never guessed.
- **`runs.jsonl`** — one per framework command run, carrying `mode` (`build` vs FIX — the rework metric), `reqs_touched` (IDs only), `files_written`, `duration_s`.
- **`sessions.jsonl`** — written by a `SessionEnd` hook (event name verified against the installed Claude Code 2.1.226, not assumed). Token counts only: transcripts carry no per-message cost, so `cost_usd` is `null` and "cost per verified REQ" is reported **in tokens** — a rate-card multiplication would be an estimate presented as a measurement.
- **`commits.jsonl`** — written by the **owner's own `post-commit` hook**. Known limitation documented everywhere it matters: post-commit fires after the commit is sealed, so its record rides in the *next* commit — metrics lag reality by one commit. NOT worked around with pre-commit + staging, because that would put version control inside an automated path.

**Non-goal, stated so a future session doesn't add it:** cycle-time-per-feature. The owner hands a checklist to a phase and runs it; the unit of work is **the run**, not the ticket.

**The git ban is untouched.** `block-git.sh` is byte-identical. No agent path runs git. The only file in the framework containing version-control commands is `.tfcore/telemetry/tf-metrics.sh`, whose `--backfill-commits` / `--backfill-gates` modes are **owner-run only**; its read-only `--report` / `--rollup` modes run no git and are what the `*metrics` task invokes.

**New files:** `.tfcore/telemetry/SCHEMA.md` (canonical schema — every field, enum, and known limitation; read before emitting), `.tfcore/utils/tf-emit.sh` (**the single append primitive** — takes a stream name + JSON on stdin, validates, appends one line, injects `v`/`ts`/`project_type`/`app`, and **exits 0 unconditionally**: missing dir, malformed JSON, absent `python3`, full disk — the event is dropped and the caller continues, same fail-open posture as `guard-status.sh`/`guard-verify.sh`), `.tfcore/telemetry/install-metrics.sh` (per-repo setup, idempotent, auto-invoked by all three scripts), `.tfcore/telemetry/post-commit`, `.tfcore/telemetry/tf-metrics.sh`, `.tfcore/hooks/metrics-session.sh`, `.tfcore/tasks/_metrics-emit-gate.md` (**the doctrine doc — sibling of `_status-update-gate.md`**, carrying the nine constraints), `.tfcore/tasks/metrics-report.md`, `.tfcore/templates/v4custom/metrics-report-template.md`.

**Edited:** `verify-phase.md` **§6a** (the highest-value edit — per-REQ gate emission, first-failing-gate captured, `attempt` derived; §0 now stamps the run start) · `build-phase.md` §0 + **§7a** (run record with the `mode` build-vs-FIX distinction) · `fix-issues.md` §6a · `triage-issues.md` §0 + **§6a** (the `gate:"escaped"` records — this is what makes escape rate computable at all) · `_status-update-gate.md` **item 10** (the status gate is now also the telemetry trigger) · nine further tasks gained a run-emit step (`handoff-phase`, `split-brd`, `amend-docs`, `refresh-status`, `devguide`, `productguide`, `mockups`, both `day1-*`) — low value individually, but the run stream is only honest if it is complete · `flow-master.md` (**`*metrics`** command + help row + REQUEST-RESOLUTION + dependency).

**`project_type` and why gate metrics are segmented.** Auto-detected ONCE (packable `.csproj` → `library`; `.razor`/`.xaml` → `app`; no source → `docs`; this repo → `framework`), printed loudly, and written to `core-config.yaml → metrics.project_type` — a **preserved** file, so the classification survives every `update-framework.sh` and is never re-guessed. Correct a wrong guess with `.tfcore/telemetry/install-metrics.sh . --type <type>`. Gate-catch distribution is only meaningful where the same gates *could* fire: a `library` (TechieRag, TrBlazeUI) has no screens, so it can never fail the §4b visual gate, and pooling it understates that gate's real catch rate.

**The provenance rule — enforced in code, not just prose.** Two separations, the same rule twice: (a) records not written at the moment of the event carry `backfilled:true` and never pool with live records; (b) records never pool across `project_type`. **No report may print a combined first-pass rate, gate catch distribution, or escape rate crossing either boundary — not as a merged figure, not as a "total" row, not as an "overall" summary line.** `tf-metrics.sh` has no code path that produces one, which is deliberate: the task must make the tempting number impossible, not merely forbidden. Backfilled data appears in an adjacent labelled column with a footnote naming the inferred fields. Additionally, **any REQ carrying backfilled history is excluded from the live first-pass rate** — its live `attempt` numbering restarts at 1, so counting it would import the guess. Commit-derived metrics are exempt from both separations (the commit log is a real append-only log, and commit volume is comparable across types). The reasoning, recorded because it will be questioned: a merged first-pass rate cannot be defended when someone asks how attempts were counted, since backfilled attempts are inferred from a mutable status table that never recorded them — and one indefensible figure contaminates every other number on the page.

**Backfill — know what the data is worth.** `--backfill-gates` parses existing `<APP>-Checklist.md` Requirements Status tables + dated Remarks (`⚠ visual:` / `⚠ render gate:` / `⚠ UAT bug` markers classify the gate; only the *classification* is stored, never the remark text). Every record carries `backfilled:true` and `inferred:[...]`. **`attempt` is inferred on all of them, always** — the status table is a mutated-in-place snapshot, so a REQ that failed three times then passed is indistinguishable from one that passed first try. Backfilled gate data is **context and volume, never evidence for a published rate**. `--backfill-commits` is different and genuinely reliable.

**Privacy.** Records carry IDs, counts, durations, verdicts and file paths *at most*. `failure_class` is a closed enum (`blank-data`/`zero-rows`/`overlap`/`clipped`/`offscreen`/`exception`/`assert-fail`/`naming`/`build-error`/`other`) precisely so no free text can leak; commit **subjects** are discarded on the spot and only a `feat|fix|docs|chore|refactor|test|build` prefix is kept. This framework runs on employer projects and the files are append-only — a leaked field is not something you fix later.

**Wirings (contract §7):** all edited tasks + `flow-master.md` mirrored byte-identically to `.claude/commands/TechieFlow/` and `.opencode/command/TechieFlow/` (`diff -rq` clean); `opencode.jsonc` gained `techieflow:tasks:metrics-report` + the flow-master description mention; **the `SessionEnd` hook was added to the canonical `.claude/settings.json` block in ALL THREE scripts identically** (the updater force-refreshes `settings.json`, so a block present in only two of three silently reverts on the next update) plus the framework's own settings.json; `update-framework.sh` gained `telemetry` in `FRAMEWORK_SUBDIRS`; both scaffolds create + seed `docs/metrics/`; all three assert no ignore rule swallows it. `WORKFLOW.html` + `README.md` gained **§17 "Development telemetry"** (nav entry, §14 quick-ref row, "Last revised" bumped). Decisions + the Playbook schema mapping recorded in `DECISIONS.md`.

**No separate install step (design correction, same day).** The first cut put telemetry setup behind an owner-run `install-metrics.sh`, reasoning that installing a git hook must stay outside an automated path. Wrong twice: `update-framework.sh` is the owner's command, and **installing a hook is a file copy, not a git operation**. Setup now runs inline in `update-framework.sh` + both scaffolds, locating `.git/hooks` by reading the filesystem (`.git/` dir, or the `gitdir:` pointer when `.git` is a file) and **never invoking the git binary** — so it behaves identically whoever triggers the refresh, needs no permission prompt, and `block-git.sh` is untouched. `install-metrics.sh` survives only as the auto-invoked implementation (one source of truth instead of the same block pasted into three scripts) and as the manual reclassifier `--type`. Related: **the `post-commit` hook is optional** — it is the only component with a known defect (the one-commit lag) and the only one whose data reconstructs perfectly without it, since `tf-metrics.sh --backfill-commits` reads a log that is itself append-only. Delete the hook and backfill on demand and nothing is lost; that is precisely the opposite of `gates.jsonl`, whose history is unrecoverable, which is why the rest must be written as it happens.

**Owner actions:** re-run `update-framework.sh` per app repo — that is the whole of it (see `DECISIONS.md` §5 for the list and the `project_type` the detector will choose); check the classification line it prints and correct with `--type` if the heuristic guessed wrong; restart open sessions so the new `SessionEnd` hook loads.

### 2026-07-16 — `*triage-issues`: the ANALYZE-ONLY bug front door (UAT/production bugs get logged, not auto-fixed)
Owner report from **AstroLyfe UAT**: human-found bugs (the kind that surface at UAT or in production) had **no analyze-and-plan activity** in the flow. The owner told flow-master in free text to *analyze* the bugs, *re-verify the other features*, and *update the checklist* — deliberately NOT asking for fixes — and the agent matched the request to `*fix-issues` (the only bug command) and **started fixing code afterwards anyway**. Two defects: (a) no command whose *deliverable* is the bug analysis/paper-trail, (b) nothing told fix-issues that "analyze" is not "fix".
**New command:** **`*triage-issues {AppName} {evidence} [verify]`** on flow-master (task `.tfcore/tasks/triage-issues.md`). Evidence = a screenshots folder (same channel as fix-issues) **and/or a written bug list** (UAT reports often arrive as prose). It boots the app itself (smoke policy rules apply), reproduces each issue live with Playwright (data-render + visual-truth gates applied observationally), maps it to the owning screen + REQ via the DevGuide, echoes a triage table whose action column is a **checklist action, not a builder**, then writes the deliverables: regression inside an existing REQ's scope → Status `Needs re-verify` + dated `⚠ UAT bug {date}: {symptom} (evidence; kind)` remark (demotions never trip guard-verify); defect with no owning REQ → new `Planned` row (next free ID, right prefix) + acceptance detail bullet (genuinely new *scope* flags `*amend-docs` instead of inventing BRD text); could-not-reproduce → dated remark + owner question, never a guess. Optional literal **`verify`** EXECUTES verify-phase inline scoped to the demoted REQs' sibling REQs (same screens/services) — a real run that writes the `docs/.last-verify.json` ledger; without it no verdict promotions at all. Ends on the status gate (PROJECT-STATUS .md + .html; a Verification-log row ONLY if `verify` ran) with **next command = `*fix-issues {AppName} {Folder}`** naming the REQ IDs (fallback `*build-phase` when there's no evidence folder). **HARD SCOPE RULE stated twice in the task:** read-only on `src/`/`tests/`, no builder sub-agents (`/trblazeui`/`/techierag`/general-purpose fixers), no "obvious one-liner" fixes, never writes `Verified` itself; "if you changed a source file, this task FAILED".
**Root cause hardened where agents read:** `fix-issues.md` gained **§0 Scope guard** — if the owner's words ask only to analyze/triage/log/document (no fix asked), STOP and execute triage-issues.md instead; "'Analyze these bugs' is NEVER permission to edit code" — plus a matching Hard-rules bullet and an intro cross-pointer. `flow-master.md` gained the **ANALYZE IS NOT FIX** core principle (docs-only deliverable on analysis requests; fixing code nobody asked to touch is overreach), REQUEST-RESOLUTION examples ("analyze/log these bugs" → `*triage-issues`, "fix these bugs" → `*fix-issues`), the command + help-template entries, `whenToUse` mention, and `triage-issues.md` in dependencies.
**Wirings (contract §7):** task + fix-issues + flow-master mirrored byte-identically to `.claude/commands/TechieFlow/` and `.opencode/command/TechieFlow/` (`diff -rq` clean); `opencode.jsonc` gained `techieflow:tasks:triage-issues` + the flow-master agent description mention; WORKFLOW.html gained **§7.12** (after §7.11, anchor `#triage-issues`), the A/B "Process at a glance" flowcharts gained the `UAT/prod bugs — log, don't fix yet` edge (`G → T → X`), §5 handoff panel + §7.11 cross-pointers, agent-roster row, §14 quick-ref row, §15 FAQ entry, task-file list, "Last revised" bumped; README mirrored at every equivalent spot. Propagated to the WSL-side apps via `update-framework.sh`. Session memory: new `triage-issues-command.md` + index line; `fix-issues-frontdoor.md` cross-linked. **Not changed:** `_status-update-gate.md` ladder (bug rows logged by triage are ordinary build-tier rows; the triage task itself states that their front door is `*fix-issues`).

### 2026-07-11 — Windows-side pull of the Mac commits CRLF-smudged the scripts AND the guard hooks; `.gitattributes` now pins `eol=lf`
The owner pulled the Mac-portability commits onto the Windows/WSL clone and `update-framework.sh` died with `/usr/bin/env: 'bash\r': No such file or directory`. Root cause: the Windows-side checkout (`core.autocrlf=true`, `filemode=false`, `ignorecase=true` — a Git-for-Windows-style clone) smudged every file the pull rewrote to CRLF, because the repo's old `.gitattributes` said only `* text=auto` — that normalizes committed blobs but leaves working-tree endings to `core.autocrlf`. Blast radius: all 6 `*.sh` (3 scripts + the 3 `.tfcore/hooks` guards) plus 13 pulled text files (README, WORKFLOW.html, WorkFlow-Context, LICENSE, verify-phase/_smoke-test-policy ×3 mirror copies, build-invocation-ladder, both sample coding-standards docs). **The nasty part: a CRLF hook script fails bash parsing with exit 2, so the PreToolUse guards BLOCKED the agent's own Bash (block-git) and Write/Edit (guard-verify) — a total tool lockout.** The unblock had to come from the owner: one in-session `! find /mnt/c/3AIGenCode/TechieFlow -type f -name '*.sh' -exec sed -i 's/\r$//' {} +`. The agent then stripped CRLF from the remaining 13 files (harness-mirror byte-identity re-verified with `diff -rq` — clean), replaced `.gitattributes` with `* text=auto eol=lf` + `*.sh text eol=lf` + image `binary` entries (working tree LF-pinned on Windows/WSL/macOS — `core.autocrlf` can never smudge this repo again), and ran `update-framework.sh` on all 7 WSL-side apps (AppManager, AppStudio, TechieRag, TrBlazeUI, TrSetup, TrStudio, AstroLyfe@`/mnt/c/1MyCode`) — each app also picked up the missing agent-artifact `.gitignore` entries, and every app's deployed hooks verified LF + `bash -n` clean afterward. **Owner actions:** run `git add --renormalize . && git commit` once in this repo (agents never run git); restart any open Claude Code sessions on the refreshed apps. Standing lesson for agents: if a PreToolUse hook error mentions `\r` or `$'\r': command not found`, the line endings are the emergency — nothing else is diagnosable until the hooks parse again, and the fix must come from the owner via a `!` command because the broken hooks block Bash and Write/Edit alike.

### 2026-07-11 — Framework moved to macOS natively; scripts made portable (self-locating TEMPLATE, BSD-safe realpath/sed, exec bits)
The owner moved the framework repo (and the app portfolio) from Windows/WSL to a Mac, natively — new home `/Volumes/MacD/MyCode/TechieFlow`. Three portability defects fixed in the scripts, all verified by running the real flows on macOS:
- **Hardcoded WSL path:** all three scripts carried `TEMPLATE="/mnt/c/3AIGenCode/TechieFlow"` — dead on any other machine. Now self-locating: `TEMPLATE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"`, so the repo works from wherever it lives (WSL, macOS, Linux). Usage headers de-WSL-ed to `/path/to/TechieFlow/…`.
- **GNU-only `realpath -m`** (scaffold-greenfield): macOS's BSD realpath has no `-m`. The script now `mkdir -p`s the target first, then resolves with plain `realpath` (the template-refusal branch `rmdir`s the empty dir it may have just created).
- **BSD-hostile `sed -i -e`** (update-framework's legacy `.bmad-core` migration): BSD sed reads `-i -e` as backup-suffix "-e", littering `core-config.yaml-e`. Replaced with sed-to-temp + `mv`.
- **Exec bits:** the Windows→Mac copy dropped `+x` on `*.sh` and `.tfcore/hooks/*.sh` (scripts failed with `permission denied` when invoked directly). Restored via `chmod +x`; app-side hooks are invoked as `bash "$…"` per settings.json so they were never broken.
- **Verified on macOS** (stock zsh environment, Apple openrsync protocol 29): `scaffold-brownfield.sh` onto a fake app with existing `src/` → full deploy incl. settings.json + gitignore block; `update-framework.sh --dry-run` itemizes and the real run refreshes; `scaffold-greenfield.sh` onto a not-yet-existing path works (the old `realpath -m` failure mode). openrsync supports every flag the scripts use (`-a`, `-ain`, `--delete`, `--ignore-existing`).
- **Docs:** `WORKFLOW.html` §16 + `README.md` §16 gained a **"Moving an existing project (or this framework repo) from Windows/WSL to a Mac"** panel: Finder hides dot-folders by default (Cmd+Shift+. toggles; Terminal `ls -la` always sees them); an app moved via **git** lacks `.tfcore/`/`.claude/`/`.opencode/`/`CLAUDE.md`/`WORKFLOW.html` BY DESIGN (gitignored since 2026-07-05) — re-deploy with `update-framework.sh` when `.tfcore/` survives, `scaffold-brownfield.sh` when it doesn't (safe: `--ignore-existing`); per-project gitignored work product (`CLAUDE.md`, `core-config.yaml` customizations, `settings.local.json`) only survives a folder copy — else copy from the old machine or regenerate; exec-bit chmod; restart Claude Code after redeploy. "Last revised" bumped in both; the footer's hardcoded WSL memory path made machine-neutral.
- **NOT done / owner actions:** per-app `update-framework.sh` runs from the Mac (do as each app lands — this also force-syncs the updated WORKFLOW.html into them); the old WSL session memory (`~/.claude/projects/-mnt-c-3AIGenCode-TechieFlow/memory/`) did NOT travel — the Mac session memory starts fresh under `~/.claude/projects/-Volumes-MacD-MyCode-TechieFlow/memory/` (copy the old dir over from the Windows machine if its history is wanted). No task/agent/template/`opencode.jsonc` change → no mirror or propagation needed beyond the standard per-app refresh.
- **Follow-up (same day) — Mac commands placed ADJACENT to the WSL commands throughout the doc body**, not only in §16. Owner: the main sections still showed only WSL/Windows commands. `WORKFLOW.html` + `README.md` now show both, labeled, at every command site: header Root pill lists both repo paths; §0 (WSL bootstrap) gained an "on macOS: skip this whole section" panel (`npx playwright install chromium` is the only prerequisite); §0b gained a Mac-native panel (everything on the one machine, all endpoints `http://localhost:4723`, skip mirrored networking) + a second labeled macOS variant of the `runtimeVerification.appium` YAML example + the curl check; §3 scaffold/updater blocks show the WSL and macOS invocations side by side (+ zsh alias variant); §11 retitled "MAUI builds & runs — from WSL (bridged) or macOS (native)" with a native `dotnet build`/`-f net9.0-maccatalyst`/`net9.0-android` block adjacent to the `winrun` block, and the Appium head table gained a "macOS-native reaches it via" column (all localhost; MAUI Windows head = n/a on Mac); §12 settings panel + §14 quick-ref rows (update-framework, MAUI build+test) show both forms. Anchors (`#wsl-runtime` etc.) unchanged; tag balance verified. Owner refinement, same day: the two platforms' commands must NOT share one copyable code window (copying grabs both variants) — every mixed block split into **separate, self-contained per-platform blocks** (each includes its own `cd`; shared follow-on commands like the greenfield `dotnet new` sequence get their own "Then, on either machine" block), labeled by a small bold caption OUTSIDE the block. Applies to: §0b appium YAML (two blocks), §3 brownfield/greenfield/updater, §11 MAUI build blocks, §12 settings panel — in both WORKFLOW.html and README.md. Standing rule for future doc edits: **never mix two platforms' commands in one `<pre>`/fence; label outside, keep each block copy-paste-runnable for one machine.** Owner follow-up, same day: "skip §0 on a Mac" left no positive setup path — new **§0a "macOS bootstrap — DO ONCE, EVER"** added (WORKFLOW.html between §0 and §0b, nav "One-time" group entry `#mac-bootstrap`; mirrored in README): Xcode CLT + license (explicitly noted as the python3 provider the guard hooks depend on), Homebrew, `brew install dotnet-sdk node`, MAUI workload only-if-MAUI, then per-project Playwright (`npm i -D @playwright/test` + `npx playwright install chromium`; no apt libs on Mac, browser cache shared under `~/Library/Caches/ms-playwright`), a Verify panel (`dotnet --info` / `python3 --version` / `npx playwright --version`), and a pointer into §0b for the Appium leg (all-localhost on Mac). §0's macOS note now points to §0a instead of just "skip"; §16 macOS quick-start step 1 now points to §0a. Owner follow-up: presenting the per-project Playwright install as an owner step was wrong — **the framework already self-provisions Playwright** (`verify-phase.md §1` self-healing env: `npm init -y` → `npm i -D @playwright/test` → `npx playwright install chromium` → minimal `playwright.config.ts`; smoke runs ride the same step). §0a's Playwright block rewritten to "nothing for you to do — Node is the only machine prerequisite" in both WORKFLOW.html + README. Two task files made platform-aware and re-mirrored ×2 (`diff` clean): **`_smoke-test-policy.md`** §"banned excuse" intro now covers WSL §0 / macOS §0a and adds "**Never ask the owner to install Playwright** — verify-phase §1 self-provisions per project (browser binary is a shared per-machine cache)"; **`verify-phase.md §3`** boot rung no longer hardcodes `~/.dotnet/dotnet` — on macOS/native Linux plain `dotnet run` (ladder §A; `~/.dotnet/dotnet` doesn't exist there), WSL keeps rung #2, and the nohup example is labeled "WSL form — substitute plain `dotnet` on macOS/Linux". Propagation to apps rides the standard per-app `update-framework.sh` runs already queued. Owner follow-up: agent-provisioned npm/Playwright files were landing in `git status` for him to triage — fixed at both layers. **(a) Scripts:** all three now manage a SECOND append-only `.gitignore` block, `# TechieFlow agent artifacts — machine-generated test harness & logs, never commit`: `node_modules/`, `/package.json`, `/package-lock.json`, `test-results/`, `playwright-report/`, `.verify/`, `logs/`, `/docs/.last-verify.json`, `.DS_Store` (root-anchored file entries so a genuine nested frontend package.json isn't swept; `playwright.config.ts` deliberately stays TRACKED — committed suites depend on it; same CRLF-safe tolerant matching; tested live: pre-existing unslashed `node_modules` respected, second run idempotent). **(b) Tasks:** `verify-phase.md §1` gained "Gitignore what you provision — in this same step, never later" (checks/appends the same entries whenever it provisions, self-healing pre-block projects) plus the generalized rule "any machine-generated file a task introduces gets its .gitignore entry in the same step that creates it"; `_smoke-test-policy.md` states the same in its Playwright bullet. Both re-mirrored ×2 (`diff` clean); WORKFLOW.html §3 + README document the second block. **Owner one-time action per app:** ignore rules don't untrack — `git rm -r --cached node_modules package.json package-lock.json test-results playwright-report .verify logs` (whichever are tracked) once, then commits stay clean.
- **TrSetup refreshed on the Mac (same day):** first app updated from the Mac framework copy — `update-framework.sh /Volumes/MacD/MyCode/TrSetup` ran clean (tasks/agents/hooks/WORKFLOW.html/settings.json all current; harness mirrors diff-verified; `.gitignore` gained the 3 missing agent-artifact entries `playwright-report/`, `logs/`, `.DS_Store` — its own earlier entries incl. `/package.json`, `/playwright.config.ts` were respected). TrSetup lives at **`/Volumes/MacD/MyCode/TrSetup`** now. ⚠ Its root **`CLAUDE.md` is MISSING** (gitignored work product that didn't survive the move) — regenerate via `*refresh-status TrSetup` / day-1, or copy from the Windows machine. Owner must RESTART any open Claude Code session on TrSetup to load the refreshed defs. Remaining 6 apps (AppManager, AppStudio, AstroLyfe, TechieRag, TrBlazeUI, TrStudio) still pending their Mac refresh as each is moved.
- **macOS workload installs need sudo (same day):** owner hit `Inadequate permissions. Run the command with elevated privileges.` on `dotnet workload install maui` / .NET updates — on macOS the SDK lives in root-owned `/usr/local/share/dotnet`, so ALL `dotnet workload install/update` + SDK updates need `sudo` (WSL's `~/.dotnet` is user-owned; no sudo there). Fixed in: **`build-invocation-ladder.md §A`** (agent-facing — `sudo dotnet workload install maui`; the error is "a sudo signal, NEVER a project blocker"; when the user reports it, hand them the exact sudo form), **WORKFLOW.html** §0a step 4 (`sudo` + explanatory comment), §16 quick-start / ladder paragraph / comparison table, **README** same spots (native-Windows mention left sudo-less — not needed there). Template not mirrored (relative-path load); TrSetup re-refreshed same day so its ladder + WORKFLOW.html carry the fix. **Machine note (resolved):** on this Mac `python3` was the Xcode stub erroring until the Xcode license was accepted — owner accepted it same day (`python3 --version` → 3.9.6), so the python3-backed guard-status/guard-verify hooks are ACTIVE again (they fail open without python3).

### 2026-07-10 — `Verified` verdicts enforced MECHANICALLY (guard-verify hook), `<APP>.App` naming banned, cross-publish guides disambiguated
Three owner reports in one session. **(1) The TrSetup build agent skipped the verifier and wrote the verdicts itself** — its own admission: "Build-phase §6b says to execute verify-phase.md inline (scope all) as a distinct gate — I did my own smoke and wrote the verdicts myself." Same cure as git/status: a **mechanical guard**. New PreToolUse hook **`.tfcore/hooks/guard-verify.sh`** (matcher `Write|Edit|MultiEdit`, python3-backed, fails open) blocks any Write/Edit/MultiEdit to a `*-Checklist.md` that **introduces** a `Verified` status cell (regex on status-cell form; counts new-vs-old so demotions/moves/Remarks-prose like "VERIFIED 2026-07-07" never trip it) unless `docs/.last-verify.json` (next to the checklist) exists with `date` = today. That ledger is written ONLY by an executed **verify-phase §6** run (new step: `{"date","app","scope","booted","gates","evidence"}` written immediately before verdicts, after §3–§5 actually ran — writing it without running them is declared "falsifying the audit record"), or by **refresh-status §3** in `"mode":"reconcile"` (only for surfacing a row's PRE-EXISTING dated verdict that the Status column lagged). The block message is the on-the-spot recipe (verifier path / orchestrator-ceiling-is-`Implemented` path / reconcile path). 10-case test suite (introduce w/o ledger, fresh ledger, stale ledger, demotion, remark prose, full Write, other file, move, malformed JSON fail-open, bold+dated cell). Prose hardened where agents actually read: **build-phase §6b** ("Chaining = EXECUTING, not summarizing… the build orchestrator NEVER writes `Verified`… STOP — you are self-attesting"), **`_smoke-test-policy.md`** new §"Smoke is NOT verify — a self-smoke's ceiling is `Implemented`", **flow-master persona** new principle SMOKE IS NOT VERIFY, **refresh-status §3** reconcile-mode paragraph. Wired into `hooks.PreToolUse` in the framework `.claude/settings.json` + all THREE scripts' heredocs (`bash -n` + JSON validated). **The damage repaired:** TrSetup's checklist rows FN-031/FN-034/NFR-007/UI-006 — all "VERIFIED" 2026-07-09 by the orchestrator — demoted to `Needs re-verify` with a dated DEMOTED remark; PROJECT-STATUS (.md + .html) corrected (29 Verified · 8 UAT · 4 Needs re-verify · 1 Planned · 6 N/A of 48; phase back to Build; one Verification-log row).
**(2) `<APP>.App` naming banned.** Owner: "All the main apps should be named directly as the Product" — the TrSetup MAUI head was scaffolded `TrSetup.App`. Standard baked in: the **primary executable head project is named exactly `<APP>`** (`src/<APP>/<APP>.csproj`); a single-head product's one head IS `<APP>`; secondary heads take *descriptive* suffixes (`.Api`, `.Desktop`, `.Cli`); satellites unchanged (`.Core`, `<APP>UI`, `.Core.Tests`). Locations: coding-standards canonical block (**day1-brownfield §4** new "Project & solution naming" — greenfield inherits it), **build-phase §3** scaffold-time rule (existing `<APP>.App` → log a rename REQ, never propagate), WORKFLOW.html §10 + README standing-standard panels. TrSetup (the only `.App` in the portfolio) gained **REQ-FN-035** (`Planned`): rename dir/csproj/sln/namespaces/harness+docs paths; bundle id + AutomationIds unchanged; next command `*build-phase TrSetup`.
**(3) The MAUI-vs-plain-.NET cross-publish confusion.** Owner read TrStudio's BuildAndRun guide as claiming the MAUI app cross-publishes as an ARM Mac app; the TrSetup agent (correctly) explained Catalyst needs Xcode — but earlier "gave the excuse it can't build the Mac app", ignoring the guide's owner-run on-Mac path. Fixes: **TrStudio-BuildAndRun-Guide** (.md + .html) — intro gained "the one rule": `-r osx-arm64` cross-publishes plain .NET ONLY; §3 Option B gained "⚠ these two commands are the complete list — `TrStudio.Desktop` is deliberately NOT here… by design, not a missing feature"; the stale pointer to TrSetup's guide §1b (deleted 2026-07-09) removed. **Agent-facing HTML comments** ("a host limitation never cancels a cross-OS deliverable — prepare source + exact on-Mac commands; a locally-buildable substitute is a complement, never a silent replacement") added to TrStudio's + TrSetup's guides, and the same rule added to **`build-invocation-ladder.md` §"What NOT to do"** (with the `NETSDK1005`/`NETSDK1139`/TFM-guard error signature so it reads as rung-selection, not failure). Note: TrSetup's Web-head retention itself was legitimate — REQ-FN-034 carries an "OWNER-AMENDED end-state" (test-only headless smoke host), so only the verdict process, not the scope call, was at fault.
**Mirrors + propagation:** 5 tasks (`verify-phase`, `build-phase`, `_smoke-test-policy`, `refresh-status`, `day1-brownfield`) + `flow-master` agent copied byte-identically to both harness dirs (`diff -rq` clean); templates (`build-invocation-ladder`) not mirrored (relative-path loads); no new command → no `opencode.jsonc` change. `update-framework.sh` run on all 7 apps (AppManager, AppStudio, AstroLyfe, TechieRag, TrBlazeUI, TrSetup, TrStudio) — hook + settings.json + tasks verified present in each. WORKFLOW.html §12 (third-hook panel + JSON) + §10 naming panel + README mirrored; "Last revised" bumped. **Restart any open session against these apps to load the refreshed defs + settings — especially the TrSetup session that self-attested.**
**Follow-up (same day) — the guard WORKED, but the ladder had a UAT gap.** The owner re-ran `*build-phase TrSetup` in a restarted session: the agent genuinely executed the whole pipeline this time (REQ-FN-035 rename done incl. namespaces/WinUI shim/manifest/scoped-CSS + all doc paths; verify-phase executed inline — run ledger `docs/.last-verify.json` dated 2026-07-10, fresh desktop+mobile screenshots in `test-results/` (04:25–04:26), renamed `TrSetup.exe` built 04:21 + booted with today's Serilog log written, 7/7 specs, 126/126 unit; evidence audited from this session — NOT self-attested). But it ended by suggesting `*handoff-phase` ("optional") while 8 owner-run UAT rows were still open — the owner rejected that as the same "rushing to done" smell. Root cause: the Build→Verify→Handoff ladder had NO tier for "all agent-verifiable rows terminal, only documented owner-run UAT rows open", so agents freelanced handoff suggestions into the gap (TrSetup's handoff had already run twice). Fix: a **UAT tier** inserted into the ladder (`_status-update-gate.md` item 5 + `build-phase.md §7`): phase `UAT`, next command = the owner-run UsageGuide-UAT pointer naming the REQ IDs; `*handoff-phase` is NEVER suggested (not even "optional") when a READY-FOR-UAT handoff already ran this cycle — it leads exactly once, when it hasn't; no "done"/"nothing left"/`Released` language while non-terminal rows remain (`Released` is the owner's call). `handoff-phase.md` gained a matching **run-once-per-UAT-cycle guard** (declines a repeat unless owner-invoked or substantive post-handoff changes landed). TrSetup's PROJECT-STATUS (.md + .html) corrected — the "Optional: *handoff-phase" line removed, owner UAT pointer names the 8 REQ IDs. 3 tasks re-mirrored ×2 + re-propagated to all 7 apps (verified).

### 2026-07-09 — PROJECT-STATUS shape enforced MECHANICALLY, Serilog file logging made a standing .NET default, TrSetup simplified to a single MAUI desktop app
Three owner reports in one session. **(1) Agents still convolute PROJECT-STATUS** despite the 2026-06-30 crisp-shape prose rules — repeat friction, owner has to keep correcting it. Applied the same cure that fixed the git problem: a **mechanical guard**. New PreToolUse hook **`.tfcore/hooks/guard-status.sh`** (matcher `Write|Edit|MultiEdit`, python3-backed, fails open without python3) blocks any Write/Edit/MultiEdit to a file named `PROJECT-STATUS.md` that: adds an H2 outside the template's fixed section set (Where I am / Next command to run / Open requirements / Known blockers / Verification log / Library feedback summary / Standards compliance / Deferred / future / Recovery note — trailing dates/qualifiers tolerated), has a heading naming a command run (`*verify`/`*build-phase`/`*fix-issues`/`*refresh-status`), stuffs `current_phase:` past ~120 chars, or full-file-Writes more than 120 lines. The block message is the reshape recipe (overwrite sections in place, ONE Verification-log row, detail → checklist Remarks). Tested with an 11-case suite (good/bad H2s, Recovery-note allowance, MultiEdit `edits[]`, oversized write, template passes, malformed-JSON fail-open). Wired into `hooks.PreToolUse` in the framework's `.claude/settings.json` + the settings heredocs in all THREE scripts (`scaffold-greenfield.sh`/`scaffold-brownfield.sh`/`update-framework.sh`; JSON re-validated, `bash -n` clean). `_status-update-gate.md` + `app-project-status-tmpl.md` now state the mechanical enforcement (and warn against sneaking narrative past the guard in split edits). `WORKFLOW.html` §12 + README document the second hook + config.
**(2) Serilog file-based logging is now a STANDING default for every .NET app type** (web, API, MAUI, desktop, console, background service) — the owner should never have to ask for it again. Baked in end-to-end: `app-brd-tmpl.md` §11 carries a standing Observability NFR line (comment marks it non-droppable); `day1-greenfield.md` ALWAYS emits it; `day1-brownfield.md` emits it as met/`Done (pre-existing)` when the §5 scan finds an equivalent structured file-logging stack, else `Planned`; the canonical coding-standards block (day1-brownfield §4) gained a **§Logging** recipe (rolling file sink `logs/<app>-.log` daily/14-retained, startup wiring per host type incl. `MauiProgram` + per-app data dir for MAUI/desktop, unhandled-exception + `CloseAndFlush`, libraries reference abstractions only, `ILogger<T>` in app code, gitignored logs/); `app-architecture-tmpl.md` §5 states the mandate; and `build-phase.md §3` says any cluster that CREATES a new executable head wires Serilog at scaffold time even if no REQ names logging (legacy checklists: wire + note in Remarks). `WORKFLOW.html` §10 + README document the standing standard.
**(3) TrSetup: owner withdrew the CLI + Web heads** — "one single MAUI desktop app should be fine; CLI/Web is over-complication" (the three-head shape came from the original TrSetup-Plan). Docs-only pass (code removal deliberately left to the next build run): checklist Goal rewritten; FN-011/012/013/032/033 + NFR-006 → `N/A` (WITHDRAWN 2026-07-09, history preserved in Remarks + detail bullets); FN-031 rescoped `Needs re-verify` (guide rewritten MAUI-only, publish scripts withdrawn); **new REQ-FN-034** (decommission: delete `src/TrSetup.Cli`, `src/TrSetup.Web`, `tests/unit/TrSetup.Cli.Tests`, sln entries, `scripts/publish.*` + `preflight-gate.*`, migrate `playwright.config.ts` off the Web head; keep App/UI/Core/Core.Tests; build green rung #4) + **new REQ-NFR-007** (Serilog in the MAUI head per the new standing NFR — TrSetup had NO file logging) + **new REQ-UI-006** (owner follow-up same day: the configuration surface — endpoint values like the Mac IP, settings-file path, profile details — was CLI-only (`trsetup config`/`--mac-ip`/SetupPrompt) and dies with the CLI; a GUI Settings screen (`/settings`, BRD-56, UIDesign §Settings control map) moves it into the MAUI app); FN-019/FN-020 status columns reconciled to their own "VERIFIED 2026-07-07" evidence (were stuck `Implemented`). PROJECT-STATUS rewritten to the crisp shape (was itself a pre-guard append-log): 29 Verified · 8 Implemented(UAT) · 1 Needs re-verify · 2 Planned · 6 N/A of 46; next command **`*build-phase TrSetup`** (ladder: Planned REQs exist → build leads). BRD (BRDs withdrawn + 2 appended, §4 table, F-catalog), Architecture (single-head table, superseding ADR, diagrams, §5 Serilog line), DevGuide (Non-GUI-heads section retired), UsageGuide (CLI/Web run steps stripped, UAT plan restated against the MAUI board), BuildAndRun-Guide (Option A/B framing collapsed to MAUI-only) all rewritten + re-rendered via the shared shell; `TrSetup-AgentMode.md` archived to `docs/OldDocs/`. Session memory `trsetup-plan.md` updated. **Known follow-up:** `AppStudio-BuildAndRun-Guide.md` cited TrSetup's old Option B CLI as its Mac bootstrapper — cross-reference updated the same day.
**Mirrors + propagation:** 4 tasks (`_status-update-gate`, `day1-greenfield`, `day1-brownfield`, `build-phase`) copied byte-identically to both harness dirs; templates (`app-brd-tmpl`, `app-architecture-tmpl`, `app-project-status-tmpl`) not mirrored (relative-path loads); no new command → no `opencode.jsonc` change. `update-framework.sh` run on all 7 deployed apps (AppManager, AppStudio, AstroLyfe, TechieRag, TrBlazeUI, TrSetup, TrStudio) — each got the new hook + settings.json + tasks. **Restart any open session against these apps to load the refreshed defs + settings.**

### 2026-07-05 — Deployed framework copies were committable in app repos; `.gitignore` is now managed by the scaffold/update scripts
Owner report: `.opencode/` (and other framework files) were not gitignored everywhere — and the review that should have caught it hadn't. Audit findings: the 4 committed apps already ignored the three dirs (AppManager/TechieRag/TrBlazeUI fully; AppStudio missed `/CLAUDE.md` + `/WORKFLOW.html`; AstroLyfe missed `/WORKFLOW.html`), TrStudio (not yet a git repo) had no entries, and **the TechieFlow framework repo itself had NO `.gitignore` at all** — `.claude/settings.local.json` (per-machine approvals) was tracked. Fixes:
- **Policy, stated where it can't rot:** everything the framework deploys into an app is a **copy** (source of truth: this repo, or the NuGet package for library personas) and must never be committed in the app repo. All three scripts (`scaffold-greenfield.sh` §9, `scaffold-brownfield.sh` §8, `update-framework.sh` §8) now END by ensuring the app's `.gitignore` carries the framework block: `.tfcore/`, `.claude/`, `.opencode/`, `/CLAUDE.md`, `/WORKFLOW.html`, `/opencode.jsonc`, `/.tf-scaffold-note.txt`. Append-only + idempotent: any existing anchored/slash variant of an entry is respected (matching strips `\r` first — the app `.gitignore`s are CRLF, which silently defeated a naive `$`-anchored grep in dry-run testing), user content is never rewritten, and `--dry-run` prints what WOULD be added.
- **Framework repo `.gitignore` created** — but the OPPOSITE policy applies here and the file's header comment says so: `.tfcore/`, the `.claude/`+`.opencode/` harness mirrors, `WORKFLOW.html`, `opencode.jsonc` are the framework's *source* (the scripts rsync FROM them), so they stay tracked; only per-machine/local files are ignored (`.claude/settings.local.json`, `.opencode/session/`, `*.bak`, `tmpclaude-*`, OS junk).
- **All 6 apps refreshed** via `update-framework.sh`; each `.gitignore` now carries the full block. Git-index audit (read-only parse — agents can't run git): AppManager/AppStudio/AstroLyfe clean; owner must once run `git rm --cached` for the 3 stragglers still tracked from before their ignore entries existed — TechieFlow `.claude/settings.local.json`, TechieRag `.tf-scaffold-note.txt` + `opencode.jsonc`, TrBlazeUI `opencode.jsonc`.

### 2026-07-04 — Template mandates leaked into rendered HTML (fixed as comments + render-strip) and library persona files fixed at their source repos
Two owner reports. **(1) Every new HTML doc showed a "Depth mandate" header + other authoring statements.** Root cause: the BRD / Architecture / DevGuide templates carried the drafting-agent instructions ("Depth mandate — read before drafting", "Mermaid mandate") as **visible markdown blockquotes** — unlike the ToC hints, which were already HTML comments — so agents copied them into every generated doc and they rendered for the human reader. Fixes:
- **Templates** (`app-brd-tmpl`, `app-architecture-tmpl`, `app-devguide-tmpl`): all agent-facing mandate blockquotes converted to a single `<!-- AGENT-ONLY AUTHORING NOTES … -->` HTML comment that explicitly says "NEVER emit as visible text". Reader-facing blockquotes (DevGuide verification banner + Purpose, UsageGuide test-user rules, UIDesign/ProductGuide intros) untouched.
- **`html-render-shell.md` — new §6b** "Agent-facing authoring notes NEVER render as visible text": a doc generated from a pre-2026-07 template that still carries a visible mandate blockquote gets it **stripped at render** (omission reported in the output summary); §9 checklist gained the matching item. `generate-html.md` + `render-workflow-docs.md` reference §6b in their shell-section lists; `generate-html.md` §2.6 carries the full rule + a new Output-Checklist item. Existing app docs therefore self-heal on their next HTML render; their `.md` gets the comment-conversion whenever an agent next edits it.
- **Bonus gap:** the top-level `/generate-html` wrappers (`.claude/commands/generate-html.md`, `.opencode/command/generate-html.md`) were stale June-13 copies that still said checklist docs are renderable (banned 2026-06-26). Regenerated from the current task.
- **Mirrors:** `generate-html.md` + `render-workflow-docs.md` copied byte-identically to both harness dirs; templates not mirrored (relative-path loads). Propagated to the 6 `.tfcore` apps via `update-framework.sh`.

**(2) Owner asked whether the framework wrote anything custom into the trblazeui/techierag agent files (NuGet re-deploys overwrite them).** Yes — and the arrangement was broken: during the 2026-06-13 rebrand the framework's copies were hand-edited (removed "Powered by BMAD" header; trblazeui's `.bmad-core/{type}/{name}` → `.tfcore/…`), but both libraries' MSBuild targets re-copy the packaged file over `.claude/commands/<lib>.md` on **every consumer build**, so those edits never survived in any app — and the framework copy of trblazeui.md had also gone stale (missing the library's newer PortalHost-interactivity + scoped-CSS guidance). Per owner direction (supersedes the old §6 "libraries are NOT modified by this repo" stance), fixed at origin:
- **TrBlazeUI repo:** `docs/skills/claude-code-trblazeui.md` — BMAD header removed, `.bmad-core/` → `.tfcore/`. OpenCode variant was clean.
- **TechieRag repo:** `src/TechieRag/build/content/techierag-claude-command.md` — BMAD header removed; now byte-identical (modulo CRLF) to the framework copy. OpenCode variant was clean.
- **Framework snapshots refreshed** from the updated sources (`.claude/trblazeui.md`, `.claude/commands/trblazeui.md`, `.opencode/command/trblazeui.md`) — picking up the library's newer content too.
- **Feedback files updated:** TR-001/TR-RAG-001 marked ✅ resolved (verified both `.targets` now deploy straight to `.claude/commands/` — the old shim is a harmless no-op); new **TR-002/TR-RAG-002** document the futile-consumer-edit trap and the remaining owner action: **repack + republish TrBlazeUI.Components and TechieRag** so consumers get the corrected personas (until then every `dotnet build` re-stamps the old BMAD-branded file).
- **Standing policy (also in session memory):** persona/skill customizations for library agents go in the LIBRARY repos and ship via the package — never edit a consumer repo's copy.

### 2026-07-02 — Two persistent behavior failures fixed at the ROOT: git ban made mechanical (deny + hook), run-it-yourself moved into always-loaded surfaces, and native-head window-binding discipline added
The owner reported that despite the existing prose rules, (1) agents **still ran git during PROJECT-STATUS updates** — and when the owner denied the prompt, they broke the status file with convoluted writes; (2) agents **still asked the owner to run the app for verification** and claimed "can't run from Linux" despite the Playwright/MAUI/Appium harness being fully set up; and (2b) during MAUI automation, **agents typed into a DIFFERENT window than the app under test**. Diagnosis: all three were structural, not prose-strength, problems:

- **The framework itself still instructed agents to use git.** `build-phase.md §3` told every builder sub-agent to "commit each REQ `[REQ-UI-N]`" (×3 clusters), `fix-issues.md §4` said "each sub-agent commits with the `[REQ-*]` tag", and the CLAUDE.md template's line 20 mandated "reference REQ IDs in commit messages" — so git felt sanctioned no matter what the ban said. `opencode.jsonc`'s refresh-status description also still said "ground truth (git + working tree …)".
- **The ban was ask-not-deny, and prefix rules leak.** `settings.json` had `Bash(git *)` under `ask` — but that's a literal prefix match, so compound forms (`cd src && git log`) sailed through the bare `Bash` allow with NO prompt at all; simple forms hit the owner as deniable prompts, and a mid-gate denial left the agent flailing (→ the convoluted status writes).
- **The rules lived only in task-include prose** (`_smoke-test-policy` / `_status-update-gate`), which loads only when a task runs and is skimmable; the agent PERSONAS (except verifier's "zero manual steps") and the always-loaded app CLAUDE.md carried neither the git ban nor the run-it-yourself rule. And **library sub-agents (`/trblazeui`, `/techierag`) never read `.tfcore/` tasks at all**, so no rule ever reached them unless the orchestrator's prompt carried it — it didn't.
- **No window-targeting rule existed anywhere.** verify-phase §3b even scoped the MAUI Windows head "out of scope"; nothing banned global keyboard injection (FlaUI `Keyboard.Type`, `SendKeys`, coordinate clicks), which types into whatever window has focus — the exact observed failure.

**Fixes:**
1. **Mechanical git ban.** `settings.json`: `Bash(git *)`/`Bash(gh *)` moved **ask → deny** (+ bare `Bash(git)`/`Bash(gh)`), and a new **PreToolUse hook `.tfcore/hooks/block-git.sh`** blocks git/gh as a command word ANYWHERE in a Bash command (catches `cd x && git log`; regex-tested: `.gitignore`, `github.com`, paths stay legal). The hook's block message is the on-the-spot recovery recipe (checklist tables + working-tree files + fresh build; "use Write/Edit if your file merely mentions git") — converting the old flail-inducing denial into instruction. Updated in all THREE canonical sources: the framework's own `.claude/settings.json` + the heredocs in `scaffold-greenfield.sh`/`scaffold-brownfield.sh`/`update-framework.sh` (JSON validated; `bash -n` clean). `hooks` added to `update-framework.sh`'s `FRAMEWORK_SUBDIRS` so the hook force-syncs to apps. The owner still runs git manually (separate terminal or `!git …` — bang commands bypass agent permissions).
2. **Pro-git prose purged.** `build-phase.md §3`: sub-agents now "tag work `[REQ-*]` in the checklist Remarks (NEVER a git commit)", and the section defines **"the two standing rules"** (no-git + smoke-it-yourself) that every sub-agent prompt MUST carry **verbatim** — with an explicit "library agents don't read `.tfcore/` tasks, the rules reach them only through you" and "a sub-agent that git-commits or returns un-smoked code is the orchestrator's failure — reject and re-prompt". `fix-issues.md §4` same. CLAUDE.md template: commit-message line → checklist-Remarks tagging. `opencode.jsonc` refresh-status description de-git-ed.
3. **Always-loaded surfaces now carry both rules.** All four agent personas gained core principles: **GIT IS MANUAL** (all 4), **RUN IT YOURSELF** (flow-master + analyst; verifier already had zero-manual-steps), **SUB-AGENTS INHERIT THE RULES** (flow-master), **BOUND-WINDOW INPUT ONLY** (verifier). The CLAUDE.md template gained a **"Hard rules (non-negotiable)"** section right under Required-reading: git-manual (+ the enforcement pointers), run-it-yourself (+ the banned excuses), window-binding; its Permissions paragraph now says git/gh are DENIED.
4. **Window-binding & input discipline** (new, the 2b fix): `verify-phase.md §3b` — bind the session to the app under test **by identity** (launched **PID → top-level window handle** via `appium:appTopLevelWindow`/FlaUI `Application.Attach(pid)` on Windows; package/bundle id on mobile), **element-scoped input ONLY via `AutomationId`**, global keyboard/mouse injection BANNED, focus verified before every input burst, handles re-resolved after dialogs, missing `AutomationId` = logged coding-standard defect (never a coordinates fallback). The §3b intro now states the discipline applies IN FULL to the MAUI **Windows** head (was "out of scope"). Short versions added to `_smoke-test-policy.md` (new "input goes to the app's OWN window" paragraph) and `build-invocation-ladder.md §D`; verifier persona principle as above.
5. **Docs:** `WORKFLOW.html` §12 rewritten (deny + two-layer explanation + new config JSON incl. hooks; §11 window-binding panel; "Last revised" bumped) and `README.md` mirrored. This doc's §4 refresh-status line updated (git now harness-denied).
6. **Gate prose reinforced** for the denial-flail path: `_status-update-gate.md` §"Never run git" now says a blocked git call means *use the local evidence path* and is NEVER a reason to guess or pad the file — the checklist table alone suffices for every section; `_smoke-test-policy.md` §"Git is manual" mentions the mechanical enforcement + the sub-agent-prompt carry rule.

**Mirrors:** 5 tasks (`build-phase`, `fix-issues`, `verify-phase`, `_smoke-test-policy`, `_status-update-gate`) + all 4 agents copied byte-identically to `.claude/commands/TechieFlow/` + `.opencode/command/TechieFlow/` (verified `diff -rq`). Templates (`app-claude-md-tmpl`, `build-invocation-ladder`) not mirrored (relative-path loads). No new command → no `opencode.jsonc` key change (one description fixed). **Propagated to the 6 `.tfcore` apps** via `update-framework.sh` (each app got the new settings.json + hook + tasks/agents; per-app details below). **Existing apps' CLAUDE.md files** (preserved by the updater) were hand-patched once with the new Hard-rules section + the commit-line fix, mirroring the template change. **Restart any open session against these apps to load the refreshed defs + settings.**

### 2026-06-30 — Removed §13 "Document templates" (~36% of WORKFLOW.html) — agent-facing duplication
Owner questioned why the human workflow doc reproduces the full doc *templates* (§13, 13.1–13.13). Confirmed it's agent-facing duplication: 698 lines (~36% of WORKFLOW.html) of every artifact's raw markdown schema, while the canonical copies live in `.tfcore/templates/v4custom/` (drift risk + bloat of the doc the owner re-reads). §6 "Doc artifacts & audiences" already gives the human-facing catalog. Owner chose **remove entirely** (over slim-to-pointer). Done:
- **`WORKFLOW.html`** — deleted the whole §13 block (banner + 13.1–13.13). **Renumbered** §14→13, §15→14, §16→15, §17→16 (headings + the one visible `§15`→`§14` cross-ref). Removed the nav "Doc templates" entry. **Repointed all inbound links** to the deleted §13 anchors — `#t-devguide`/`#t-productguide`/`#t-html-render` and bare `§13.x` refs → `#docs` (§6, the doc catalog) or §10 (coding standards) as fit. Verified: **zero** remaining `§13` refs and **zero** broken `#t-*`/`#templates` hrefs; sections now a clean 0,0b,1–16. File 1965 → 1266 lines. (The "Process at a glance" flowcharts + mermaid runtime added earlier this day are above §13, untouched.)
- **`README.md`** — same removal + renumber + repoint (markdown form; 729 lines removed; zero `§13` refs remain; headings 1–16).
- **Propagated:** `WORKFLOW.html` force-synced to all 6 `.tfcore` apps (byte-identical verified). README framework-repo only.
- Repo-map (§3) line updated: "16 sections; opens with Process-at-a-glance flowcharts; templates live only in `.tfcore/templates/`".

### 2026-06-30 — WORKFLOW.html + README gain "Process at a glance" quick-reference flowcharts
Owner: re-reading the whole `WORKFLOW.html` to re-grok the process flow is time-consuming — asked for a few simple command-bearing flowcharts for quick reference. Added a prominent **"Process at a glance — flowcharts"** section at the very top of `WORKFLOW.html` (new nav group "Quick reference" → `#ataglance`, before §0) with **5 mermaid flowcharts**, each box = the exact command: **A** Greenfield (scaffold → day1-greenfield → mockups → approve → split-brd → build-phase → verify ⇄ fix-issues → handoff), **B** Brownfield (scaffold-brownfield → day1-brownfield → split-brd? → build-phase → verify ⇄ fix-issues → handoff), **C** the **Build→Verify→Handoff next-command ladder** (pick by weakest open REQ), **D** recovery (`*refresh-status`), **E** library docs (`*day1-brownfield` → `*split-brd` → `*devguide --update`; UI=component-by-component, service=service-by-service).
- **Mermaid runtime wired in:** `WORKFLOW.html` had ZERO live diagrams (its only `mermaid` mentions were example source inside `<pre><code>` template blocks). Added the mermaid CDN `<script>` + `mermaid.initialize({startOnLoad,theme:'dark',securityLevel:'loose'})` before `</body>`, a `pre.mermaid` card style, and — critically — **fixed the copy-button JS from `querySelectorAll('pre')` → `pre:not(.mermaid)`** (injecting a copy `<button>` into a `pre.mermaid` is the exact 2026-06-17 "Syntax error" bug; see [[mermaid-quote-labels]]). All diagram/edge labels are double-quoted, no `end` node ids (§5.5 safe).
- **README.md** mirrored — same 5 charts as fenced ```mermaid blocks (GitHub renders them) in a new top "Process at a glance" section.
- **Propagated:** `WORKFLOW.html` is in the updater's force-sync set → ran `update-framework.sh` on all 6 `.tfcore` apps; verified byte-identical in every app. (README is NOT force-synced — framework-repo only, fine.) No task/agent/template/`opencode.jsonc` change.

### 2026-06-30 — Library DevGuide mode generalized to TWO sub-types (TechieRag is a service/SDK lib, not a UI-component lib)
Right after the component-by-component fix below, owner asked the sharp follow-up: TechieRag's DevGuide is screen-by-screen of its sample app — is *that* right, or does it also need correcting? Investigation: TechieRag ships **0 package `.razor` components** (all 15 `.razor` are in `samples/TechieRagWeb`); its public surface is `AddTechieRag(...)` (DI extension) + the `ITechieRag` facade + service classes. So it is a **service/SDK library**, a *different kind* than TrBlazeUI (a UI-component library) — and the component-by-component mode added below doesn't fit it. Worse, the §0 detection I'd just written keyed on `src/*.Components`, so TechieRag fell through to plain application/screen-by-screen mode — i.e. the existing (suboptimal) state. **TechieRag's current DevGuide documents the sample app's screens, not the package a consumer codes against** — a real gap.

Fix: generalized DevGuide **library mode into two sub-types** (`devguide.md §0`, intro, §1; `app-devguide-tmpl.md`; `WORKFLOW.html`/`README.md` §13.12):
- **UI-component library** (TrBlazeUI) → **component-by-component**; API surface = `[Parameter]`/`EventCallback`/`@typeparam`.
- **Service/SDK library** (TechieRag) → **service/API-by-service**; API surface = the `AddXxx(...)` DI registration + options + facade/interface method signatures; internal flow = the call pipeline (ingest→chunk→embed→upsert; query→embed→vector-search→prompt→LLM) + external deps + resilience/token tracking; modules = Ingestion/Embedding/Query-RAG/LLM/Resilience+Token/Admin.
- Both share the core rule, stated explicitly with a ⚠ callout: **a library is documented by its PUBLIC SURFACE, never by its sample app's screens** (the sample is the exerciser you boot for screenshots + usage snippets, not the unit). Detection picks the sub-type by what `src/` actually ships, not by the sample.
- **Follow-up (same day) — "does the SAMPLE also need updating?"** Owner's next question. Answer: it depends on **coverage**, and the DevGuide regen is the diagnostic. Added a **coverage cross-check** to `devguide.md §0` (step 3): the library-mode pass maps each public component/service to where the demo/sample exercises it and **flags any uncovered public API `⚠ no demo coverage` → logs it to the checklist as a sample gap** + reports a covered/uncovered tally in §8. So: complete coverage → only the DevGuide changes; uncovered public API (e.g. a "bring-your-own `IEmbeddingProvider`/`ILlmProvider`/`IVectorStore`" extension point with no example) → the sample needs a small showcase page/snippet so the item is demonstrable + verifiable. **The sample app is part of a library's deliverable, not a backdrop.** Quick check of TechieRag: the 10 sample screens cover the main `ITechieRag` facade well (Ingest/Text/Chat/Ask/Stats/Tokens/Tools/LLM/Vector-admin); the likely thin spots are the pluggable provider interfaces (custom implementations). Mirrored in `app-devguide-tmpl.md` + `WORKFLOW.html`/`README.md` §13.12; re-propagated byte-identical to all 6 apps.
- Mirrored ×2 + propagated byte-identical to all 6 apps (devguide.md + template). No command/agent change.
- **Answer to the owner: yes, TechieRag's DevGuide should be regenerated** in service/API-by-service mode. Teed up (run in the TechieRag repo, restart session first): `*devguide TechieRag --update` (now that §0 classifies it as a service/SDK lib, it'll re-organize around `AddTechieRag`/`ITechieRag`/the public services, using the `samples/TechieRagWeb` screens as per-service demos). Its existing PROJECT-STATUS/BRD/Checklist already exist — only the DevGuide shape needs the regen.

### 2026-06-30 — Libraries are first-class projects: component-by-component DevGuide mode (the TrBlazeUI gap)
Owner asked why TrBlazeUI has no PROJECT-STATUS when it (like TechieRag) is a NuGet library — "they're still projects and should have all the necessary documents including DevGuides explaining the flow of every component code with help of a Sample Application." Correct: it was an **inconsistency, not a principle**. TechieRag was run through the full TechieFlow flow (PROJECT-STATUS + BRD + Architecture + Checklist + Coding-Standards + a screen-by-screen DevGuide built from `samples/TechieRagWeb` + UsageGuide); TrBlazeUI grew up *outside* the flow with its own library-native docs (`CHANGE_LOG`/`RELEASE`/`THEMING`/`CONTRIBUTING`/`TrBlazeUI-Doc`/`-AI-Reference`) + 4 `demos/` projects, and the framework then *codified the gap* ("TrBlazeUI is a library with no PROJECT-STATUS / app-flow"). That exemption is retired. Owner decisions (via question): DevGuide for a UI library is **component-by-component**; **framework fix + tee up** (don't run the heavy TrBlazeUI generation from the framework session).

**The nuance:** a pure UI **component** library's natural unit is the component, not a screen — so a straight screen-by-screen DevGuide doesn't fit. Fix = a **component-library mode** in the DevGuide.
- **`devguide.md`** — new **§0 "Detect the mode — application vs component library"**: a packable lib (`<IsPackable>`/`PackageId`, a `src/*.Components` project, no app screens, a `demos/`/`samples/` showcase) → map **component-by-component**. Per component: **Purpose · Public API surface** (every `[Parameter]`/`EventCallback`/`@typeparam` at file:line — the consumer's contract) **· Internal flow** (render/state/lifecycle/JS interop) **· Demo & usage** (the showcase page + a screenshot from the booted demo app + a copy-paste `<Component …/>` snippet) **· Known issues**. The OBSERVE pass boots the **demo/sample app**; split is by component **category** (Inputs/Layout/Overlays/Data/Feedback/Icons). Everything else (fan-out, render-truth, no-hallucinated-paths, defect→checklist, HTML render) applies unchanged. Intro + §1 also state a library is a first-class project that is never skipped for "it's just a library".
- **`app-devguide-tmpl.md`** — "How to use" gained a **component-library variant** note (component catalog by category; the per-component block shape).
- **`WORKFLOW.html` §13.12 + `README.md` §13.12** — a **Component-library mode** paragraph (libraries first-class; component-by-component; boot the demo/sample).
- **Mirrors + propagation:** `devguide.md` mirrored ×2 and (with the template) propagated byte-identical to all 6 `.tfcore` apps (verified). No new command / agent / `opencode.jsonc` change (rides inside the existing `*devguide`).
- **NOT done (per "tee up"):** TrBlazeUI's actual doc set. **Next step for the owner — run inside the TrBlazeUI repo** (`/mnt/c/3AIGenCode/TrBlazeUI`, restart the session there first to load the new defs): `*day1-brownfield TrBlazeUI` (reverse-docs + PROJECT-STATUS + Coding-Standards; migrates any plan into `docs/TrBlazeUI-Checklist.md`; auto-runs the **component DevGuide** via §7.6) → if no plan was migrated, `*split-brd TrBlazeUI` then `*devguide TrBlazeUI --update`. The DevGuide OBSERVE pass boots `demos/TrBlazeUI.Demo.Server` to screenshot each component.

### 2026-06-30 — PROJECT-STATUS bloat fix: enforce a CRISP, fixed-shape, OVERWRITE-not-APPEND snapshot (+ git ban in the status gate)
The owner reported that despite the 2026-06-26 "crisp + command-not-prose" fix, AstroLyfe's `PROJECT-STATUS` had again become a 286-line convoluted mess — and that deleting + regenerating it reproduced the same mess. Two root causes, both in how agents *wrote* status (the template was already crisp; nothing stopped agents from ignoring its shape):
1. **No "overwrite, don't append" rule.** Every `*verify`/`*fix-issues`/`*build-phase` run **appended a new dated H2** (`## *verify all — formal coverage matrix (DATE)`, `## *fix-issues — …`, `## *build-phase — …`) and stuffed `current_phase:` with a paragraph of run detail. AstroLyfe had ~10 such sections stacked up. The gate (`_status-update-gate.md`) listed *what* to update but never said PROJECT-STATUS is a **fixed-shape snapshot you OVERWRITE** — so the file only ever grew.
2. **Agents reached for `git grep` to compute the status update** (owner kept denying the prompt mid-gate — a likely contributor to broken writes). The "git is manual" rule lived in `_smoke-test-policy.md`/`refresh-status.md`/`devguide.md` but **not** in the status gate that every checklist-executing agent reads.

**Fixes (framework-only):**
- **`_status-update-gate.md`** — two new sections: (a) **"PROJECT-STATUS is a CRISP, FIXED-SHAPE snapshot — you OVERWRITE it, you NEVER append to it"** — enumerates the exact allowed sections, bans per-run dated H2s (a run records ONE Verification-log row + checklist Remarks, full stop), bans paragraph-stuffed `current_phase`/`Where I am`, mandates trimming an already-bloated file back to template shape, with a "grew by more than one log row = you're appending narrative" smell test; (b) **"Never run git to update status"** (no `git grep`/`diff`/`log`/`status` for the status write — reconstruct from checklist tables + working-tree files + a fresh build, all local). Minimum-item 2 (`current_phase`) tightened to "ONE short line, never a paragraph".
- **`app-project-status-tmpl.md` template** — a prominent top-of-body HTML comment block restating the OVERWRITE-not-APPEND rule + the banned per-run-H2 / paragraph-`current_phase` patterns (points at the gate).
- **`refresh-status.md` §4** — a reconstruction must rebuild to the CRISP template shape and NOT copy forward the old file's per-run dated sections / paragraph `current_phase` (this is the "regenerate also produced a mess" path the owner hit).
- **`verify-phase.md`** final gate — explicit "record this run as ONE Verification-log row + checklist Remarks; do NOT add a `## *verify all — coverage matrix` H2 to PROJECT-STATUS" line.
- **Mirrors:** the 3 edited tasks (`_status-update-gate`, `refresh-status`, `verify-phase`) copied byte-identically to `.claude/commands/TechieFlow/tasks/` + `.opencode/command/TechieFlow/tasks/` (verified `diff -q`). Template not mirrored to harness dirs (loaded by relative path); no new command → no `opencode.jsonc`/agent change.
- **AstroLyfe `PROJECT-STATUS.md` cleaned as the concrete fix** — rewrote the 286-line append-log down to the ~78-line crisp template shape (same true state: Verify, 70/88 terminal, 18 open, REQ-UI-022 the lone code-fix, rest env/external/human-blocked), dropped the ~10 stacked dated sections + the paragraph `current_phase` + the stale 06-27 Recovery note (history preserved in the checklist Remarks + `.verify/`). `PROJECT-STATUS.html` re-rendered via the shared shell. **The other apps were already crisp** (~75-81 lines, 0 appended dated sections — they simply hadn't accumulated AstroLyfe's run count yet; the fix is prophylactic for them).
- **Propagated to all 6 `.tfcore` apps** (`update-framework.sh`): AstroLyfe, AppManager, TechieRag, TrBlazeUI, AppStudio, TrStudio — the 4 changed files (3 tasks ×3 dirs + template) verified byte-identical to canonical in every app. SpinSins + TrTools are still legacy `.bmad-core` layout (not TechieFlow) — skipped. **Restart any open session against these apps to load the refreshed defs.**

**Follow-up same day — Next-command must follow the Build → Verify → Handoff ladder (not freelance to `*verify all`).** Owner found AppStudio's PROJECT-STATUS set "Next command = `*verify all`" while the app still had ~12 PARTIAL/unbuilt REQs + service gaps (a brownfield app whose functionality is clearly not built). Root cause: the next-command rule wasn't *state-derived* — `build-phase §7` was binary (all-verified→handoff, else→build) and an agent rationalized jumping to verify after a wiring pass; nothing forbade leading with verify on a half-built app. Fix: a single **state-derived ladder** added to `_status-update-gate.md` item 5 and `build-phase.md §7` — pick the lead command by the *weakest* open REQ: **any REQ unbuilt (`Planned`/`In Progress`/`PARTIAL`/`NOT-IMPLEMENTED`) → `*build-phase` (build is never skipped for verify); all built but some unverified → `*verify all`; all `Verified` → `*handoff-phase`.** "When in doubt, build." `day1-brownfield.md §6` got an explicit **"NEVER set `*verify all` as the day-1 next command"** (day-1 verified nothing; a fresh brownfield checklist almost always has unbuilt features → next is `*split-brd` or `*build-phase`). The 3 edited tasks (`_status-update-gate`, `build-phase`, `day1-brownfield`) re-mirrored ×2 and re-propagated to all 6 apps (byte-identical verified). **AppStudio's PROJECT-STATUS corrected** in place: next command `*verify all` → **`*build-phase AppStudio`** (+ `current_phase` qualifier), HTML re-rendered. Also fixed AppStudio's **`.gitignore`** stale `.bmad-core/` → `.tfcore/` (the owner hit the stale-layout warning; same TechieRag/TrBlazeUI precedent).

**Audited every other app's next-command against the ladder (same day).** Verified all 5 remaining `.tfcore` repos: **AstroLyfe** (Verify tier — everything built bar the one code-fixable defect → targeted `/trblazeui` REQ-UI-022 + `*verify REQ-UI-022`) ✓; **AppManager** (4 `PARTIAL` + 1 `In Progress` genuinely unbuilt → `*build-phase`) ✓; **TrStudio** (`Discovery`, no checklist yet → `*split-brd`) ✓; **TrBlazeUI** (the UI *library* — no PROJECT-STATUS/checklist yet; at the time treated as N/A, but **superseded same day** — see the next-newer log entry: libraries are now first-class and TrBlazeUI's missing docs are a known gap to fill via the flow) ⚠; **TechieRag** (31 `Done` + 6 `Needs re-verify`, **0 unbuilt** → strict ladder says *verify*, but its 6 open REQs are backend/RAG items `NOT-OBSERVABLE` until a **test harness is written**, so its `*build-phase` "add the remaining tests" is the correct human call) ✓. TechieRag exposed a ladder gap, so the **build tier was refined**: a built-but-`NOT-OBSERVABLE` REQ (no test/harness yet) is **build** work (`*build-phase` adds unit tests) and leads until the verifier has something to assert — verify leads only when built REQs are *built AND observable*. Refined `_status-update-gate.md` item 5 + `build-phase.md §7`, re-mirrored + re-propagated (byte-identical verified all 6). Net: every app's next-command is now ladder-correct (only AppStudio needed an actual fix; the rest were already right).

### 2026-06-29 — Appium runtime bridge: data + visual gates now reach MAUI Android / iOS / Mac Catalyst
The owner asked whether the WSL Windows/MAUI bridge (which lets the verifier observe the MAUI **Windows** head) could be extended to **Android** (Android SDK on the Windows host) and **iOS** (a LAN Mac with Xcode + .NET) — "tested once per WSL like Playwright + the Windows bridge." It could, and it filled a real blind spot: the §4a data-render + §4b visual-truth gates only ever reached **Blazor** (Playwright) and the **MAUI Windows** head (FlaUI/Appium-Win). Android, iOS, **and Mac Catalyst** were **build-only** — a MAUI mobile/desktop app could pass every gate while its screens overlapped, clipped, or rendered blank. After a design pass (owner reviewed `Mobile-Runtime-Bridge-Design.md`, then locked: include Mac Catalyst, enable Win11 mirrored networking, add an AutomationId coding standard, emulator-default for Android), implemented the bridge.

**Core insight:** **Appium is the native analogue of Playwright** — same WebDriver protocol, returns a `base64` screenshot (→ §4b) and an element tree with `rect`/text/page-source (→ §4a). So the gates' logic is unchanged; the verifier just gains a third render engine. The WSL side only ever talks to an **HTTP endpoint** — no `adb`/emulator/Xcode in WSL: Android runs on an emulator + Appium on the **Windows host** (reached via `localhost` thanks to mirrored networking; the verifier boots it itself via a `launch` command), iOS Simulator + Mac Catalyst run on the **LAN Mac** (one Appium server, `xcuitest` + `mac2` drivers). An absent/unreachable endpoint degrades that head to `⚠ STATIC-ONLY` (reusing the existing "stack down" pattern), never a faked `Verified`. Builds are **unchanged** — this is purely a *runtime-observe* leg appended after a green build. The MAUI Windows head keeps FlaUI/Appium-Win; Blazor keeps Playwright (owner scope: add Android+iOS+Catalyst, don't disturb the working paths).

**Changes:**
- **`core-config.yaml`** — new (commented, per-app opt-in) `runtimeVerification.appium` registry block (android/ios/maccatalyst endpoints + avd/simulator/launch). Not mirrored (loaded from `.tfcore/`).
- **`build-invocation-ladder.md` (template)** — new **§D "Runtime-observe leg"**: per-head driver table (Playwright / FlaUI / Appium uiautomator2·xcuitest·mac2), endpoint discovery, boot-it-yourself, STATIC-ONLY fallback, `§0b` pointer. Build rungs untouched. Not mirrored.
- **`verify-phase.md`** (+ mirror ×2) — new **§3b "MAUI native heads — drive with Appium"** (endpoint resolution, boot emulator/Appium itself, per-head STATIC-ONLY); §3 routes native heads to §3b; §4a/§4b each gained a "for MAUI native heads, same assertions over the Appium session" paragraph; §7 tears down the Appium session + any emulator it booted; §0 loads the registry; Local-only policy clarified that local device hosts are NOT cloud.
- **`_smoke-test-policy.md`** (+ mirror ×2) — added the Appium mobile/desktop bridge as a permanent capability; new banned-excuse ("it's Android/iOS, can't run from WSL"); new "boot the emulator + Appium yourself" paragraph (iOS/Catalyst Mac is a genuine session dependency → STATIC-ONLY).
- **`devguide.md`** (+ mirror ×2) — §5a OBSERVE notes that MAUI native apps are driven over the verifier's Appium endpoint (same observations/screenshots; unregistered/unreachable head → STATIC-ONLY).
- **`verifier.md` agent** (+ mirror ×2) — `whenToUse` + a new core-principle name the per-head render engines.
- **AutomationId coding standard** — new "MAUI UI testability" subsection in the canonical coding-standards block (`day1-brownfield.md §4`, which `day1-greenfield §4` reuses; day1-brownfield mirrored ×2) + both reference samples (`docs/AppManager-Coding-Standards.md`, `docs/Orchardly-Coding-Standards.md`). Stable `AutomationId` = the native analogue of a stable DOM id for Playwright.
- **`WORKFLOW.html`** — new **§0b "Device-host bootstrap"** (mirrored-networking `.wslconfig` step + Android/Mac setup + registry + verify), TOC entry, **§11** mobile/desktop runtime-observe subsection (+ driver table), §17 per-platform table row + intro tweak, new **pain-point card #10**. **`README.md`** — mirrors all of these (§0b, §8 pain card, §11 subsection+table, §17 row+intro).
- **Design doc** `Mobile-Runtime-Bridge-Design.md` at repo root (the approved spec).

**Mirrors:** verify-phase, _smoke-test-policy, devguide, day1-brownfield (tasks) + verifier (agent) copied byte-identically to `.claude/commands/TechieFlow/` + `.opencode/command/TechieFlow/` (verified `diff -q` — all identical). Templates (`build-invocation-ladder`, coding samples), `core-config.yaml`, and root docs are not mirrored. No new command → **no `opencode.jsonc` change** (the bridge rides inside verify-phase/smoke/devguide).

**Propagated to all four existing apps (2026-06-29):** ran `update-framework.sh` on **AppManager / TechieRag / TrBlazeUI** (`/mnt/c/3AIGenCode/<app>`) + **AstroLyfe** (`/mnt/c/1MyCode/AstroLyfe`). Verified byte-identical to canonical: the 5 tasks/agent across all 3 dirs (`.tfcore/` + both harness mirrors) + the `build-invocation-ladder.md` template + `WORKFLOW.html`, in every app (4 apps × [5 files × 3 dirs + ladder + WORKFLOW.html] = 68 files, all match). Per the updater's preserve-list, each app's **`core-config.yaml` (preserved — per-project)** did NOT receive the commented `runtimeVerification.appium` example, and each app's **`docs/` (preserved)** keeps its existing coding-standards doc (the AutomationId rule reaches *new* apps via the force-synced `day1-brownfield §4` block; an existing app's coding-standards doc gets it only on regenerate/`*amend-docs`). `README.md` is not in the updater's force-overwrite set (apps carry `WORKFLOW.html`). **To actually USE the bridge an app must (a) add its `runtimeVerification.appium` block to `core-config.yaml` and (b) the host must complete the §0b one-time setup** — both per-app, opt-in. **Restart any open session** against these apps to load the refreshed task/agent defs.

### 2026-06-26 — MAJOR redesign: one checklist, dissolved build phases, mockups, the visual-truth gate, and `*fix-issues`
The owner reported the framework's central failure: **the verifier passes and the DevGuide says every control "renders," yet the running UI is completely broken — controls overlapping, off-screen, invisible.** Root cause (a designed-in blind spot, not agent laziness): the 2026-06-24 runtime-grounding loop only ever checked that **controls render their DATA** ("rows present AND non-empty"); it never looked at **layout/pixels**, so a screen with all its data but overlapping/clipped controls passed every gate. The owner also asked for greenfield mockups (the broken UI had no design to build against), a single bug-fix entry point, and — after discussion — collapsed the two checklists into one and dissolved the separate build commands. Five framework changes (all five owner decisions locked in the planning conversation):

1. **ONE checklist replaces the two.** `<APP>-UI-Checklist.md` + `<APP>-Functional-Checklist.md` → a single `docs/<APP>-Checklist.md` with all `REQ-UI/FN/NFR/RAG-*` in one Requirements Status table. Prefixes still route work and scope `*verify ui|functional|all` (which now FILTER the one table, not pick a file). New template `app-checklist-tmpl.md`; the two old templates deleted. Every reader/writer updated: `split-brd` (emits one file), `verify-phase`, `devguide §6a`, `refresh-status`, `amend-docs`, `day1-greenfield`/`day1-brownfield`, `_status-update-gate`, `handoff-phase`, `render-workflow-docs`, `generate-html`, `TOKEN-GUIDE`, templates `app-brd-tmpl`/`app-project-status-tmpl`/`app-claude-md-tmpl`.
2. **Build phases dissolved → one `*build-phase` (flow-master).** Deleted `build-ui-phase.md` + `build-rag-phase.md` (+ their opencode entries); renamed `build-functional-phase.md` → **`build-phase.md`**, reframed as the single unified build: clusters ALL open REQs and **calls `/trblazeui` (REQ-UI-*, from the mockups) and `/techierag` (REQ-RAG-*) as sub-agents** while building FN/NFR itself; self-smokes (data + visual); chains the verifier. trblazeui/techierag are now **skills parent agents call**, not standalone phase commands.
3. **Greenfield mockups.** New `*mockups` task (analyst) + `app-uidesign-tmpl.md`: reads the TrBlazeUI catalog FIRST, then produces `docs/<APP>-UIDesign.md` (per-screen `region → TrBlazeUI control` map) + rendered `docs/mockups/*.html` styled to look like TrBlazeUI — **replicable by construction**. Auto-run at greenfield day-1 (§3.6), approved with BRD + Architecture before build, used as the build contract AND the verifier's visual baseline. **Brownfield gets the counterpart:** `devguide §5a` OBSERVE now captures a screenshot of every screen to `docs/screenshots/<APP>/`, embeds them in the DevGuide, and §5b runs an owner visual-review gate ("what needs to change?") — which also positions the DevGuide to become a user guide.
4. **VISUAL-TRUTH gate.** New `verify-phase §4b` (parallel to the §4a data-render gate) + a VISUAL-TRUTH section in `_smoke-test-policy.md`: Playwright asserts no control overlap, every control in-viewport & non-zero size, at desktop + mobile widths, inspects a screenshot, and diffs vs the mockup when one exists. **A REQ is `Verified` only if acceptance passes AND data renders AND the screen looks right** (`VISUAL-FAIL → Needs re-verify`, remark prefixed `⚠ visual:`). This is the actual fix for the false passes. verifier agent + devguide banner updated.
5. **`*fix-issues {AppName} {folder}` (flow-master).** The bug-fix front door — the answer to "the verifier passed but the UI is broken, who do I call?" is **flow-master, not the analyst**. Owner drops screenshots (+ optional description) in a folder; it reproduces with Playwright, triages (layout/data/logic/RAG), fans the fix to the right builder (trblazeui / its own subagents / techierag — **it calls them; the owner never invokes a builder agent**), re-smokes (data+visual) + re-verifies, updates DevGuide + checklist + PROJECT-STATUS.

**Mirrors/wiring:** all edited/new `.tfcore/tasks/*.md` + `.tfcore/agents/*.md` copied byte-identically to `.claude/commands/TechieFlow/` + `.opencode/command/TechieFlow/` (verified `diff -rq` — identical); `build-ui-phase`/`build-rag-phase`/`build-functional-phase` removed from all three dirs. `opencode.jsonc`: removed the two build keys, renamed `build-functional-phase`→`build-phase`, added `mockups` + `fix-issues`, updated flow-master/analyst descriptions, split-brd/verify-phase descriptions (validated JSONC parses, 23 command keys). Agents `analyst` (+`*mockups`, dep), `flow-master` (`*build-phase`, `+*fix-issues`, deps `build-phase`/`fix-issues`/`mockups`/`verify-phase`/`_status-update-gate`), `verifier` (one checklist + visual-truth). `WORKFLOW.html` + `README.md` rewritten to the new flow (0 stale refs). Memory: new `[[one-checklist-model]]`, `[[build-phase-unified]]`, `[[visual-truth-gate]]`, `[[greenfield-mockups]]`, `[[fix-issues-frontdoor]]` + index.

**Existing apps migrated (one-time, doc-only, same day) — AppManager, TechieRag, AstroLyfe** (TrBlazeUI had no checklists, skipped). Ran `update-framework.sh` on each (propagated the new tasks/templates, removed the old build phases + two checklist templates — verified byte-identical to canonical). Then merged each app's two checklists → one `<APP>-Checklist.md`, **lossless** (AppManager 24 UI + 50 Fn = 74 rows; TechieRag 13 + 24 = 37; AstroLyfe 38 + 50 = 88), every Status/%/Remarks verdict + anchor preserved (all Details links verified resolvable); originals archived to `docs/OldDocs/`; PROJECT-STATUS/BRD (+ AstroLyfe DevGuide) references repointed and the human HTML re-rendered. No app source touched, no git run.

**Each app's PROJECT-STATUS updated with the post-migration next step (2026-06-27)** — the unifying message to every owner: *prior `Verified`/`Done` verdicts all predate the visual-truth gate, so nothing has been visually confirmed.* Each got a dated `## Framework migration note` (merged checklist + dissolved build commands + visual-truth gate + `*fix-issues` + restart-session) and a discipline-correct "Next command" (HTML re-rendered): **AppManager → `*build-phase AppManager`** (build the open/stubbed REQ-FN-* incl. ⚠ SECURITY, then it self-smokes data+visual + chains verify); **TechieRag → `*build-phase TechieRag`** (adds the remaining tests; live sample UI verify still needs the TrBlazeUI GitHub Packages token, externally blocked); **AstroLyfe → `*verify all AstroLyfe`** (re-grade the just-migrated ~62-file TrBlazeUI UI under the new data+visual gate, then `*fix-issues` with screenshots for any ⚠ visual screen). TrBlazeUI is a library with no PROJECT-STATUS / app-flow — it only needed the framework propagation (done). **Restart any open session against these apps to load the refreshed defs.**

**Follow-up (2026-06-27) — end-user Product Guide + DevGuide screenshots clarified.** Owner asked whether greenfield DevGuides also get UI screenshots (they do — the DevGuide OBSERVE pass §5a captures a screenshot of every screen whenever there is built code to boot, which includes a greenfield app's post-build/handoff DevGuide; only a not-yet-built greenfield repo has none), and asked for a command to turn that into **external-user product documentation**. Clarified the devguide wording (screenshots are universal, not brownfield-only) and added a new **`*productguide {AppName} [scope] [--update]` on flow-master** (`productguide.md` + `app-productguide-tmpl.md`): the user-facing sibling of the DevGuide — same screen inventory + the **same captured screenshots**, re-told as plain-language "what each screen is for / how to do it" for external users; fans out per role, auto-splits for large apps into `docs/productguides/`, and **always emits MD + HTML** (re-shoots any missing screenshots via the verifier render sweep). Owner on whom-owns: flow-master (the doc/status hub that already owns devguide + the screenshot capture + generate-html), not analyst (early-discovery, can't boot apps). Mirrored byte-identical; `opencode.jsonc` entry added (24 keys); handoff §5 points owners at it; WORKFLOW.html/README + memory updated. Propagated to all four apps via `update-framework.sh`.


### 2026-06-26 — Two PROJECT-STATUS complaints: agents wrote technical to-do prose, and updated only the `.md` (not the `.html`)
The owner reported two recurring problems with how agents touch `PROJECT-STATUS`: (1) the "what to do next" content was being written as a **technical narrative** ("wire up the X service, fix the Y binding, then add validation…") instead of **which command to run against which checklist**; (2) agents updated **only `PROJECT-STATUS.md`** and left `PROJECT-STATUS.html` stale — and the owner reads the HTML. Both are reinforcements of rules that already existed but were too easy to skip. Fixes (all framework-only):
- **`_status-update-gate.md` (the shared rule every checklist/phase task includes):**
  - **Headline** now defines "update PROJECT-STATUS" as **BOTH the `.md` AND the re-rendered `.html`** — a markdown-only update is explicitly an *incomplete* update that fails the gate (the owner reads the HTML).
  - **Item 5 (Next command)** rewritten: the next step is expressed **only as a command pointed at a checklist/scope** (optionally naming target REQ IDs) — a **prose description of the technical work is banned**; the *what* lives in the checklist REQ rows, PROJECT-STATUS only says *which command against which checklist*.
  - **Item 8 (HTML refresh)** elevated to MANDATORY/same-turn with forceful wording (was a soft "re-render … defeats the point").
- **Template `app-project-status-tmpl.md`:** "Where I am" annotated as a state snapshot (not a to-do list); "Next command to run" got a comment block with explicit GOOD (command + one line naming the checklist/REQs) vs BAD (technical narrative) examples, plus OpenCode-form hint.
- **Build/verify final-gate lines** (`build-ui-phase` §6, `build-rag-phase` §6, `build-functional-phase` §7, `verify-phase` final gate): the "Updating `PROJECT-STATUS.md` is the LAST action" line — which named only the `.md` and reinforced md-only thinking — now reads "**BOTH `PROJECT-STATUS.md` AND re-rendered `PROJECT-STATUS.html`**; a markdown-only update is incomplete". `verify-phase` also gained the command-against-checklist-only reminder inline.
- **Mirrors:** the 5 edited tasks (`_status-update-gate`, `build-ui-phase`, `build-rag-phase`, `build-functional-phase`, `verify-phase`) copied byte-identically to `.claude/commands/TechieFlow/tasks/` + `.opencode/command/TechieFlow/tasks/` (verified `diff` — 15 files all match). Template not mirrored (loaded by relative path). No new command, no agent/`opencode.jsonc` change (command surface unchanged). `WORKFLOW.html` (§13.5 schema annotations + a new §13.6 paragraph "PROJECT-STATUS.html is re-rendered on every status update") + `README.md` (same two) updated.
- **Propagated to all four existing apps (same day):** ran `update-framework.sh` on **AstroLyfe** (`/mnt/c/1MyCode/AstroLyfe`), **AppManager**, **TrBlazeUI**, **TechieRag** (last three at `/mnt/c/3AIGenCode/<app>`). Verified the 5 tasks across all 3 dirs (`.tfcore/` + both harness mirrors) **+ the `app-project-status-tmpl.md` template** byte-identical to canonical in every app (4 apps × [5 tasks × 3 dirs + 1 template] = 244 files checked, all match). Each run preserved `docs/`/`src/`/`tests/`/`core-config.yaml`/`opencode.jsonc`/library agents; `settings.json` already-current on all four. **AstroLyfe was previously held back from the 2026-06-25 syncs (live DevGuide session) — this run also caught it up** on `_smoke-test-policy`/`day1-brownfield`/`devguide`/`verify-phase`. Restart any open session against these apps to load the refreshed defs.

### 2026-06-25 — Two DevGuide-session complaints: agent asked the owner to run the app, and ran `git diff`
While generating AstroLyfe DevGuides the agent (a) asked the owner to start the app for the OBSERVE pass and only ran it himself after being scolded, and (b) tried to run `git diff` to inspect code — both of which the owner had to deny. Root causes + fixes (framework-only; the AstroLyfe session was left untouched per the owner):
- **(a) Multi-service boot was treated as a license to escalate.** `devguide.md §5a` OBSERVE reuses the verifier to boot the app, but AstroLyfe is a multi-process stack (AstroAPI + AstroBlazeWeb + Postgres + LM Studio + AppManager). The old §5a gave an easy out — *"If the app genuinely cannot be booted (**dependent stack down** and the user can't bring it up now) → STATIC-ONLY"* — so a down dependency became a reason to hand the boot to the owner, contradicting the 2026-06-24 Follow-up-4 precedent (the agent should boot the missing services itself). **Fix:** §5a OBSERVE now has a **"Boot the WHOLE stack yourself — a multi-service app is NOT an excuse"** clause (read each dependent project's `appsettings*.json`/launch settings, start services in dependency order DB/LLM→API→web via the ladder + `verify-phase §3a` escalation); the "cannot be booted" paragraph was rewritten to fire **only after the full escalation (incl. asking the user) genuinely fails**, and a new **hard rule** restates "boot the app yourself, incl. multi-service; asking the user is the LAST resort". The same fix was added to the shared **`_smoke-test-policy.md`** (new banned-excuse bullet "it's multi-service / the API/DB/LLM is down" + a "bring the dependent services up yourself" paragraph) so EVERY build/verify/smoke task inherits it, not just devguide.
- **(b) No shared "git is manual" rule existed.** Only `refresh-status.md` was de-git-ed (2026-06-14); nothing stopped the devguide/verify/build agents from running `git diff`/`log`/`blame` to chase a defect except the CLAUDE.md permission gate (which is why the owner got the prompt). **Fix:** added a **"Never run git"** hard rule to `devguide.md` and a new **"Git is manual — NEVER run git to inspect code"** section to the shared `_smoke-test-policy.md` (investigate by reading working-tree files at `file:line`, never a diff).
- **Mirrors:** `devguide.md` + `_smoke-test-policy.md` copied byte-identically to `.claude/commands/TechieFlow/tasks/` + `.opencode/command/TechieFlow/tasks/` (verified `diff`). No agent/`opencode.jsonc`/template change (command surface unchanged).
- **Propagated to existing apps (same day):** ran `update-framework.sh` on **AppManager / TrBlazeUI / TechieRag** (all at `/mnt/c/3AIGenCode/<app>`); all three picked up the two fixed tasks, verified **byte-identical to the canonical in `.tfcore/` + both harness mirrors** (3 apps × 2 files × 3 dirs = 18 copies, all match). Each run preserved `docs/`/`src/`/`tests/`/`core-config.yaml`/`opencode.jsonc`. **AstroLyfe was deliberately NOT synced** — the owner has a live DevGuide session open there; a mid-session framework swap is the owner's call (they'll sync + restart when that session finishes). Restart any open session against the three updated apps to load the refreshed defs.
- **Incidental cleanup:** the updater flagged a stale-layout pointer in **TechieRag's `.gitignore`** (`.bmad-core/`); corrected it to `.tfcore/` (matching the 2026-06-17 TrBlazeUI `.gitignore` precedent) — the stale-layout warning is now gone. One more pre-rebrand line (`/_bmad`, line 31, not flagged) was left as-is (it ignores a path that no longer exists — harmless; remapping it would be a guess).

### 2026-06-25 — DevGuide now AUTO-RUNS at brownfield day-1 (was handoff-only)
The owner ran `*day1-brownfield` on the **TechieRag** app and the screen-by-screen **DevGuide was not produced** — it had been wired to auto-run only at handoff (`handoff-phase §3a`), even though a brownfield repo already has built code to map on day-1. Per the owner's earlier intent, the DevGuide should be created at brownfield day-1 too (greenfield day-1 correctly has no equivalent — no code exists yet). Fix:
- **`day1-brownfield.md`:** new **§7.6 "Generate the Developer Guide"** — after the §7.5 HTML render, run `.tfcore/tasks/devguide.md` for `{AppName}` end-to-end (fan-out per role, LANDING/RENDER-TRUTH, real-path verification, markdown + sibling HTML, single vs split auto-decide). It handles three realities explicitly: **(a) self-guard** — if the repo is genuinely doc-only the devguide task HALTs itself and §7.6 records "skipped — no built code yet" (not an error); **(b) OBSERVE pass** — the app's stack is usually not up at day-1, so the guide is commonly stamped **`⚠ STATIC-ONLY`** (expected; don't block day-1 booting a stack); **(c) defect logging (§6a) depends on the checklists existing** — if §3.5 migrated a dev plan the devguide logs defects into the checklists, otherwise findings stay in DevGuide prose and the §8 message tells the user to run `*devguide {AppName} --update` right after `*split-brd` so day-1 findings reach the new checklists before the verifier trusts them. Updated the task's opening description, §8 summary (new item 9, HTML renders → item 10), the closing fixed message (mentions the DevGuide + the `--update`-after-split caveat), and the Output Checklist (new §7.6 item).
- **Mirrors:** `day1-brownfield` copied byte-identically to `.claude/commands/TechieFlow/tasks/` + `.opencode/command/TechieFlow/tasks/` (verified `diff`). No agent/`opencode.jsonc`/template change (command surface unchanged; devguide task already registered). `WORKFLOW.html` + `README.md` updated (the day-1 brownfield step blurb, §13.12 DevGuide "When" line now names brownfield day-1, the §15 quick-ref row label).
- **Not yet propagated to existing apps:** `update-framework.sh` will carry §7.6 to AstroLyfe/AppManager/TrBlazeUI on the next sync; their existing DevGuides were generated at/after handoff so nothing is missing there. The owner can re-run `*day1-brownfield TechieRag` (or just `*devguide TechieRag`) to get TechieRag's DevGuide now.

### 2026-06-25 — Multi-part DevGuide clutters `docs/` → split guides now live in a `docs/devguides/` subfolder
The owner reported that for a big multi-role app (AstroLyfe: 8 area files + index; AppManager: 5 + index) the DevGuide's per-role split **fills the `docs/` folder** with a dozen+ `*-DevGuide-*.md/.html` files. Fix: a **multi-part (split) DevGuide is now written into a dedicated `docs/devguides/` subfolder**; a **single-doc** DevGuide stays at `docs/{AppName}-DevGuide.md` (small apps, unchanged). The index + every role file are **co-located in `docs/devguides/`**, so the index's relative links (`./{AppName}-DevGuide-{Role}.md`) resolve unchanged and HTML renders in place beside each `.md`.
- **`devguide.md`:** output line + §3 (single vs split decision: split now `mkdir docs/devguides/` and writes the whole set there; added a **structure-switch cleanup rule** — on a re-run that flips single↔split, move/delete the stale-location copy so there's never both `docs/{App}-DevGuide.md` and `docs/devguides/{App}-DevGuide.md`), §4 `--update` (locate the existing guide in either layout first), §6 render-in-place note, §7 PROJECT-STATUS path, §8 report Files line, + a new Output-Checklist item.
- **`app-devguide-tmpl.md`:** §"How to use" + §"Roles and menu map" note that a split guide's files live together in `docs/devguides/`.
- **Glob references updated** (`docs/{AppName}-DevGuide*.md` would have missed the subfolder): `handoff-phase.md` (re-render set + §3a output), `verify-phase.md` (×3 — DevGuide-as-test-map load, §4a, §6b write-back), `_smoke-test-policy.md` — each now reads "`docs/{AppName}-DevGuide.md`, or the split set under `docs/devguides/`".
- **Mirrors:** `devguide`, `handoff-phase`, `verify-phase`, `_smoke-test-policy` copied byte-identically to `.claude/commands/TechieFlow/tasks/` + `.opencode/command/TechieFlow/tasks/` (verified `diff`). Templates not mirrored (loaded by relative path). No agent/`opencode.jsonc` change (command surface unchanged). `WORKFLOW.html` (tree, doc-table, §13.12) + `README.md` (same three) updated.
- **Applied to the three apps:** ran `update-framework.sh` on AstroLyfe / AppManager / TrBlazeUI to propagate the framework change; then **relocated the existing split guides** — AstroLyfe (index + 8 area files, `.md`+`.html`) and AppManager (index + 5 area files) moved from `docs/` into `docs/devguides/`; TrBlazeUI has no DevGuide yet. Relative index links were already co-located so they still resolve; external pointers (PROJECT-STATUS DevGuide line) updated to the new path.

### 2026-06-24 — Four owner-reported challenges (Developer Guide, no-HTML-checklists, theme toggle, token efficiency)
Addressed four challenges the owner hit after using the framework for a few days.

1. **No doc lets a HUMAN developer understand/verify the generated code.** Architecture/DB-design/checklists don't show the actual code path for a screen, so developers couldn't chase bugs or catch AI hallucination after the verifier passed. **New screen-by-screen Developer Guide.** New template `.tfcore/templates/v4custom/app-devguide-tmpl.md` + new task `.tfcore/tasks/devguide.md` (registered `*devguide {AppName} [scope] [--update]` on **flow-master**). It documents the code **as built**, per user role, screen by screen: route + Razor file, a **flowchart** of the screen's controls + data flow, a **Controls** table, and the full **Data lineage** (`Razor component → service method → data-access method → stored proc / query`), plus business rules and known issues. Output `docs/{AppName}-DevGuide.md` (+ sibling `.html`); **large apps split per role** into `docs/{AppName}-DevGuide-{Role}.md` + an index (auto when ≥3 roles / >12 screens / any role >8 screens; `--single`/`--split` to force). It **fans out per role** to bound tokens, **verifies paths are real** (flags `{unresolved — TODO}` rather than inventing proc names), and supports **`--update`** (changed-screens-only). **Auto-run at handoff** (new `handoff-phase §3a`); `amend-docs` points code-flow changes at it. It is a human doc → rendered to HTML.

2. **HTML versions of checklists weren't wanted** (checklists are AI-agent docs). **Removed all checklist→HTML rendering** from `day1-greenfield`, `day1-brownfield`, `split-brd`, `handoff-phase`, `refresh-status`, `amend-docs`, `_status-update-gate`, `generate-html`, `render-workflow-docs` — each now states the rule explicitly. Policy added to the HTML shell §0 + render checklist: **only human docs (BRD/Architecture/UsageGuide/DevGuide/PROJECT-STATUS) render to HTML; checklists stay markdown.**

3. **HTML docs were dark-only and the dark wasn't soothing.** **Added a light/dark theme toggle** to the shared shell (`html-render-shell.md`): converted the hardcoded dark palette to themed CSS variables (`:root` = warm off-white light default; `html[data-theme="dark"]` = softened near-black), a flash-free `<head>` init script that picks the **default by time of day** (light 07:00–19:00 local, dark at night) with the user's explicit choice remembered in `localStorage` (`tf-theme`), a floating `#themeToggle` button, and Mermaid's theme following the resolved theme (toggle reloads to re-render diagrams). Fixed the PROJECT-STATUS CTA box in `render-workflow-docs.md` to use theme vars instead of hardcoded hex.

4. **Token utilization.** New **`.tfcore/TOKEN-GUIDE.md`** (for owner + team): where tokens go and the levers — don't load whole docs/repos (load the section the task names), checklists markdown-only, fan out to subagents, incremental updates (`*amend-docs` / `*devguide --update`), recover with `*refresh-status` instead of re-running a build, keep `devLoadAlwaysFiles` lean, watch `/cost`. Ships with every app via the `.tfcore/` rsync. The owner chose "guide + baked-in defaults": #2 (no checklist HTML), the DevGuide's per-role fan-out + `--update`, and the existing "load resources at runtime" principle are the baked-in part.

**Mirrors:** ten tasks (`devguide` [new], `render-workflow-docs`, `generate-html`, `_status-update-gate`, `split-brd`, `refresh-status`, `handoff-phase`, `amend-docs`, `day1-brownfield`, `day1-greenfield`) + `flow-master` were copied byte-identically to `.claude/commands/TechieFlow/` + `.opencode/command/TechieFlow/` (verified by `diff`). `opencode.jsonc` got the `devguide` task entry + the flow-master description update. Templates (`app-devguide-tmpl`, `html-render-shell`) are **not** mirrored (loaded by relative path). `.tfcore/TOKEN-GUIDE.md` is a root-level `.tfcore/` file: scaffold rsyncs all of `.tfcore/` so new apps get it, but `update-framework.sh` only syncs named root files — so it was **added to the `update-framework.sh` top-level `.tfcore/*.md` overwrite loop** (line ~231) + its header comment, then propagated to all three existing apps. **Applied to the three existing apps (2026-06-24):** ran `update-framework.sh` on AstroLyfe (`/mnt/c/1MyCode/AstroLyfe`), AppManager, TrBlazeUI; all picked up the new shell/tasks/template/TOKEN-GUIDE (their `docs/`, `src/`, `core-config.yaml`, `opencode.jsonc` preserved). First AstroLyfe DevGuide generated via the per-role fan-out (8 area files + index, ~93 screens, all HTML-rendered with the theme toggle); the mapping surfaced real code-path issues (no-op Save, missing `[Authorize]` on Admin Document pages, route mismatches, an unwired stats page, a 405 GET/POST) — proving the feature's purpose.

**Follow-up (same day) — bugs must reach the checklists + AppManager DevGuide.** The owner asked whether the DevGuide-found bugs were added to the checklists (they weren't — devguide was doc-only). So: (a) **added `devguide §6a`** — confirmed defects found during mapping are now logged into the owning checklist Requirements Status tables (Remarks + `Needs re-verify`, never `Verified`; security items prefixed `⚠ SECURITY`; markdown only), with a matching hard-rule + output-checklist item + the §7 PROJECT-STATUS note carve-out; mirrored + synced into all three apps. (b) **AstroLyfe** findings logged: 11 UI + 9 Functional REQs flipped to `Needs re-verify` with dated DevGuide remarks. (c) **Removed the stale `*-UI-Checklist.html` / `*-Functional-Checklist.html`** from AstroLyfe + AppManager (now banned — checklists are markdown-only). (d) **AppManager DevGuide generated** (index + 5 area files, 51 screens, all HTML) and its defects logged: 12 UI + 16 Functional `Needs re-verify`, with **⚠ SECURITY flags on REQ-NFR-002/FN-010/FN-027/FN-024/FN-001** (SQL injection in Reports RunReport, XSS in Issue description, missing `[Authorize]` on all Settings+Billing+Issues pages, plaintext "encrypted" DB connection string). AppManager turned out to be heavily stubbed (settings/billing/promo/subscription/report-download handlers, emails never sent) — a strong demonstration that the DevGuide catches what the verifier missed. (e) **`update-framework.sh` gap fixed**: new root-level `.tfcore/TOKEN-GUIDE.md` wasn't in the named-root-file sync loop — added it (+ header comment) so it propagates on update (scaffold already rsyncs all of `.tfcore/`).

**Follow-up 2 (same day) — DevGuide hallucination caught in owner testing → LANDING-TRUTH + RENDER-TRUTH hardening.** The owner test-read the AstroLyfe **Admin** DevGuide and found (i) it implied SysAdmin lands on the Admin Dashboard after login, when `LoginPage.razor.cs:57/:84` redirect **every** role to `/Index` (the mapper inferred the landing from the folder name instead of reading the redirect), and (ii) the real landing page `Index.razor` had two live bugs the verifier AND the mapping both missed — the Ruling-Planet **Details** table renders empty (`RpCalcEngine.GetCurrentRps(...)` returns null/empty, `Index.razor.cs:62`) and the chart list shows its count but **blank rows** (grid binds an **undeclared `pagination`**, `ChartList.razor:22`, + `"GetMyClients"`→`UserChartData` column-mapping / computed `BirthDate`/`BirthTime` getters). Root cause = the mapper verified that *methods exist*, not that *data actually reaches/renders*, and inferred routing. **Framework fix (`devguide.md` §4 + hard rules + output checklist + `app-devguide-tmpl.md` depth mandate):** added **LANDING-TRUTH** (post-login landing / "reached via" MUST be read from the redirect code and cite file:line — never inferred from folder/role) and **RENDER-TRUTH** (verify guards, column→property mapping, throwing computed getters, and undeclared required component params; tag each control renders / renders-empty-suspected-defect / unresolved; log suspected defects via §6a). Mirrored + synced to all three apps. **AstroLyfe doc fixed:** added an accurate "Home (Index.razor)" screen block + landing correction to the Admin guide, a landing note + bug bullet to the index, and logged the two bugs to **REQ-UI-009** (chart list blank) + **REQ-FN-014** (RP details empty); HTML re-rendered. Lesson recorded because it is the exact failure the framework exists to prevent — confident-but-wrong docs instead of found bugs.

**Follow-up 3 (same day) — owner pushback: the real fix is RUNTIME GROUNDING + a closed loop, not "read harder".** The owner correctly called Follow-up 2 a band-aid: static reading (even with LANDING/RENDER-TRUTH) can't see that a table renders blank or a calc returns empty at runtime — only running the app can, and it must be a loop, not a one-shot. Redesigned the DevGuide into a **3-pass, runtime-grounded, closed verification loop** (owner decisions: reuse the verifier as the runtime engine; strict render gate; land framework first then run live):
- **`devguide.md` §5a OBSERVE + RECONCILE:** after the static MAP, boot the app (build ladder) and **observe every control's actual render** by reusing the verifier's render sweep, then reconcile — render-status becomes an OBSERVED fact; deviations are logged to the checklist as runtime-confirmed defects. If the app can't boot, the guide is stamped **`⚠ STATIC-ONLY`** (never a faked "renders ✓"). Every index + area file carries a **verification-status banner**.
- **`verify-phase.md` §4a render gate + §6b loop-back:** the DevGuide is now the verifier's **per-control test map**. For every in-scope screen the verifier asserts each control actually renders its data (rows present AND non-empty, chart non-empty, value non-blank). **A REQ is `Verified` only if acceptance passes AND all its controls render** (`RENDER-FAIL` → `Needs re-verify`). Crucially, **`Done (pre-existing)` is no longer auto-skipped** — it was the hole the Index bugs fell through (a migrated "done" claim, never runtime-verified); it now gets the render sweep. After verifying, the verifier **writes its runtime observations back into the DevGuide** (§6b), closing the DevGuide ⇄ Checklist ⇄ Verifier loop.
- **`_smoke-test-policy.md`:** added ""it runs" means the CONTROLS RENDER their data, not HTTP 200" — a blank table / count-over-zero-rows is a FAILED smoke.
- **`app-devguide-tmpl.md`:** added the verification-status banner at the top.
- Mirrored (`devguide`, `verify-phase`, `_smoke-test-policy`) + synced to all three apps; existing AstroLyfe + AppManager DevGuide indexes stamped **STATIC-ONLY** pending the live pass (owner will run `*verify all` once the stacks are up). WORKFLOW.html/README updated. **Net:** "verified" now requires the UI to actually render its data, continuously — the band-aid is replaced with the stitch.

**Follow-up 4 (same day) — FIRST LIVE RUN of the loop validated it.** Ran the runtime render-gate pass against a live AstroLyfe (owner had the stack up). Learnings: (1) the loop **works and immediately paid off** — logging in as `an astrologer test account` and observing the Home page caught the Ruling-Planet **Details table rendering EMPTY** at runtime (chart renders on the same data; details card had only its header, 0 rows) — a real defect the OLD verifier would never have caught because that screen was `Done (pre-existing)` and got skipped. Written back to the checklist (REQ-FN-014 runtime-confirmed) + the DevGuide Home block (observed render-status) + a PARTIALLY-RUNTIME-VERIFIED banner. (2) Practical: "stack up" was incomplete — only **AppManager** (:5100/:5101) + Postgres + LM Studio were running; **AstroAPI was down**, so I booted AstroAPI (:6392, its config already targets the live AppManager/DB/LLM) + AstroBlazeWeb (:5099) myself; `AstroBlazeWeb/Program.cs` accepts the dev cert in Development, so WSL TLS was a non-issue. (3) The **UsageGuide test creds were partly wrong** vs the running AppManager (`the admin test account` fails "incorrect"; the astrologer account works) — reconciled that table; the "16-charts-but-blank" chart-list bug (REQ-UI-009) stays **runtime-pending** because no data-bearing account could log in. AstroLyfe's PROJECT-STATUS got a "▶ RESUME HERE" note with the exact stack bring-up recipe + open bugs for the owner's next (separate) session. **All three apps verified byte-identical to the canonical devguide/verify-phase/_smoke-test-policy/app-devguide-tmpl (this session's framework changes are fully propagated).** No further framework edits pending. `WORKFLOW.html` + `README.md` updated (§5 tree, §6 audiences, §7 handoff, §13.6 HTML rendering, new §13.12 DevGuide schema, §14 cheat sheet, §15 quick-ref, §16 FAQ, footer date). **Existing apps pick this up via `update-framework.sh`; restart any open session to load refreshed defs.**

### 2026-06-18 — Four owner-reported issues (persona rename, mandatory smoke-testing, test-user discipline, day-1 UsageGuide)
Fixed four issues the owner hit using the framework.

1. **Flow-master persona renamed `Krishn` → `Madhav`.** Updated the canonical `.tfcore/agents/flow-master.md` (name/identity/help-display/tip) + both harness mirrors (byte-identical), `opencode.jsonc` description, `README.md` + `WORKFLOW.html` current-state rows, and this doc's §3 roster + §5-2026-06-13 persona list. Memory (`techieflow-rebrand.md`, `MEMORY.md`) updated. **Historical log entries that named "Krishn" at the time of a past action (§5 lines for the 2026-06-13 rebrand) were left as-is** — they record what was true then; only current-state references were changed.

2. **Agents kept excusing themselves from smoke-testing** ("can't run on Linux / it targets Windows / it's MAUI / Playwright needs a GUI"), dumping the smoke on the owner — even though the one-time setup (`WORKFLOW.html §0`) already installed headless Playwright + the Windows/MAUI bridge. New shared rule **`.tfcore/tasks/_smoke-test-policy.md`** (mirrored, like `_status-update-gate.md`): smoke-testing every change before the verifier is mandatory and **the agent runs it itself**; those five phrases are now a **banned-excuse list** (same treatment the build ladder gives wrong-rung errors); escalating to the user is the LAST resort (only after rung #4 + `verify-phase §3a` genuinely fail), never the first. Wired a reference into the self-smoke sections of `build-functional-phase §6a`, `build-ui-phase §4a`, `build-rag-phase §5a`, and `verify-phase §4`, plus an Output-Checklist box in each, and added it to the `flow-master` + `verifier` dependency lists. Two new pain-point cards in `WORKFLOW.html §2`.

3. **Smoke/verify runs polluted the DB with random throwaway test users.** Same `_smoke-test-policy.md` defines the **test-user discipline**: resolve credentials in order — (1) the `docs/{AppName}-UsageGuide.md` Test-users table, (2) look them up in the **database** via the connection string in `appsettings*.json`, (3) if neither yields an account, **STOP and ask the owner** to provide/confirm before creating any; (4) only after confirmation, create + **record the account back in the UsageGuide**. NEVER invent throwaway users. `verify-phase §4` carries the same rule and threads chosen creds into its test subagents.

4. **No day-1 "uses" document.** Folded the old handoff-only `app-usage-testing-tmpl.md` into a richer **`app-usageguide-tmpl.md`** → output `docs/{AppName}-UsageGuide.md`: a **Test-users table at the top** (username/password/role/`Created?`) + a **screen-by-screen / menu-by-menu test plan** + setup/test/smoke/known-limitations. It is now **always created at day-1** (new `day1-greenfield §7.4` / `day1-brownfield §7.4`, rendered to HTML in each §7.5, in the §8 summary + Output Checklists) and **finalized (not recreated) at handoff** (`handoff-phase §1` reconciles the table with the live DB, §3 re-renders it). Renamed every reference from the old `<APP>-Usage-Testing-Setup.md` across `README.md` + `WORKFLOW.html` (incl. the §13.10 schema) and the `flow-master`/opencode handoff descriptions. The old template was deleted (templates aren't mirrored — they load by relative path).

**Follow-ups the owner asked for after reviewing the first AstroLyfe UsageGuide:**

5. **Flowcharts for complex flows.** Added a "Flowchart any complex flow" callout to `app-usageguide-tmpl.md` (Mermaid for multi-step/multi-actor/branching flows, per the §5.5 authoring rules) — the new template was the only doc template with no diagram mandate. Demonstrated it on the AstroLyfe UsageGuide with 4 diagrams (auth/token `sequenceDiagram`; AI predict→validate→confidence-recalc loop; ingestion→embedding→rollback; onboarding→approval), re-rendered to HTML (4 `.diagram` toolbars, labels quoted, no `end` ids, copy-button selector `pre:not(.mermaid)`).

6. **`*amend-docs` — incremental day-1-doc updates.** The framework had no documented way to evolve the day-1 docs as a project changes (only additive `author-brd`, or wholesale re-run of `day1-*` which archives + regenerates). New task **`.tfcore/tasks/amend-docs.md`**: surgically amends BRD + Architecture **in place** from a described change — append-only `BRD-N` (modified edited in place, removed struck through, never renumbered), updates §4/§9/§10, ripples new/changed REQs into the checklists (appends rows / flags modified for re-verify — never blindly re-splits), re-renders HTML, runs the status gate; one confirmation gate then bulk-apply; never archives to OldDocs (that's day-1's job). Registered `*amend-docs {AppName} {change}` on **analyst** (owner) **and flow-master** (hub), added to both dependency lists + `opencode.jsonc`. Documented as new **WORKFLOW.html §7.9 "Evolving the day-1 docs"** (+ §15 quick-ref row + updated the architecture-update FAQ) and the **README §7.9** mirror.

**Mirrors:** the three agents (`flow-master`, `verifier`, `analyst`) and nine tasks (`_smoke-test-policy` [new], `amend-docs` [new], `build-functional-phase`, `build-ui-phase`, `build-rag-phase`, `verify-phase`, `day1-brownfield`, `day1-greenfield`, `handoff-phase`) were copied byte-identically to `.claude/commands/TechieFlow/` + `.opencode/command/TechieFlow/` (verified by `diff`). Templates + root docs not mirrored. The `_smoke-test-policy` include needs no `opencode.jsonc` entry (loaded by path, like `_status-update-gate.md`); `amend-docs` got one (it's a user-invokable command). **Restart any open Claude Code / OpenCode session against an app to pick up refreshed defs; existing apps get these via `update-framework.sh`.**

### 2026-06-17 — Mermaid diagrams STILL erroring — real root cause found (the 2026-06-14 fix was a misdiagnosis)
The owner reported that AstroLyfe's regenerated Architecture + BRD HTML **still** show the bomb-icon **"Syntax error in text — mermaid version 11.15.0"** on flowcharts, despite the 2026-06-14 "Mermaid authoring rules" work. Investigated empirically (headless Chrome + the `mermaid@11.15.0` parser, the exact CDN version the shell loads) instead of by inspection. Findings:
- **Every diagram parses and renders fine in isolation** — quoted *and* unquoted labels, with literal `<br/>`. The 2026-06-14 belief that **unquoted special characters** broke flowcharts was **wrong**: I never reproduced the failure before declaring it fixed. Unquoted labels are not the cause.
- **Actual root cause: a bug in the HTML shell's own JavaScript.** The "copy buttons on every `<pre>`" loop ran `document.querySelectorAll('pre')` and `appendChild`ed a `<button>copy</button>` into **`pre.mermaid` too** — *before* `mermaid.initialize`. Mermaid reads the `<pre>`'s `textContent` as the diagram source, so `copy` got glued onto the diagram's last line. On a **flowchart** that corrupts a node/edge id → "Syntax error". On a **sequence diagram** the trailing `copy` lands in freeform message text → still valid. **That** is why "only flowcharts broke, sequence diagrams were fine" — the signature the 2026-06-14 entry misattributed to label quoting. Reproduced the exact error and the fix in a Chrome A/B (`pre` vs `pre:not(.mermaid)`).
- **Fix:** scoped the selector to **`document.querySelectorAll('pre:not(.mermaid)')`** in `html-render-shell.md` §7 (+ explanatory comment, + the §1 feature bullet). Mermaid blocks already get copy/export from their own `.diagram` toolbar. Template only — **not mirrored** (templates load by relative path; harness mirrors cover agents/tasks only).
- **Patched the already-generated AstroLyfe HTML in place** (the owner needs them working now, not after a re-render): `AstroLyfe-Architecture.html`, `AstroLyfe-BRD.html`, `AstroLyfe-Functional-Checklist.html`, `AstroLyfe-UI-Checklist.html` — same one-line selector change. Verified by re-rendering in headless Chrome: **0 "Syntax error", 8/8 Architecture + 7/7 BRD diagrams render as real SVGs.**
- **The 2026-06-14 §5.5 authoring rules + quoted example diagrams are kept** — they're harmless good practice and defensive, just not the thing that was breaking renders.
- **Recurrence prevention (each app carries its OWN `.tfcore` copy of the shell).** Fixing only the framework template would let a re-render reintroduce the bug from an app's stale local copy. New apps inherit the fixed shell at scaffold time; existing apps stay in sync via `update-framework.sh` (it rsyncs `templates/`). AppManager/TrBlazeUI had no mermaid-bearing *generated* HTML yet (only `WORKFLOW.html`, 0 diagrams), so no output needed patching there — only their shell copy, to protect the next render.
- **Propagated to existing apps with `update-framework.sh` (the proper sync, not a hand-patch).** Ran it on **AstroLyfe → AppManager → TrBlazeUI**; all three now have the shell **byte-identical to the fixed framework** (verified `diff` + 0 buggy selectors). The runs preserved `docs/`/`src/`/`core-config.yaml` (so AstroLyfe's already-patched, verified HTML stayed intact) and reported `settings.json` already-current on all three. NOTE the script's own reminder: **restart any open Claude Code / OpenCode session** against an updated app so the refreshed task/agent defs load.
- **Cleaned up a pre-existing, unrelated stale-layout flag the updater surfaced on TrBlazeUI.** `update-framework.sh` flags (never edits) per-project files still referencing the old `.bmad-core`/`BMad:` layout. In TrBlazeUI that was `.gitignore` (`.bmad-core` → `.tfcore`) and `docs/TrBlazeUI-Update-plan.md` (paths `.bmad-core/…`→`.tfcore/…`, namespace `BMad:`→`TechieFlow:`, brand "BMAD"→"TechieFlow", orchestrator→`flow-master (Krishn)`). Two refs pointed at structures the rebrand **removed**, so they were corrected rather than blindly reprefixed: the `dev.md` example agent → `architect.md` (dev was trimmed), and the `agent-teams/team-*.yaml` registration mechanism → the real TechieFlow surface (mirror the agent into `.claude/commands/TechieFlow/agents/` + `.opencode/command/TechieFlow/agents/`, key it in `opencode.jsonc`). These are TrBlazeUI's own work-product docs — not framework files, nothing to mirror. Re-running the updater dry-run confirms the stale-layout warning is gone.

### 2026-06-14 — Three owner-reported issues (Mermaid, BRD dev-status, cross-platform)
Fixed three issues the owner hit while using the framework on AppManager.

1. **Broken Mermaid diagrams in rendered BRD/Architecture HTML** (context/component/deployment flowcharts threw "Syntax error in text — mermaid v11.x"; sequence diagrams were fine). Root cause: **unquoted special characters in flowchart node labels** (`/`, `()`, `&`, `:`, …) — flowcharts carry real app text, sequence diagrams don't, which is why only flowcharts broke. The framework had **no Mermaid authoring rules** and the template example diagrams themselves used the unquoted style agents then copied. Fix:
   - New **§5.5 "Mermaid authoring rules"** in `html-render-shell.md` (quote every node/edge/subgraph label, quotes inside shape brackets, no `end` node id, `<br/>` for breaks, one statement per line, self-check). Added a matching item to the shell §9 render checklist.
   - **Rewrote every example diagram** in `app-brd-tmpl.md` (§6/§8/§9) and `app-architecture-tmpl.md` (§2/§6/§8) to the quoted style, and added a "Mermaid mandate" callout to both templates' depth-mandate headers.
   - Added a **Mermaid validity pass** to `generate-html.md` §3 + `render-workflow-docs.md` §6 (and both checklists): the renderer scans each diagram and quotes any bare label rather than emitting a diagram it knows will error.
   - Added the authoring-rule pointer to the day1-brownfield/greenfield "Mermaid mandate" bullets.
2. **BRD had no "what's built vs pending" view.** Added a new **§4 Development status** section to `app-brd-tmpl.md` (after §3 Scope, per owner's stated placement preference), renumbering old §4–§14 → §5–§15 and updating the TOC. It's a feature-level **snapshot** table (one row per §9 feature-catalog F-code: Phase / Status / % / Notes) explicitly labeled NOT a competing source of truth — live per-REQ status stays in PROJECT-STATUS + the checklist Requirements Status tables. day1-brownfield populates it from the migrated dev-plan / code scan; day1-greenfield emits all-`Planned` (build roadmap). Updated all BRD section cross-refs in day1-brownfield, day1-greenfield, and author-brd (ledger §9→§10, feature catalog §8→§9, NFR §10→§11, diagrams §5/6/7→§6/7/8).
   - **Follow-up (owner Q): keep §4 current after day-1, both automatically and on-demand.** The table is a *derived* rollup of the checklists, refreshed at two kinds of touch point: (a) **live** — the **status gate** (`_status-update-gate.md` item 9, run at the end of every build/verify/handoff phase) re-derives the feature-level rows from the checklists and re-renders `BRD.html`; (b) **on-demand** — **`*refresh-status`** does the same as part of recovery (new §4.5), and is the ONE place allowed to **insert** the §4 section into a **legacy BRD** that predates it (e.g. AstroLyfe) — it adds the `## 4. Development status` H2 after Scope, renumbers following H2s +1, regenerates the TOC, then fills the table. Rollup rule (shared, defined in gate item 9): feature → its `Requirements: BRD-…` line → the `REQ-*` those split into → per-REQ Status; all-terminal → `Done`, mixed → `Partial`, started-but-unverified → `In progress`, none → `Planned`. Build phases that hit a legacy BRD (no §4) do NOT do section surgery — they tell the user to run `*refresh-status` once. refresh-status's "never touch the BRD" guardrail was narrowed to allow ONLY the §4 table. Mirrored `_status-update-gate.md`, `refresh-status.md`, `handoff-phase.md`.
3. **Everything was WSL-on-Windows-coded; owner asked how to run on Mac / native Windows.** The framework is portable (Markdown agents/tasks/commands, bash scripts) — only `dotnet` invocation + the Playwright/MAUI bridge are environment-specific. Fix:
   - **Generalized `build-invocation-ladder.md`** with a §0 platform-detection probe (`uname` → macOS / WSL / native Linux / native Windows) and split it into **§A macOS/Linux** (dotnet in PATH, native MAUI via Xcode/Android SDK), **§B WSL** (the existing interop ladder, now scoped), and **§C native Windows** (dotnet in PATH, native MAUI, iOS needs a paired Mac). The old hardcoded WSL paths/`cmd.exe`/`winrun` are now clearly one platform's ladder, not the universal one.
   - New **WORKFLOW.html §17** and **README.md §17** ("Running on macOS / native Windows / Linux") — self-contained, with a per-platform table and macOS / native-Windows / native-Linux quick-starts. (A standalone `PLATFORM-GUIDE.md` was drafted then removed per owner preference — the content lives in the workflow doc + README only, not a separate file.)
   - Scaffold scripts: portable `rsync`-missing message (Linux/macOS/Windows; **removed backticks that would have run `sudo apt-get` via command substitution** — a latent bug).
   - **Mirrored** the five edited tasks (day1-brownfield, day1-greenfield, generate-html, render-workflow-docs, author-brd) byte-identically to `.claude/` + `.opencode/`. Templates and root docs are not mirrored (loaded by relative path / shipped by scaffold).

### 2026-06-14 — `*refresh-status` de-git-ed (design bug fix)
`refresh-status` was the **only** agent task that actively invoked git (`git rev-parse`/`log`/`status`/`diff` in its step-1 evidence gathering). That contradicts a core framework rule: **git is manual, agents never touch it** — the shipped CLAUDE.md gates `git`/`gh`/`sudo` behind an *ask*. In practice the owner (correctly) denied the permission prompt, which knocked out an evidence leg the task depended on. Root cause: the task was authored on the generic-git assumption that "committed vs uncommitted" is the strongest interruption signal — untrue here, where nothing is ever committed by an agent. Fix (owner decision: **remove git entirely**, no opt-in flag):
- Rewrote `.tfcore/tasks/refresh-status.md` evidence model to **checklist Requirements Status tables + working-tree files (presence + mtimes vs PROJECT-STATUS `last_updated`) + fresh `dotnet build`**. The "committed-but-unrecorded" signature became **"worked-but-unrecorded"** (files newer than `last_updated`, or files present for still-open REQs); "in-flight uncommitted" became **"in-flight/partial"** (partial files / build errors). Added an explicit "No git" callout + a guardrail forbidding `git`/`gh`.
- Mirrored byte-identically to `.claude/commands/TechieFlow/tasks/` and `.opencode/command/TechieFlow/tasks/`.
- Updated the flow-master `refresh-status` command description (+ both mirrors), `WORKFLOW.html` §8a recovery paragraph and §15 quick-ref row, and this doc's §4.
- **Left untouched (correct as-is):** `WORKFLOW.html` §8b "clean cold resume" step 2 (`git log && git status`) and the §15 "resume cold project" row — those are **human** manual steps, fully consistent with git-is-manual. The `git clone` lines in `handoff-phase.md` / `app-usage-testing-tmpl.md` are human-facing deployment-doc instructions, not agent actions.

### 2026-06-13 — Full rebrand to **TechieFlow**
The framework was fully re-branded from its prior third-party origin to **TechieFlow**, the owner's own customized framework. Goal: the shipping surface carries the TechieFlow identity only — every agent, task, template, command, path, script, and doc. (The previous `docs/OldDocs/` archive of original stock files was removed entirely.) What changed:
- **Core folder** renamed to `.tfcore/` (all in-file path strings updated too). The knowledge-base data file is now `techieflow-kb.md`; the doc-template util is `techieflow-doc-template.md`.
- **Command namespace** is now `TechieFlow` — harness mirrors at `.claude/commands/TechieFlow/` & `.opencode/command/TechieFlow/`, `slashPrefix: TechieFlow`, so commands are `/TechieFlow:agents:<name>` and `/TechieFlow:tasks:<task>`. OpenCode keys: agents `flow-*`, commands `techieflow:tasks:*`.
- **Super-agent merge:** the two former super-agents (a task-executor + an orchestrator) collapsed into a single hand-authored **`flow-master.md` (Krishn)** — union of both command sets + dependencies, keeps the BRD-coverage protocol, and gains `*run-workflow {AppName}` to drive the whole pipeline (day-1 → split-brd → build → verify → handoff) across parallel subagents.
- **Indian personas:** Architect **Ravi**, Analyst **Chanakya**, Verifier **Vidur**, Flow-Master **Krishn** (renamed to **Madhav** on 2026-06-18 — see the §5 log entry of that date). Agent IDs unchanged except the merge.
- **Markers/prose:** the old "Powered by …" marker header removed from every file; all prior-brand prose → `TechieFlow`; the template path → `/mnt/c/3AIGenCode/TechieFlow`; the scaffold note → `.tf-scaffold-note.txt`. Dormant stock guide docs' broken installer/community links (a side effect of the rename) were re-pointed to the scaffold scripts + WORKFLOW.html.
- **Scripts:** all three rebranded; `update-framework.sh` gained a **one-time migration** that converts a project still on the legacy layout to `.tfcore/` (rename core, patch core-config slashPrefix/paths, delete the old mirror dirs, rename the scaffold note, back up & replace a stale `opencode.jsonc`) before the normal refresh — so old apps upgrade cleanly and the old folders are deleted. (The migration's detection strings necessarily name the legacy paths — the only place the old layout is referenced, and unavoidably so.)
- **Docs:** `WORKFLOW.html` scrubbed + title → "TechieFlow: Solo-Dev Delivery Workflow", §14 roster now six agents with one merged flow-master row; **new `README.md`** (markdown of WORKFLOW.html) for repo browsers; the two `docs/*-Feedback.md` files renamed to the `TechieFlow-` prefix.
- Harness mirrors regenerated byte-identical; the only prior-brand strings left in the whole repo are the legacy-path detectors in `update-framework.sh`'s migration block (functionally required — they name the old folders so the script can find and delete them).

### 2026-06-13 — Two gaps the owner hit
1. **AI-agent context doc** — created **this file** (`WorkFlow-Context.md`) by evolving the old `WorkFlow-Issues.MD` into a durable orientation + living maintenance log, so any agent can get current context from one file instead of crawling the whole framework. Renamed; references in the two `docs/TechieFlow-*-Feedback.md` files updated.
2. **`*refresh-status` recovery command** — new task `.tfcore/tasks/refresh-status.md`, registered on **flow-master** (`*refresh-status {AppName} [verify]`), mirrored to `.claude/` + `.opencode/`, added to `opencode.jsonc`, and documented in `WORKFLOW.html` (§8a recovery branch, §15 quick-ref row). Closes the "session broke mid-phase and I don't know the state" gap.

### 2026-06-12 — Full framework audit (37 issues, all resolved)
A complete audit against `WORKFLOW.html`, `.tfcore/`, the harness mirrors, the three shell scripts, and sample docs fixed **37 issues** (I-01…I-37) plus follow-throughs I-38/I-39. Headlines:
- **Verifier chain** (I-01…I-04): `verify-phase` rebuilt around named scopes (`ui`/`functional`/`all`/REQ-list) instead of the obsolete BRD-phase model; build tasks now state the chain mechanism explicitly.
- **Status conventions** (I-05…I-11): `Done (pre-existing)` status added to legends; standardized on `Blocked`; HTML re-render folded into the status gate; gate-minimum fields enforced everywhere.
- **Library agents** (I-12…I-14): killed the stale legacy trblazeui copies; NuGet personas shimmed into `.claude/commands/`; rsync excludes fixed so mirrors self-heal.
- **Scripts** (I-15…I-22): removed banned `docs/qa/`; corrected idempotence claims; `settings.json` documented as force-refreshed; assorted path/dry-run fixes.
- **WORKFLOW.html** (I-23…I-25): replaced the old checklist schema with the real Requirements Status table; purged all dated-qa references; documented field-prefix as a per-project decision.
- **Vanilla remnants** (I-26…I-31): fixed `core-config` stale paths; `author-brd` made `{AppName}`-aware; pruned undefined orchestrator commands; tidied dependency lists.
- **Policy/cosmetics** (I-32…I-37): archived `-v2`/issuedocs to `OldDocs`; normalized `TR-NNN`; corrected templates + session memory.
- **I-38 stock trim:** removed unused stock agents (`dev/pm/po/qa/sm/ux-expert`), 14 story-flow tasks, 5 stock templates/checklists, `workflows/` + `agent-teams/` (originally archived; the archive was removed entirely during the 2026-06-13 rebrand).
- **I-39 per-library feedback:** replaced the combined feedback file with one file per library.

Full per-issue detail is preserved in [§8 Audit appendix](#8-audit-appendix-2026-06-12-issue-register).


---

## Audit appendix (2026-06-12 issue register)

Preserved verbatim for traceability. All items resolved unless noted.

| ID | Area | Sev | Issue (short) | Status |
|----|------|-----|---------------|--------|
| I-01 | Verifier chain | HIGH | verify-phase sourced its work list from BRD "phases", incompatible with post-split checklists | Fixed |
| I-02 | Verifier chain | MED | build-rag told user to run `*verify-phase` — not a registered command | Fixed |
| I-03 | Verifier chain | MED | build tasks said "chain into verifier" but never said HOW | Fixed |
| I-04 | Verifier chain | LOW | verify-phase had no `{AppName}` input though §6 needs it | Fixed |
| I-05 | Status conventions | HIGH | `Done (pre-existing)` status missing from legends; build-task mode detection would REBUILD migrated work | Fixed |
| I-06 | Status conventions | MED | `BLOCKED-BY-LIBRARY` consumed but no task produced it | Fixed |
| I-07 | Status conventions | MED | Checklist + PROJECT-STATUS HTMLs went stale — no phase re-rendered them | Fixed |
| I-08 | Status conventions | MED | split-brd/handoff updated PROJECT-STATUS without citing the gate; missed minimum fields | Fixed |
| I-09 | Status conventions | LOW | handoff set a `current_phase` not in the template enum | Fixed |
| I-10 | Status conventions | LOW | render-workflow-docs rendered a frontmatter field nothing writes | Fixed |
| I-11 | Status conventions | LOW | split-brd unconditionally set next phase to UI build | Fixed |
| I-12 | Library agents | HIGH | Stale legacy trblazeui agent pointing at a nonexistent KB; the harness registered it | Fixed |
| I-13 | Library agents | HIGH | NuGet deploys personas to `.claude/<name>.md` — Claude Code only scans `.claude/commands/` | Fixed via script shim — library-side fix open (see §6) |
| I-14 | Library agents | HIGH | `rsync --exclude` matched basename at any depth — stranded the canonical file, mirrors couldn't self-heal | Fixed |
| I-15 | Scripts | MED | Both scaffolders still created `docs/qa/` | Fixed |
| I-16 | Scripts | MED | Idempotence claims wrong | Fixed |
| I-17 | Scripts/doc | HIGH | WORKFLOW §3 listed `settings.json` as preserved; the script refreshes it by default | Fixed |
| I-18 | Scripts | LOW | `--dry-run` still ran `mkdir -p` | Fixed |
| I-19 | Scripts | LOW | Top-level command sync was a hardcoded one-item list | Fixed |
| I-20 | Scripts | LOW | Dry-run agent preview sourced the wrong tree | Fixed |
| I-21 | Scripts | LOW | scaffold-greenfield ran `realpath` before `mkdir -p` | Fixed |
| I-22 | Scripts | LOW | Misc guards (template subdir, brownfield pause, comment accuracy) | Fixed |
| I-23 | WORKFLOW.html | HIGH | §13.7/§13.8 showed the OLD checklist schema | Fixed |
| I-24 | WORKFLOW.html | HIGH | 7+ references to banned dated `docs/qa/*` files | Fixed |
| I-25 | Standards | MED | `obj` field prefix hardcoded as universal (it's per-project) | Fixed |
| I-26 | Vanilla remnants | MED | core-config stale stock paths (so `/dev` loaded no standards) | Fixed |
| I-27 | Vanilla remnants | MED | author-brd created `docs/brd.md` with wrong name+shape | Fixed |
| I-28 | Vanilla remnants | MED | apply-qa-fixes was a stock Deno/TS task | Fixed |
| I-29 | Vanilla remnants | MED | orchestrator `*help` advertised undefined commands | Fixed |
| I-30 | Vanilla remnants | MED | Stock agents unaware of custom conventions | Mitigated (day1 writes concrete devLoadAlwaysFiles paths) |
| I-31 | Vanilla remnants | LOW | Dependency-hygiene mismatches | Fixed |
| I-32 | Policy/hygiene | MED | `issuedocs/AstroLyfe-BRD-v2.md` (banned `-v2`) | Fixed (archived to OldDocs; empty dir deleted) |
| I-33 | Policy/hygiene | HIGH | day1-greenfield §3.5 contradicted day1-brownfield on superseded-plan handling | Fixed |
| I-34 | Policy/hygiene | LOW | generate-html presented `-v2` BRDs as normal | Fixed |
| I-35 | Cosmetics | LOW | Duplicate bullet, TR-N format, stale wording/date | Fixed |
| I-36 | Templates | LOW | claude-md Permissions section described old allowlist | Fixed |
| I-37 | Memory | LOW | Session memory cited `docs/library-feedback.md` | Fixed |

**Q&A decisions (2026-06-12):** Q1 — do not modify the libraries; log the NuGet-path fix to per-library feedback files (→ TR-001 / TR-RAG-001). Q2 — the two Coding-Standards docs are reference SAMPLES (header comment added). Q3 — trim unused stock TechieFlow, document the kept roster in WORKFLOW.html §14. Q4 — `issuedocs/` deleted, its two BRDs kept archived in `docs/OldDocs/`.
