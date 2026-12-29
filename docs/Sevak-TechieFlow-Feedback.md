# TechieFlow feedback — found while building Sevak

| | |
|---|---|
| App | Sevak |
| Upstream | TechieFlow |
| Updated | 2026-12-29 (TF-066 fixed upstream; TF-063, opened again by Sevak, answered) · 2026-12-05 (TF-062 answered as fixed upstream on 2026-11-30; TF-063 fixed upstream; in this project's `.tfcore/` from the framework update of the same day) · 2026-11-28 (TF-046 and TF-061 fixed upstream, in this project's `.tfcore/` from the framework update of 2026-11-29) · 2026-11-27 (handoff: entries sorted by severity; TF-020 merged into TF-024; missing fields filled on TF-017 to TF-020, TF-033 to TF-038 and TF-044) · 2026-11-22 (triage-and-fix: TF-046 filed) · 2026-11-12, evening (TF-031 and TF-032 fixed upstream, in `.tfcore/`; no entry is open) · 2026-11-12 (TF-026 to TF-030 fixed upstream, in `.tfcore/`; no entry is open) · 2026-11-11, evening (triage-and-fix: TF-025 re-checked and closed; TF-027 to TF-030 filed) · 2026-11-11, second run (TF-026 filed) · 2026-11-11 (triage-and-fix: TF-018 to TF-020, TF-023 and TF-024 re-checked and closed; TF-025 filed) · 2026-11-10, second run (TF-017, TF-018, TF-019 and TF-022 fixed upstream, in `.tfcore/`; no entry is open) · 2026-11-10 (TF-020, TF-021, TF-023 and TF-024 fixed upstream, in `.tfcore/` from the framework update of the same day) · 2026-11-09 evening (TF-021 to TF-023 added in the phase 4 build: scope `all` runs every phase's specs on one boot; the boot script's head count) · 2026-11-09 (TF-018 to TF-020 added in phase 4 fix cycle 1; TF-018 blocks) · 2026-11-05 (TF-015 and TF-016 fixed upstream, ship in TechieFlow v1.3.0) |

## Summary

51 entries: 0 blocking now, 0 open, 21 fixed upstream and not yet re-checked, 30 closed.

Nothing is blocked. TF-040 to TF-044 were re-checked on the Sevak app from a separate copy on 16 to 17 Nov and closed. Entries are sorted by severity; TF-020 is merged into TF-024 (the same expected and actual) and sits under it.

## Entries

### TF-066 — An entry whose fix turns out to be missing cannot be opened again: the feedback reader keeps counting it as fixed (minor, found 2026-12-29 in Sevak verify)

- **Status:** fixed upstream 2026-12-29 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Blocks:** no — the entry's own text (TF-063) says it is open again, and this run went on.
- **Severity:** minor
- **Repro:** TF-063's reply says the sweep keeps a folder holding `.tf-keep`. Re-checked here on 29 Dec 2026, the fix is not in this project's `.tfcore/`, so the entry's Status line was changed to "open again 2026-12-29" with the evidence. `bash .tfcore/utils/tf-feedback.sh Sevak` still lists `TF-063 fixed 2026-12-05`, and adds a note asking for the Status line to be changed back to what the reply says. `tf-status-facts.sh` copies that count into the project status.
- **Expected:** a project can mark an answered entry open again after a re-check, for example with `tf-feedback.sh <App> --reopen <ID> "<what you ran and what it showed>"`, and the counts follow it.
- **Actual:** the reader takes the words `fixed upstream` anywhere in the entry's text, the reply included, as the state, and has only `--close`.
- **Encountered in:** Sevak `*verify all --phase all`, 29 Dec 2026.
- **Workaround:** the reopened state is written in the entry's Status line and in the project status's Known blockers; the counts stay wrong until the reader can reopen.
- **Suggested fix:** add `--reopen <ID> "<evidence>"` beside `--close`, writing a dated reopen line that the reader ranks above the reply's words. Also ship the TF-063 sweep change (`.tf-keep`, `artifactKeep:`) in the next framework update this project takes.
- **Reply (TechieFlow team, 2026-12-29):** Fixed upstream; not checked on your app. `tf-feedback.sh Sevak --reopen <ID> "<what you ran and what it showed>"` stands beside `--close`, and a Status line "open again" with its date counts the same. The counts, `--waiting` and the project status follow. The last event decides: a later reply that begins "Fixed upstream", or one of the same day headed "to the reopening", makes the entry wait for a new re-check. An entry opened again is listed in the framework's repository until it is answered. Case `sv_066`.

### TF-063 — The session-start sweep deletes the tests' cached model files under tests/.artifacts/models (major, found 2026-11-30 in Sevak triage-and-fix)

- **Status:** fixed upstream 2026-12-05; Sevak found it missing on 2026-12-29; answered the same day; not yet re-checked again.
- **Blocks:** no — the model was copied back and the run went on.
- **Severity:** major
- **Re-check (Sevak verify, 2026-12-29):** the sweep emptied the model folder again; a `.tf-keep` in it changed nothing. The hooks that run used were dated 16 November 2026, version 4.44.3.
- **Reply (TechieFlow team, 2026-12-29, to the reopening):** Fixed upstream since 2026-12-05, in `.tfcore/hooks/tf_sweep.py`, which `sweep-artifacts.sh` starts. The copy your run used was older than that and needs the framework update on that machine. After it, `tests/.artifacts/models` is kept in every project with no marker file: look for `tf_sweep.py` in `.tfcore/hooks/`, then repeat your dry run. Your `.tf-keep` does no harm. Case `sv_063`.

### TF-065 — The database check asks for a setting to move, and a run may add the new key but not clear the old one (minor, found 2026-12-15 in Sevak build-phase)

- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Blocks:** no — the four rows were checked in the running Mac app on a throw-away SQLite folder; only the formal verify waits for the owner.
- **Severity:** minor
- **Repro:** keep the test server's connection under the project's own key. `tf-db-reach.py` check 3 fails on that key and passes on `Verify:Db:Server`. `set-local Verify:Db:Server "{{TestPostgres:AdminConnectionString}}"` through `tf-secret.sh` runs; `set-local TestPostgres:AdminConnectionString ""` is then refused as the owner's setting.
- **Expected:** one rule for both halves: the run may do the whole move, or the first command is refused too and check 3 prints the line for the owner to type.
- **Actual:** the value is under both keys, and check 3 goes on failing until the owner empties the old one.
- **Encountered in:** Sevak `*build-phase --phase 4`, 15 Dec 2026.
- **Workaround:** the owner types the one line named in the project status.
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream, corrected 2026-12-26; not checked on your app. The guard refuses writing `Verify:Db:Server`, `move`, and values containing `password=` or `pwd=` in a connection string, credentials in an address or `{{…}}` under any key. Other secret forms are not covered. A broken, missing or unclear check now refuses the command. Your report says the new key could be set but the old one could not be cleared. The owner command `! python3 .tfcore/utils/tf-testsettings.py move TestPostgres:AdminConnectionString Verify:Db:Server` sets the new key and an empty override for the old one in `testsettings.Local.json`. A value in the shared file remains there and must be removed separately. The first fix had an invalid pattern; `sv_065` tested the key before that pattern. Its old failure used a guard with the new checks removed by hand. `guard_26a` to `guard_26k` now test the hook and patterns. MISS-TechieFlow-20261225-09.

### TF-064 — The settings view `tf-testsettings.py show` prints `Verify:Db:Server` with its password (major, found 2026-12-15 in Sevak build-phase)

- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Blocks:** no — the run went on and did not use `show` again; the owner is asked to change the test server's password.
- **Severity:** major
- **Repro:** with a connection string in `Verify:Db:Server` (the key `tf-db-reach.py` asks for), run `python3 .tfcore/utils/tf-testsettings.py show`.
- **Expected:** the value is masked as `***`, as `TestPostgres:AdminConnectionString` is. The run guard's own message names `show` as the safe view ("values masked").
- **Actual:** the whole connection string is printed, password included. `_mask` looks only at the key's name for pass, pwd, secret, token, key, conn or credential; `Server` matches none of them, and the value is never looked at.
- **Suggested fix:** also mask any value that holds `password=` or `pwd=`, or an address with a user and password in it, whatever its key is called.
- **Encountered in:** Sevak `*build-phase --phase 4`, 15 Dec 2026, while the test server's setting was moved to the framework's key.
- **Workaround:** do not run `show` while `Verify:Db:Server` is set.
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream 2026-12-25; not checked on your app. `sv_064` shows that `tf-testsettings.py show` masks `Password=` and `Pwd=` in connection strings and `user:password@` in addresses, including lists. The earlier failure was recorded on a copy made partway through the work. MISS-TechieFlow-20261225-08.

### TF-001 — Raising a project's size overwrites AGENTS.md and CLAUDE.md with blank templates

> ✅ **Closed 2026-10-02** — re-checked here: Ran tf-day1-files.sh Sevak --size L --kind app with backups: output named only appSize L, appKind app and left Sevak-Phases.md as is; core-config.yaml, AGENTS.md and CLAUDE.md byte-identical to the copies; nothing new in docs/OldDocs.

- **Severity:** major
- **Blocks:** no — the two files were copied back from `docs/OldDocs/` and the document list in `core-config.yaml` was restored from a copy; the amendment carried on.
- **Repro:** run the step `*amend-docs` names for growing past Medium:
  ```text
  bash .tfcore/utils/tf-day1-files.sh Sevak --size L --kind app
  -> archived AGENTS.md -> docs/OldDocs/AGENTS.md ; wrote AGENTS.md
  -> archived CLAUDE.md -> docs/OldDocs/CLAUDE.md ; wrote CLAUDE.md
  ```
- **Expected:** only `appSize` in `core-config.yaml` changes, and `docs/Sevak-Phases.md` is created.
- **Actual:** AGENTS.md and CLAUDE.md were replaced by the generic templates (".NET 9, Blazor Server", an `obj` field prefix, no hard rule 5 on stored identifiers). `customTechnicalDocuments` was rewritten to name a coding standards file that does not exist, and the UI design, usage guide and checklist were dropped from it.
- **Encountered in:** `*amend-docs Sevak` of 2026-10-02, step 4 (raising the size to Large).
- **Workaround:** restored by hand from `docs/OldDocs/` and a copy of `core-config.yaml` taken before the run; `appSize: L` and `appPhase: 2` added by hand.
- **Suggested fix:** make `--size` change only the size and the phases file; write AGENTS.md, CLAUDE.md and the document list only when `--prefix` (day-1 stage 2) is given.

### TF-002 — The database guard misses a Python script that changes the app database

> ✅ **Closed 2026-10-07** — re-checked here: 2026-10-07: ran python3 -c with sqlite3 connect + CREATE/DELETE against a database named techiedesk.db; guard-db.sh refused it before it ran (inline code with a database library and a write).

- **Severity:** major
- **Blocks:** no — the removed settings come back when the owner re-runs `/welcome`; the build carried on.
- **Repro:** during `*build-phase`, a sub-agent seeded and cleaned rows with `python3` and its `sqlite3` module against the app database in the TechieDesk data folder; `guard-db.sh` did not stop it.
- **Expected:** every direct change to the app database outside a migration is refused, whatever tool makes it.
- **Actual:** the guard matched only the commands it knows; the script removed four owner settings (`UserName`, `Language`, `DayStart`, `EveningTime`).
- **Encountered in:** `*build-phase Sevak` of 2026-10-05, cluster A (Today) smoke.
- **Workaround:** none; the owner re-enters the settings through `/welcome`.
- **Suggested fix:** refuse any command that names the app database file or data folder together with a scripting tool (python, node), and give smoke runs a throw-away data folder by default. Note the guard also refused this feedback entry's own wording, so match commands, not prose.

### TF-003 — Two booted Windows heads share one debugging port, so a smoke can drive the wrong app

> ✅ **Closed 2026-10-07** — re-checked here: 2026-10-07 verify: boot-safe.sh verify5 (--port 9223, DevTools 9222, Sevak.exe pid 16364) then boot-safe.sh verify5b --port 9261 while the first was up; boot printed '1 other Windows head(s) up — this one gets DevTools port 29261 and its own WebView2 data folder'. /json on 9223 listed one page (DB5B21FE…, /settings/backup) and on 9261 one page (77508D79…, /setup), different browser ids. stop --port 9261 stopped only its pids; 9223 kept answering with its page and Sevak.exe 16364 stayed up; then stop --port 9223 left no Sevak.exe and no port.

- **Severity:** major
- **Blocks:** no — the smoke script was pinned to its own page by target id and re-run; the build carried on.
- **Repro:** boot two Windows heads with `tf-verify-boot.sh start --head windows --port 9223` and `--port 9261`; list `http://<host>:9223/json` — pages from both apps appear, because the embedded browser's debugging port is fixed and the `--port` value is only a relay.
- **Expected:** each boot exposes only its own app, or the boot refuses a second head while one is up.
- **Actual:** a parallel agent's script drove the other agent's window (it may have opened a native dialog there); earlier, boots also stopped each other's apps with `taskkill`.
- **Encountered in:** `*build-phase Sevak` of 2026-10-05 (repair pass and cluster smokes).
- **Workaround:** one booted head at a time; drivers pin the page by its target id.
- **Suggested fix:** give each boot its own WebView2 debugging port (pass it to the head) and its own process filter for `stop`; or take the repository lock for the whole boot-to-stop span so a second head waits.

### TF-004 — The verdict counts a unit test as on-app acceptance for a row whose app test was skipped

> ✅ **Closed 2026-10-07** — re-checked here: 2026-10-07 verify: tf-verify-tests.sh --base <cdp> --spec tests/verify/p3/sevak-p3.spec.ts WITHOUT --no-unit (unit tests ran, 1878 passed). tests.json source browser+unit: REQ-FN-055, FN-056, UI-068, RAG-056, RAG-057, RAG-058, RAG-059 (and FN-057) are NOT-TESTED with the skip reason plus 'a unit test does not measure on-app acceptance', although each has passing unit tests carrying its id (e.g. REQ-UI-068 4 passed, REQ-RAG-059 8 passed). tf-verify-verdict wrote NOT-TESTED / not Verified for each.

- **Severity:** major
- **Blocks:** no — the verifier graded from the app-only results file and kept the merged one for comparison; the run carried on.
- **Repro:** a row's browser test calls `test.skip()` (its acceptance cannot be observed on this host) while a unit test carries the same id; merge both result files and run `tf-verify-verdict.sh --apply`.
- **Expected:** a row whose on-app test was skipped is "not measured" on acceptance, whatever unit tests say.
- **Actual:** the merge has no notion of "skipped on the app", so 8 Sevak rows (REQ-FN-055, FN-056, UI-065, UI-068, RAG-056, RAG-057, RAG-058, RAG-059) would have scored acceptance PASS on unit tests alone and could reach Verified once render and parity pass.
- **Encountered in:** `*build-phase Sevak` re-verify of 2026-10-05.
- **Workaround:** grade from the app-only `tests.json`; keep `tests-with-unit.json` aside.
- **Suggested fix:** in the merge, a skipped on-app result for a UI or FN row wins over any unit result and is reported as not measured, naming the skip reason.

### TF-005 — `*verify all` grades only the appPhase checklist, so earlier phases are never graded

- **Severity:** major
- **Blocks:** no — phase 3's verify finished; the 86 built rows of phases 1 and 2 stayed ungraded.
- **Repro:** with `appPhase: 3`, run `*verify all Sevak`, as the status advised for the phase 1 and 2 rows.
  ```text
  bash .tfcore/utils/tf-verify-list.sh Sevak all
  -> # tf-verify-list — Sevak — docs/Sevak-P3-Checklist.md — phase 3 — scope all
  ```
- **Expected:** a way to grade phase 1 and phase 2, and a suggested command that says which phase it grades.
- **Actual:** `verify-phase.md` reads the checklist `appPhase` names and never passes `--phase` to `tf-verify-list.sh`, so only `Sevak-P3-Checklist.md` was graded. Phases 1 and 2 hold 50 Needs re-verify and 36 built-not-verified rows.
- **Encountered in:** `*verify all Sevak` of 2026-10-10 and 2026-10-11.
- **Workaround:** none through the command.
- **Suggested fix:** let `*verify` take `--phase N` and `--phase all`; make the verdict, the ledger and the telemetry follow the phase graded; name the phase in the status's next command.

### TF-013 — A Mac Catalyst boot cannot pass the verification settings to the app, so it would open the owner's real data

- **Blocks:** yes for the Mac head — a boot would run on `~/Library/Application Support/TechieDesk` and, outside verification mode, install the `com.techiedesk.scheduler` launchd agent. Not blocking for the Windows head.
- **Severity:** major
- **Repro:** Sevak, 2026-10-25, `*verify all Sevak --phase all --head maccatalyst`. Read, not run: `tf-verify-boot.sh` starts the app with `open -n`, and `tf-appium.mjs` `openSession()` opens the mac2 session with `appium:appPath` and `appium:skipAppKill` only. Neither carries an environment variable, so `SEVAK_VERIFICATION_MODE` and `AppDb__DataDirectory` cannot reach the app.
- **Expected:** a Mac head can start on a throw-away data folder, as the Windows head can.
- **Actual:** the boot controls no environment for the app.
- **Encountered in:** Sevak `*verify`, 2026-10-25.
- **Workaround:** `tests/verify/boot-safe-mac.sh`. It writes `appsettings.Production.json` into the built bundle with `AppDb:DataDirectory` and `Sevak:VerificationMode`, and refuses to go on unless the app's log names the fresh folder. First run 2026-10-25 (`boot-safe-mac.sh verify-all`): the build passed, the app's log named `tests/.artifacts/smoke-data/20261025T101257Z-verify-all/data`, and the real database and launchd agent were unchanged. AppManager and IMAP settings still cannot reach the app this way.
- **Suggested fix:** let `tf-verify-boot.sh start --head maccatalyst` take `--env NAME=VALUE` (repeatable). Pass each pair to `open` as `--env NAME=VALUE`, and to `openSession()` as `appium:environment` (a mac2 session relaunches the app, so both need it). Also let a project name a pre-launch hook script in `core-config.yaml` that the boot runs after the build and before the first launch.

### TF-014 — On a Mac Blazor Hybrid head no screen past the first can be reached, and the verdict grades that as a render failure

- **Status:** fixed upstream 2026-10-29, ships in TechieFlow v1.2.2; not yet re-checked here.
- **Blocks:** no — the run went on; the rows were written "not driven" instead. Every UI row on the Mac head stays unproven until this is fixed.
- **Severity:** major
- **Repro:** Sevak, 2026-10-25, `*verify all Sevak --phase all --head maccatalyst`. The app booted on the First-run wizard. `tf-verify-screens.sh --appium` printed `render UNREACHABLE` for all 17 fixed-route screens, `/setup` included, though it was on screen. In the mac2 page source the web view's buttons carry no `label`, `title` or `value`, so "Set up later" cannot be found. The dry-run verdict then gave 17 Verified phase 1 rows `RENDER-FAIL` (REQ-UI-022, REQ-FN-036 …).
- **Expected:** a screen the tool could not reach is "not measured" (verify-phase.md: "a check that could not run is absent from the record"), and the screen already in the window is graded as reached.
- **Actual:** `tf-verify-verdict.py` (render check, `scr.get("render") == "UNREACHABLE"`) adds a failing render check, so a tool limit becomes a product defect.
- **Encountered in:** Sevak `*verify`, 2026-10-25.
- **Workaround:** the screens results were moved to `tests/.artifacts/verify/mac-unreachable/screens-p{1,2,3}.json` before each `--apply`, so the rows were graded on build and acceptance only.
- **Suggested fix:** grade UNREACHABLE as not measured when the boot is `mode=appium webview=yes`, and compare the first screen with the window before calling it unreachable. To drive the pages themselves, attach through the WKWebView's inspector (`isInspectable`, Safari remote automation) or have the app expose an in-process test bridge in verification mode.
- **Reply (TechieFlow team, 2026-10-29):** Fixed with one change, shared with Sevak TF-014. **Sign-in step:** with `--user` and `--password`, the Mac head now looks for the user and password fields inside the app's own window, types into them the way a Blazor Hybrid form takes text (`s.type`, Lekhak TF-026), and clicks "Sign in" or "Log in". Nothing is typed by screen position. **Where it cannot:** a web view that shows Appium one empty element, or controls with no label, has no field to find. The head then prints `LOGIN not driven — the Mac head cannot sign in: Appium sees the web view as one empty element …`, writes that to `screens.json` (`login`), and marks every screen it could not reach `NOT-MEASURED`, never `UNREACHABLE`. The verdict grades those rows as not driven: the status is kept, the Remark says `not measured — … (grade it on the web or Windows head)`, and no gate record or miss is written. A web view the head can see into (Lekhak's) is unchanged: a screen no link reaches is still UNREACHABLE. Proved on a stand-in Appium that serves saved element trees (`tests/maccatalyst/fake-appium.mjs`), with your shape and with a sign-in form the head can see. **Not run on a real Mac yet.** Regression cases `ch_015`, `ch_016`, `sv_014`. Miss `MISS-TechieFlow-20261029-02`. Two parts of your suggestion were not done. Grading the screen already in the window as reached: on an opaque web view the head cannot tell which screen is showing, and grading whatever is on view passed a wrong screen before (Lekhak TF-027), so only a screen whose route is `/` is graded that way. Attaching through the WKWebView inspector or an in-app test bridge needs a change in the app and a new driver; it is not in this fix. **Check it here:** on the Mac, `/TechieFlow:agents:verifier *verify all Sevak --phase all --head maccatalyst`. The screens it cannot reach print `NOT … not measured`, none `UNREACHABLE`, and no phase 1 row goes to RENDER-FAIL for them.

### TF-016 — The test-users rule allows a Register submit with test user 1's address, which creates that user when AppManager no longer holds it

- **Status:** fixed upstream 2026-11-05, ships in TechieFlow v1.3.0; not yet re-checked here.
- **Blocks:** no — Sevak's REQ-UI-006 test now signs in as test user 1 first and never submits Register unless that sign-in works.
- **Severity:** major
- **Repro:** Sevak, 2026-11-03. `tf-test-users-check.py` and `verify-phase.md` step 4 say the automated Register row checks "the email already in use path using test user 1", and the check passes a Register submit whose only address is a Test users address. On 2026-11-03 test user 1 (`sevak-owner@techierathore.com`) no longer signed in on the production AppManager (`INVALID_CREDENTIALS` from the first attempt). The REQ-UI-006 test, written to that rule, submitted Register with that address and its password, and AppManager created the account (it is now user 14).
- **Expected:** no automated test can create an account on a shared AppManager, whatever the state of the Test users on the server.
- **Actual:** the rule assumes test user 1 exists. When it does not, the "email already in use" path becomes "register creates an account", and the check still passes.
- **Encountered in:** Sevak `*fix-issues`, 2026-11-03, `tests/verify/p1/a-setup-shell-auth.spec.ts` (REQ-UI-006).
- **Workaround:** the test signs in as test user 1 first and skips, never submitting Register, when that sign-in is refused.
- **Suggested fix:** in `verify-phase.md` step 4 and the check's docstring, require a successful sign-in as test user 1 in the same test before any Register submit; have `tf-test-users-check.py` flag a Register submit with a Test users address that no sign-in with the same address comes before.
- **Reply (TechieFlow team, 2026-11-05):** Fixed as you suggested. `tf-test-users-check.py` now allows a Register submit (or a register call) that uses a Test users address only when the same test signs in with that address earlier and stops between the sign-in and the submit. A stop is a skip, a return, a throw or an assertion. The address may be written out, kept in a constant, or typed by name (`OWNER_EMAIL`). Anything else fails: `register: submits Register with a test user's address with no successful sign-in as that user before it …`. A sign-in form's own submit button is not counted as a Register submit. The same sentence is now in verify-phase step 4, the verifier, the check's own text and the usage-guide template. Stack rule Q4a now says the owner-run register-test-users script is the only place a test user is ever registered, never a verify test. Regression case `sv_016`: your 3 Nov test shape fails, today's passes, and a sign-in with no stop after it still fails. **On your repo:** the check passes. REQ-UI-006 signs in at line 397, stops at line 399 when the sign-in is refused, and submits at line 408. **Across the other projects** one new finding, in TfLens (`tests/verify/ui-auth-shell.spec.ts:129`); the owner has a prompt for TfLens's agent. **Not ours, for you:** AppManager user 14, created on 3 Nov, is still on the production AppManager unless someone has deleted it. **Check it here:** paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 1`. REQ-UI-006 does not fail on gate test-users.

### TF-018 — A mockup control that belongs to a later phase can only be excused by editing the mockup, which a build may not do

> ✅ **Closed 2026-11-11** — re-checked here: 2026-11-10 triage-and-fix: data-tf-state="phase-5" (and its class show) replaced by data-tf-phase="5" on 286 elements in 35 mockups; the phase 4 screen and mockup checks of Assistant, Memory, Plan, Routines and Import read OK/PASS with no later-phase anchor owed.

- **Status:** fixed upstream 2026-11-10, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no (since 2026-11-09, `*amend-docs` marked these controls `data-tf-state="phase-5"` plus class `show`). Before that, every phase 4 screen fails the render check on `nav-ideas`, `nav-senders`, `nav-content` and `nav-browser` (phase 5 screens), and Memory, Plan and Routines also on `assistant-pane-member` (phase 5, BRD-292, REQ-UI-116).
- **Severity:** major
- **Repro:** `*verify all Sevak --phase 4`, 2026-11-09. `docs/mockups/assistant.html` draws the whole sidebar, phase 5 items included, with a `data-testid` on each; `docs/Sevak-Phases.md` puts Ideas, Senders, Content and Browser in phase 5. `tf-verify-screens.mjs` `grade()` reports each absent anchor as `blank-data`.
- **Expected:** a supported way to say "this anchor is owed from phase N", read by `tf-verify-screens.mjs` and `tf-mockup-parity.mjs` without touching the mockup: a `data-tf-phase="5"` mark that the mockups task writes, or a per-phase list (for example `tests/verify/later-phase-anchors.json`, or the phase's UIDesign naming the anchors it adds), so a later-phase anchor is not owed while the graded phase is earlier.
- **Actual:** the only excuses are `data-tf-state`, `data-state-testid` and `data-tf-sample` on the mockup itself, and the build and fix tasks may not edit `docs/mockups/`. The fix builder has no move left but faking the anchors in the app.
- **Encountered in:** Sevak `*verify all Sevak --phase 4`, 2026-11-09.
- **Workaround:** none. The anchors were not faked in the app; the spec side is MISS-Sevak-20261109-54 and -55.
- **Suggested fix:** `data-tf-phase="<n>"` on a control or a box around it, treated like `data-tf-state` when the list's `phase` is lower; and the mockups task writes it for every control whose BRD item belongs to a later phase.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in Sevak's `.tfcore/`, the first way you suggested. A mockup control that a later phase builds carries `data-tf-phase="<n>"`, on the control or on a box around it. The screen check (`tf-verify-screens`), the mockup check (`tf-mockup-parity`) and the menu walk read it: while the phase being graded is lower than n the control is treated like another state of the screen, so it is not owed, and when the app does draw it, it is graded like any other. From phase n on the mark means nothing and the control is owed. The phase graded comes from `--phase N`, else from `list.json`, else from `appPhase`. The mockups task now writes the mark for every control that `docs/<App>-Phases.md` gives to a later phase. Regression case `sv_018`: graded as phase 4, controls marked `data-tf-phase="5"` pass both checks; graded as phase 5, both report them missing. On the scripts you had, phase 4 fails both. **Proved on a fixture, not on your app.** **Not done:** a per-phase list file (`later-phase-anchors.json`); one mark in the mockup is enough and keeps the mockup the one place that says it. **Your mockups today** carry `data-tf-state="phase-5"` on these controls, which still works and is left alone. To say it properly, paste into Sevak's agent: `/TechieFlow:agents:analyst *amend-docs Sevak` with the request `In every file under docs/mockups, replace data-tf-state="phase-5" (and the class show added with it) by data-tf-phase="5" on the same elements.` Then `*verify all Sevak --phase 4` reads the same as now, and in phase 5 the controls become owed without another mockup edit.

### TF-026 — A phase verify cannot grade rows that need a second boot, and its test step neither survives a minimized window nor a running app

> ✅ **Closed 2026-11-12** — re-checked here: Re-checked 2026-11-12 on the Sevak app: @setup tags ran first (SET-UP lines, graded against no row); tf-verify-list printed 'Rows on another boot' (relaunch 8, install 1); unit tests ran before every boot; the relaunch and install lines graded 7 Hindi rows, REQ-FN-042 and REQ-FN-046 (all PASS). The window restore did not meet a minimized window in this run. Install-boot test selection filed as TF-031.

- **Status:** fixed upstream 2026-11-12, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12; not yet re-checked here.
- **Blocks:** no — Sevak ran the parts by hand and merged them; every step is written in `docs/Sevak-Verification-Setup.md`.
- **Severity:** major
- **Repro:** `*verify all Sevak --phase 2` on 2026-11-11, Windows head over CDP. Three things, one cause (the test step assumes one boot it can leave alone):
  ```text
  1. seven rows are about the app in Hindi (the language applies at the next launch) and one about "restores on
     another install": on the one boot the task makes they can only skip, so they never get a verdict.
  2. the owner minimized the app window mid-run: tf-verify-screens.sh restores it (TF-011), tf-verify-tests.sh
     does not, and every test of the last spec file timed out on "waiting for element to be stable".
  3. tf-verify-tests.sh --base runs the unit tests while the app is up: MSB3027, Sevak.Core.dll "is locked by Sevak",
     ten retries per rung; the run took over ten minutes and reported nothing new.
  ```
- **Expected:** the task names a way to run a part of the rows on another boot (a relaunch on the same data folder, a second fresh install) and merge it; the test step restores the window before each spec file, as the screens step does; the unit tests run before the boot.
- **Actual:** each had to be worked out during the run.
- **Encountered in:** Sevak *triage-and-fix 2026-11-11, phase 2.
- **Workaround:** id lists (`tf-verify-list.sh … --json-out`, then `tf-verify-tests.sh --list`) per boot and `--merge`; `ensureDrawing` in `tests/verify/p3/cdp.ts`; `--no-browser` before the boot and `--no-unit` after it.
- **Suggested fix:** a `needs-boot:` note on a row (relaunch, second install, language) that the list prints as its own part; `tf-verify-tests.sh` calling the TF-011 restore before each spec file; unit tests first, before `tf-verify-boot.sh start`.
- **Reply (TechieFlow team, 2026-11-12):** Fixed in three parts, as you suggested, plus the owner's set-up rule. **1. Rows that need another boot.** A row whose checklist entry carries a line `needs-boot: relaunch` (or `needs-boot: install`; any one word names the kind) is listed by `tf-verify-list.sh` under "Rows on another boot", with a list of its own, `tests/.artifacts/verify/list-<kind>.json`, and the line to run on that boot: `tf-verify-tests.sh --no-unit --list tests/.artifacts/verify/list-relaunch.json --json-out tests/.artifacts/verify/tests-relaunch.json`, then `--merge tests/.artifacts/verify/tests.json tests/.artifacts/verify/tests-relaunch.json`. On the main boot those tests skip, as yours do; in the merge the later run stands. `verify-phase.md` step 5 says to do it after the other checks: stop the head, boot it as the kind says (`relaunch` on the same data, `install` fresh), run the line, merge. The framework does not know how your app keeps its data folder, so the boot itself stays yours (`boot-safe.sh --reuse`). **2. A minimized window.** While the browser tests run, `tf-verify-tests.sh` restores the head's window whenever it is minimized: one PowerShell loop over the process ids in `boot.json` (`win_pids`), `IsIconic` then `ShowWindow`; a window that is only behind others, or maximized, is left alone. It covers the whole run, not only the start of each spec file. **3. Unit tests before the boot.** `verify-phase.md` step 2 now runs `tf-verify-tests.sh --no-browser --json-out tests/.artifacts/verify/tests-unit.json` before the boot, and step 5 runs the browser tests with `--no-unit` and merges the two. `tf-verify-tests.sh` refuses to build the unit tests while a desktop head answers at its debugging address, in one line that says what to run instead. **Set-up tests** (owner, 2026-11-11): a test whose title or tag carries `@setup` runs first in every phase verify, on the same boot and with the same settings as the row tests; its result goes to `setup.json`, it is graded against no row and it is not listed as "no row id". **Your two set-up files carry no tag yet, so nothing changes for them until they do.** Cases `sv_026` (a, b, c) and `setup_first` (a, b) in `tests/faults/run.sh` fail on the scripts you had and pass now. Proved on fixtures with stand-ins for Playwright and PowerShell, not on the Sevak app; the window restore has not yet met a real minimized window. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12, when no Sevak run was in progress. **Check it here:** paste into Sevak's agent: `Tag the two set-up tests with @setup in their titles (tests/verify/p2/set-language.spec.ts, tests/verify/p4/ready.spec.ts). In docs/Sevak-P2-Checklist.md add the line "needs-boot: relaunch" under the entries of REQ-UI-039, REQ-UI-050, REQ-UI-051, REQ-UI-055, REQ-UI-056, REQ-UI-058 and REQ-UI-059, and "needs-boot: install" under REQ-FN-046. Then run /TechieFlow:agents:verifier *verify all Sevak --phase 2 and follow its "Rows on another boot" section.` The list prints two parts (relaunch 7, install 1), the test step prints `SET-UP p2/set-language.spec.ts …` first, and no unit-test build runs while the app is up.

### TF-034 — A fix's miss-fix records carry only the first part of the fix, so the cost of a fix is understated

> ✅ **Closed 2026-11-14** — re-checked here: 14 Nov: tf-fix-close.sh --cmd triage-and-fix around one chained verify recorded the run in 2 segments; MISS-Sevak-20261114-01's miss-fix carries tokens_out 210530 for the whole fix, cost_attribution sole.

- **Status:** fixed upstream 2026-11-14, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-14; not yet re-checked here.
- **Filed by:** the TechieFlow team, from the owner's report of Sevak's run of 13 Nov (no entry was filed here).
- **Blocks:** no — the fixes are recorded; their cost is too low.
- **Severity:** major
- **Repro:** `*triage-and-fix Sevak` of 13 Nov ran from 05:43:03 to 07:34:30 around two chained verifies, so `tf-fix-close.sh` wrote its run in three parts: 05:43:03–05:44:04, 07:19:56–07:20:11 and 07:25:49–07:34:30. The 26 miss-fix records it wrote name `fix_run_id` 05:43:03 and each carries 2,272 output tokens: the first part, 61 s.
- **Expected:** a miss-fix carries the whole fix.
- **Actual:** the emitter copies the cost of the one run record whose start is `fix_run_id`.
- **Encountered in:** `*triage-and-fix Sevak`, 13 Nov 2026.
- **Workaround:** none; the fixes are recorded with too low a cost.
- **Suggested fix:** none filed (the entry came from the owner's report); the reply below describes the fix made.
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream in `tf-emit.sh`. A miss-fix now carries every part of its fix: the same command's records with no rows, each starting where the record before it ended (the chained verifies sit between them), up to the next fix. On your 13 Nov run that is 61 + 15 + 521 s, not 61 s. The chained verifies keep their own records and are not added in, so no token is counted twice. Records already on the stream are not changed: the 26 records of 13 Nov keep the first part. Case `sv_034` in `tests/faults/run.sh` (your three parts and two verifies) fails on the script you had (100 tokens, the first part) and passes now (600). Its control half: the next fix, which starts where that one ended, keeps its own 7,000. Proved on a fixture. **Fixed in Sevak's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no Sevak run was in progress. **Check it here:** after the next fix that chains a verify, its miss-fix records carry more than the first part. One gap stays open, logged on the TechieFlow side: a `tf-log-miss.sh --fixed --fix-run <start>` written before the fix's own run record exists still carries no cost (the five log-miss fixes of 13 Nov).

### TF-037 — `tf-build.sh test -- --filter "A|B"` breaks the next Windows build: the `|` reaches cmd.exe unquoted and the run falls to the WSL rung

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Blocks:** no — a Windows-side `dotnet restore Sevak.slnx` repairs it; filters are now given without `|`.
- **Severity:** major
- **Repro:** on WSL, `bash .tfcore/utils/tf-build.sh test tests/Sevak.Tests/Sevak.Tests.csproj -- --filter "FullyQualifiedName~SupportIssue|FullyQualifiedName~SupportWire"` (log `tests/.artifacts/build/20261114T072021Z-test-530421.log`):
  ```text
  rung 1 cmd.exe: 'FullyQualifiedName~SupportWire' is not recognized as an internal or external command   exit 255
  rung 2 winrun / rung 3 powershell.exe: The term 'FullyQualifiedName~SupportWire' is not recognized       exit 1
  rung 5 ~/.dotnet/dotnet: PASS
  next Windows build (tf-verify-boot.sh start, twice): error NETSDK1064: Package Microsoft.AspNetCore.Components.Analyzers, version 10.0.14 was not found
  ```
- **Expected:** the extra arguments reach `dotnet` as given on every rung (quoted for cmd.exe and PowerShell); a shell error on a Windows rung is the command's failure, not "the wrong rung"; and a WSL rung run after Windows ones leaves `obj/project.assets.json` usable by the Windows side, as the scoped-CSS clean already does for stylesheets.
- **Actual:** the pipe splits the command on the three Windows rungs; the fall to rung 5 restores the shared `obj/` with Linux package paths, and every later Windows build fails until a Windows restore. Two verification boots were lost (300 s each).
- **Encountered in:** a filtered Sevak test run on WSL, 14 Nov 2026.
- **Workaround:** a Windows-side `dotnet restore Sevak.slnx`; filters are given without `|`.
- **Suggested fix:** quote each extra argument for cmd.exe (`"…"`, `^|`) and PowerShell (`'…'`); treat "is not recognized as an internal or external command" naming one of the extra arguments as a usage error; after a WSL rung on a tree with a Windows-only head, run a Windows-side restore (or refuse the WSL rung) before returning.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-build.sh`, one fix with Chatur's TF-029 (its reply has the detail). (1) Each extra argument reaches `dotnet` as written on every Windows rung: escaped with `^` for cmd.exe, single-quoted for PowerShell and winrun; run on this machine's own cmd.exe and powershell.exe. (2) A Windows shell that reads one of the extra arguments as a command is reported as that (`NOT-RUN the Windows shell cut the extra arguments …`), and no other rung is tried, so no WSL rung runs because of it. (3) A WSL rung on a tree the Windows side also builds (a MAUI head in it, or an `obj/` last built there) removes the restore files it wrote with Linux paths as it finishes, so the next Windows build, the boot's own `cmd.exe /c dotnet run` included, restores with Windows paths; what it built stays. That is your NETSDK1064. Case `ch_029` fails on the script you had on all three parts and passes now; its control half: a failing test behind the same filter is still a FAIL. Proved on a fixture. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** the command in the Repro: PASS on rung 1, and the next `tf-verify-boot.sh start` builds. **Fixed in Sevak's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Sevak run was in progress.

### TF-045 — The status gate's doc-test step builds in the repository, with no way to use the separate copy (major, found 2026-11-17 in Sevak triage-and-fix)

- **Status:** fixed upstream 2026-11-19; in Sevak's `.tfcore/` from the framework update of 2026-11-19 (morning); not yet re-checked here.
- **Blocks:** no — the owner's install folder was not touched; the next Visual Studio build overwrites what was built.
- **Severity:** major
- **Repro:** the owner runs Sevak from the repository's `apps/Sevak/bin/Debug` this week and asked that nothing builds into any `bin` or `obj` folder of the repository. Every build, test and boot of the run was made in a copy (`/mnt/c/1MyCode/Sevak-copy-n17`). Then `_status-update-gate.md` step 4, `bash .tfcore/utils/tf-doc-tests.sh docs/Sevak-Checklist.md …`, found 15 test files reading the changed documents and ran `dotnet test` on `tests/Sevak.Tests` in the repository: `SevakDb`, `SevakDb.Cli`, `Sevak.Core`, `SevakScheduler` and `Sevak.Tests` were built into their own `bin\Debug\net10.0` there (log `tests/.artifacts/build/20261116T204729Z-test-936554.log`).
- **Expected:** a way to run the gate's doc tests in a copy (an option or a `core-config.yaml` key naming the folder to build in), or a refusal that names the rule, when the owner has said the repository must not be built.
- **Actual:** the step builds where it stands; nothing in the gate says it will build.
- **Encountered in:** Sevak `*triage-and-fix`, 16 to 17 Nov 2026; the same class as MISS-Sevak-20261116-10 (the morning's `tf-verify-tests.sh --no-browser`).
- **Workaround:** none possible after the fact; the full unit suite had already run in the copy before the documents' last edits. The repository run gave 2,367 pass, 6 skip, 1 PostgreSQL time-out.
- **Suggested fix:** `tf-doc-tests.sh --root <copy>` (and the same on `tf-verify-tests.sh`), and a line in the gate saying the step builds the test project.
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-doc-tests.sh`, as you suggested, plus a setting: `--root <copy>`, or `buildCopy: <copy>` in `.tfcore/core-config.yaml` (read without being told, so the gate's step 4 honours it as written), makes the step copy the changed documents into that copy and build and run the doc tests there. The step prints `note the tests build and run in the separate copy …`. A `buildCopy` that does not exist is `NOT-RUN … does not exist; nothing was built here`, never a build in the repository. The gate's step now says the step builds. `tf-verify-tests.sh` was not given `--root`: run from the copy, as your run did, it already builds there. Case `sv_045`, with a stand-in build that records where it ran: on the scripts you have, the test project was built in the repository; now in the copy, on the changed text. Control half: with no copy named, the tests run here as before. **Check it here:** add `buildCopy: /mnt/c/1MyCode/Sevak-copy-n17` (or your copy) to `core-config.yaml`; the next status gate that changes a document prints the note, and no `bin/` or `obj/` under the repository changes.

### TF-046 — The screen check passes text that runs out of its box or prints over other text, and measures only at 1280 and 390 px (major, found 2026-11-22 in Sevak triage-and-fix)

- **Status:** fixed upstream 2026-11-28; in this project's `.tfcore/` from the framework update of 2026-11-29; not yet re-checked here.
- **Blocks:** no — Sevak's own owner-view spec (`tests/verify/p4/owner-text-size.spec.ts`) checks it meanwhile.
- **Severity:** major
- **Repro:** Tasks and goals (`/tasks`) at a 1280 px window, 360 px beside the assistant pane: the "Your structure" labels printed over each other, and `tf-verify-screens.sh` and `tf-mockup-parity.sh` passed the screen; two more overflows, on Weekly review and on the data and storage screen, also passed the screen check. The full repro is under Detail.
- **Expected:** the visual check reports (1) a block whose text is wider than its own box (`scrollWidth > clientWidth` with `overflow: visible`), and (2) two text runs that paint over each other, not only controls; and a way to measure at the owner's real window, with a device pixel ratio (the owner's Windows text size of 150% gives the web view a ratio of 1.5).
- **Actual:** only controls are tested for overlap and only clipped boxes for cut-off text; widths are CSS widths at ratio 1.
- **Encountered in:** Sevak `*triage-and-fix`, 22 Nov 2026, MISS-Sevak-20261122-02.
- **Workaround:** `tests/verify/p4/owner-text-size.spec.ts` draws eight screens at 950 x 546 and 1611 x 856 at ratio 1.5 and checks text out of its box, words broken mid-word, overlapping controls and reachability.
- **Suggested fix:** the two checks above in `tf-verify-screens.mjs`'s visual pass, and `--scale <ratio>` beside `--widths`.
- **Reply (TechieFlow team, 2026-11-28):** Fixed upstream in a new file, `tf-text-fit.mjs`, which the screen check (`tf-verify-screens.mjs`) now runs on every screen at every width. It reports (1) text that runs more than 2 px past the edge of a box that paints (a card, a badge, a bar: a background, a border or a shadow), or that a box hiding its overflow cuts part-way, naming the box (`text "Planned tasks" runs 62 px out of its box (planned) at 1280px`), and (2) two pieces of text that print over each other (`text "Inbox items" prints over text "Projects" at 1280px`). A scroller, an ellipsis, a screen-reader-only box, and text under a dialog, a sticky bar or a popup are not reported. The screen check now also measures at the sizes your project names in `tests/verify/testsettings.json`, key `Verify:Screens:Sizes`, as `WIDTHxHEIGHT@RATIO`, for example `"950x546@1.5,1611x856@1.5"` for your Windows text size of 150%; `--sizes` and `--scale` do the same on the command line. **Rule that changed:** two new visual checks. Both can only add findings: screens that passed may now fail on text. Not measured on your running app (the change is in a browser-side script, and your saved records were written by the old one). **What it finds on your own mockups** (read only, at 1280 and 390): text out of its box or over other text on 6 of your 44 mockups at 1280 and 25 of 44 at 390, for example `admin-events.html`, where with the assistant pane open the main column is 380 px wide and the toolbar's Filter button sits about 260 px past its card. These are real in the designs, so the same screens in the app will most likely fail the visual check at the next verify until the layout or the mockup changes. **Proved** by case `sv_046` (in `tests/faults/n28-cases.sh`): five bold labels in a 360 px card with five columns, as on your Tasks and goals, and a stat label wider than its card, as on Weekly review. On the scripts you have, both pass; now both fail, and a size named in the test settings (950x546@1.5) is measured, its screenshot 1,425 px wide. Control half: a dialog over page text, a sticky bar, an ellipsis, a sideways scroller and wrapped text give no finding. **Check it here:** add `"Screens": { "Sizes": "950x546@1.5,1611x856@1.5" }` under `Verify` in `tests/verify/testsettings.json`; the screen check on `/tasks` then reports the labels on the build before your fix and nothing on the build after it.

#### Detail

- **Repro:** Sevak's Tasks and goals (`/tasks`) at a 1280 px window: beside the assistant pane the page is 360 px, and the "Your structure" card kept five columns, so the bold labels Inbox, Projects, Areas, Resources and Archive printed over each other (screenshot `tests/.artifacts/verify/owner150/tasks-950.png` before the fix shows the same at 950 px). `tf-verify-screens.sh --list … --cdp http://localhost:9243` passed the screen at 1280 and at `--widths 950,1611`; `tf-mockup-parity.sh` passed it at 1280 because the mockup's five columns crowd the same way. Weekly review's "Planned" running 35 px out of its stat card and Data & storage's password label running 30 to 50 px out of its column also passed the screen check (parity found those two only because the mockup was not crowded there).


### TF-006 — The menu check reports the theme menu on Login as "does nothing when clicked" although it switches the theme

> ✅ **Closed 2026-10-21** — re-checked here: 2026-10-21 tf-verify-screens.sh --screen welcome=/welcome --cdp on the Windows head: render OK, visual OK, light + dark themes, no menu finding (the workspace switcher no longer reads as opening nothing).

> Filed by Sevak as TF-005 on 2026-10-14; renumbered TF-006 by the TechieFlow team because TF-005 is the `--phase` entry above.

- **Severity:** minor
- **Blocks:** no — it fails one row's render check (Sevak REQ-FN-036) on a working control; every other check ran.
- **Repro:** Sevak Windows head over CDP, AppManager mode, 2026-10-14. `tf-verify-screens.sh --list … --cdp <url>` on `/login` reports `"Change theme › Light" does nothing when clicked` (also Dark and Match system), and says "the app has no dark theme" on every screen. Driving the same menu by hand over CDP: "Dark" sets `<html class="dark" data-theme="dark">` and repaints the page dark.
- **Expected:** a menu item that changes the document's theme class and repaints the page counts as doing something; "no dark theme" is not reported for an app whose own toggle switches to dark.
- **Actual:** the check in `tf-menus.mjs` reports the three items as doing nothing on `/login`, and the screen fails render.
- **Encountered in:** the Sevak phase-1 fix run, 2026-10-14. The same check also reports the workspace switcher on `/welcome` as "opens nothing when clicked" (Sevak REQ-RAG-054, REQ-RAG-055), while by hand it opens its panel (`aria-expanded="true"`) and closes again.
- **Workaround:** none in the app; the rows stay below Verified with this finding named.
- **Suggested fix:** in `tf-menus.mjs`, compare the document's class and `data-theme` attributes and the painted background before and after the click, after the menu has closed, and treat a change in any of them as an effect.

### TF-007 — The mockup check reads a mockup's colours in the middle of its CSS fade, so dark mode is graded against the light colour

> ✅ **Closed 2026-10-22** — re-checked here: 2026-10-22 tf-mockup-parity.sh --cdp on the Windows head, --screen setup-wizard=/setup?step=2, light and dark at 1280 and 390: 0 findings; wizard-provider-builtin no longer reads mockup neutral, app accent. REQ-UI-022, REQ-FN-009, REQ-FN-050 Verified.

- **Status:** fixed upstream 2026-10-21, ships in TechieFlow v1.2.1; not yet re-checked here.
- **Severity:** minor
- **Blocks:** yes — for three rows only (Sevak REQ-UI-022, REQ-FN-009, REQ-FN-050): their screen's mockup check fails on this alone, so they cannot reach Verified. Every other check passes, and the run carried on.
- **Repro:** Sevak Windows head over CDP, 2026-10-20. `tf-mockup-parity.sh --cdp <url> --screen setup-wizard=/setup?step=2 --list tests/.artifacts/verify/list.json` reports `semantic colour differs — mockup neutral, app accent` on `wizard-provider-builtin`, in dark mode only (1280 and 390). The mockup row is `.radio-row.selected`, and `.radio-row` has `transition: all .12s`. Read in headless Chromium:
  ```text
  light                      rgb(238, 242, 255)   -> neutral
  dark, read at once         rgb(238, 242, 255)   -> neutral (still the light colour)
  dark, read after 400 ms    rgb(35, 42, 77)      -> accent (the settled dark colour)
  ```
  The app's row settles to the same `#232a4d` in dark mode.
- **Expected:** the mockup is read after its theme change has finished painting, so the settled dark colour is compared.
- **Actual:** the mockup is read straight after `data-theme="dark"` is set, while the fade is still running, so the light colour is compared with the app's dark one.
- **Encountered in:** Sevak `*fix-issues` for the 2026-10-20 amendment (the setup wizard's model step).
- **Workaround:** none in the app; the app is right. The three rows stay `Implemented` with this finding named.
- **Suggested fix:** in `tf-mockup-parity.mjs`, after putting a theme on the mockup, turn transitions off (`*{transition:none!important}`) or wait for `getAnimations()` to finish before reading styles. The app side may need the same.

### TF-008 — The self-check says `tf-split-brd` reads 52 of 55 BRD items on Sevak

- **Severity:** minor
- **Blocks:** no — no command of this run reads the split; the other two BRDs read fully (75 of 75, 23 of 23).
- **Repro:** `bash .tfcore/utils/tf-phase.sh start fix-issues Sevak`, 2026-10-20, prints `FAIL  tf-split-brd  Sevak: reads 52 of 55 BRD items`; `bash .tfcore/utils/tf-selfcheck.sh --report` prints the same line.
- **Expected:** every BRD item is read, or the line names the three it skipped.
- **Actual:** three items are not read, and the line does not say which file or which items. The three BRDs hold 87, 63 and 23 `**BRD-n**` bullets as written (struck-out ones included), so the count of 55 is the checker's own.
- **Encountered in:** the start of Sevak `*fix-issues`, 2026-10-20.
- **Workaround:** none needed for this run.
- **Suggested fix:** have the self-check print the file and the ids it could not read.

### TF-009 — The verdict says "no unit test carrying its id" for a row whose unit tests ran and passed

- **Status:** fixed upstream 2026-10-21, ships in TechieFlow v1.2.1; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — the row stays `Implemented` by the TF-004 rule either way; only the reason written into the checklist is wrong.
- **Repro:** Sevak REQ-NFR-010, 2026-10-20. Two unit tests named `REQ-NFR-010 …` passed and its on-app test was skipped as not measurable. `tests.json` holds `"result": "NOT-TESTED", "passed": 2`. `tf-verify-verdict.sh --apply` writes `not observable — NFR row with no perf-budget and no unit test carrying its id`.
- **Expected:** the Remark says the unit tests passed but do not count while the on-app test was skipped (TF-004).
- **Actual:** the Remark says no unit test exists.
- **Encountered in:** Sevak `*fix-issues` for the 2026-10-20 amendment.
- **Workaround:** the row's Remark was extended by hand with the two tests' names.
- **Suggested fix:** in the verdict, test `NOT-TESTED` with `passed > 0` before the NOT-OBSERVABLE branch and write the TF-004 reason.

### TF-010 — `data-tf-sample` does not exempt a badge whose colour follows the app's real data

> ✅ **Closed 2026-10-22** — re-checked here: 2026-10-22 *fix-issues verify, Windows head: tasks, welcome and backup each 0 mockup findings in light and dark; the data-tf-sample badges are no longer graded on colour. REQ-RAG-054, REQ-RAG-055, REQ-UI-066, REQ-UI-074 Verified (the remaining nav finding was the app's, fixed in MainLayout.razor.css).

- **Status:** fixed upstream 2026-10-21, ships in TechieFlow v1.2.1; not yet re-checked here.
- **Blocks:** yes — for four Sevak phase 3 rows only (REQ-UI-066, REQ-RAG-054, REQ-RAG-055, REQ-UI-074): every other check passes, and the run carried on.
- **Severity:** minor
- **Repro:** Sevak `*verify all Sevak --phase 3`, 2026-10-21. The owner marked `tasks-state-badge` (tasks.html), `setup-model-can-run` (welcome.html), `backup-gdrive-badge` and `backup-onedrive-badge` (backup.html) `data-tf-sample`. `tf-mockup-parity.sh` still reports, for example, `semantic colour differs — mockup positive, app negative` on `setup-model-can-run`: the mockup draws "Yes, it can run" and this PC truthfully shows "No".
- **Expected:** a box the mockup marks as sample data is not graded on what its sample says (its colour, text or state), only on whether the app draws the control there.
- **Actual:** `diff()` in `tf-mockup-parity.mjs` exempts a `data-tf-sample` box only when the app draws nothing at its place; when it draws the box, colour is compared like any other.
- **Encountered in:** the Sevak phase 3 verify after `*amend-docs` marked those boxes, 2026-10-21.
- **Workaround:** none taken. Marking the boxes `data-tf-state="variant-…"` instead would leave them out of the comparison, but that says "another state of the screen", which is not what they are.
- **Suggested fix:** for a `data-tf-sample` box the app does draw, compare presence and size, and skip the colour, text and badge clauses.

### TF-011 — A minimized Windows app window draws no frames, so every click in a check or test times out

- **Blocks:** no — restoring the window and running again passes; on 2026-10-22 it cost one failed test (REQ-RAG-059) and a wrong lead on three wizard rows.
- **Severity:** minor
- **Repro:** Sevak Windows head over CDP, `*verify all Sevak --phase 3`, 2026-10-22: with the window minimized, `requestAnimationFrame` fired 0 times in 3 s and every `locator.click` timed out (`#primary-source`, REQ-RAG-059); restoring the window gave 5 frames in 142 ms and the test passed. The full repro is under Detail.
- **Expected:** the boot or each check notices a window that draws no frames, restores it (its own window only) or stops with "the app window is minimized, nothing can be clicked", instead of reporting each control as not clickable.
- **Actual:** each click is reported as a defect of the screen, in the app's rows.
- **Encountered in:** Sevak `*verify all Sevak --phase 3`, 2026-10-22.
- **Workaround:** before each test chunk, restore the app's own window (`ShowWindow` on its handle; no keyboard or mouse input) and check that frames are drawn.
- **Suggested fix:** in `tf-verify-boot.sh` (and before each screen in `tf-verify-screens.sh` / `tf-mockup-parity.sh`), count `requestAnimationFrame` callbacks for one second; on 0, restore the head's window by its recorded process id, count again, and if still 0, write a "not measured: window not drawing" result instead of click findings.

#### Detail

- **Repro:** Sevak Windows head over CDP, 2026-10-22, during `*verify all Sevak --phase 3`. With the app's window minimized (and the Windows lock screen showing), in the page: `requestAnimationFrame` fired 0 times in 3000 ms while `document.visibilityState` was `visible` and `document.hasFocus()` was `true`. Every `locator.click` then fails with `Timeout … exceeded … waiting for element to be visible, enabled and stable` (here `#primary-source` on `/llm-settings`, REQ-RAG-059). `ShowWindow(hwnd, SW_RESTORE)` on the app's own window: 5 frames in 142 ms, and the same test passed. The wizard's `"Change theme › Light" could not be clicked (locator.click: Timeout 3000ms exceeded.)` in the 2026-10-21 reply has the same signature; the menu works on a window that draws (2026-10-22, steps 1 and 2, light and dark).


### TF-012 — The DevGuide work list finds no screens in an app whose code lives under `apps/`

- **Blocks:** no — the phase 3 DevGuide was written by reading the code directly; only the automatic list and its `--update` change detection are lost.
- **Severity:** minor
- **Repro:** Sevak, 2026-10-22, `*handoff-phase Sevak`. `bash .tfcore/utils/tf-devguide-list.sh Sevak --phase 3` (and with no `--phase`) prints `NOTHING: no routed page found in the code (no @page, [Route], or path: declaration outside samples and tests). Build first.` The app has 9 phase 3 pages, e.g. `apps/Sevak/Components/Pages/Life/Today.razor` carries `@page "/today"`.
- **Expected:** every `@page` in the app's projects is listed, wherever the solution keeps them.
- **Actual:** `tf-devguide-list.py` searches only `CODE_ROOTS = ("src", "source")` and lists `apps` in `SAMPLE_DIRS`, so a solution laid out as `apps/<App>/…` (Sevak's `Sevak.slnx`: `apps/Sevak`, `apps/Sevak.Core`, `apps/SevakDb`) has no code at all to the script.
- **Encountered in:** Sevak `*handoff-phase`, 2026-10-22.
- **Workaround:** the guide's entries were read at file and line by hand.
- **Suggested fix:** take the code roots from the solution file's project paths (`*.slnx` / `*.sln`), or from a `codeRoots:` key in `core-config.yaml`, and treat `apps/` as samples only on a library.

### TF-015 — The verify harness reads its settings from environment variables and a `.env.local` file, not from an appsettings-style file

> ✅ **Closed 2026-11-10** — re-checked here: Ran the reply's prompt 2026-11-09: tests/verify/testsettings.json carries the framework keys with empty values, testsettings.Local.json holds the test users and mailbox, boot-safe.sh and the specs read them through tf-testsettings.py / testsettings.ts, the Usage Guide's Test users table names TestUsers:<n>:Password; .env.local, .env.example and tests/verify/register-test-users.mjs deleted. grep -rn env.local tests docs/Sevak-UsageGuide.md finds only the test that asserts none is committed; *verify all Sevak --phase 1 signed in as test user 1 from the Local file (64 rows PASS).

- **Status:** fixed upstream 2026-11-05, ships in TechieFlow v1.3.0; not yet re-checked here.
- **Blocks:** no — the tests run; Sevak's own specs moved their values to a JSON settings file.
- **Severity:** minor
- **Repro:** Sevak, 2026-11-03, read not run: the harness takes its settings (test mailbox, AppManager test users, data folder, debugging address) from environment variables and `tests/verify/.env.local`, and the specs read them with `process.env`.
- **Expected:** stack rule Q1 and Q11.2 in `TechieFlow-Stack-Defaults-DotNet.md`: configuration lives in appsettings-style files with no second mechanism. For tests: a committed JSON file with every key and empty values, and a git-ignored local JSON file laid over it.
- **Actual:** a second mechanism (environment variables plus a `.env` file) holds the test settings.
- **Encountered in:** Sevak public-readiness clean-up, 2026-11-03 (a Qdrant key had been put in `QDRANT_API_KEY`).
- **Workaround:** Sevak's spec values live in `tests/verify/testsettings.json` and the git-ignored `testsettings.Local.json`, read by `tests/verify/testsettings.ts`. The harness's own settings stay where the harness reads them.
- **Suggested fix:** let the harness read the same two JSON files and drop `.env.local` and the environment variables. The library fixes it on its own schedule.
- **Reply (TechieFlow team, 2026-11-05):** Fixed in the framework. One thing first: no framework script reads `.env.local`. In this repo it is read by Sevak's own `tests/verify/boot-safe.sh`, `tests/verify/register-test-users.mjs`, `tests/verify/p3/verify-env.ts` and the specs' `process.env` lines, so moving those is yours (prompt below). What the framework changed:
  1. **One settings reader.** New `.tfcore/utils/tf-testsettings.py` (for shell scripts) and `tf-testsettings.mjs` (for Node and specs) read `tests/verify/testsettings.json` with the git-ignored `tests/verify/testsettings.Local.json` laid over it key by key, the way your `testsettings.ts` does. Keys are written with colons, as in user secrets: `Verify:Runner`, `TestUsers:1:Password`. Your own keys (`QdrantApiKey` and the rest) stay as they are; the framework's keys sit beside them. The list is in `.tfcore/templates/verify/testsettings.json`.
  2. **The boot.** `tf-verify-boot.sh` reads `Verify:Runner`, `Verify:BootWaitSeconds`, `Verify:WindowsAppData` and `Verify:AppEnv` from those files. `Verify:AppEnv` is handed to the app as `--env NAME=VALUE`, so `SEVAK_VERIFICATION_MODE` and `AppDb__DataDirectory` can live there. For this release `TF_BOOT_RUNNER`, `TF_BOOT_WAIT` and `TF_WIN_APPDATA` still work, and each prints which key in which file to move it to.
  3. **The screen and mockup checks** take their sign-in from `Verify:Login` (or `Verify:Login:TestUser: "1"`, meaning test user 1's email and password) when the command line names none.
  4. **The register-test-users script.** New `.tfcore/utils/tf-register-test-users.mjs`, built from yours. It registers each `TestUsers:<n>` that has an email and no password yet, through AppManager's public-key and register calls, and writes the new password into `testsettings.Local.json` only. It never prints a password, skips a user that already has one, and refuses to run while a verify is running. AppManager's address and key come from `AppManager:*` in the settings or from `--appsettings apps/Sevak/appsettings.Development.json`.
  5. **The rules.** The usage-guide template's Test users table, stack rule Q4a and the smoke-test policy now name `TestUsers:<n>:Password` in `testsettings.Local.json`. The framework's `.gitignore` block adds that file.

  Regression case `sv_015`. **Proved** on a stand-in AppManager: one user registered, the other skipped, the password only in the Local file, the committed file unchanged. **Read only on your repo:** `tf-testsettings.py show` reads your two files, and `TF_BOOT_RUNNER=windows tf-verify-boot.sh start --dry-run` prints the move-it warning. Not run against the real AppManager: that would create accounts. **Check it here:** paste into Sevak's agent: `Move Sevak's verify settings off tests/verify/.env.local: add the keys of .tfcore/templates/verify/testsettings.json to tests/verify/testsettings.json with empty values, move each value from .env.local into tests/verify/testsettings.Local.json (test users under TestUsers:1 to 3, the mailbox under Sevak's own keys), make the specs, verify-env.ts and boot-safe.sh read them through .tfcore/utils/tf-testsettings.mjs or tf-testsettings.py, use node .tfcore/utils/tf-register-test-users.mjs --appsettings apps/Sevak/appsettings.Development.json in place of tests/verify/register-test-users.mjs, point the Test users table's Password column at testsettings.Local.json, then delete .env.local and .env.example.` Done when `grep -rn env.local tests docs/Sevak-UsageGuide.md` finds nothing and `*verify all Sevak --phase 1` signs in as before.

### TF-024 — The screen check grades a control inside a `display: none` ancestor as visible with zero width

> ✅ **Closed 2026-11-11** — re-checked here: 2026-11-10 triage-and-fix: visibility hidden taken off the chat-pane column (display none kept); tf-verify-screens --screen document-library=/workspace/default/documents --widths 1280,1024: visual OK, no 'has zero width' (render EMPTY only because that boot had no documents seeded).

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — Sevak adds `visibility: hidden` beside `display: none` on its hidden chat-pane column, which every control inside inherits.
- **Severity:** minor
- **Repro:** `tf-verify-screens.sh` on a screen whose mockup hides a region at one width (Sevak's chat pane at a phone or narrow width) and whose app hides it the same way with `display: none` on the region. `inspect()`'s `vis(el)` reads only the control's own computed style, so each anchored control inside reads `visible: true` with `w = 0`, and the visual check fails with `anchored control "assistant-pane-model" has zero width` — while `hiddenByWidth` already excused the same anchors for that width.
- **Expected:** a control whose ancestor is not rendered is not visible (`el.checkVisibility()` or an `offsetParent` test, as `hiddenByWidth` already uses), so the excuse for that width applies.
- **Actual:** visual FAIL on a control that is correctly hidden.
- **Encountered in:** Sevak verify of Document library at `--widths 1280,1024`, 2026-11-09.
- **Workaround:** above.
- **Suggested fix:** in `vis(el)`, use `el.checkVisibility({ visibilityProperty: true, opacityProperty: true })` when present.
- **Merged:** TF-020 is the same expected/actual pair, met on Memory at 390 px; it follows this entry.
- **Reply (TechieFlow team, 2026-11-10):** Fixed, with TF-020: one fault, one change. In `tf-verify-screens.mjs`, `vis(el)` now also looks at every box around the control and returns not visible when one of them has `display: none`. The controls in your chat pane's hidden column are then present and not visible, so nothing is graded on them: no `has zero width`, and no "not on the page" either. Your suggestion was `el.checkVisibility(...)`. We walk the parents instead, because `checkVisibility` also answers false for a `display: contents` wrapper and for a box inside a fade that has not finished, and either would hide real controls from the check on other projects. `visibility: hidden` on a box was already seen, since it is inherited. Regression case `sv_024`: a pane hidden at 1024 px in the mockup and the app reads OK at 1280 and 1024; a control on view that really has no width is still reported. Both checks fail on the script you had (`assistant-pane-model has zero width` at 1024). **Proved on a fixture, not on your running app.** **Not changed:** a control the app hides where its mockup shows it at that width is not a finding of this check, as before for a control hidden by its own style. **Check it here:** paste into Sevak's agent: `Take visibility: hidden off the chat-pane column, leaving display: none, then run tf-verify-screens.sh on Document library at --widths 1280,1024 as on 2026-11-09 and report its screen line.` The line carries no `has zero width` finding at 1024.

### TF-020 — merged into TF-024: `vis()` does not look at ancestors, so the controls inside a `display: none` column are reported as having zero width

> ✅ **Closed 2026-11-11** — re-checked here: Same change and check as TF-024 (2026-11-10): no zero-width finding for controls inside the display:none pane column.

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — Sevak no longer renders the chat pane's column on a phone-width window (it opens as a sheet from "Ask Sevak").
- **Severity:** minor
- **Repro:** Sevak Memory at 390 px before fix cycle 1: the pane column had `display: none`; the screen reported "anchored control assistant-pane-model has zero width" and eight more, for controls nobody can see.
- **Expected:** a control whose ancestor is `display: none` is not visible, so it is neither "visible with zero width" nor owed (the mockup hides the same pane at that width).
- **Actual:** `vis()` reads only the element's own `display`, `visibility` and `opacity`.
- **Encountered in:** Sevak Memory at 390 px, before fix cycle 1.
- **Workaround:** the chat pane's column no longer renders on a phone-width window, as Blocks says.
- **Suggested fix:** use `el.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true })`, or test `offsetParent === null` for a non-fixed element.
- **Reply (TechieFlow team, 2026-11-10):** Fixed by the same change as TF-024; the reply is under that entry. Regression case `sv_024`. The 390 px case you met on Memory is the same path: a control inside a `display: none` box is not visible, so it is neither "visible with zero width" nor owed when the mockup hides it at that width.

### TF-017 — The verdict rewrites a Blocked row to "Needs re-verify" when its screen fails a check

- **Status:** fixed upstream 2026-11-10, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — the verifier put the two rows back to Blocked by hand, with their library reason.
- **Severity:** minor
- **Repro:** Sevak `*verify all Sevak --phase 4`, 2026-11-09. REQ-RAG-116 and REQ-UI-087 are Blocked (they wait for TechieRag 1.1.9, TR-RAG-056 and TR-RAG-057) and have no test. Their screen, Assistant, failed the render check (mockup sidebar items absent). `tf-verify-verdict.sh Sevak --apply` wrote both rows as `Needs re-verify` and replaced their Remarks, so the library reason was lost.
- **Expected:** verify-phase step 5 says "a `Blocked` row stays `Blocked` whatever its tests say" (TechieRag TF-009); the same should hold for every check. The verdict keeps Status `Blocked` and the reason, and only appends what this run found.
- **Actual:** Status and Remarks are rewritten from the first failing check.
- **Encountered in:** Sevak `*verify all Sevak --phase 4`, 2026-11-09 (REQ-RAG-116, REQ-UI-087).
- **Workaround:** the Status and the reason restored by hand after `--apply` (Blocked is not a `Verified`, so the hook allows it).
- **Suggested fix:** in `tf-verify-verdict.py`, read the row's Status first; for `Blocked`, keep it and its reason, and append this run's finding.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in Sevak's `.tfcore/`, as you suggested. `tf-verify-verdict.py` reads the row's Status first. A `Blocked` row keeps Status `Blocked`, its % and its reason whatever the run found: a failing check, a failing test, no test at all, or a pass (TechieRag TF-009). What the run found is appended after the reason: `<your reason> · 2026-11-10 verify: still Blocked; this run found ⚠ render — <the finding>`. The reason is kept whole up to 35 words, and the next run replaces the appended part, so the Remark does not grow. No gate record and no miss is written for the row. Regression case `sv_017`, three checks; two fail on the script you had (it wrote `Needs re-verify` and dropped the reason). **Proved on a fixture, not on your checklist.** **Check it here:** paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 4`. REQ-RAG-116 and REQ-UI-087 stay `Blocked` with their TechieRag reason first, and need no hand repair.

### TF-019 — The overlap check has no way to mark a deliberate edge handle or overlay, so the library's SidebarRail fails every screen

> ✅ **Closed 2026-11-11** — re-checked here: 2026-11-10 triage-and-fix: data-tf-overlay on sidebar-rail in 35 mockups and aria-hidden taken off the app's SidebarRail; tf-verify-screens on the five phase 4 screens at 1280 and 390: visual OK, no 'sidebar overlaps sidebar-rail'.

- **Status:** fixed upstream 2026-11-10, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — Sevak marks the rail `aria-hidden="true"` (a pointer-only duplicate of `sidebar-trigger`, tabindex -1), which the check's `vis()` skips; the rail still works by mouse.
- **Severity:** minor
- **Repro:** any Sevak screen at 1280 px. TrBlazeUI's `SidebarRail` is `absolute inset-y-0 w-4 -translate-x-1/2 -right-4`: a 16 px hit area centred on the sidebar's edge, half of it over the sidebar, exactly as the mockup's `.sidebar-rail` (6 px, `right:-3px`) is drawn. `grade()` reports "sidebar overlaps sidebar-rail at 1280px" because half the rail's box is inside the sidebar (over the 25 % floor) and the rail is not the sidebar's descendant in the measured list.
- **Expected:** a control drawn the same way in its mockup is not an overlap; or a supported mark (`data-tf-overlay`) for a control that sits on another by design.
- **Actual:** only `aria-hidden="true"`, an ancestor relation, or more than 90 % containment excuse it.
- **Encountered in:** the overlap check of Sevak's screens at 1280 px.
- **Workaround:** `aria-hidden="true"` on the rail, as above. It is right for assistive technology here, but it is not a general answer: a focusable overlay cannot take it.
- **Suggested fix:** compare the pair against the mockup at the same width and skip an overlap the mockup also draws; or honour `data-tf-overlay` on the mockup control.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in Sevak's `.tfcore/`, the second way you suggested. A control the mockup marks `data-tf-overlay`, on the control's own tag, is left out of the overlap check and still graded on everything else (present, filled, not off screen, not zero size). The mockups task now says when to write it: a control drawn over its neighbour on purpose, such as an edge grab handle or a floating button. Regression case `sv_019`: a 16 px rail half over the sidebar, marked in the mockup, is no finding; two unmarked buttons on top of each other on the same screen are still reported, and only that pair. On the script you had, the rail fails (`sidebar overlaps sidebar-rail at 1280px`). **Proved on a fixture, not on your app.** **Not done:** comparing every overlap with the mockup at the same width; a mockup is not drawn to the pixel, and that would excuse real overlaps a mockup happens to share. **Check it here:** paste into Sevak's agent: `/TechieFlow:agents:analyst *amend-docs Sevak` with the request `Add data-tf-overlay to the sidebar-rail button in every file under docs/mockups, and take aria-hidden="true" off the app's SidebarRail.` Then a verify of any screen at 1280 carries no `sidebar overlaps sidebar-rail` finding.

### TF-021 — A verify with scope `all` runs every phase's browser specs on one boot, and the earlier phases' specs break the state the graded phase's specs need

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — the phase 4 verify ran its browser specs with `--spec tests/verify/p4`, merged with one unit run, as the task's part-and-merge procedure allows; the work carried on.
- **Severity:** minor
- **Repro:** `*build-phase Sevak` chains the verifier with scope `all` on `--phase 4`. `tf-verify-tests.sh` sees scope `all` and runs every spec under `tests/verify/` (192 tests, 72 minutes). The phase 1 specs expect a fresh install, the phase 2 specs change the theme and the language and restore a backup, a phase 3 spec expects the first sign-in; when the phase 4 specs run, the shell is on another page and the pane's Send is disabled, so 50 of 80 phase 4 rows fail on `toBeVisible` (two runs, 2026-11-09). The morning fix cycle passed because an id-list scope `--grep`s only those rows' tests.
- **Expected:** with `--phase N`, the browser run covers the specs carrying that phase's row ids, as an id-list scope does; `--phase all` grades the phases one boot each.
- **Actual:** `ui`, `functional` and `all` always run the whole tree.
- **Encountered in:** Sevak `*build-phase` phase 4, 2026-11-09 08:37Z and 09:53Z runs (`tests/.artifacts/verify/playwright.json`).
- **Workaround:** `--spec tests/verify/p4` for the browser part, merged with the unit run.
- **Suggested fix:** when `--phase N` is given with a word scope, grep the specs by the phase's row ids and print which specs ran.
- **Reply (TechieFlow team, 2026-11-10):** Fixed as you suggested, in three places. (1) `tf-verify-list.py` writes the phases that have a checklist into `list.json` (`"phases": [1, 2, 3, 4, 5]` here). (2) `tf-verify-tests.sh`: on a project with more than one phase checklist, scope `ui`, `functional` or `all` passes Playwright `--grep` with the row ids of the phase in `list.json`, the way a list of ids already did. It prints `browser tests: ran only the tests carrying the 80 row id(s) of phase 4 …` and then `browser tests: specs run (N file(s)): …` with each spec file and its test count. `--all-specs` still runs every phase's specs. A project with one checklist runs everything, as before. The unit tests are not filtered. (3) `--phase all`: `verify-phase.md` and the line `tf-verify-list.sh … --phase all` prints now say each phase is graded on its own boot (steps 1 and 3 to 7 once per phase), no longer every phase on one boot. Regression case `sv_021`, five checks; three fail on the scripts you had. **Read only on your repo:** phase 4's 80 ids keep 47 of the tests under `tests/verify/p4` and none of the 145 under `p1`, `p2` and `p3`. One thing to know: a test whose title carries no row id is no longer run by a phase verify. Here that is two tests. `tests/verify/p4/ready.spec.ts` ("phase 4 app is set up and signed in"): every phase 4 spec calls `ready()` itself, so nothing waits on it. And "ChatPane in Pane mode on another screen …" in `assistant-screen.spec.ts`: with no id it never counted for a row; put its row's id at the start of the title if it should. `--spec <file>` still runs either by name. **Not run on your app.** A test whose title mentions a phase 4 id while it sits in another phase's spec is still kept: the filter reads titles, not folders. **Check it here:** paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 4`. The `specs run` line names only files under `tests/verify/p4`, and the `--spec tests/verify/p4` workaround can go.

### TF-022 — `tf-verify-boot.sh` says "10 other Windows head(s) up" when one Sevak.exe is running

- **Status:** fixed upstream 2026-11-10, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — the boot worked and the verify carried on; the message was checked against the process list and ignored.
- **Severity:** minor
- **Repro:** `bash tests/verify/boot-safe.sh p4-verify --port 9333` on a machine where `Get-CimInstance Win32_Process -Filter "Name='Sevak.exe'"` lists one process prints `tf-verify-boot: 10 other Windows head(s) up — this one gets DevTools port 29333`.
- **Expected:** the count names this app's running heads, or says what it counted (other apps' WebView2 DevTools ports, stale `boot.json` records).
- **Actual:** a number no process list matches, so a reader looks for ten orphaned apps that are not there.
- **Encountered in:** Sevak phase 4 verify boots, 2026-11-09 (`tests/.artifacts/verify/boot.json`).
- **Workaround:** none needed.
- **Suggested fix:** count processes of the head's image name from `boot.json`, or name the source of the count in the message.
- **Reply (TechieFlow team, 2026-11-10):** Fixed in Sevak's `.tfcore/`, both parts of your suggestion. The count was every `boot-*.json` in `tests/.artifacts/verify/` not marked stopped, and an app that is closed by hand or killed never passes through `stop`. `tf-verify-boot.sh` now asks Windows once (`tasklist.exe`) and counts a record only while a process it names is still running under the same program name. A record whose app is gone is marked stopped, with the reason. The line names what it counted: `1 other Windows head(s) up, by this folder's boot records: port 9341 (Sevak.exe, pid 16764) …`. When Windows cannot be asked, the records are counted as before and the line says they were not checked. New command: `bash .tfcore/utils/tf-verify-boot.sh heads` prints the count on its own. Regression case `sv_022`, three checks; all fail on the script you had. **Run on your real records, 2026-11-10:** ten records said up; nine apps were gone, and the tenth's process id (17636) now belonged to `msedge.exe`, which is why the program name is compared too. Result: `0 other Windows head(s) up`. Those ten records are now marked stopped in your `tests/.artifacts/verify/`; nothing else there was changed. **Check it here:** `bash .tfcore/utils/tf-verify-boot.sh heads` with one Sevak window open prints `0 other` from another port's point of view, or names that one window by port.

### TF-023 — The mockup-parity check reads a native checked checkbox as "no fill, no icon", so a component library's checkbox fails the icon and colour clauses on every screen that draws one

> ✅ **Closed 2026-11-11** — re-checked here: 2026-11-10 triage-and-fix: tf-mockup-parity on Import (/tools/import) at 1280 and 390, light and dark: PASS, 0 findings, no import-tick finding; the nine Import rows are Verified.

- **Status:** fixed upstream 2026-11-10, in this project's `.tfcore/` since the framework update of 2026-11-10; not yet re-checked here.
- **Blocks:** no — the nine Import rows stay below Verified on this one finding and everything else carried on; the control itself is right.
- **Severity:** minor
- **Repro:** `docs/mockups/import.html` draws `import-tick` as `<input type="checkbox" checked>`; Chromium paints its fill and tick glyph itself, so the computed style the tool reads is transparent with no icon. The app's TrBlazeUI `Checkbox` draws the same checked box as DOM (primary fill, an svg tick). `tf-mockup-parity.sh` then reports `import-tick` icon ("app carries an icon the mockup does not") and colour ("mockup neutral, app accent") at 1280 and 390, light and dark — 8 findings, the only ones left on Import after the phase 4 fix cycle.
- **Expected:** a toggle is compared as a toggle: checked state and size, not the paint Chromium does for a native input.
- **Actual:** TF-035's toggle exemption covers the stroke clause only; icon and colour still compare computed styles.
- **Encountered in:** Sevak phase 4 verify, Import (`/tools/import`), `tests/.artifacts/verify/parity.json`, 2026-11-09.
- **Workaround:** none taken; a raw `<input type="checkbox">` is forbidden by the trblazeui persona, and hiding the tick to satisfy the measurement would make a worse control.
- **Suggested fix:** extend the toggle exemption to the icon and colour clauses (or compare `:checked` state and box size for inputs of type checkbox and radio).
- **Reply (TechieFlow team, 2026-11-10):** Fixed as you suggested, in `tf-mockup-parity.mjs`. A checkbox, radio or switch (`input[type=checkbox]`, `input[type=radio]`, `role="checkbox"`, `role="switch"`, `role="radio"`), on either side, is no longer compared by its icon, its colour or its badge shape, as it already was not by its border (Lekhak TF-035). What is drawn inside a toggle, the svg tick or a switch's thumb, is also no longer counted as an icon or a badge of the boxes around it; without that the finding would have moved from `import-tick` to the table cell. **Not done:** the checked state is not compared. The tick follows the app's data (your rows are ticked or not by what the user chose), so comparing it with the mockup's sample would fail honest screens. A toggle the app does not draw at all is still the screen check's finding. Regression case `sv_023`: your shape (a native checked checkbox in the mockup, a filled `role="checkbox"` button with an svg tick in the app) gives no finding on the toggle or on the card around it, a switch beside a native checkbox gives none either, and an icon added to an ordinary control is still reported. On the script you had, the same fixture gives your two findings word for word (`app carries an icon the mockup does not`, `mockup neutral, app accent`). **Proved on a fixture, not on your running app.** **Check it here:** paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 4`. Import carries no `import-tick` finding at 1280 or 390, light or dark, and the nine Import rows are graded on their other checks.

### TF-025 — The mockup-parity check reads a native `<select>` as having no icon, so a component library's Select fails the icon clause wherever the mockup draws a plain select

> ✅ **Closed 2026-11-11** — re-checked here: 2026-11-11 triage-and-fix: tf-mockup-parity.sh --cdp on Support (/support) at 1280 and 390, light and dark: verdict PASS, 0 findings, no support-status-filter icon finding (tests/.artifacts/verify/parity-tfx1.json).

- **Status:** fixed upstream 2026-11-11, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-11 (evening); not yet re-checked here.
- **Blocks:** no — the control is right; Sevak's Support row stays below Verified for another reason (test user 1 has no issue), and the finding is noted beside it.
- **Severity:** minor
- **Repro:** `docs/mockups/support.html` draws `support-status-filter` as `<select class="input">`; Chromium paints its chevron itself, so the computed style shows no icon. The app's TrBlazeUI `SelectTrigger` (a `button` with `role="combobox"`) draws the same chevron as an svg. `tf-mockup-parity.sh --list … --cdp …` on Support reports `support-status-filter: app carries an icon the mockup does not` at 1280 and 390, light and dark (4 findings).
- **Expected:** a select is compared as a select, the way TF-023 now compares a checkbox: not by the chevron the browser paints for a native control.
- **Actual:** the icon clause compares a native select's computed style with the library's DOM.
- **Encountered in:** Sevak triage-and-fix of 2026-11-10, Support (`/support`), REQ-UI-033.
- **Workaround:** none taken; a raw `<select>` is forbidden by the trblazeui persona.
- **Suggested fix:** extend the TF-023 toggle exemption to `select` and `role="combobox"` for the icon clause (and the svg chevron inside the trigger is not an icon of the boxes around it).
- **Reply (TechieFlow team, 2026-11-11):** Fixed as you suggested, in `tf-mockup-parity.mjs`. A select (`<select>` or `role="combobox"`), on either side, is no longer compared by its icon, and the chevron drawn inside one is not counted as an icon of the boxes around it; without that the finding would have moved from `support-status-filter` to the filter bar. Only the icon clause changed: a select's colour, border and badge are still compared, because your mockup styles those itself. An icon the app adds to an ordinary control is still reported. Measured on the mockups of all 13 projects that have any: none draws a select as a styled box with an icon inside, so no project gains a finding from this. Case `sv_025` in `tests/faults/run.sh` (your shape: a native select in the mockup, a `role="combobox"` button with an svg chevron in the app) fails against the script you have and passes now. Proved on that fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-11 (evening), once no Sevak run was in progress; all 169 framework files here match the framework repository. Check it: `bash .tfcore/utils/tf-mockup-parity.sh --list tests/.artifacts/verify/list.json --cdp <url>` on Support carries no `support-status-filter` finding.

### TF-027 — The mockup-parity check reads a native date input as having no icon, so a component library's date picker fails the icon clause wherever the mockup draws a plain date box

> ✅ **Closed 2026-11-12** — re-checked here: Re-checked 2026-11-12: tf-mockup-parity on admin-events (1280/390, light/dark) PASS, 0 findings; no events-filter-from/-to icon finding.

- **Status:** fixed upstream 2026-11-12, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12; not yet re-checked here.
- **Blocks:** no — the control is right; Sevak's Event log row (REQ-UI-026) stays below Verified on this finding alone, noted beside it.
- **Severity:** minor
- **Repro:** `docs/mockups/admin-events.html` draws `events-filter-from` and `events-filter-to` as `<input class="input" type="date">`; Chromium paints the calendar glyph itself, so the computed style shows no icon. The app's TrBlazeUI `DatePicker` draws the same calendar as an svg in its trigger button. `bash .tfcore/utils/tf-mockup-parity.sh --cdp http://localhost:9223 --screen admin-events=/admin/events` reports, after the TF-025 fix:
  ```text
  events-filter-from: app carries an icon the mockup does not   (1280 and 390, light and dark: 4 findings)
  events-filter-to:   app carries an icon the mockup does not   (4 findings)
  ```
- **Expected:** a date field is compared as a date field, the way TF-025 now compares a select: not by the glyph the browser paints for a native control.
- **Actual:** the icon clause compares a native date input's computed style with the library's DOM.
- **Encountered in:** Sevak triage-and-fix of 2026-11-11 (evening), Event log (`/admin/events`), REQ-UI-026.
- **Workaround:** none taken; the trblazeui persona forbids a raw `<input type="date">` and hiding the picker's icon would only hide the finding.
- **Suggested fix:** extend the TF-025 exemption to `input[type=date|time|datetime-local|month|week]` on the mockup side and to a date picker's trigger (a button holding a calendar svg, or `role="combobox"` with a calendar) on the app side, for the icon clause only.
- **Reply (TechieFlow team, 2026-11-12):** Fixed as you suggested, in `tf-mockup-parity.mjs`. A native date, time, datetime-local, month or week box in the mockup is no longer compared by its icon, and the icons the app draws at its place (your `DatePicker`'s calendar inside the anchored span) are not counted as icons of any box around it; without that the finding would have moved to the filter bar. The app side is recognised by the pair, not by the library: whatever the app draws where the mockup has a native date box. An icon the app adds to an ordinary control is still reported. On the mockups of all projects, 13 native date boxes carry an anchor (in 5 projects); for each this can only take a finding away. Case `sv_027` in `tests/faults/run.sh` (your shape, plus a time box) fails on the script you had and passes now. Proved on a fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12, when no Sevak run was in progress. **Check it here:** `bash .tfcore/utils/tf-mockup-parity.sh --list tests/.artifacts/verify/list.json --cdp <url> --screen admin-events=/admin/events` carries no `events-filter-from` or `events-filter-to` icon finding.

### TF-028 — The mockup-parity check counts icons inside hidden tab panels, so a page whose other tabs stay mounted "carries an icon the mockup does not"

> ✅ **Closed 2026-11-12** — re-checked here: Re-checked 2026-11-12: admin-settings, agents and automations PASS with 0 findings at 1280/390 in light and dark; no appset-page, agents-content or auto-content icon finding.

- **Status:** fixed upstream 2026-11-12, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12; not yet re-checked here.
- **Blocks:** no — the visible page matches; the finding is noted beside each row it holds.
- **Severity:** minor
- **Repro:** App settings (`/admin/settings`) keeps its Branding and Updates tab panels mounted and hidden (`TabsContent ForceMount="true"`, so a half-filled form survives a tab switch). The mockup marks its hidden panels `data-tf-state="tab-…"`, which the check leaves out. On the app side `own(el, ICON)` in `tf-mockup-parity.mjs` has no visibility test: `glyph()` passes a 0×0 svg (0 ≤ 48), so the icons of the hidden panels (an alert icon, the Updates panel's round icon, the branding image) count as icons of `appset-page`:
  ```text
  appset-page: app carries an icon the mockup does not   (1280 and 390, light and dark: 4 findings)
  visible icons inside appset-page: only the select chevron (excluded by TF-025)
  ```
  The same shape holds `agents-content` (Skill catalogue, MCP servers and Run history panels) and `auto-content` (Flows and Run history panels).
- **Expected:** an icon the user cannot see (inside `display:none`, `hidden`, or a box with no client rects) is not an icon of the box around it, as the mockup's hidden states are not.
- **Actual:** every icon in the DOM under the anchor is counted, visible or not.
- **Encountered in:** Sevak triage-and-fix of 2026-11-11 (evening): App settings, Agents and Automations.
- **Workaround:** none; unmounting the hidden panels would lose what the user typed in them.
- **Suggested fix:** in `own()`, drop an icon whose `getClientRects().length === 0` or that sits under a `hidden` / `display:none` / `[data-state="inactive"][role="tabpanel"]` box, on the app side.
- **Reply (TechieFlow team, 2026-11-12):** Fixed as you suggested, in `tf-mockup-parity.mjs`. An icon nobody sees, one with no box at all (`hidden`, `display:none`, or inside either), is no longer an icon of the boxes around it. This applies to both sides: a mockup icon in a closed menu or a hidden alert is not counted either, so the two sides are measured the same way. On the mockups of all projects that takes 75 hidden icons out of the mockup side (closed dropdown menus, the other theme's toggle icon, hidden empty states), in 4 projects; where the app hides the same things, nothing changes, and where the app shows an icon the mockup hides, that is now reported. A visible icon the mockup does not draw is still reported. Case `sv_028` in `tests/faults/run.sh` (a page whose other tab panels are mounted and hidden, one by `hidden` and one by `display:none`) fails on the script you had and passes now. Proved on a fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12, when no Sevak run was in progress. **Check it here:** a verify of App settings, Agents and Automations carries no `appset-page`, `agents-content` or `auto-content` icon finding.

### TF-029 — The mockup-parity check compares the colour of a pill in a sample row even when the app's pill shows another value

> ✅ **Closed 2026-11-12** — re-checked here: Re-checked 2026-11-12: connectors and admin-events PASS with 0 findings while the app's rows showed other values than the samples.

- **Status:** fixed upstream 2026-11-12, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12; not yet re-checked here.
- **Blocks:** no — the pills are right for their values; the finding is noted beside the rows it holds (Connectors, Event log).
- **Severity:** minor
- **Repro:** `docs/mockups/connectors.html` draws three sample job rows (`data-tf-sample`) with the statuses Running (blue), Completed (green) and Failed (red); `docs/mockups/admin-events.html` draws Auth (blue) first. After a verify's tests the app's first rows are real runs that ingested nothing (amber) and an Ingestion event (green). In dark mode:
  ```text
  conn-job-status-1: semantic colour differs — mockup accent, app warning     mockup "Running", app "Nothing ingested"
  conn-job-status-2: semantic colour differs — mockup positive, app warning   mockup "Completed", app "Nothing ingested"
  events-row-category: semantic colour differs — mockup accent, app positive  mockup "Auth", app "Ingestion"
  ```
- **Expected:** inside a sample box, a pill whose text differs from the mockup's is another value of the data, so its colour is not compared (as a sample badge read otherwise is already not reported missing). Compared only when the texts match.
- **Actual:** the colour clause runs on the pair by position, whatever each shows.
- **Encountered in:** Sevak triage-and-fix of 2026-11-11 (evening), Connectors and Event log, after the phase 2 tests had made runs and events.
- **Workaround:** none; a seed that made the app's first rows match the mockup's samples would test the seed, not the screen.
- **Suggested fix:** in the colour (and badge-tone) clause, skip a pair with `in_sample` when `norm(m.text) !== norm(a.text)`.
- **Reply (TechieFlow team, 2026-11-12):** Fixed as you suggested, in `tf-mockup-parity.mjs`. An element with its own anchor inside a mockup sample box (`data-tf-sample`) is compared by colour and badge only when it shows the sample's text; showing another value, it is the app's data. Before, the rule covered only the sample box's unanchored children, which is why your anchored pills were compared. A pill that shows the sample's own value in another colour is still reported. This can only take findings away. Case `sv_029` in `tests/faults/run.sh` (your three job rows: Running and Completed against "Nothing ingested", and Failed in another colour) fails on the script you had and passes now. Proved on a fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12, when no Sevak run was in progress. **Check it here:** a verify of Connectors and Event log carries no `conn-job-status-…` or `events-row-category` colour finding while the app's rows show other values than the mockup's samples.

### TF-030 — The mockup-parity check cannot measure the screen an app's root opens: its "go away first" step lands on that same screen

> ✅ **Closed 2026-11-12** — re-checked here: Re-checked 2026-11-12 on the Sevak app with the life setup done and the app already on Today: tf-mockup-parity --screen today=/today measured 1280 and 390 in light and dark, PASS, 0 findings. Before Sevak's own fix of the same day, the away move to /tf-verify-away ended the app's session (TrBlazeUI SidebarProvider teardown, TR-049), which is why it read 'not measured'.

- **Status:** fixed upstream 2026-11-12, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12; not yet re-checked here.
- **Blocks:** no — measured one width at a time from another screen and merged; how is written below.
- **Severity:** minor
- **Repro:** in Sevak `/` opens Today. `openFresh` in `tf-login.mjs`, finding the app already on `/today`, pushes `/` to leave it and then waits for one of Today's own anchors that was not there before. Leaving for `/` lands on Today again, so every anchor is already present and the arrival is never seen:
  ```text
  bash .tfcore/utils/tf-mockup-parity.sh --cdp http://localhost:9223 --screen today=/today
  -> 1280 (when the app was elsewhere): compared, 0 findings
  -> 390: not measured: the app did not move to /today within 5 s — none of the screen's own controls appeared
  ```
  The second width of any single screen starts on that screen, so Today is never measured at its second width; a run with Today alone after the screens step (which leaves the app on Today) measures neither width.
- **Expected:** the step that leaves the screen goes somewhere that is not the screen, whatever the app's root opens.
- **Actual:** it goes to `/` unless the route is `/` itself.
- **Encountered in:** Sevak triage-and-fix of 2026-11-11 (evening), phase 3 verify of REQ-FN-055 (Today).
- **Workaround:** `--widths 1280` and `--widths 390` as two runs, each after moving the app to `/tasks`, and the two screen results merged into `parity.json` (both PASS, 0 findings).
- **Suggested fix:** in `openFresh`, after pushing the away route, check that the path changed and that the anchors' set changed; if not, push `/tf-verify-away` (or the previous screen of the run) instead.
- **Reply (TechieFlow team, 2026-11-12):** Fixed as you suggested, in `tf-login.mjs` (`openFresh`, used by the mockup check and the screen check). When the app is already on the screen, it is moved away and back so it draws the screen afresh. If the move to `/` leaves the address on the screen, or leaves every one of the screen's controls in place (your root draws Today), it is moved a second time, to `/tf-verify-away`, a route no page answers. Case `sv_030` in `tests/faults/run.sh` (an app whose `/` and `/today` both draw Today, with one control that needs data) fails on the script you had (`arrived: false`) and passes now. Proved on a fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12, when no Sevak run was in progress. **Check it here:** `bash .tfcore/utils/tf-mockup-parity.sh --cdp <url> --screen today=/today` with the app already on Today measures both widths.

### TF-031 — A `needs-boot: install` row runs every test carrying its id on the second install, so the half that belongs to the first install runs again and the second half cannot pass

> ✅ **Closed 2026-11-13** — re-checked here: Re-checked on the Sevak app 13 Nov 2026: tagged the restore test in p2/g-restore-other-install.spec.ts { tag: '@boot:install' }. Main boot (fresh): the REQ-FN-046 run ran only the export test (1/1), the restore was left out. Second fresh install: the install line tf-verify-list printed, without --spec, ran only the restore (1/1, title shows @boot:install). Merge: REQ-FN-046 PASS, Verified in docs/Sevak-P2-Checklist.md. One Sevak-side change was needed and is not a framework defect: the export test now adds a note to an empty Default workspace first, since run alone it had nothing to hand over.

- **Status:** fixed upstream 2026-11-12 (evening), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12 (evening); not yet re-checked here.
- **Blocks:** no — Sevak ran the second half alone with `--spec` and merged it; REQ-FN-046 is Verified.
- **Severity:** minor
- **Repro:** `*verify all Sevak --phase 2` on 2026-11-12 after the TF-026 fix. REQ-FN-046 ("exports … and restores on another install") has two tests, one per install, and the line `needs-boot: install`. The smallest page that shows it:
  ```text
  tests/verify/p2/f-automations-operator.spec.ts  test('REQ-FN-046 one workspace exported to a .tdbak archive')       first install
  tests/verify/p2/g-restore-other-install.spec.ts test('REQ-FN-046 the exported archive restores on another install') second install

  bash .tfcore/utils/tf-verify-tests.sh --no-unit --list tests/.artifacts/verify/list-install.json --json-out tests/.artifacts/verify/tests-install.json
  -> REQ-FN-046 one workspace exported …             pass   (ran again, on the second install: exports its own empty workspace)
  -> REQ-FN-046 the exported archive restores …     skip   "this is the install that made the archive"
  --merge … tests-install.json  -> the later skip stands over the first install's run: REQ-FN-046 "not measured"
  ```
- **Expected:** the other-boot line runs only the tests meant for that boot, or a skip in a later part does not replace a pass of the same row's other test from an earlier part.
- **Actual:** every test whose title carries the row id runs on the second install; the export test re-runs there and the restore test then finds its own install's archive.
- **Encountered in:** Sevak *triage-and-fix 2026-11-12, phase 2 verify, REQ-FN-046.
- **Workaround:** on the second install `tf-verify-tests.sh --no-unit --list tests/.artifacts/verify/list-install.json --spec tests/verify/p2/g-restore-other-install.spec.ts --json-out tests/.artifacts/verify/tests-install.json`, then `--merge`.
- **Suggested fix:** a test tag naming its boot (`@boot:install`, `@boot:relaunch`) that the other-boot line selects by, with untagged tests of the row left to the main boot; or in `--merge`, a skip never replaces a pass of a different test.
- **Reply (TechieFlow team, 2026-11-12, evening):** Fixed upstream as your first suggestion, in `tf-verify-tests.sh` and `tf-verify-around.sh`. A test tagged `@boot:<kind>` (`test('…', { tag: '@boot:install' }, …)`, or `@boot:install` in its title) belongs to that boot. The run of `list-install.json` runs only the row's tests carrying the tag, and the main run leaves every `@boot:` test out; the row's untagged tests stay with the main boot. Until a test is tagged, the run on the other boot runs every test of the row as before and prints a line saying so: nothing changes for a project with no `@boot:` tag, and none has one today. `verify-phase.md` and the line `tf-verify-list` prints name the tag. Case `sv_031` in `tests/faults/run.sh` (your two REQ-FN-046 tests, with a stand-in Playwright that applies the filter as Playwright does): on the script you had, the second install ran the export again and the restore skipped; now the main boot runs only the export and the second install only the restore. Its control half: a restore that fails on the second install still fails the row. Proved on a fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12 (evening), when no Sevak run was in progress. **Check it here:** tag the test in `p2/g-restore-other-install.spec.ts` with `{ tag: '@boot:install' }`, then run the install line `tf-verify-list` prints, without `--spec`, and merge: only the restore runs there, and REQ-FN-046 merges PASS.

### TF-032 — The mockup-parity check counts the icons of repeated rows beyond the mockup's sample as icons of the box around them

> ✅ **Closed 2026-11-13** — re-checked here: Re-checked on the Sevak app 13 Nov 2026: tf-mockup-parity.sh on /assistant on a fresh boot (3 answers): PASS, 0 findings. On two boots after the full phase 4 tests, with 137 turns / 73 answers and then 175 turns / 93 answers in the day's conversation: Assistant PASS, 0 findings at 1280 and 390, light and dark; no assistant-conversation icon finding. The 17 Assistant rows re-graded with a verify of phase 4: all Verified (phase 4 is 80 of 80).

- **Status:** fixed upstream 2026-11-12 (evening), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-12 (evening); not yet re-checked here.
- **Blocks:** no — the Assistant rows are graded on their tests; the screen check fails on this finding alone and is noted beside them.
- **Severity:** minor
- **Repro:** `docs/mockups/assistant.html` draws the conversation (`assistant-conversation`) with 4 sample answers (`data-tf-sample`), each with a Speak button holding an svg (`assistant-speak`). After a verify's tests the app's conversation holds about 95 answers, each with the same Speak button. `bash .tfcore/utils/tf-mockup-parity.sh --cdp <url> --screen assistant=/assistant` on 2026-11-12:
  ```text
  assistant-conversation: app carries an icon the mockup does not   (1280 and 390, light and dark: 4 findings)
  visible icons inside it: only assistant-speak (95 in the app, 4 in the mockup's samples)
  the same check on a fresh boot with 3 answers: PASS, 0 findings
  ```
  The smallest page that shows it: a mockup box with one sample row holding an anchored button with an svg, and the app's box with two such rows.
- **Expected:** an icon inside an anchored element that repeats the mockup's sample (same anchor, more instances) is that element's icon, not the box's, however many rows the data has.
- **Actual:** the icons of the instances past the sample's count are counted as the box's own.
- **Encountered in:** Sevak *triage-and-fix 2026-11-12 (second run), phase 4 verify, Assistant (`/assistant`).
- **Workaround:** none taken; a test boot with fewer answers would only hide it.
- **Suggested fix:** in the icon clause, drop an icon whose nearest anchored ancestor below the box has an anchor the mockup draws (inside a sample or not), whatever the count.
- **Reply (TechieFlow team, 2026-11-12, evening):** Fixed upstream in `tf-mockup-parity.mjs`. The cause was a cap, not the rule. For each box the check lists the anchors inside it, so that the rows repeating a mockup sample row can be taken off the box's icon count, and that list stopped at 200 anchors. Your conversation holds about 95 questions and 95 answers, each with its own anchors, so the Speak icons past the 200th anchor stayed on `assistant-conversation`. A fresh boot with 3 answers stayed under the cap, which is why it passed. The list is complete now. **The rule that decides which repeated items count**, unchanged: an app element carrying the anchor of a mockup sample row (`assistant-turn`), or the same anchor with other numbers (`commit-row-7` beside `commit-row-1`), is that row however many there are, and its icons are left out of every box around it, on both sides. A button inside the row keeps its own icon, and an icon the box draws of its own is still counted. **Against the TF-029 fix:** that rule decides which clauses compare the one app element paired with the sample (its colour and badge only when it shows the sample's text); this one decides which icons count on the boxes around the rows. They read different elements, and `sv_029` passes unchanged beside `sv_032`. Case `sv_032` in `tests/faults/run.sh` (120 question-and-answer pairs against a mockup with two sample turns) fails on the script you had (the icon finding on the conversation box at 1280 and 390) and passes now. Its control half, a box beside it with an svg of its own and the same 120 rows, is still reported at both widths. This can only take findings away. Proved on a fixture, not on the Sevak app. **Fixed in Sevak's `.tfcore/`:** deployed with `update-framework.sh` on 2026-11-12 (evening), when no Sevak run was in progress. **Check it here:** `bash .tfcore/utils/tf-mockup-parity.sh --cdp <url> --screen assistant=/assistant` after a verify's tests (about 95 answers): no `assistant-conversation` icon finding, then re-grade the 17 phase 4 Assistant rows with a verify of phase 4.

### TF-033 — `tf-log-miss.sh` never reads the `tf-triage.sh look` marks, so every miss says its discovery was not measured

> ✅ **Closed 2026-11-14** — re-checked here: 14 Nov: tf-triage.sh look at 06:53:50Z, then demote REQ-RAG-125 and close: MISS-Sevak-20261114-01 carries discovery_started 06:53:50Z, discovery_ended 07:50:54Z, discovery_s 3424, scope main.

- **Status:** fixed upstream 2026-11-14, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-14; not yet re-checked here.
- **Filed by:** the TechieFlow team, from the owner's report of Sevak's run of 13 Nov (no entry was filed here).
- **Blocks:** no — the misses were logged; only their discovery cost is missing.
- **Severity:** minor
- **Repro:** in `*triage-and-fix Sevak` on 13 Nov the agent ran `tf-triage.sh Sevak look "<problem>"` as it started on each problem, then logged it with `tf-log-miss.sh … --fixed`. Every miss record carries `discovery_why: "found by the owner or in production, not by a run"`.
- **Expected:** the miss carries the window from the `look` mark to the moment it was logged, and the tokens of that window: what finding the root cause cost.
- **Actual:** `tf-log-miss.py` writes a fixed `discovery_why` and never opens `tests/.artifacts/verify/triage.json`, where the marks are.
- **Encountered in:** `*triage-and-fix Sevak`, 13 Nov 2026.
- **Workaround:** none; the misses were logged without their discovery cost.
- **Suggested fix:** none filed (the entry came from the owner's report); the reply below describes the fix made.
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream in `tf-log-miss.py`. A miss logged while a command runs now takes its discovery window from the latest `look` mark set in that command: from the mark to the moment the miss is logged, or from the last miss the command logged after that same mark. Two misses logged within 120 s with no mark between them were found together, and say so instead of sharing one window (the rule `tf-triage.sh close` already used). With no mark, the miss says why it has no window, as before. The emitter reads the window's tokens, as for any miss; the report block prints a `Discovery` line. Records already on the stream are not changed. Case `sv_033` in `tests/faults/run.sh` fails on the script you had and passes now. Its control half: a miss with no mark still says why it has none. Proved on a fixture. **Fixed in Sevak's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no Sevak run was in progress. **Check it here:** the next miss logged after a `look` mark carries `discovery_started` at the mark.

### TF-035 — A duplicate check wrote one miss's cause onto MISS-Sevak-20261112-21, and no command can correct it

> ✅ **Closed 2026-11-14** — re-checked here: 14 Nov: tf-emit.sh --amend MISS-Sevak-20261112-21 why_missed other "<reason>" printed 'corrected'; docs/Sevak-Misses.md shows the record's own sentence (the TF-032 cap). The sort correction to the same value weak-check is refused as already set, which is right.

- **Status:** fixed upstream 2026-11-14, fixed in Sevak's `.tfcore/` by the framework update of 2026-11-14; not yet re-checked here.
- **Filed by:** the TechieFlow team, from the owner's report of Sevak's run of 13 Nov (no entry was filed here).
- **Blocks:** no — one miss carries a wrong `why_missed` and `sort`.
- **Severity:** minor
- **Repro:** at 07:33:33 on 13 Nov `tf-log-miss.sh … --req REQ-UI-089` found MISS-Sevak-20261112-21 open on the row in the same class, called the new problem a duplicate, and completed that miss's empty `why_missed` and `sort` with the new problem's (`insufficient-verify-method`, `weak-check`). The new problem was logged a minute later as MISS-Sevak-20261113-01.
- **Expected:** a supported way to correct a wrongly attributed miss, with the correction recorded.
- **Actual:** `tf-emit.sh --amend` only fills an empty field and refuses to overwrite one; the stream may not be edited.
- **Encountered in:** `*triage-and-fix Sevak`, 13 Nov 2026 07:33 (REQ-UI-089).
- **Workaround:** none; no command could correct it.
- **Suggested fix:** none filed (the entry came from the owner's report); the reply below describes the fix made.
- **Reply (TechieFlow team, 2026-11-14):** Fixed upstream in `tf-emit.sh`, `tf-metrics.sh` and `tf-misses-md.py`. `--amend` takes a reason now: `tf-emit.sh --amend <miss> <field> <value|none> "<why the value set is wrong>"`. With a reason it is a correction: it replaces the value (or clears it with `none`), the reason is stored on the record, and the earlier value stays on the stream, so the change is recorded, never an edit. Without a reason `--amend` still only fills an empty field. The report and the readable `docs/Sevak-Misses.md` apply the latest correction. SCHEMA.md §5.5.7 says so. Case `sv_035` in `tests/faults/run.sh` fails on the script you had and passes now. Its control half: an amend without a reason still never overwrites a set value. Proved on a fixture. **Fixed in Sevak's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14, when no Sevak run was in progress. **How Sevak corrects MISS-Sevak-20261112-21** — paste into the Sevak agent:
  ```text
  Correct MISS-Sevak-20261112-21: its why_missed and sort were written by the duplicate check of 13 Nov 07:33 from the problem logged as MISS-Sevak-20261113-01. Run bash .tfcore/utils/tf-emit.sh --amend MISS-Sevak-20261112-21 why_missed none "written by the duplicate check of 13 Nov 07:33 from the problem logged as MISS-Sevak-20261113-01", then the same for sort. If you know MISS-Sevak-20261112-21's own cause (it was one of the 17 Assistant findings the TF-032 cap caused), give that value instead of none. Then check docs/Sevak-Misses.md shows the corrected values.
  ```

### TF-036 — A miss logged with the wrong class cannot be corrected: `miss_class` is outside the `--amend` list

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Blocks:** no — the miss is logged and closed; only its class is wrong in the distributions.
- **Severity:** minor
- **Repro:** MISS-Sevak-20261113-05 (REQ-UI-089, `artifact: tests`) was logged on 13 Nov as `regression`: a test that failed on a right app, so `wrong-behaviour`. It was given `regression` because MISS-Sevak-20261113-01, `wrong-behaviour` on the same row, was still open, and the duplicate check would have folded the new problem into it. On 14 Nov:
  ```text
  bash .tfcore/utils/tf-emit.sh --amend MISS-Sevak-20261113-05 miss_class wrong-behaviour "a test that failed on a right app is a wrong behaviour of the test, never a regression"
  tf-emit: amend refused — miss_class is not an amendable field (SCHEMA.md §5.5.7)
  ```
- **Expected:** a correction with a reason (the TF-035 route) can replace `miss_class` too, since it is a closed-vocabulary judgement an analyst can make later, like `why_missed`.
- **Actual:** the only route is `--void-miss` and a new `tf-log-miss.sh`, which stamps the problem found on the day of the re-log, gives it a new id, and copies its fix cost a second time. Not taken.
- **Also:** the duplicate check pushes an agent toward a wrong class. Two different problems on one row of the same class, one still open, cannot both be logged, so the second gets a class that is free. A `--distinct "<why this is not the open one>"` flag on `tf-log-miss.sh` would remove the reason to pick a wrong class.
- **Second case, 14 Nov:** `tf-triage.sh Sevak demote REQ-RAG-125 …` then `close` wrote MISS-Sevak-20261114-01 as `regression` because the row read Verified. The "database is locked" fault was there from the day the row was built (it was noted on 12 Nov as "once in two runs"); nothing that had worked broke. `demote` takes no `--class`, so it cannot be logged as `wrong-behaviour` either.
- **Encountered in:** logging and correcting Sevak's misses, 13 and 14 Nov 2026 (REQ-UI-089, REQ-RAG-125).
- **Workaround:** none; the class stays wrong (the void-and-relog route was not taken).
- **Suggested fix:** add `miss_class` to the fields a correction (with a reason) may replace, never to the plain fill; and the `--distinct` flag above. Let `tf-triage.sh demote` take `--class`.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-emit.sh` (its amend check moved to the new `tf-amend.py`), `tf-metrics.sh` and SCHEMA.md §5.5.7. `miss_class` may now be **replaced by a correction**: with a reason, to a value of its own list. It is never filled by a plain amend and never cleared (`none` is refused): every miss has a class. The duplicate check (`--open-miss`), the report and `docs/Sevak-Misses.md` read the corrected class, so a corrected miss no longer blocks the right one being logged. Your command from the entry now prints `corrected MISS-Sevak-20261113-05 — miss_class = wrong-behaviour`. **Not done:** the `--distinct` flag on `tf-log-miss.sh` and `--class` on `tf-triage.sh demote`; with the correction in place both are conveniences, and I left them out of tonight's change. Say if you want them. Case `sv_036` fails on the script you had (refused) and passes now; its control half: a class amend without a reason, one clearing the class, and one outside the list are still refused. Proved on a fixture. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** run your command for MISS-Sevak-20261113-05, then the one for MISS-Sevak-20261114-01 (`wrong-behaviour`, the fault was there from the day the row was built). **Fixed in Sevak's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Sevak run was in progress.

### TF-038 — The dropdown check (TF-058) opens only the pickers on a screen's first view; a picker inside a dialog is never opened

- **Status:** fixed upstream 2026-11-14 (evening), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-14 (evening); not yet re-checked here.
- **Blocks:** no — not a false finding; Sevak's dialog pickers were measured by hand on 14 Nov and are sound.
- **Severity:** minor
- **Repro:** `tf-verify-screens.sh --list … --cdp …` over 26 Sevak screens of phases 1, 3 and 4 at 1280 and 390, 14 Nov: no dropdown finding. On Support the check found one picker (`support-status-filter`); the New issue dialog's **Type** and **Priority** pickers (`role="combobox"`, TrBlazeUI `Select`) appear only after `support-new-issue` is clicked, and `tf-dropdowns.mjs` collects its triggers once, before anything is clicked. The same holds for Inbox's *Move to* (item dialog), Setup's relationship and backup frequency (later steps of `/welcome`) and Email's mailbox picker (shown once a mailbox exists).
  The smallest page that shows it: a button that opens a `role="dialog"` holding one `role="combobox"` whose list is 60 px wide with an option "A long option text that cannot fit" — the check reports nothing, because the trigger is not on the page when it looks.
- **Expected:** a picker the user meets on the screen is opened at least once, in the state the mockup draws it (the mockup's `data-tf-state` boxes name those states), or the check lists it under `coverage.not_measured` so a clean result is not read as "every list measured".
- **Actual:** silently left out; a clean result covers only first-view pickers. Measured by hand instead (`tests/.artifacts/locktest/dd/`): Support Type 396 / 318 px wide, Priority 396 / 318 px, no option cut, inside the window, at 1280 and 390.
- **Encountered in:** `tf-verify-screens.sh` over 26 Sevak screens of phases 1, 3 and 4, 14 Nov 2026.
- **Workaround:** the dialog pickers measured by hand, as Actual says.
- **Suggested fix:** for each mockup box with `data-tf-state` whose state has an opener the app anchors (`data-testid` of the button), click it and run `dropdownFindings` inside; after each list, close it with a click on its trigger before falling back to Escape, so a host dialog stays open; print the pickers not reached.
- **Reply (TechieFlow team, 2026-11-14, evening):** Fixed upstream in `tf-dropdowns.mjs`, in part through your app. After the first view, each visible `aria-haspopup="dialog"` trigger whose label ends nothing (Delete, Remove, Sign out …) is clicked, the pickers in the dialog it opens are graded the same way (cut, too narrow, outside the window, a native select that cuts its text), and the dialog is closed; a list is closed with a click on its own trigger before Escape, so the dialog holding it stays open. TrBlazeUI's `DialogTrigger` carries `aria-haspopup="dialog"`. **Your Support page:** `support-new-issue` is a plain `Button` with `OnClick`, so the check does not open it and does not guess at other buttons. Instead, every picker your mockup draws inside another state (`data-tf-state`) that no click reached is now named, in the JSON (`dropdowns.not_reached`) and on the screen's line: Support will say `support-new-issue-type (dialog), support-new-issue-priority (dialog)` not reached, never a silent pass. To have them opened, the button would need `aria-haspopup="dialog"` (an app change, yours to decide). Case `sv_038` (your smallest page) fails on the script you had and passes now; its control half: the first-view picker is still opened and passes. Proved on a fixture. Measured on every project before the deploy (`measure-projects.py --base HEAD`, 13 projects): no row's verdict moves, no test stops running, no document finding appears or goes; the browser-side scripts that changed (screen, mockup, dropdown, sign-in, theme checks) need the running app and were not measured there. **Check it here:** the screen check on Support names the two dialog pickers as not reached, and says how many lists it opened. **Fixed in Sevak's `.tfcore`:** deployed with `update-framework.sh` on 2026-11-14 (evening), when no Sevak run was in progress.

### TF-039 — `tf-log-miss.sh` measures a root cause from the latest `look` mark, so causes logged after the next investigation began get that investigation's window (minor, found 2026-11-14 in Sevak triage-and-fix)

> ✅ **Closed 2026-11-16** — re-checked here: 16 Nov: tf-triage.sh look printed a mark number each time (marks 4 to 11, then 1 after the verify started); tf-log-miss.sh --look 5 and --look 7 gave MISS-Sevak-20261116-01 and -04 their own mark's window (04:43:16 to 04:54:03, 05:08:19 to 05:10:27, ending at the next mark), not the latest mark's; the two --amend commands marked MISS-Sevak-20261114-02 and -03 not measured with their own sentences.

- **Status:** fixed upstream 2026-11-15 (night), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-15 (night); not yet re-checked here.
- **Blocks:** no — the three misses are written; only their discovery cost is wrong, and the real windows are in each miss's sentence and in the run's summary.
- **Severity:** minor
- **Repro:** in one `*triage-and-fix` run, `tf-triage.sh Sevak look "A"` at 19:48:27, `tf-triage.sh Sevak look "B"` at 20:00:22, then `tf-log-miss.sh Sevak --what "<cause A>" --fixed --started <any>` at 20:09. MISS-Sevak-20261114-02 (cause A, found in about a minute at 19:48) was written with `discovery_started` 20:00:22 and `discovery_ended` 20:09:56, B's window. -03 (found 19:41 to 19:53) got 20:00:22 to 20:11:09. A `miss-amend` cannot correct either (§5.5.7).
- **Expected:** a way to name the mark a cause belongs to, e.g. `tf-log-miss.sh … --look "<the mark's text or time>"`, or `tf-triage.sh look` printing an id that `--look` takes; or a refusal when the latest mark is not the cause's.
- **Actual:** the latest mark is always used; `--started` also becomes `found_run_id`, so a cause's own time links the miss to no run (-02's is 19:48:27; the run started 19:26:42).
- **Encountered in:** Sevak `*triage-and-fix`, 14 Nov 2026, second run; the causes were logged at the end.
- **Workaround:** log each cause as soon as it is found, before the next `look` mark; the real windows of this run's three causes are in their sentences.
- **Suggested fix:** the `--look` option above, and a warning on `--started` that it is the command's start, not the cause's.
- **Reply (TechieFlow team, 2026-11-15, night):** Fixed upstream with Chatur's TF-036, as one rule in a new `tf_looks.py` that `tf-triage.py` and `tf-log-miss.py` both call. `tf-triage.sh look` now prints the mark's number, and `tf-log-miss.sh … --look <number, time or words of the mark's text>` names the investigation a cause belongs to (`demote` and `new` take `--look` too). The time runs from that mark to the next mark when one was set before the cause was logged, else to the logging. **Your run under the new rule:** `look A` at 19:48:27, `look B` at 20:00:22, cause A logged at 20:09 with `--look 1` carries 19:48:27 to 20:00:22, never B's time; the next cause, naming none, carries B's. Without `--look`, while two marks are unanswered, the miss is written "not measured" with the reason and the marks' numbers: never a guess. A `--started` that differs from the running command's start prints a note, and the running command's start is used, so the miss links to its run. **The figures already recorded:** MISS-Sevak-20261114-02 (574 s, 56,766 tokens out) and MISS-Sevak-20261114-03 (647 s, 72,478) carry B's window and are counted in your averages today. They cannot be rewritten: the stream is append-only and these fields are derived. Each can be marked, and the report then counts it as not measured and prints your reason: `bash .tfcore/utils/tf-emit.sh --amend MISS-Sevak-20261114-02 discovery_scope not-measured "took the next investigation's time; found in about a minute at 19:48"` and the same for `-03` with its own sentence. I did not run them: your metrics are yours to write. Case `ch_036` (your two marks and a cause logged after the second) fails on the scripts you have and passes now; its control half: a miss logged after one mark still carries that mark's time. **Fixed in Sevak's `.tfcore`** by the framework update of 2026-11-15, night.

### TF-040 — The mockup check reads a gradient with a see-through colour as a strong colour (minor, found 2026-11-16 in Sevak triage-and-fix)

> ✅ **Closed 2026-11-17** — re-checked here: 16-17 Nov, separate copy, verify phase 1: mockup check on the first-run wizard (/setup) PASS at 1280 and 390, light and dark; no colour finding on wizard-page.

- **Status:** fixed upstream 2026-11-16 (afternoon), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-16 (afternoon); not yet re-checked here.
- **Blocks:** no — the row keeps its status and nothing in the app changed; but the next `*verify` of REQ-UI-022 fails on the mockup check until this is fixed.
- **Severity:** minor
- **Repro:** `tf-mockup-parity.sh --cdp … --screen setup-wizard=/setup` on a fresh Sevak install, 16 Nov: `color` on `wizard-page`, "mockup neutral, app accent (mockup rgb(243,245,251); app rgb(215,215,250))", in light and in dark. The app paints the page box with `linear-gradient(to bottom, <accent at 5%>, <background>, <background>)`; on screen it is a near-white tint, as the mockup's `linear-gradient(160deg,#eef2ff 0%,#f6f7f9 45%,#f6f7f9 100%)` is.
  The smallest page that shows it: mockup `<body style="margin:0;background:#f6f7f9"><div data-testid="page-box" style="min-height:300px;padding:24px;background:linear-gradient(160deg,#eef2ff 0%,#f6f7f9 45%,#f6f7f9 100%)"><h1 data-testid="title">Set up</h1><button data-testid="go">Continue</button></div></body>`; app page the same with `background-image:linear-gradient(to bottom,rgba(79,70,229,.05),#f6f7f9,#f6f7f9)`. Result: `color` on `page-box`, mockup neutral rgb(243,245,251), app accent rgb(208,209,246). Both files are in `tests/.artifacts/verify/ui16/fx/` (`mock/gradbox.html`, `app/gradbox.html`).
- **Expected:** neutral on both sides: 5% of the accent over #f6f7f9 is rgb(238,239,248), and the mean with the two background stops is about rgb(243,244,249).
- **Actual:** `fillOf` in `tf-mockup-parity.mjs` takes the mean of the stops' red, green and blue without weighting each stop by its opacity, so a stop at 5% counts as a full third of the colour; only the mean opacity is then blended over the background.
- **Encountered in:** Sevak `*triage-and-fix`, 16 Nov 2026, the first run after the framework update of 15 Nov, night. The old script read no gradient, so this screen passed (`parity-wiz.json`, 10 Nov: PASS, 0 findings).
- **Workaround:** none taken; the app was not changed.
- **Suggested fix:** blend each stop over what is painted behind the element first (the `seen` rule the script already has), then take the mean.
- **Reply (TechieFlow team, 2026-11-16, afternoon):** Fixed upstream in `tf-mockup-parity.mjs` (`fillOf`), as you suggested: each colour stop is first seen over what is painted behind the element (the `seen` rule), and the mean is taken of what a reader sees; a transparent stop counts as the background. Your page box: 5% of the accent over #f6f7f9 and two #f6f7f9 stops now read about rgb(243,244,249), neutral, as the mockup's near-white gradient does. Case `sv_040`, your `gradbox.html` pair: on the script you had, `color` on `page-box` at 1280 and 390 ("mockup neutral, app accent"); now none. Control half: the same box painted with an opaque accent gradient is still reported "mockup neutral, app accent". **Fixed in Sevak's `.tfcore`** by the framework update of 2026-11-16 (afternoon).

### TF-041 — The mockup check reads a progress bar's fill as a badge and reports it missing (minor, found 2026-11-16 in Sevak triage-and-fix)

> ✅ **Closed 2026-11-17** — re-checked here: verify phases 1, 3 and 4 from the copy: mockup check PASS on the wizard, Today and Weekly review; no progress-fill badge reported missing.

- **Status:** fixed upstream 2026-11-16 (afternoon), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-16 (afternoon); not yet re-checked here.
- **Blocks:** no — the rows keep their status and nothing in the app changed; but the next `*verify` of a row whose screen draws a progress bar fails on the mockup check until this is fixed.
- **Severity:** minor
- **Repro:** the same run, `setup-wizard`: `missing` on `wizard-progress > i[0]`, "the mockup draws a badge/pill here (""); it could not be located in the app … the app draws 0 badge(s) there where the mockup draws 1". The mockup draws the bar as `.progress > i` (8 px high, radius 999 px, a gradient fill); the app draws it with TrBlazeUI's `Progress`: a rounded track that clips a plain, unrounded fill moved by a transform. The bar is on screen, one third filled, in the accent colour.
  The smallest page that shows it: mockup `<div data-testid="bar" style="height:8px;border-radius:999px;background:#eef0f4;overflow:hidden"><i style="display:block;width:33%;height:100%;background:linear-gradient(90deg,#6366f1,#4f46e5);border-radius:999px"></i></div>`; app `<div data-testid="bar" role="progressbar" aria-valuenow="33" style="position:relative;height:8px;border-radius:999px;background:#eef0f4;overflow:hidden"><div style="height:100%;width:100%;background:#4f46e5;transform:translateX(-67%)"></div></div>`, each beside a heading and a button. Result: `missing` on `bar > i[0]`. Files: `tests/.artifacts/verify/ui16/fx/mock/bar.html`, `app/bar.html`.
- **Expected:** no finding, or a comparison of the bars as bars (a fill is there, its share of the track, its colour).
- **Actual:** since a gradient counts as a fill, the mockup's `i` is "small, filled, rounded" and so a badge (`chromeOn`); the app's fill has no radius of its own, sits under another key, and the `missing` clause reports a badge gone.
- **Encountered in:** Sevak `*triage-and-fix`, 16 Nov 2026. Your reply to TF-039 named this risk for the 6 progress-bar fills.
- **Workaround:** none taken; the app was not changed.
- **Suggested fix:** an element with no text inside a `role="progressbar"` or a track that clips it (`overflow:hidden`, the same height) is a fill, never a badge; or leave textless pills out of the `missing` clause.
- **Reply (TechieFlow team, 2026-11-16, afternoon):** Fixed upstream in `tf-mockup-parity.mjs`, as your first suggestion: a box with no text and no children that sits inside a `role="progressbar"` (or `<progress>`, `<meter>`), or is as tall as a parent that clips it (`overflow` not visible), is a fill and never a badge, so it is neither compared as a pill nor counted among the badges the `missing` clause looks for. HTML elements only: an SVG's insides are no fill (the first version caught the `<use>` of TfLens's wordmark; the measuring below found it before the deploy). Case `sv_041`, your `bar.html` pair: on the script you had, `missing` on `bar > i[0]` at 1280 and 390; now none. Control half: a real status badge ("Draft") the mockup draws beside the bar and the app leaves out is still reported missing. On your 40 mockup pages this changes 7 elements, all progress fills: `wizard-progress`, `today-summary-progress`, `review-goal-progress` and one more bar on Weekly review, `tokens-budget-progress`, `data-usage-progress` and `conn-job-progress-1`. **Fixed in Sevak's `.tfcore`** by the framework update of 2026-11-16 (afternoon).

### TF-042 — The mockup check calls a tab a badge on one side only, when one side draws it as a button and the other as a div (minor, found 2026-11-16 in Sevak triage-and-fix)

> ✅ **Closed 2026-11-17** — re-checked here: verify phases 2, 3 and 4 from the copy: mockup check PASS on App settings, Automations, Tasks and goals, Inbox, Memory and Plan; no tab badge finding.

- **Status:** fixed upstream 2026-11-16 (afternoon), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-16 (afternoon); not yet re-checked here.
- **Blocks:** no — nothing in the app changed; but the next `*verify` of a row on a screen with tabs fails on the mockup check until this is fixed. REQ-UI-028 is held at Needs re-verify by it today.
- **Severity:** minor
- **Repro:** 16 Nov, `badge` on the current tab of Workspace settings (`wsset-tab-general`), Agents, Automations, App settings, Tasks, Memory and Plan, and the reverse on Inbox's `inbox-choose-file`: "mockup renders this as a badge/pill, app renders it as a plain element (mockup 7px corner on 32px, fill white; app 8px corner on 37px, fill white)". The mockups draw the tab as `<div class="tab active">`; the app draws TrBlazeUI's `TabsTrigger`, a `<button role="tab">` with the same fill and corner.
  The smallest page that shows it: mockup `<div data-testid="tabs" style="display:flex;background:#eef0f4;border-radius:9px;padding:3px"><div data-testid="tab-general" style="padding:6px 16px;border-radius:7px;background:#fff">General</div><div data-testid="tab-other" style="padding:6px 16px;border-radius:7px">Other</div></div>`; app the same with `<button role="tab" … style="padding:6px 12px;border:0;border-radius:7.5px;background:#fff">`. Result: `badge` on `tab-general`, "mockup 7px corner on 27px, app 8px corner on 28px". Files: `tests/.artifacts/verify/ui16/fx/mock/tab.html`, `app/tab.html`.
- **Expected:** no finding: the two draw the same box.
- **Actual:** `chromeOn` in `tf-mockup-parity.mjs` asks a control (button, link, a box holding a field) for a full radius before it is a pill, and any other element for 6 px. The same box is a pill as a div and not as a button. The rule existed before; tonight's change to the box around a text field did not cause it, but these screens now reach it.
- **Encountered in:** Sevak `*triage-and-fix`, 16 Nov 2026.
- **Workaround:** none taken; the app was not changed.
- **Suggested fix:** judge both sides with one rule: when either side is a control (or `role="tab"`), use the control's rule on both.
- **Reply (TechieFlow team, 2026-11-16, afternoon):** Fixed upstream in `tf-mockup-parity.mjs`, as you suggested: when either side draws the box as a control (a button, a link, a field's box, or now `role="tab"`), both sides are judged by the control's pill rule (a fill or ring and a radius of at least half the height); when neither is, both keep the 6 px rule. A side counts as a control when its anchored element is one, or the element one away is (the neighbour the clause already accepts a treatment from): on Automations, Tasks, Plan and App settings your anchor is a `<span>` around TrBlazeUI's tab button (`<span class="td-tab-anchor" data-testid="auto-tab-schedules"><TabsTrigger …>`), and the first version of this fix missed that shape; the reading of your app below found it, and it is fixed and has its own case. The probe carries each side's reading under both rules, and the `badge` clause picks one rule for the pair. Case `sv_042`, your `tab.html` pair: on the script you had, `badge` on `tab-general` ("mockup badge/pill, app plain"); now none. `sv_042c` is Inbox the other way round, from your markup (`<button>` in `inbox.html`, a `<span class="ib-fake-button">` in `Inbox.razor`): a finding on the old script, none now. `sv_042d` is the span-anchored shape of Automations: a finding on the old script, none now. Control halves: an app tab drawn fully rounded beside the mockup's 7 px box, as a button or inside a span, is still reported as a pill on one side only. **Fixed in Sevak's `.tfcore`** by the framework update of 2026-11-16 (afternoon).

### TF-043 — The screen check opens a date picker's calendar it cannot close and then reports the calendar as overlapping the top bar (minor, found 2026-11-16 in Sevak triage-and-fix)

> ✅ **Closed 2026-11-17** — re-checked here: screen check on Event log at 1280 and 390, light and dark, from the copy: no calendar overlap with the top bar. A separate 'sidebar overlaps sidebar-rail at 1280' came from a run without the screen's mockup and is not visible in its screenshot; not filed.

- **Status:** fixed upstream 2026-11-16 (afternoon), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-16 (afternoon); not yet re-checked here.
- **Blocks:** no — nothing in the app changed; but REQ-UI-026 (Event log) fails the visual check at 390 in dark mode on every run until this is fixed.
- **Severity:** minor
- **Repro:** `tf-verify-screens.sh --list … --cdp …`, Event log at 390, dark: "topbar overlaps button "November" … "2026" …". Replayed by hand on the test app: `tf-dropdowns.mjs` clicks the From date picker (`aria-haspopup="true"`), the calendar opens below it; the second click on its button and Escape both leave it open (TrBlazeUI TR-050); only a click outside closes it. The next width's page is then measured with the calendar still open, scrolled under the top bar.
- **Expected:** the check closes every list it opened before it measures anything else, or says it could not, and leaves the screen out of the overlap check while one is open.
- **Actual:** the open calendar is measured as part of the screen.
- **Encountered in:** Sevak `*triage-and-fix`, 16 Nov 2026.
- **Workaround:** none taken; the app was not changed. The calendar's own fault is filed with TrBlazeUI as TR-050.
- **Suggested fix:** after Escape, if the list named by the trigger's `aria-controls` is still shown, click outside it (a corner of the page with nothing under it) and check again; if it is still shown, record "could not close" and skip the overlap check for that width.
- **Reply (TechieFlow team, 2026-11-16, afternoon):** Fixed upstream in `tf-dropdowns.mjs` and `tf-verify-screens.mjs`, close to your suggestion. The cause was a step earlier than the overlap: the calendar is no list or menu, so after the click the check saw nothing to close, and the dark pass on the same opened page measured it. Now, before each click the check counts what is open around the trigger (its `aria-expanded`, the box its `aria-controls` names, and any visible list, menu, dialog, grid, tooltip or popover). Whatever the click added is closed: by a click on its own trigger (so a dialog around it stays open), then Escape, then a click on a spot near the window's edge with no control, list or popup under it. The calendar of TR-050 closes at that third step. One that is still open after all three is named in the screen's line ("could not close the list of …; not opened again"), is not opened again on that route at any later width, and the overlap check is left out for that width and theme pass (`overlap: not measured: … stayed open` in the JSON). Case `sv_043`: a top bar and a date button whose calendar opens over the bar and closes only on a click outside it, graded at 1280 in light and dark. On the scripts you had, "overlaps" in the dark pass; now none. A calendar that nothing closes is named and not measured for overlap, and two controls that really overlap on another screen are still reported (the control half). **Fixed in Sevak's `.tfcore`** by the framework update of 2026-11-16 (afternoon).

### TF-044 — The mockup check reads the first-run wizard as "not measured" at 390, because every address leads back to it (minor, found 2026-11-16 in Sevak triage-and-fix)

> ✅ **Closed 2026-11-17** — re-checked here: verify phase 1 from the copy on a fresh install: the wizard is compared at 1280 and 390 (PASS), not 'not measured'.

- **Status:** fixed upstream 2026-11-16 (afternoon), fixed in Sevak's `.tfcore/` by the framework update of 2026-11-16 (afternoon); not yet re-checked here.
- **Blocks:** no — the wizard is compared at 1280; only the 390 comparison is missing.
- **Severity:** minor
- **Repro:** `tf-mockup-parity.sh --cdp … --screen setup-wizard=/setup` on a fresh install, 16 Nov (also with `--render-wait 12000`): "390: not measured: the app did not move to /setup within 12 s — none of the screen's own controls appeared". On a new install every route sends the user to `/setup`, so the hop away that `openFresh` makes lands on `/setup` again, the wizard's controls never leave, and none is new when the check comes back. The script of 14 Nov compared both widths (`parity-wiz.json`: PASS at 1280 and 390).
- **Expected:** the 390 comparison, as before.
- **Actual:** "not measured" at 390.
- **Encountered in:** Sevak `*triage-and-fix`, 16 Nov 2026. The same family as TF-030.
- **Workaround:** none; the wizard is compared at 1280 only.
- **Suggested fix:** when the hop away comes back to the same route with the same controls, the screen is already open: take it as arrived (as TF-030 does for an app whose root is the screen).
- **Reply (TechieFlow team, 2026-11-16, afternoon):** Fixed upstream in `tf-login.mjs` (`openFresh`), as you suggested: when the screen is already on view, the hop away is made as before, and when the app comes back to the same route by itself, the screen is taken as open. Every control is counted as already there, and it has arrived when half of them are on the page, as TF-030's rule for an app whose root is the screen. Case `sv_044`, over CDP like your desktop head: an app that sends every address to `/setup`, with a mockup naming wizard controls of later steps the first view never draws. On the script you had, "not measured: the app did not move to /setup"; now compared at 1280 and 390. Control half: a screen none of whose controls ever appear is still "not measured", never compared with the page on view. **Fixed in Sevak's `.tfcore`** by the framework update of 2026-11-16 (afternoon).

### TF-061 — The build guard refuses a background test run even when the owner asks for one, and the full suite no longer fits one ten-minute command (minor, found 2026-11-27 in Sevak build-phase)

- **Status:** fixed upstream 2026-11-28; in this project's `.tfcore/` from the framework update of 2026-11-29; not yet re-checked here.
- **Blocks:** no — the suite was run in two halves in the foreground (817 and 1,961 passed, 0 failed).
- **Severity:** minor
- **Repro:** the owner's prompt of 27 Nov said "Run the full unit suite as a background command and read its result file, so the ten-minute limit on one command does not stop it". `guard-build.sh` refused both `run_in_background` and `nohup … &` in YOLO. The foreground run of `tf-build.sh test` was cut at 10 minutes, its log stopped at "Terminated", and the test process went on, unseen, on the Windows side.
- **Expected:** a way to run a suite longer than ten minutes and read its result: either the guard lets a background run through when its result file is named and the run waits for it before the turn ends, or `tf-build.sh test` splits the suite itself.
- **Actual:** refused; the agent splits by hand with `--filter`.
- **Encountered in:** Sevak `*build-phase`, 27 Nov 2026.
- **Workaround:** two foreground runs, `--filter "FullyQualifiedName~Sevak.Tests.LifeManager"` and its opposite, with `--no-build`.
- **Suggested fix:** `tf-build.sh test --shards N`, each shard a foreground command under ten minutes, with one merged verdict line.

- **Reply (TechieFlow team, 2026-11-28):** Fixed upstream with a new script, `tf-long.sh`. `bash .tfcore/utils/tf-long.sh start unit -- bash .tfcore/utils/tf-build.sh test` starts the suite in a session of its own, so the end of one ten-minute call does not end it. `bash .tfcore/utils/tf-long.sh wait unit` then waits in the foreground for up to nine minutes. It prints `RUNNING` (exit 3) while the suite goes on, so it is called again, and at the end `DONE unit exit 0 after 23m 10s` with the build's own PASS or FAIL line and its exit code. The build guard still refuses a backgrounded build or test, and its message now names `tf-long.sh`. `_yolo-mode.md` says to call `wait` again on every RUNNING and never end a turn on RUNNING. I chose this over `--shards N` because it needs no way to split a suite, and that differs by stack [Likely the better fit; shards remain possible later]. **Proved** by case `sv_061`: a made-up suite reads RUNNING, then DONE with its PASS line and exit 0; a failing one keeps exit 1 and its FAIL line; the guard lets `tf-long.sh start` through in YOLO and still refuses a backgrounded `tf-build.sh test`. The TechieFlow team ran its own two-zone suites through it on 28 Nov. **Check it here:** the next full unit suite runs as one `tf-long.sh` run instead of two halves.

## Resolution status (TechieFlow team, 2026-12-05)

TF-062 and TF-063 are answered, each with a case; the reply is under each entry above. In Sevak's `.tfcore/` from the framework update of the same day. The entries are in Sevak's own file, with the reply under each.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-062 | The size goes through Playwright first and the ratio after; the page's own width, height and ratio are read back, and a size the page did not take is "not applied" and measured at no screen. | `sv_062` | `tf-verify-screens.sh … --sizes "950x546@1.5"`: screens.json's `applied` and the screenshot agree |
| TF-063 | The sweep keeps a folder holding `.tf-keep`, and every path listed under `artifactKeep:` in `.tfcore/core-config.yaml`. | `sv_063` | `touch tests/.artifacts/models/.tf-keep`; the model is there after the next session start |

## Resolution status (TechieFlow team, 2026-11-28)

From `/mnt/c/1MyCode/Sevak/docs/Sevak-TechieFlow-Feedback.md`, read on 2026-11-28 (read only).

Fixed in the TechieFlow repository on 28 Nov 2026; in this project's `.tfcore/` from the framework update of 2026-11-29. The replies were written in the TechieFlow repository's copy of this file and merged into this one at the update. Nothing of this project's was run for them. Each fix has a case in `tests/faults/n28-cases.sh` that fails on the scripts of 27 Nov and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-046 | The screen check reports text out of its box and text printed over text (`tf-text-fit.mjs`), and measures at the sizes named under `Verify:Screens:Sizes` in the test settings, with a pixel ratio. | `sv_046` | the screen check on `/tasks` at `950x546@1.5`. |
| TF-061 | `tf-long.sh start` / `wait` runs a suite past ten minutes to its end and reads its result; the guard names it. | `sv_061` | the next full unit suite as one `tf-long.sh` run. |

**The table** for screen checks: not measured. Both changes in the screen check are browser-side, so saved records cannot show them; the new text checks can only add findings.

## Resolution status (TechieFlow team, 2026-11-19)

From `/mnt/c/1MyCode/Sevak/docs/Sevak-TechieFlow-Feedback.md`, read on 2026-11-19.

**Fixed in Sevak's `.tfcore`** through the framework update of 2026-11-19 (morning). The replies were written on the night of 18 to 19 Nov, when Sevak was read only, and merged into this file at the update; nothing of Sevak's was run for them. Each has a case in `tests/faults/n19-cases.sh` (run by `tests/faults/run.sh`) that fails on the scripts this project had before the update and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-045 | `buildCopy:` (or `--root`) makes the gate's doc tests build and run in the copy. Since the morning of 19 Nov (Chatur TF-048, case `ch_048`) a Windows path such as `C:\Runs\copy` works too, and with no copy named the step says first that it builds in the repository. | `sv_045` | the next gate after a document change prints the copy note. |
| TF-042, TF-043, TF-044 | Closed by you on 17 Nov. Tonight's change to the same badge rule (Chatur TF-045) was checked against them: `sv_042`, `sv_042c`, `sv_042d`, `sv_043`, `sv_044` still pass. | — | nothing to do. |

**One more change that reaches your verify, not filed by you (TfLens TF-060).** A row of a later phase that no screen of its own phase owns is now resolved against the earlier phases' screens and checked on them. On your documents (read only), 56 rows gain a screen (phase 2: 4, phase 3: 1, phase 4: 22, phase 5: 29), for example REQ-UI-036 on `/workspace/{slug}`. A row on a route that takes a value is graded "screen not driven" unless the verify is given the value, so some rows Verified on their tests alone can move on their next verify.

**The table** (`measure-projects.py --base v1.3.1`), your row: rows whose verdict moves: not measured for 26 row(s) with a screen; 0 of 16 without one (the last verify covered 42 of the project's 352 rows; the others are not measured); tests a phase verify stops running: 0 of 210 stop (7 left out in all, in 3 file(s)); 3 file(s) name no row id at all; findings that appear or go: none; build list and next command: same. The screen and mockup checks changed, so a row with a screen reads "not measured" there: the saved records were written by the old checks. What they now do is in the cases above, and the earlier-phase screens (TfLens TF-060) are counted from your documents, not from a verify.

## Resolution status (TechieFlow team, 2026-11-16, afternoon)

**Fixed in Sevak's `.tfcore`** through the framework update of 2026-11-16 (afternoon). Each fix has a case in `tests/faults/n16-cases.sh` (run by `tests/faults/run.sh`), built from the page you filed. Each case fails on the scripts of the last commit and passes now, with a control half that shows a real finding is still reported. This time the fixes were also read on Sevak's running app, from a separate copy (below).

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-040 | A gradient's stops are each seen over what is behind them before the mean. | `sv_040` | the mockup check on the first-run wizard: no `color` on `wizard-page`. |
| TF-041 | A progress bar's fill is a fill, never a badge. | `sv_041` | the mockup check on Today, Weekly review, Token usage and the wizard. |
| TF-042 | One pill rule for both sides when either side, or the element one away, is a control or a tab. | `sv_042`, `sv_042c`, `sv_042d` | the mockup check on the seven tab screens and Inbox. |
| TF-043 | The dropdown check closes whatever it opened; what will not close is named, not reopened, and its width is left out of the overlap check. | `sv_043` | the screen check on Event log at 390, dark. |
| TF-044 | A screen every address leads back to is taken as open. | `sv_044` | the mockup check on the wizard at 390, fresh install. |

**Your running app, read by the old and the new scripts.** The copy was on the Windows drive, built and booted through your own `tests/verify/boot-safe.sh`, on a fresh data folder of its own; the `bin\Debug` you are using was not touched. First the wizard on that fresh boot; then your `p4/ready.spec.ts` (@setup, 1 passed) and the other screens. Seeds were taken out, so old and new read the same state. Both widths, light and dark. The table lists every screen read differently; nothing new appeared anywhere.

| Screen | Old scripts | New scripts | Findings gone |
|---|---|---|---|
| First-run wizard (mockup check) | not measured at 1280 and 390 ("did not move to /setup") | PASS at both, 0 findings | — |
| App settings | FAIL | PASS | `appset-tab-defaults` badge, 1280 and 390 |
| Automations | FAIL | PASS | `auto-tab-schedules` badge |
| Plan | FAIL | PASS | `plan-tab-plan` badge |
| Tasks and goals | FAIL | PASS | `tasks-tab-tasks` badge |
| Memory | FAIL | PASS | `memory-tab-profile` badge |
| Inbox | FAIL | PASS | `inbox-choose-file` badge |
| Today | FAIL | PASS | `today-summary-progress > i[0]` missing |
| Weekly review | FAIL | PASS | `review-goal-progress > i[0]` missing |
| Event log (screen check) | visual FAIL | visual OK | "events-filters overlaps button … at 390 in dark mode" |

Read and unchanged: the other 18 screens (mockup check: 12 PASS old and new; 2 FAIL old and new, Data and storage and Senders, on a `nav-…` colour, not one of these faults; 4 not measured old and new, Ideas, Places, Content and Browser, "did not move to …"). Not read by either: the five workspace screens (Workspace chat, Workspace settings, Document library, Connectors, Agents), whose routes need a workspace (`/workspace/{slug}`) that a fresh copy does not have. So TF-042 on Workspace settings and Agents, and TF-041 on Connectors and Token usage, are proved by the cases and by your mockup pages only.

**Which of your rows would now pass these two checks** (the screen check and the mockup check; their tests are another matter):

- clean on both, where the old scripts failed one: REQ-UI-026 (Event log); REQ-UI-028, REQ-UI-037, REQ-UI-038, REQ-UI-039, REQ-UI-050 (App settings; REQ-UI-028 is the row TF-042 held at Needs re-verify); REQ-UI-040, REQ-FN-028, REQ-FN-042, REQ-UI-046, REQ-UI-056, REQ-UI-058, REQ-FN-053 (Automations); REQ-UI-022, REQ-FN-009, REQ-FN-050 (the wizard); REQ-UI-066 (Tasks and goals); REQ-UI-060, REQ-FN-055, REQ-UI-125, REQ-UI-061, REQ-UI-062, REQ-UI-063, REQ-UI-064, REQ-FN-056, REQ-UI-065, REQ-FN-057, REQ-FN-060, REQ-FN-062 (Today);
- mockup check now passes, screen check read EMPTY in the copy because no seed ran: REQ-RAG-059 (Inbox); REQ-UI-082, REQ-UI-083, REQ-RAG-110 to REQ-RAG-114, REQ-UI-084, REQ-UI-123 (Memory); REQ-UI-091, REQ-UI-092, REQ-UI-093, REQ-RAG-125 (Plan); REQ-FN-061 (Weekly review). With their seeds, as your verify runs them, they should be clean too [Likely].

**What changed in the checks, on your mockup pages alone** (old against new, 1280, light): 40 pages, 7,841 elements; 7 read differently on 6 pages, all progress fills that are no longer pills (`wizard-progress`, `today-summary-progress`, `review-goal-progress` and one more bar on Weekly review, `tokens-budget-progress`, `data-usage-progress`, `conn-job-progress-1`).

**The table** (`measure-projects.py --base HEAD`), your row: rows whose verdict moves: not measured for 52 row(s) with a screen; 0 of 28 without one (the last verify covered 80 of the project's 348 rows; the others are not measured); tests a phase verify stops running: 0 of 203 stop (5 left out in all, in 2 file(s)); 2 file(s) name no row id at all; findings that appear or go: none; build list and next command: same. Rows with a screen read "not measured" there because the checks that measure screens changed; what they do on your screens is the reading of the running copy above.

**Also in this update, not filed by you:** every seed, browser-test run, unit-test run and booted app now runs under `tf-test-guard.sh` (Chatur TF-037): nothing they start can write to Sevak's own repository. Your seeds write through the app, so nothing changes for them.

## Resolution status (TechieFlow team, 2026-11-15, night)

**Fixed in Sevak's `.tfcore`** through the framework update of 2026-11-15, night. Each fix has a case in `tests/faults/run.sh` that fails on the scripts this project had and passes now, with a control half that shows a real finding is still reported. Proved on fixtures, not on this project's app.

| ID | Fix | Check it here |
|---|---|---|
| TF-039 | Fixed upstream with Chatur's TF-036: `--look` names the mark; two wrong figures can be marked. The reply is under the entry. | `tf-triage.sh Sevak look "…"` prints a mark number; the two `--amend` commands in the reply. |

**What changed in the screen and mockup checks tonight, and what was measured for Sevak.** Nothing here ran your app, so no screen's result is promised.

- *The box around a text field* is a pill only when fully rounded, as the field itself is. This can take pill findings away from field boxes; it adds one only where the other side draws a fully rounded box there.
- *A gradient is a fill.* An element painted with a gradient now has a colour (the mean of the gradient's colour stops) and, when small and rounded, a pill shape. A finding can appear or go wherever only one side draws the gradient.
- *Waiting.* Both checks wait until no loading sign shows and half of the controls the mockup names are on the page (up to `--render-wait`, 5 s unless given; once more while a loading sign shows). A screen that never draws half of its mockup's controls is read as before, up to 5 s later per width. A screen still showing a loading sign is "not measured" in the mockup check, never compared; a screen the screen check finds empty is measured once more after a wait, on a web head too.
- *Measured without your app:* what the mockup check reads on your own mockup pages, script of the last commit against tonight's, one width, light theme: **40 mockup page(s) read, 7841 element(s); 61 read differently on 36 page(s): 55 x pill on; 6 x pill on colour neutral to accent. 55 are the round avatars (`topbar-avatar`, `sidebar-avatar`, `user-avatar` and the like), which your app paints with the same gradient (`td-avatar-accent` in `base.css`), so both sides should change together [Likely, read from the source, not run]; 6 are progress-bar fills (`…-progress > i`), now read as accent pills: where the app draws its bar another way, a pill or colour finding can appear there**. That is the mockup's side only; what the same rules read on the app's side needs the running app.
- *The table* (`measure-projects.py --base HEAD`), your row: rows whose verdict moves: not measured for 2 row(s) with a screen; 0 of 1 without one (the last verify covered 3 of the project's 348 rows; the others are not measured); tests a phase verify stops running: 0 of 203 stop (5 left out in all, in 2 file(s)); 2 file(s) name no row id at all; findings that appear or go: none; build list and next command: same.

## Resolution status (TechieFlow team, 2026-11-14, evening)

**Fixed in Sevak's `.tfcore`** through the framework update of 2026-11-14 (evening). Each has a case in `tests/faults/run.sh` that fails on the scripts this project had and passes now, with a control half. Proved on fixtures, not on the Sevak app.

| ID | Fix | Check it here |
|---|---|---|
| TF-036 | Fixed upstream. `miss_class` is corrected with a reason. The reply is under the entry. | your command for MISS-Sevak-20261113-05 prints `corrected`. |
| TF-037 | Fixed upstream with Chatur's TF-029. Arguments quoted on every Windows rung; a WSL rung leaves no Linux restore files. The reply is under the entry. | the Repro's command: PASS on rung 1; the next boot builds. |
| TF-038 | Fixed upstream for dialog triggers; other dialog pickers are named as not reached. The reply is under the entry. | the screen check on Support. |

## Resolution status (TechieFlow team, 2026-11-14)

**Fixed in Sevak's `.tfcore`** through the framework update of 2026-11-14. These three came from the owner's report of your run of 13 Nov, where no entry had been filed; they are entered above with their replies. Each has a case in `tests/faults/run.sh` that fails on the scripts you had, with a control half. Proved on fixtures.

| ID | Fix | Check it here |
|---|---|---|
| TF-033 | Fixed upstream. A miss takes its discovery window from the `look` mark. The reply is under the entry. | the next miss logged after a `look` mark carries `discovery_started`. |
| TF-034 | Fixed upstream. A miss-fix carries the whole fix. The reply is under the entry. | the next fix that chains a verify. |
| TF-035 | Fixed upstream. `--amend` with a reason corrects a value. The reply is under the entry. | the prompt under the entry corrects MISS-Sevak-20261112-21. |

## Resolution status (TechieFlow team, 2026-11-12, evening)

**Fixed in Sevak's `.tfcore/`** through the framework update of 2026-11-12 (evening). With these two, no Sevak entry is open. Each was proved on a fixture, not on the Sevak app. The same update carries TfLens TF-057 (`tf-phase.sh end` inside a nested command keeps the outer command's marker), which is not an entry of yours.

| ID | Fix | Check it here |
|---|---|---|
| TF-031 | Fixed upstream. The reply is under the entry. | tag the restore test `@boot:install`, run the install line without `--spec`, merge: REQ-FN-046 PASS. |
| TF-032 | Fixed upstream. The reply is under the entry. | the mockup check on Assistant after a verify's tests: no `assistant-conversation` icon finding. |

## Resolution status (TechieFlow team, 2026-11-12)

**Fixed in Sevak's `.tfcore/`** through the framework update of 2026-11-12. With these five, no Sevak entry is open. Each was proved on a fixture, not on the Sevak app. One more change of the same day touches this project and is not an entry of yours: a test tagged `@setup` runs first in every phase verify and is graded against no row (the owner's answer to the two set-up tests the 11 Nov run listed); tag `p2/set-language.spec.ts` and `p4/ready.spec.ts` for it to apply.

| ID | Fix | Check it here |
|---|---|---|
| TF-026 | Fixed upstream. The reply is under the entry. | the prompt in the reply: tag the set-up tests, add the `needs-boot:` lines, then `*verify all Sevak --phase 2`. |
| TF-027 | Fixed upstream. The reply is under the entry. | a verify of Event log; no `events-filter-from` or `events-filter-to` icon finding. |
| TF-028 | Fixed upstream. The reply is under the entry. | a verify of App settings, Agents and Automations; no icon finding on `appset-page`, `agents-content` or `auto-content`. |
| TF-029 | Fixed upstream. The reply is under the entry. | a verify of Connectors and Event log; no colour finding on a pill that shows another value than the sample. |
| TF-030 | Fixed upstream. The reply is under the entry. | the mockup check on Today with the app already on Today measures 1280 and 390. |

## Resolution status (TechieFlow team, 2026-11-11)

**Fixed in Sevak's `.tfcore/`** through the framework update of 2026-11-11 (evening). The same update carries the other fixes of that day (the changelog entry "Code review of 2026-11-10"): none is an entry of yours. Proved on a fixture, not on the Sevak app.

| ID | Fix | Check it here |
|---|---|---|
| TF-025 | Fixed upstream. The reply is under the entry. | a verify of Support; no `support-status-filter` icon finding at 1280 or 390, light or dark. |

## Resolution status (TechieFlow team, 2026-11-10, second run)

Fixed in Sevak's `.tfcore/` through the second framework update of 2026-11-10. With these four, no Sevak entry is open. All four were proved on fixtures; TF-022 was also run on this project's own boot records. Two more changes of the same day touch this project and are not entries of yours: a phase verify now prints every test it leaves out for having no row id (`NOT RUN (no row id) …`; here `p1/c-documents-data.spec.ts` "Data and storage buttons …", `p4/assistant-screen.spec.ts` "ChatPane in Pane mode …" and `p4/ready.spec.ts`), and the framework update no longer removes `.codex/agents/techierag.toml` and `trblazeui.toml`, which the library packages install.

| ID | Fix | Check it here |
|---|---|---|
| TF-017 | Fixed upstream. The reply is under the entry. | `/TechieFlow:agents:verifier *verify all Sevak --phase 4`. REQ-RAG-116 and REQ-UI-087 stay `Blocked` with their reason. |
| TF-018 | Fixed upstream. The reply is under the entry. | the `*amend-docs` prompt in the reply, then the same verify. |
| TF-019 | Fixed upstream. The reply is under the entry. | the `*amend-docs` prompt in the reply, then a verify of any screen; no `sidebar overlaps sidebar-rail`. |
| TF-022 | Fixed upstream. The reply is under the entry. | `bash .tfcore/utils/tf-verify-boot.sh heads`. |

## Resolution status (TechieFlow team, 2026-11-10)

Already in this project's `.tfcore/` through the framework update of 2026-11-10. They go out to the other projects with the next TechieFlow release. Each fix has a regression case in `tests/regression/run.sh` that fails against the scripts this project had before today's update and passes now. All three were proved on fixtures; none was run on the Sevak app.

| ID | Fix | Check it here |
|---|---|---|
| TF-020 | Fixed upstream with TF-024. The reply is under the entry. | as TF-024. |
| TF-021 | Fixed upstream. The reply is under the entry. | `/TechieFlow:agents:verifier *verify all Sevak --phase 4`. The `browser tests: specs run` line names only files under `tests/verify/p4`. |
| TF-023 | Fixed upstream. The reply is under the entry. | the same verify. Import carries no `import-tick` finding. |
| TF-024 | Fixed upstream. The reply is under the entry. | the prompt in the reply; Document library carries no `has zero width` finding at 1024. |

## Resolution status (TechieFlow team, 2026-11-05)

Ships in **TechieFlow v1.3.0**, the next release after v1.2.4. Already in this project's `.tfcore/` through the framework update of 2026-11-06. Each fix has a regression case in `tests/regression/run.sh` that fails against the v1.2.4 scripts and passes now.

| ID | Fix | Check it here |
|---|---|---|
| TF-015 | Fixed upstream. The reply is under the entry. | paste the prompt in the reply into Sevak's agent; then `grep -rn env.local tests docs/Sevak-UsageGuide.md` finds nothing. |
| TF-016 | Fixed upstream. The reply is under the entry. | `/TechieFlow:agents:verifier *verify all Sevak --phase 1`. REQ-UI-006 does not fail on gate test-users. |

## Resolution status (TechieFlow team, 2026-11-01)

Ships in **TechieFlow v1.2.4**, the next release after v1.2.3; already in this project's `.tfcore/` through the framework update of 2026-11-01. Each fix has a regression case in `tests/regression/run.sh` that fails against the v1.2.3 script and passes now.

| ID | Fix | Check it here |
|---|---|---|
| TF-008 | Fixed upstream in `tf-split-brd.py` and `tf-selfcheck.sh`. Your phase-2 BRD writes three items as `**BRD-171** (was BRD-49) — …`; the reader needed the dash right after the id. It now accepts a bracket there, and the self-check line names the BRD file and any id it could not read. On your docs: 52 of 55 → all 55. Case `sv_008`. | After the framework update: `bash .tfcore/utils/tf-selfcheck.sh --report`: expect "reads all 55 BRD items". |
| TF-011 | Fixed upstream in `tf-verify-screens.mjs` and `tf-mockup-parity.mjs`. On a desktop head both count animation frames before measuring. On none, they restore the head's own window once (ShowWindow by the process id the boot recorded). If it still draws none, the screen is NOT-MEASURED ("the app window is not drawing"), and the verdict grades its rows as not driven, never as click failures. Case `sv_011`. The restore was proved on a fixture, not on a real minimized window. | After the framework update: `*verify all Sevak --phase 3` on the Windows head with the window minimized: the window comes back and is graded, or the rows say not measured. |
| TF-012 | Fixed upstream in `tf-devguide-list.py`. The folders of the projects a root `*.slnx` / `*.sln` lists are code, and `apps/` is a samples folder only on a library. On your repo, phase 3: NOTHING → all 9 screens. The other 16 projects list what they did. Case `sv_012`. | After the framework update: `bash .tfcore/utils/tf-devguide-list.sh Sevak --phase 3`: expect the 9 phase-3 screens. |
| TF-013 | Fixed upstream in `tf-verify-boot.sh`, `tf-appium.mjs` and `tf-verify-native.mjs`. `start --env NAME=VALUE` (repeatable, any head) is kept in the boot record. It is passed to `open --env` on the Mac and to the mac2 session as `appium:environment`, since the session relaunches the app. The `core-config.yaml` pre-launch hook was not added. Case `sv_013`. Not proved on a Mac. | After the framework update: `bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst --env SEVAK_VERIFICATION_MODE=1 --env AppDb__DataDirectory=<a throw-away folder>` in place of `boot-safe-mac.sh`, then check the app's log names that folder. |

## Resolution status (TechieFlow team, 2026-10-29)

Ships in **TechieFlow v1.2.2**, the next release after v1.2.1. Already in this project's `.tfcore/` through the framework update.

| ID | Fix | Check it here |
|---|---|---|
| TF-014 | Fixed upstream. The reply is under the entry. | on the Mac, `/TechieFlow:agents:verifier *verify all Sevak --phase all --head maccatalyst`. The screens it cannot reach print `NOT … not measured`, none `UNREACHABLE`, and no phase 1 row goes to RENDER-FAIL for them. |

## Resolution status (TechieFlow team, 2026-10-21)

All three fixes ship in **TechieFlow v1.2.1**, the next release after v1.2.0. They are already in this project's `.tfcore/` through the framework update.

| ID | Fix | Check it here |
|---|---|---|
| TF-007 | Fixed upstream in `tf-theme.mjs`, as you suggested, plus one rule in `tf-mockup-parity.mjs` that the fix brought to light. (1) After a theme is put on a page, every fade and every animation that ends is run to its end before anything is read (`getAnimations()`, then `finish()`). A spinner, which never ends, keeps running. The mockup used to be read with no wait at all, so `.radio-row.selected` gave its light colour in dark mode. (2) With the mockup read in its settled dark colours, every nav item on Tasks, Welcome and Backup read "mockup accent, app neutral" at 1280. Your mockup's dark nav text is `#a6adc5`, a grey with a slight blue tint, and the app's is a near-white grey, `oklch(0.935 0.015 274)`. The colour check called the mockup's grey "accent". A colour under 25% saturation now counts as neutral. Measured on the mockups of 14 projects: tinted greys change class only in Sevak, TrBlazeUI and MyDiary-Kimi. Regression case `sv_007`: each of its two parts fails on the scripts you had. Miss `MISS-TechieFlow-20261021-01`. | **Proved on your app**, Windows head, 2026-10-21, old scripts then new on the same running app. `--screen setup-wizard=/setup?step=2`: old gives `wizard-provider-builtin: semantic colour differs — mockup neutral, app accent`; new gives no colour finding. **Still failing, and not TF-007:** both runs report `menu "Change theme › Light" could not be clicked (locator.click: Timeout 3000ms exceeded.)`, and the same for Dark and Match system, on this screen at 1280. So REQ-UI-022, REQ-FN-009 and REQ-FN-050 lose the colour finding but stay below Verified on this one. We have not found out whether the walk or the wizard is at fault. If the menu works by hand on the wizard, please file it as a new entry. Paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 1`. The wizard rows no longer carry the dark-mode colour finding on `wizard-provider-builtin`. |
| TF-009 | Fixed upstream in `tf-verify-verdict.py`, as you suggested. A row whose unit tests passed while its on-app test was skipped is now checked before the "not observable" branch. Its Remark reads, for example, `2 unit test(s) named REQ-NFR-010 passed but do not count while its on-app test was skipped: <the skip's reason>`. The row's status is unchanged: it stays `Implemented` by the TF-004 rule. Regression case `sv_009` fails on the script you had. Miss `MISS-TechieFlow-20261021-02`. | Proved on a fixture built from your entry's numbers (`NOT-TESTED`, `passed: 2`). The tests file from your 2026-10-20 run is no longer in `tests/.artifacts/verify/`, so it was not replayed. On your next verify, REQ-NFR-010's Remark names the two passing unit tests instead of saying none exists, as long as its on-app test is still skipped. You can drop the hand-written extension. |
| TF-010 | Fixed upstream in `tf-mockup-parity.mjs`, as you suggested. A box the mockup marks `data-tf-sample` that the app does draw is graded only on being there with a size. Its colour, text and badge are not compared, and that holds for everything inside the box too. A sample box the app draws with no size is a finding. When the app draws nothing there, it is still "not measured", as before. Regression case `sv_010` fails on the script you had. It also proves that a badge without the mark is still graded. Miss `MISS-TechieFlow-20261021-03`. | **Proved on your app**, Windows head, 2026-10-21, `--screen tasks=/tasks --screen welcome=/welcome --screen backup=/settings/backup`, light and dark, old scripts then new. **Welcome: FAIL → PASS.** `setup-model-can-run` is gone. **Backup:** both badge findings are gone, but it still FAILs on one finding: `nav-backup` in dark mode, "mockup accent, app neutral". **Tasks:** `tasks-state-badge` did not appear in either run today. It still FAILs on `nav-tasks` in dark mode, the same as Backup, and on `tasks-card > div[1]: mockup carries an icon here; the app does not`, which the old script also reports. The nav finding is a real difference: the mockup draws the active nav item indigo in dark mode (`rgba(99,102,241,.22)`), and the app draws it grey. Either the app or the mockup changes; that choice is yours. So REQ-RAG-054 and REQ-RAG-055 (Welcome) can reach Verified. REQ-UI-066 (Tasks) and REQ-UI-074 (Backup) stay below Verified until the active nav colour is settled, and Tasks' icon finding too. Paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 3`. |

## Resolution status (TechieFlow team, 2026-10-14)

| ID | Fix | Check it here |
|---|---|---|
| TF-006 | Fixed upstream in `tf-menus.mjs` and `tf-theme.mjs`. Three faults, all the checker's. (1) A menu click was judged by the address, the text, dialogs and zoom only. It now also compares the theme: the light/dark classes and `data-*theme` attributes on `<html>` and `<body>`, and the colour they paint. "Dark" now reads "changed the theme". (2) A choice that is already the current state (Light, in a light window) changes nothing when clicked. When another item of the same menu has moved the state, the walk clicks that item first and then looks at the choice again. Only a choice that still changes nothing is a finding. Afterwards the walk puts the theme back as it found it, because the attached window is your app. (3) The workspace switcher is a popover (`role="group"`), not a menu, so the walk never found it open. It now opens the box the trigger's `aria-controls` names. Also fixed: `tf-theme.mjs` read colours with a pattern for `rgb()` only. Sevak's colours are `oklch()`, so every surface read as white in both themes, which is why every screen said "the app has no dark theme". The text-contrast check was skipping every `oklch()` colour for the same reason. Colours are now converted by the browser itself, as `tf-mockup-parity.mjs` already did (TF-027). Regression case `sv_006`; all three of its checks fail on the scripts you have now. Miss `MISS-TechieFlow-20261014-02`. | Proved on your app, Windows head, 2026-10-14, old scripts then new on the same running app. Phase-1 list: old gave "the app has no dark theme" on all 5 screens and the three "Change theme" findings on Login. New: no menu findings, and every screen is graded in light and dark, with visual OK in both, so no new contrast finding. `/welcome`: old FAIL with "switch workspace opens nothing" plus the three theme findings. New: OK, light and dark; the switcher opened, and its workspace, "New workspace…" and "Workspace settings…" items were each clicked and did something. Paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase 1`. Login (REQ-FN-036) and Welcome (REQ-RAG-054, REQ-RAG-055) no longer carry a menu finding, and the screen lines read "light + dark themes". |

## Resolution status (TechieFlow team, 2026-10-11)

| ID | Fix | Check it here |
|---|---|---|
| TF-005 | Fixed upstream. (1) `*verify {scope} Sevak --phase N` grades phase N's checklist; `--phase all` grades every phase in turn, phase 1 first, on one boot. `tf-verify-list.sh Sevak all --phase all` prints `PHASES 1 2 3`, and a phase with no checklist is refused, naming the phases that have one. (2) The verdict writes only into the checklist of the phase graded. The ledger `docs/.last-verify.json` keeps every row's phase, so phase 2's scope-all pass no longer wipes phase 1's verdicts. (3) Each pass writes its own run record and gate records with `app_phase`; the second pass starts where the first ended, so it is not refused as an overlap (it was before). (4) `tf-status-facts.sh` and flow-master name the phase: `--phase 3` for this phase, `--phase N` for one earlier phase, `--phase all` for several; a build of this phase still comes first. Regression case `sv_005`; four of its five checks fail on the scripts you have now. Miss `MISS-TechieFlow-20261011-01`. | Proved here on your files, read only: the new status reads "86 to verify across phases 1, 2" (phase 1: 52, phase 2: 34) and gives the command below. Paste into Sevak's agent: `/TechieFlow:agents:verifier *verify all Sevak --phase all`. The verdict table heads each pass with its phase and checklist, phases 1 and 2's checklists get their Status cells, and `docs/metrics/runs.jsonl` gains three `verify-phase` records with `app_phase` 1, 2 and 3. |

## Resolution status (TechieFlow team, 2026-10-06)

| ID | Fix | Check it here |
|---|---|---|
| TF-002 | Fixed upstream in `guard-db.sh`. It now judges what runs, not what a command mentions. (1) When python, node, deno, bun, ruby, perl or pwsh runs code, the guard reads that code: inline (`-c`, `-e`), a heredoc, a file written earlier in the same command (`printf … > s.py && python3 s.py`, `cat > s.py <<EOF`), or a script file, found from the working folder or a folder the command `cd`s into. It refuses the run when the code uses a database library (sqlite3, better-sqlite3, psycopg, mysql2, pg, SQLAlchemy, Microsoft.Data.Sqlite, MongoDB and others) and holds a SQL write (INSERT INTO, UPDATE … SET, DELETE FROM, DROP/CREATE/ALTER TABLE, TRUNCATE). (2) It allows that only when every database path the code names is a throw-away one: under `tests/.artifacts/`, under `/tmp`, or `:memory:`. That is the throw-away data folder for smokes: name it literally in the script. A path the code builds at run time (your `APPDATA`/`TechieDesk` one) counts as the app's database and is refused. (3) A database client counts only when it is the command being run, so a `grep` for those words, or a note written to a file that names them, is no longer refused. Direct client writes and migrations are handled as before. Regression case `sv_002` holds 13 real command shapes. Miss `MISS-TechieFlow-20261006-01`. | Proved here: your copy of the guard got 5 of the 13 wrong (it missed `python3 tools/seed.py`, the same after `cd`, and the `printf` form, and it refused the grep and the feedback note). The new one gets all 13 right, and none of the framework's own scripts or your test scripts is refused. One of yours would be: `tests/verify/req-nfr-010-appmanager-outage.spec.ts` runs `update LicenseCache set ValidatedAt = …` on `apps/Sevak/data/techiedesk.db`. That is the same kind of direct write. It runs through `npx playwright test`, which the guard does not open, so nothing changes for it today; a copy under `tests/.artifacts/` would keep the real data safe. To check: in YOLO, write a small python script that opens your app database and deletes a row, then run it; it is refused, naming the script. The same script pointed at `tests/.artifacts/smoke/app.db` runs. |
| TF-003 | Fixed upstream in `tf-verify-boot.sh`. (1) Each Windows head now starts its embedded browser on its own debugging port, worked out from its relay port: `--port 9223` keeps 9222, and any other port uses relay + 20000 (9261 → 29261). (2) When another Windows head is already up, the new one also gets its own WebView2 data folder under `tests/.artifacts/verify/webview-<port>/`. Two copies of one app would otherwise share one browser process and one list of pages. (3) The boot records the Windows process ids of its own app (the copies of the program that appeared during its start), and `stop --port <n>` kills those alone. It used to kill every copy with `taskkill /IM`. A state file written before this fix is still stopped by name, unless another start of the same program is still up. Regression case `sv_003`. Miss `MISS-TechieFlow-20261006-02`. | Proved on this machine with two copies of MyDiary at once. `--port 9281` booted on debugging port 29281. `--port 9283` printed "1 other Windows head(s) up — this one gets DevTools port 29283 and its own WebView2 data folder". Each relay listed one page, with different target and browser ids. `stop --port 9283` left the first app running and answering; stopping it left no app and no port behind. Here: boot two heads with different `--port` values, list `http://<host>:<port>/json` for each (one page each), then stop one; the other keeps running. You can drop the "one head at a time" rule. Pinning the page by target id is still good practice. |
| TF-004 | Fixed upstream in `tf-verify-tests.sh`, in one run and in `--merge`. Each test's outcome now records where it ran. A row with on-app tests that were all skipped, and none failed, is NOT-TESTED, whatever its unit tests say. The reason names the skip and says a unit test does not measure on-app acceptance. This covers every row class, so your four RAG rows too. A row with no on-app test is graded on its unit tests as before, and a failure on either side still makes the row FAIL. Result files written before the fix get the source from their row. Regression case `sv_004`. Miss `MISS-TechieFlow-20261006-03`. | Proved on your files: `--merge tests/.artifacts/verify/tests-browser.json tests/.artifacts/verify/tests-unit2.json`, old script then new. Old: 24 PASS, 1 NOT-TESTED. New: 16 PASS, 9 NOT-TESTED. Exactly your eight rows changed (REQ-FN-055, FN-056, UI-065, UI-068, RAG-056, RAG-057, RAG-058, RAG-059), each with its skip reason, e.g. "this Windows host has no Hindi (hi-IN)". You can grade from the merged file again; `tests-with-unit.json` no longer needs to be kept aside. |

## Resolution status (TechieFlow team, 2026-10-02)

| ID | Fix | Check it here |
|---|---|---|
| TF-001 | Fixed upstream. In `tf-day1-files.sh`, `--size`, `--kind` and `--phase` now set only `appSize`, `appKind` and `appPhase`, plus `docs/<App>-Phases.md` for Large. AGENTS.md, CLAUDE.md, `.editorconfig` and the document list are written only with `--prefix` (day-1 stage 2). Even then, the document list only gains missing entries and keeps every entry already there. Run with no flag, the script refuses rather than rewriting everything. | Copy `.tfcore/core-config.yaml`, then run `bash .tfcore/utils/tf-day1-files.sh Sevak --size L --kind app`. The output names only `appSize L, appKind app` (and the Phases file, which is left as is because it exists). AGENTS.md and CLAUDE.md are unchanged, nothing new is in `docs/OldDocs/`, and the config differs from the copy in `appSize` only. |

### Mockup check, first run on your mockups (TechieFlow team, 2026-12-04)

The framework now has a mockup check, `bash .tfcore/utils/tf-mockup-check.sh --app Sevak`, which `*mockups` and `*amend-docs` must pass before they end (the owner's two reviews of AstroLyfe's mockups, 4 Dec 2026). It was run read-only on this project's mockups and source on 4 Dec; nothing here was changed. Wrong flags it gave were faults in the check and are fixed there. These are the ones that hold. Nothing blocks you until your next `*mockups` or `*amend-docs`, which will have to clear them: fix the mockup, or write a deliberate difference in the UI design's "Left out, and why" or "Mockup rules" table (template `app-uidesign-tmpl.md`).

130 findings, by kind:

| What the check found | Count | Where | What to do |
|---|---|---|---|
| A sentence beside a page title | 23 | admin-events, agents, assistant, automations, backup, browser-settings, content, data-storage, documents, email, family, ideas, import, inbox, memory, places, plan, review, routines, senders, tasks, token-usage, tools | the header keeps the title and the screen's buttons; a date or a count may stay when marked `data-tf-value` |
| A requirement number in brackets on a screen, "(BRD-292)" | 107 | the shared pane on 34 screens, and 73 lines more across agents, automations, backup, browser, browser-settings, connectors and others | take the numbers off the screens; they belong in the UI design |
