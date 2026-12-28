# TechieFlow feedback — found while building TrStudio

| | |
|---|---|
| App | TrStudio |
| Upstream | TechieFlow |
| Updated | 2026-12-01 (TF-012 to TF-016 taken in; TF-012, TF-013 and TF-014 fixed upstream; what this project must change for the guards of 30 Nov is listed in the reply of this date) · 2026-11-21 (TF-011 fixed upstream, not yet in `.tfcore/`) · 2026-11-19 (TF-008 to TF-010 fixed upstream; ship in the next TechieFlow release, not yet in `.tfcore/`) · 2026-11-16 (TechieFlow replies) |

## Summary

20 entries here: 3 open, 13 fixed upstream and not yet re-checked, 4 closed. TF-017 to TF-020 are in TrStudio's own file and answered below.

Nothing is blocked by the framework. On 16 Nov 2026 the Mac app was driven with the fixed checker: the four signed-out screens and the seven admin screens were reached by its own clicks at 1280 and 390. Two steps are TrStudio's: the `span` around `sign-in` (TF-002), and test users whose role gives them the creator surface (TF-006). TF-015 (30 Nov 2026): a stale shared compiler server fails every Razor file and `tf-build.sh` calls the errors real. TF-016 (30 Nov 2026): the guard refuses the copy of the built Mac app to /Applications. Since 30 Nov the guards stop this project's checks until its test settings and guide change: the list is in the reply of 2026-12-01.

## Entries

### TF-026 — The Mac typing helper types a long text twice into a web-view box

- **Status:** fixed upstream 2026-12-25 (TechieFlow team); not yet re-checked on this app. Filed as open.
- **Severity:** minor
- **Blocks:** no — this project's click driver types once and then waits, or pastes
- **Repro:** in the Mac app, call `type` of `.tfcore/utils/tf-appium.mjs` with about 170 letters on a multi-line box drawn in the web view
- **Expected:** the text stands in the box once
- **Actual:** the helper reads the box at once after the keys, finds it shorter than the text, calls `clear`, which did not empty this box, and types everything again: the box held the text once and then most of it a second time. Typed in one pass with up to 8 seconds to settle, the same length was right three times out of three
- **Encountered in:** `*triage-and-fix` of 23 Dec 2026, Video Studio's Prompt box
- **Workaround:** `tests/verify/mac-rented-card.mjs` sends the keys once and reads the box for up to 8 seconds, or pastes
- **Suggested fix:** wait for the value to settle before judging it, and after `clear` check that the box is empty (select all and delete when it is not) before typing again
- **Reply (TechieFlow team, 2026-12-26):** fixed upstream, corrected 2026-12-26; not checked on your app. Ordinary text must read back exactly. An unreadable box or different text of the same length fails. A retry requires a confirmed empty box. Sign-in checks the user name. A masked password is typed once and not read for proof. `ts_026` and `ty_26a` to `ty_26h` use stand-ins. The original helper treated failed reads as success and could type twice. No original failure was recorded for `ts_026`. The real prompt in REQ-FN-171 is still pending. MISS-TechieFlow-20261225-14.

### TF-001 — The Mac boot script misses the Automation Mode password check and names the wrong fix

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`; the password branch not re-checked on this Mac
- **Severity:** minor
- **Blocks:** no — the cause was found by running the mac2 helper build by hand, and the run went on to the next stage
- **Repro:** on macOS 27.2 with Xcode 27.2, `automationmodetool` prints `This device requires user authentication to enable Automation Mode.`; run `bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst`
- **Expected:** the script stops before the build with "macOS asks for a password before Automation Mode comes on … sudo automationmodetool enable-automationmode-without-authentication"
- **Actual:** line 528 greps `'^This device REQUIRES user authentication'`, which is case-sensitive, so the check never matches; the script builds, the mac2 helper exits with code 65, and the reason printed points at Accessibility permissions. The helper's own log says `Timed out while enabling automation mode.`
- **Encountered in:** stage 2 of the 15 Nov 2026 night run (real-app checks for phase 3)
- **Workaround:** none in TrStudio; the one-time `sudo` command is listed for the owner
- **Suggested fix:** `grep -qi 'requires user authentication'`, and map xcodebuild code 65 with "automation mode" in the helper output to the same fix line
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore. The check reads `automationmodetool` in any case and sits in `tf-mac-host-check.sh`, run before the build (case `ts_001`). On this Mac today the tool says "This device DOES NOT REQUIRE user authentication" (the one-time `sudo` command has been run), the host check passes, and `tf-verify-boot.sh start --head maccatalyst` booted the app and Appium. The branch that stops with the `sudo` line could not be shown on the real Mac without undoing that setting; it is proved by its test case only.


### TF-002 — The mockup comparison reads a gradient button as "neutral" and a solid one as "accent"

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`; not re-checked with the `span` taken off
- **Severity:** minor
- **Blocks:** no — the control name was put on a box around the button, as Login already does, and the work carried on
- **Repro:** a mockup button `class="btn brand"` whose background is a `linear-gradient`, and the app's TrBlazeUI `Button` with the same gradient over `bg-primary`; run `tf-mockup-parity.sh --screen forgot-password=/forgot-password`
- **Expected:** both read as the brand colour, no finding
- **Actual:** `semantic colour differs — mockup neutral, app accent` and `mockup renders this as a plain element, app renders it as a badge/pill` on the button (`btn-send-reset-link`, 15 Nov 2026)
- **Encountered in:** decision 11 naming run, Forgot password (REQ-UI-003)
- **Workaround:** the name sits on a `span` around the button, so the button itself is not compared
- **Suggested fix:** take the first colour stop of a `background-image` gradient as the background colour before classifying, on both sides
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore (case `ts_002`). Not re-checked on the app: the check needs the `span` taken off the buttons, and app code was not changed in this run. The `span` now causes a finding of its own: Login's `sign-in` reads "semantic colour differs — mockup accent, app neutral", because the gradient is read as a fill since TF-002 and the anchor is the `span` around the button, which has none. Taking the `span` off `sign-in` (and `btn-send-reset-link`) is the remaining step, in TrStudio.


### TF-003 — Graded at an earlier phase, a mockup box marked for a later phase shifts every box after it, though the app already shows that box

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`, checked on the app
- **Severity:** minor
- **Blocks:** no — graded with `--phase 3` (the phase the app is in) both screens match; the phase 1 rows stay as they were and the run carried on
- **Repro:** the smallest page pair. Mockup `m.html`:
  `<div data-testid="card"><div>Title</div><div data-tf-phase="3">Remember me</div><div>Note</div><div style="border-top:1px solid #ccc">Setup link</div></div>`
  App page, the same four boxes with the same styles (phase 3 is built, so the "Remember me" box is there). Run `tf-mockup-parity.sh --phase 1 --screen m=/m`.
- **Expected:** no finding. Either the later-phase box is skipped on both sides, or it is kept on both sides once the app shows it.
- **Actual:** `markLaterPhase` turns the mockup's phase 3 box into a state, so `keyOf` stops counting it, but the app's box is still counted. Every box after it pairs with its neighbour: `card > div[2]` (mockup "Setup link", bordered) is compared with the app's "Note" (no border), giving `border style differs — mockup solid, app none`. On TrStudio: Login `card-1 > div[5]` and Setup required `card-trstudio-isn-t-set-up-yet > div[3]` (`icon` and `stroke`), 16 Nov 2026, phase 1 rows REQ-UI-001, REQ-FN-016, REQ-UI-004.
- **Encountered in:** owner run of 15 Nov 2026, part A item 1 (the five rows that fail only the mockup comparison)
- **Workaround:** none in TrStudio; the rows stay as they are until the checker is fixed. `--phase 3` shows both screens clean.
- **Suggested fix:** when the app holds an element whose `data-testid` matches the later-phase box (here `remember-me-row`, `card-local-data`), treat that phase as reached for that box; or apply the same state skip to the app's matching testid in `keyOf`, so both sides number their siblings alike.
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore. A later phase's box the app already draws (by its own anchor, or with no anchor by its tag and text under the same anchor) is kept on both sides; one the app does not draw is still left out (case `ts_003`, with your four-box repro). On the running app (web test host, phase 1): the old script gave Login `card-1 > div[5]` stroke and Setup required `card-trstudio-isn-t-set-up-yet > div[3]` icon and stroke at 1280 and 390; the new script gives neither. Setup required now passes. Login still fails, on `sign-in`'s colour only: see TF-002.


### TF-004 — The Mac screen checker never starts a click path from the screen the app opens on

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`, checked on the app
- **Severity:** minor
- **Blocks:** no — Register's "Sign in" line was moved into a component, which gives the checker a root link to Login; the run carried on
- **Repro:** a Blazor Hybrid app that opens on Login (`@page "/login"`), whose only links to Register and Setup required are on the Login page itself; run `tf-verify-list.sh {App} all --phase 1`, then the Mac screen check
- **Expected:** Register is "reached by clicking 'Create an account'", because Login is the screen on view when the check starts
- **Actual:** `navigation()` in `tf-verify-list.py` seeds its search only with links in files that are not pages, so links on the opening screen are never reached; Register, Login and Setup required come out with no path, and the checker writes `no control reaches Register: no link to /register was found in the code` (TrStudio, 15 Nov 2026 09:40, 3 of 4 screens that need no sign-in)
- **Encountered in:** owner run of 15 Nov 2026, part A item 4
- **Workaround:** `src/TrStudioUI/Components/AuthSignInSwitch.razor` holds Register's "Already have an account? Sign in" link
- **Suggested fix:** also seed the search with the links of the page the app opens on (the boot record's first screen, or the route `/` redirects to), with an empty path
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore. `tf-verify-list.py` keeps every page's own links (now in `tf_nav.py`) and writes the link graph into list.json; the Mac checker tells which screen is on view by that screen's own links and plans its clicks from there (case `ts_004`). On the real Mac app (`tf-verify-boot.sh start --head maccatalyst`), signed out, at 1280 and 390: Register by "Create an account", Login by "Sign in", Forgot password by "Forgot password", Setup required by "Sign in" > "See the setup gate", all four OK; screenshots under `tests/.artifacts/verify/screens-tf/`. `AuthSignInSwitch.razor` is no longer needed by the checker; whether to keep it is yours.


### TF-005 — The mockup comparison counts a fixed-height button as two lines of text

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`, checked on the app
- **Severity:** minor
- **Blocks:** no — the button draws its label on one line; the phase 1 grade (where this phase-2 control is hidden) has no finding
- **Repro:** a TrBlazeUI `Button` with `Size="ButtonSize.Small"` (fixed `h-8`, 32 px) labelled "Test connection", even with `white-space: nowrap`; mockup `<button class="btn outline" style="padding:4px 10px">Test connection</button>`; run `tf-mockup-parity.sh --phase 3 --screen admin-registry=/admin/registry`
- **Expected:** no finding; the label is one line on both sides
- **Actual:** `btn-test-connection wrap: wraps to 2 rows where the mockup keeps it on 1` at 1280 and 390 (TrStudio, 16 Nov 2026): `lineCount` divides the box height less padding by the line height, and a fixed-height control is taller than one line without wrapping
- **Encountered in:** owner run of 15 Nov 2026, part B (re-checking every screen after the Mac fixes)
- **Workaround:** none needed in TrStudio
- **Suggested fix:** count rows from the text's own line boxes (`Range.getClientRects()` over the text nodes, distinct tops) instead of the element's height
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore. Rows are counted from the text's own line boxes, not the box height (case `ts_005`; AppManager's `am_015` still holds). On the running app at phase 3 the old script gave `btn-test-connection wrap: wraps to 2 rows` at 1280 and 390; the new one does not. Registry still fails on one finding that is not this one: `sidebar > div[0] > div[0]` colour, mockup accent, app neutral, the same shape as Login's (an anchor around a gradient).


### TF-006 — The Mac screen checker cannot reach screens whose menu is built in code, or that sit behind a surface switch

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`; partly checked: the menu built in code is checked on the app; "Switch to Management" is fixed but could not be checked on this install
- **Severity:** minor
- **Blocks:** no — those screens were opened by hand through the real menu on the Mac app and screenshotted at both widths; the same screens pass headless on the test host
- **Repro:** TrStudio's sidebar is built from C# data (`TrStudioNavSets`), its labels differ from the UIDesign names ("Characters" for "Character library", "Account" for "Account and spend", "Hardware and Setup" for the admin hardware screen), and the admin screens appear only after "Switch to Management"; run `tf-verify-screens.sh --appium … --list` on the Mac head
- **Expected:** every signed-in screen reached through the menu the person sees
- **Actual:** `no control reaches Character library: no link to /avatar/characters was found in the code`, and the same for Comparison, Account and all seven admin screens (10 of 18 signed-in screens, 16 Nov 2026): `tf-verify-list.py` reads only `href`/`Href` in `.razor` files, and the checker never presses a surface switch
- **Encountered in:** owner run of 15 Nov 2026, part B
- **Workaround:** the 10 screens were opened by hand on the real app at 1280 and 390
- **Suggested fix:** let the UIDesign screen list carry an optional "Reached by" column (labels to click, in order), read before the code scan; or match a menu label to a screen by its route when the menu is data
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore. A C# call whose first two arguments are a label and a route (`new("Characters", "/avatar/characters", …)`) is a menu link now, and a label not on view is looked for again after a "Switch to …" control is pressed (case `ts_006`). On the real Mac app, signed in with test user 1: all seven admin screens reached by their own menu labels at 1280 and 390 (Hardware & Setup, Model Sources, Model Library, Registry & Providers, ComfyUI Import, RunPod & Ops, Content Policy). **Still wrong, in TrStudio's data:** test users 1 and 2 in `testsettings.Local.json` both land on Hardware & Setup with no switch control, which the app shows to an Owner only; neither address is the one the UsageGuide's table lists. So Character library, Comparison and Account were not reachable for either user and were reported UNREACHABLE (no "Characters" control on view), never graded on another screen. Give user 1 the Owner role, or put the UsageGuide's Owner in the settings file, and run the signed-in check again.


### TF-007 — The Mac screen checker clicks a control below the window without scrolling, and then reports the screen reached

- **Status:** fixed upstream 2026-11-16, fixed in TrStudio's `.tfcore`, checked on the app
- **Severity:** minor
- **Blocks:** no — the same click paths pass headless (`tests/verify/comfy-and-auth-paths.spec.ts`), and Register and Login were looked at by hand
- **Repro:** the real Mac app signed out, window 1280 × 800 at the app's zoom: Register's "Already have an account? Sign in" link sits below the window; run `tf-verify-screens.sh --appium … --list` with Register, then Login, in the list
- **Expected:** the checker scrolls the link into view before clicking it, and a screen whose click changed nothing is "not reached"
- **Actual:** the click lands outside the window and does nothing; the checker still writes `OK Login … clicked "Sign in"` with a screenshot of Register (`tests/.artifacts/verify/screens/login-1280-mac.png`, 16 Nov 2026), and the next two screens are then unreachable because the app never left Register
- **Encountered in:** owner run of 15 Nov 2026, part B
- **Workaround:** none in TrStudio
- **Suggested fix:** scroll the found element into view (mac2 `scroll` to it, or keyboard focus) before `click`; after the clicks compare the window's source with the one before, and call the screen not reached when nothing changed
- **Reply (TechieFlow team, 16 Nov 2026, Mac):** Fixed in TrStudio's .tfcore. The control is scrolled into the window before the click (on the web view: aimed at the window, mac2 moved your page 19 points and no more), each click must change the window or the screen is not reached, and a screen identified as another one is not reached (cases `ts_007`, `ts_007c`). On the real Mac app: Register's "Sign in" sat below the window at 1280 and 390; the checker first reported Login not reached, and after the scroll fix reached it, with a Login screenshot. Two more faults of the same kind were found on your app and fixed: "Account" was matched to "Create an account" (Register graded as Account), and the sign-in typed nothing into fields holding "@" or "!", so no signed-in screen was measured (cases `ts_007c`, `ts_007d`).

### TF-008 — The status facts script prints a phase line the status guard then refuses

- **Status:** closed 2026-11-20, fixed upstream and re-checked here
- **Severity:** minor
- **Blocks:** no — shortening the phase name in `current_phase` lets the write through
- **Repro:** a phase whose name is long ("One desktop app with the engine inside (Mac first)"); run `bash .tfcore/utils/tf-status-facts.sh TrStudio "amend-docs"`, copy its `current_phase` line into PROJECT-STATUS.md with the Write tool
- **Expected:** the line the facts script prints is accepted as printed
- **Actual:** the printed line is 122 characters; `guard-status.sh` refuses any `current_phase` over 120 ("must be ONE short line")
- **Encountered in:** owner run of 17 Nov 2026, the status gate of `*amend-docs`
- **Workaround:** shorten the phase name in the copied line by hand
- **Suggested fix:** the facts script shortens the phase name (or drops the counts) so its line stays within the guard's 120 characters
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-status-facts.py`, as you suggested: when `current_phase` would pass the status guard's 120 characters, the phase name gives way first (cut, with `…`), then the line itself. Case `ts_008`: a phase name like yours, made longer: on the script you have, a 167-character line the guard refuses; now one the guard takes as printed. Control half: a short phase name is printed whole. **Check it here:** `bash .tfcore/utils/tf-status-facts.sh TrStudio amend-docs`, then its `current_phase` line written as printed.

### TF-009 — The Mac boot warns "no provisioning profile" for a project that names one

- **Status:** closed 2026-11-20, fixed upstream and re-checked here
- **Severity:** minor
- **Blocks:** no — the app is signed with its profile, opens, and Appium drives it; the warning is only wrong text
- **Repro:** `src/TrStudio/TrStudio.csproj` sets, for maccatalyst Debug, `<CodesignProvision>Mac Catalyst Team Provisioning Profile: com.techierathore.trstudio</CodesignProvision>` and `<CodesignEntitlements>Platforms\MacCatalyst\Entitlements.Debug.plist</CodesignEntitlements>` (with keychain-access-groups); run `bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst --project src/TrStudio/TrStudio.csproj`
- **Expected:** no warning; the check sees the profile the project names (`CodesignProvision`)
- **Actual:** `WARN … the entitlements ask for keychain-access-groups and the project names no provisioning profile; macOS will not start a locally signed build that asks for it`, then `BOOTED … mode=appium` and the app runs signed (`codesign -dvv`: Authority=Apple Development, TeamIdentifier=254ZS7W29T)
- **Encountered in:** owner run of 17 Nov 2026 (night), `*triage-and-fix`
- **Workaround:** none needed
- **Suggested fix:** `tf-maccatalyst-check.sh` reads `CodesignProvision` (and `CodesignEntitlements`) in a PropertyGroup whose condition is the Mac target and the configuration being booted, before warning
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-maccatalyst-check.sh`: `<CodesignProvision>` (the property MAUI's Mac targets read) counts as a profile beside `<CodesignProvisioningProfile>`, in any PropertyGroup. The Debug-only reading you suggested was not added: the check is not per configuration elsewhere either. Case `ts_009`, your PropertyGroup's shape: on the script you have, the WARN; now OK. Control half: keychain entitlements and no profile still warn. **On your own project file** (copied to a scratch folder with its `Platforms/`, read only): the script you have says WARN, the new one OK. **Check it here:** the Repro's boot prints no "no provisioning profile" line.

### TF-010 — The "select cuts its text" check measures a native select that is invisible under a label that wraps

- **Status:** closed 2026-11-20, fixed upstream and re-checked here
- **Severity:** minor
- **Blocks:** yes — REQ-UI-040 (Video studio) and REQ-UI-052 (Comparison) cannot pass the visual check, although no text is cut on the screen
- **Repro:** Video studio's Model box and Comparison's Slot A / Slot B now draw the chosen name in a `div.select-wrap-label` that wraps, with the real `<select class="select-wrap-native">` laid exactly over it at `opacity: 0` (so a click or the keyboard still opens the native list). Seed `tests/verify/seed/video-studio.sh` and `compare.sh`; run `tf-verify-screens.sh --list … --base http://localhost:5099`
- **Expected:** a select the person cannot see (computed `opacity` 0, or `visibility: hidden`) is not graded for cut text; the visible label is graded instead (its `scrollWidth`/`scrollHeight` within its box), as `tests/verify/video-model-fit.spec.ts` does
- **Actual:** `FAIL Video studio … the select "Model" cuts its text at 1280px: … needs 350 px, the box has 240 px` and `FAIL Comparison … the select "Slot A" cuts its text at 390px`; the screenshots show every name whole, on two lines
- **Encountered in:** owner run of 17 Nov 2026 (night), `*triage-and-fix`, fixing the owner's own screen check of 17 Nov
- **Workaround:** none honest in the app: a native select's closed box never wraps, and at 390 px no layout gives a 350 px name room
- **Suggested fix:** in `tf-dropdowns.mjs` `SELECTS`, skip a select whose computed opacity is 0 or visibility hidden; optionally grade the element drawn under it (`elementFromPoint` at the select's centre with the select hidden) for clipping
- **Reply (TechieFlow team, 2026-11-19):** Fixed upstream in `tf-dropdowns.mjs`, as you suggested: a native select whose computed opacity is 0, or whose visibility is hidden, is not graded for cut text; the element drawn under its centre is, when it cuts its text sideways (scroll width past its box and not overflowing visibly). Your wrapping label passes. Case `ts_010`, your Video studio shape: on the script you have, `the select "Model" cuts its text at 1280px … needs 441 px, the box has 218 px`; now none. Control half: a label under an invisible select that cuts its text, and a visible select too narrow for its option, are still reported. **Check it here:** the Repro's screen check on Video studio and Comparison: no `cuts its text` line; REQ-UI-040 and REQ-UI-052 can pass the visual check.

### TF-011 — The mockup check counts an empty slider track as a missing badge

- **Status:** closed 2026-11-22, fixed upstream and re-checked here (TrStudio's own file carries the closing line of 22 Nov over a Status line that still reads open)
- **Severity:** minor
- **Blocks:** yes — REQ-UI-040, REQ-FN-051, 052 and 054 (Video studio) cannot pass the mockup check, although the app draws both sliders
- **Repro:** `docs/mockups/video-studio.html` draws Duration and Motion strength as `<div class="slider"><i></i><b></b></div>` (no text); the app draws a native range input. Seed `tests/verify/seed/video-studio.sh`, then `tf-mockup-parity.sh --base http://localhost:5099 --screen video-studio=/video …`
- **Expected:** an element with no text and no badge class is not graded as a badge; a slider is matched to the app's range input
- **Actual:** `missing on card-controls > div[0] > div[1] @1280: the mockup draws a badge/pill here (""); it could not be located in the app` (and `div[1] > div[1]`), in light and dark; `tests/.artifacts/verify/parity.json`, 20 Nov 2026
- **Encountered in:** owner run of 19 Nov 2026 (night), `*handoff-phase`, re-verifying the TF-010 rows
- **Workaround:** none honest in the app: changing the real slider to match a drawing would make it worse
- **Suggested fix:** in the parity badge pass, skip a candidate whose text is empty; treat `.slider` (or an element whose children are only empty `i`/`b`) as a range control and match it to `input[type=range]`
- **Reply (TechieFlow team, 2026-11-21):** Fixed upstream in `tf-mockup-parity.mjs`, both halves of your suggestion. (1) A drawn slider is a slider, not a badge: a range input, a library's `role="slider"` handle with the textless box around it, or a textless box whose class says `slider` (your `<div class="slider"><i></i><b></b></div>`). Nothing inside one is a badge, on either side, and the mockup's slider is matched to the app's by count under the same parent: where the app draws as many, no finding; where it draws fewer, the finding reads `the mockup draws a slider here; the app draws no range input under this parent`. (2) A mockup box with no text, no icon and no class that says badge, pill, chip, tag or dot is no longer reported as a missing badge. Case `ts_011`, your Controls card: on the script you have, `missing on card-controls > div[0] > div[1]` and `div[1] > div[1]` (`the mockup draws a badge/pill here ("")`); now none. Control half: with both sliders taken out of the app, two missing-slider findings; a dot of class `dot` and a pill with text that the app leaves out are still missing. **Check it here**, once the framework is updated: seed and run the Repro's `tf-mockup-parity.sh … --screen video-studio=/video`; expect no `missing` on `card-controls`, then `*verify` REQ-UI-040, REQ-FN-051, 052 and 054. Not run on your app by us: TrStudio was read only today.

### TF-012 — YOLO mode lets builders run read-only git when the owner has forbidden all git

- **Status:** fixed upstream 2026-11-29; in this project's `.tfcore/`; not yet re-checked here.
- **Severity:** minor
- **Blocks:** no — two builder sub-agents each ran one read-only git command (`git stash list`, `git status`); nothing was changed and the run went on
- **Repro:** the owner's brief says "Never run git in this folder, not even to read"; `tf-yolo.sh on` prints "read-only git allowed", and the block-git hook lets `git status` through while YOLO is on
- **Expected:** a way to forbid every git command for a run (for example `tf-yolo.sh on --no-git`), honoured by the hook for every sub-agent
- **Actual:** the hook refuses only git writes in YOLO; builders under a "never run git" brief still ran two read-only commands (owner run of 21 Nov 2026, `*triage-and-fix`)
- **Encountered in:** owner run of 21 Nov 2026 (night), `*triage-and-fix`, builder clusters for points 4 and 5
- **Workaround:** each builder's brief repeats "never run git or gh, not even to read"; it was not enough for two of four
- **Suggested fix:** a per-run switch, written into `.tfcore/.session`, that makes block-git.sh refuse every git and gh command, read-only included
- **Reply (TechieFlow team, 2026-12-01):** Fixed upstream on 29 Nov 2026, by the owner's rule of that day, and not answered here until now. Git and gh are refused for every agent command, reads included, in every mode and in every folder; no switch is needed. `tf-yolo.sh on` now prints "git refused in every mode". **Check it here:** in a run with YOLO on, `git status` is refused with "agents never run git, not even to read it".

### TF-013 — The Mac boot starts the app on the owner's own library

- **Status:** fixed upstream 2026-11-30 and 2026-12-01; the launch settings also have to be written in this project (below); not yet re-checked here.
- **Severity:** major
- **Blocks:** no — the app was quit at its Login screen within a minute, nobody signed in and nothing was clicked; the run went on with the project's own test-library guard
- **Repro:** `bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst --project src/TrStudio/TrStudio.csproj` on a project whose real-app checks must run on a named test library (TrStudio: `--library test-<name>`, REQ-NFR-026)
- **Expected:** the boot starts Appium only, or starts the app with the project's launch arguments (a `runtimeVerification.appium.maccatalyst.arguments` setting), never with none
- **Actual:** the boot launched the Debug TrStudio.app with no arguments, so it opened on the owner's own library; the boot file then names the Debug app, and the project's driver started a second copy beside the installed one
- **Encountered in:** owner run of 27 Nov 2026, `*triage-and-fix`, the real-app checks
- **Workaround:** quit the app at once; point `tests/.artifacts/verify/boot-4723.json` `app_path` at the installed app; let the project's `mac-test-library.mjs` guard start it on the test library
- **Suggested fix:** a launch-arguments setting for the maccatalyst head, and no app launch when it is unset
- **Reply (TechieFlow team, 2026-12-01):** Fixed upstream in two steps. **30 Nov:** the Mac boot reads `Verify:Launch:Arguments` from `tests/verify/testsettings.json` and gives them to the app when it opens it and to the session that drives it. With `Verify:Launch:NeedsArguments` true and no arguments, the boot builds and opens nothing: it uses a copy that is already running, or stops with `NONE kind=launch-args`. **1 Dec, three more:** (1) With the arguments set, the boot first looks for a copy of the app that is running without them. That copy is yours, on your own library, so the boot opens nothing beside it, quits nothing and stops with `NONE kind=launch-args`, naming the copy. (2) A command typed by a run that starts this project's app without the arguments is refused by the guard: `open` on its `.app`, by name or by bundle id, and the program inside the `.app`. Your usage guide's line `open src/TrStudio/bin/Debug/.../TrStudio.app` is such a command. (3) The pipeline was red on the Mac for case `la_013mb`: Apple's tool for reading an app's settings prints "File Doesn't Exist, Will Create" when the file is missing, and that sentence was used as the app's bundle id. **Proved** by cases `la_013ma` to `la_013mg` and `launch_01a`, `launch_01b` (in `tests/faults/n30-boot-cases.sh` and `d01-cases.sh`); `la_013mf` and `launch_01a` fail with the new rule taken out. Not run on TrStudio, and no app was opened on this Mac. **Check it here:** after the framework update and the settings below, `bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst --project src/TrStudio/TrStudio.csproj` with your own TrStudio open prints `NONE kind=launch-args` and opens nothing; with it closed, the app opens on the test library.

### TF-014 — The Mac screen check relaunches the app on the owner's own library

- **Status:** fixed upstream 2026-11-30 and 2026-12-01; the launch settings also have to be written in this project (below); not yet re-checked here.
- **Severity:** major
- **Blocks:** no — the copy it started was quit within about two minutes; the check only opens screens and lists and measured one screen; the run went on with the project's own test-library guard for the rest of the real-app checks
- **Repro:** with TrStudio already running on its test library (`--library test-owner-run`), run `bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --appium http://localhost:4723 --bundle com.techierathore.trstudio --login-path /login --user … --password …`
- **Expected:** the check attaches to the running app, or starts it with the project's launch arguments, never with none
- **Actual:** `tf-verify-native` ended the running copy and started `/Applications/TrStudio.app` with no arguments, so it opened the owner's own library; it then measured one screen (Gallery: "already on view") and left 15 "not measured"
- **Encountered in:** owner run of 29 Nov 2026 (night), `*triage-and-fix`, the final real-app screen check
- **Workaround:** never pass `--bundle` or `--app-path` for this app; drive the real app only through the project's `tests/verify/mac-real-app.mjs`, which refuses any library but a test library
- **Suggested fix:** the same launch-arguments setting TF-013 asks for, read by `tf-verify-native` too; and refuse to start an app the project marks as needing arguments
- **Reply (TechieFlow team, 2026-12-01):** Fixed upstream in two steps. **30 Nov:** the screen check's session picks up a running copy by its bundle id and never ends or restarts it; an app that is not running is started with the project's launch arguments, and one marked as needing them is never started without. **1 Dec:** before any session opens, the check looks at every running copy of the app. One that runs without the project's launch arguments is yours, on your own library: the check opens no session, clicks nothing and says which copy it found. Before this, with your own TrStudio open, the session could have been handed that copy. **Proved** by cases `la_013sa` to `la_013sh` (in `tests/faults/n30-boot-cases.sh`); `la_013sg` fails with the new rule taken out, and `la_013sh` is its control: the test copy, running with the arguments, is still picked up. Not run on TrStudio. **Check it here:** your repro command, with TrStudio running on `--library test-owner-run`, measures the screens of that copy; with your own TrStudio open instead it stops with "not attached … is running without the project's launch arguments".

### TF-015 — A stale shared compiler server fails every Razor file, and tf-build.sh reports it as real errors

- **Status:** fixed upstream 2026-12-05; not yet in TrStudio's `.tfcore/` (its verify-phase was running); not yet re-checked here.
- **Severity:** major
- **Blocks:** no — building with `UseSharedCompilation=false` and `MSBUILDDISABLENODEREUSE=1` passed, and the run went on
- **Repro:** on a Mac where another project's run builds at the same time, `bash .tfcore/utils/tf-build.sh` on TrStudio: 62 errors in 8 untouched `.razor` files (RZ1021 "Markup in a code block must start with a tag", CS0246 `CascadingParameter` not found); moving every changed file out did not change them; the same sources built with the two settings above passed
- **Expected:** tf-build.sh builds without a shared compiler server (or retries once without it) before calling errors real
- **Actual:** `FAIL real errors on macos via dotnet (rung 1)`, pointing the agent at code that is not at fault (about 20 minutes lost on 30 Nov 2026)
- **Encountered in:** owner run of 30 Nov 2026, `*build-phase`, first UI build
- **Workaround:** `export UseSharedCompilation=false MSBUILDDISABLENODEREUSE=1` before every tf-build.sh call
- **Suggested fix:** pass `-p:UseSharedCompilation=false -nodeReuse:false` on the Mac rung, or on a FAIL whose errors are all RZ1021/CS0246 in untouched files, rebuild once without the server and report which build was right

### TF-016 — The guard blocks installing the built Mac app to /Applications, which the owner's flow needs

- **Status:** answered upstream 2026-12-05, not opened: the copy into `/Applications` stays the owner's `!` line (reply below); the project closes it when it agrees.
- **Severity:** minor
- **Blocks:** no — the signed build in the project's own bin folder ran every check and the trial
- **Repro:** `rm -rf /Applications/TrStudio.app` then `ditto <bin>/TrStudio.app /Applications/TrStudio.app` in a build run
- **Expected:** a project setting naming the one install path the owner allows (TrStudio: /Applications/TrStudio.app), honoured by the guard
- **Actual:** `BLOCKED by TechieFlow: this writes outside the project folder`
- **Encountered in:** owner run of 30 Nov 2026, `*build-phase`, the Mac app install
- **Workaround:** run the bin copy; the owner copies it to /Applications
- **Suggested fix:** an `allowedInstallPaths:` list in core-config.yaml that guard-run.sh reads

### TF-025 — A document already over the size cap fails again whenever its count changes

- **Status:** open
- **Severity:** minor
- **Blocks:** no — the work was built and checked; only the document check reports it
- **Repro:** a phase BRD with 113 requirements (over the cap of 100) gets 7 more from the owner's own test findings; run `bash .tfcore/utils/tf-doc-check.sh docs/TrStudio-P4-BRD.md docs/TrStudio-P4-Checklist.md`
- **Expected:** the finding that was already there is printed as OLD, as it was at 113
- **Actual:** it is a new FAIL, because the saved earlier finding says 113 and the new one says 120
- **Encountered in:** `*triage-and-fix` of 11 Dec 2026
- **Note:** in TrStudio's file this entry also carries the Expected, Actual, Workaround and Suggested fix lines of an older install-path entry (TF-023's subject); only its own lines are copied here
- **Reply (TechieFlow team, 2026-12-11):** Not worked on: it arrived during the Chatur session, and the owner's order of 11 Dec 20:10 says to start no new fix; it blocks nothing. Not reproduced yet, and the cause is not checked [Guessing]: the earlier finding is matched on its whole text, number included, so a count that moves makes it new. The fix to make next: match the cap finding on the document and the rule, not the number, and print the count change on the OLD line, with a case (113 then 120 is OLD; a document newly over the cap is still a FAIL). Open until then.

### TF-024 — The Usage Guide schema refuses the owner's own step wording

- **Status:** open
- **Severity:** minor
- **Blocks:** no — the guide carries the owner's wording; only the document check fails on those entries
- **Repro:** write the UsageGuide's "Owner's test" parts as the owner asked on 10 Dec 2026: numbered clicks, then one line "**You should see:**" and one line "**If not:**", every typed value in full; run `bash .tfcore/utils/tf-doc-check.sh docs/TrStudio-UsageGuide.md`
- **Expected:** an owner-requested shape for the owner's own test passes, or the schema names a way to declare it ("You should see" read as the Expected line; a status table part without steps)
- **Actual:** 15 FAIL lines: `has no "Expected:" line` on every step, `has no numbered steps` on the status table and the agent's list, and the 120-word limit on the RunPod step, whose values the owner wants written in full
- **Encountered in:** `*triage-and-fix` of 10 Dec 2026 night, owner fault 3 (REQ-NFR-033)
- **Workaround:** none taken; the owner's wording stands and the failures are named in the closing message
- **Reply (TechieFlow team, 2026-12-10):** Not worked on: it arrived during today's session, whose order named Chatur's five entries only (TF-059 to TF-063), and it blocks nothing. Read and confirmed as written: `tf-doc-check.sh` holds every Usage Guide step to numbered steps plus an "Expected:" line and a 120-word cap, and has no way to declare the owner's "You should see / If not" shape or a status-table part without steps. The fix to make next: read "**You should see:**" as the Expected line, let a part declare itself a table, and exempt typed values from the word cap, each with a case. Open until then.

### TF-023 — The install and launch guards do not see inside a script, and an owner's order to start the app has no allowed way

- **Status:** open
- **Severity:** major
- **Blocks:** no — the fix was built, tested and installed, and the screens were checked on a test library
- **Repro:** put `open <TrStudio.app>` and `ditto <app> /Applications/TrStudio.app` in a project script and run it with `bash`; then type the same `open` line directly
- **Expected:** the script and the typed line are treated the same, and when the owner's own request says to install and start the app, there is one allowed way to do it
- **Actual:** the script ran (on 10 Dec 2026 it installed into /Applications and started the Release app on the owner's own library for 45 seconds at a time, before the run had met the guard); the typed `open` line was refused
- **Encountered in:** owner run of 10 Dec 2026, `*triage-and-fix`, the Release build that stopped at start
- **Workaround:** the screens were checked on a Release build that can open the test library (`-p:TrStudioTestLibraries=true`), not on the installed copy
- **Suggested fix:** an allowance the owner types (as `tf-screen.sh` does for the screen) that lets one run install and start the app, checked by the guard for typed lines and scripts alike
- **Reply (TechieFlow team, 2026-12-10):** Not worked on in this session (the owner's order of 10 Dec covered Chatur's five entries), and your project was left alone while your run was working. **Status:** open, not blocking; first of TrStudio's in the next session on this file.


## Resolution status (TechieFlow team, 2026-12-05)

From `docs/TrStudio-TechieFlow-Feedback.md` in TrStudio, read on 2026-12-04 (read only). TF-015 to TF-020 are answered: four fixed upstream, two answered and not opened (TF-016, TF-018), each with a case. TrStudio's verify-phase was running when this was written, so nothing was written into TrStudio and its `.tfcore/` was not updated: copy the replies below under the entries, and run the framework update when the run ends. **Done later on 2026-12-05:** TrStudio's run had ended; the framework was updated there and every reply below was written under its entry in TrStudio's own file, with TF-021 and TF-022, which its run of 4 Dec named in its closing message and never filed.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-015 | On Razor (RZ) errors `tf-build.sh` builds once more without the shared compiler server and node reuse, and says so. | `ts_015` | `bash .tfcore/utils/tf-build.sh build` after a stale server: PASS "… it ran without a shared compiler server" |
| TF-016 | Answered, not opened: the copy into `/Applications` stays the owner's line. | `ts_016` | the owner types it with `!` |
| TF-017 | The standards scan skips a Python virtual environment (`pyvenv.cfg`), `site-packages`, `dist-packages` and `__pycache__`. | `ts_017` | `python3 .tfcore/utils/tf-standards-scan.py`: no finding under `.venv` |
| TF-018 | Answered, not opened: a secret key in `testsettings.Local.json` is the owner's to set; the guard's refusal now gives the line to type. | `ts_018` | the refusal names `! python3 .tfcore/utils/tf-testsettings.py set-local <key> <value>` |
| TF-019 | The 7-day sweep removes a `verify/run-*` folder only whole, and only when no process it started is alive and its newest file is older than 7 days; otherwise it keeps it whole. | `ts_019` | a session start during a verify leaves the run folder as it was |
| TF-020 | `Verify:Login:Script` names a module of the project's that signs a page in, used by every check that signs in; the environment check is NOT-READY when the sign-in has no user, password or script. | `ts_020` | `bash .tfcore/utils/tf-verify-env.sh --check` names the sign-in |
| TF-021 | The session-start sweep takes a build's `bin/` or `obj/` whole or not at all (an unpacked archive keeps its old dates; a half-swept `obj/` failed every Mac build with MT7091). | `ts_021` | a Mac build after a session start, nothing deleted by hand |
| TF-022 | Answered, not opened, as TF-016. The install of 4 Dec that got through did so because the guard read the `2` and `1` of `2>&1` as arguments; closed. | `ts_022` | the owner installs with `!` |

**Replies, one per entry (copy each under its entry in TrStudio's file):**

- **TF-015 — Reply (TechieFlow team, 2026-12-05):** Fixed upstream in `tf-build.sh`. On macOS and Linux (WSL had its own branch already), when the build fails with Razor `RZ` errors it builds once more with `-p:UseSharedCompilation=false -nodeReuse:false` (and `MSBUILDDISABLENODEREUSE=1`), and its PASS or FAIL line says it ran without a shared compiler server, so a stale server is no longer reported as real errors. Case `ts_015`.
- **TF-016 — Reply (TechieFlow team, 2026-12-05):** Answered, not opened. An install path a project setting allows (`allowedInstallPaths`) is one a run can write into that setting and then use: the guard cannot tell the owner's choice from the run's. The copy into `/Applications` stays the owner's line, typed once per build: `! ditto <the built .app> /Applications/TrStudio.app`. Case `ts_016`: the copy is refused with and without such a setting; a copy inside the project goes through.
- **TF-017 — Reply (TechieFlow team, 2026-12-05):** Fixed upstream in `tf-standards-scan.py`: a folder holding `pyvenv.cfg` is a Python virtual environment and is not read, nor are `site-packages`, `dist-packages` and `__pycache__`. Case `ts_017`.
- **TF-018 — Reply (TechieFlow team, 2026-12-05):** Answered, not opened. A value under a secret key in `testsettings.Local.json` is the owner's, even a fake-mode one: a run that may write one test password may write any. The guard's refusal now says so and gives the one line the owner types, `! python3 .tfcore/utils/tf-testsettings.py set-local <key> <value>`, and tells the run to put that line in its closing message. Case `ts_018`.
- **TF-019 — Reply (TechieFlow team, 2026-12-05):** Fixed upstream in `sweep-artifacts.sh`. A `verify/run-*` folder is now removed whole or not at all: whole only when no process recorded in its `boot-<port>.json` is alive and its newest file is older than 7 days; otherwise it is kept whole, so a live run loses no file. Case `ts_019`.
- **TF-020 — Reply (TechieFlow team, 2026-12-05):** Fixed upstream. `Verify:Login:Script` names a module of the project's (for example `tests/verify/sign-in.mjs`) exporting `signIn(page, base)`; `tf-login.mjs` uses it before the user and password in every check that signs in, so the screen checks can sign in the way the browser tests do (your dev-session page). A module that fails is reported with its error. `tf-verify-env.sh` is NOT-READY when `Verify:Login:Path` is set and the user or password is empty, or when the script named does not exist. TrStudio writes the module and sets the key; nothing of TrStudio's was changed. Case `ts_020`.

## Resolution status (TechieFlow team, 2026-12-01)

From `~/MyCode/TrStudio/docs/TrStudio-TechieFlow-Feedback.md` on the Mac mini, read on 2026-12-01 (read only). Nothing of this project's was changed or run, and no app was opened.

Fixed in the TechieFlow repository; not deployed: the owner updates the projects.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-012 | Fixed on 29 Nov and not answered until now: git and gh are refused for every agent command, reads included, in every mode. | `guards_29` | `git status` in a run is refused. |
| TF-013 | The Mac boot gives the app the project's launch arguments (30 Nov). New on 1 Dec: with your own copy open, the boot opens nothing beside it; a typed `open` of the app without the arguments is refused by the guard. | `la_013ma` to `la_013mg`, `launch_01a`, `launch_01b` | the boot with your own TrStudio open prints `NONE kind=launch-args`. |
| TF-014 | The screen check never restarts a running copy (30 Nov). New on 1 Dec: a running copy without the launch arguments is yours, and no session opens while it runs. | `la_013sa` to `la_013sh` | your repro command with your own TrStudio open stops with "not attached". |

TF-015 and TF-016 are still open.

**The table** (`scripts/measure-projects.py --base deployed`, the scripts this project runs today against the framework of 1 Dec, read only):

| Project | Phase checklists | Rows whose verdict moves | Tests a phase verify stops running | Findings that appear or go | Build list, next command | Needs a boot to measure |
|---|---|---|---|---|---|---|
| TrStudio | 4 | not measured | 0 of 67 stop | none | same | 1 script |

"Not measured" because a script that measures a screen differs, and its answer needs the running app.

### What this project must change for the guards of 30 Nov

Read from this project's files on 1 Dec 2026 with the framework's own two checks and its guard; nothing was run. Until 1 is done, every verify stops at its first script, `tf-verify-list.sh`. Until 2 is done, the Mac boot and the screen check still open the app with no arguments, on your own library: the new rules act only on a project that names its launch arguments.

1. **Name the database in `tests/verify/testsettings.json`:** under `Verify`, add `"Db": {"Engine": "sqlite"}`. The database check fails today with "the source shows a database but the test settings do not declare it" (it sees `Microsoft.Data.Sqlite` in `src/TrStudio.Engine`). Its five other rules already pass, and so does the standards scan (174 test files, nothing read from the environment).
2. **Name the launch arguments in the same file:** under `Verify`, add `"Launch": {"NeedsArguments": true, "Arguments": "--library test-owner-run"}`. The name is the one already in `Verify:Mac:TestLibrary`; keep the two the same, or have `tests/verify/mac-test-library.mjs` read the new key.
3. **Three lines of the usage guide's Execution guide are refused when a run types them.** `dotnet restore TrStudio.slnx` and `dotnet build src/TrStudio/TrStudio.csproj -f net10.0-maccatalyst` write into `bin` and `obj`; `open src/TrStudio/bin/Debug/net10.0-maccatalyst/maccatalyst-arm64/TrStudio.app` starts the app with no arguments (refused once step 2 is done). A run uses one line for all three: `bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst --project src/TrStudio/TrStudio.csproj`. The build now lands under `tests/.artifacts/build`, so the `bin/Debug` path in the guide no longer holds a fresh app.
4. **One line of Automated tests is refused:** `dotnet test tests/integration/TrStudio.Tests.Integration --filter Category=Live`. A run uses `bash .tfcore/utils/tf-build.sh test tests/integration/TrStudio.Tests.Integration -- --filter Category=Live`.
5. **Take the sign-in off the command line.** `tests/verify/all-screens.sh` line 41 and `tests/verify/verify-pass.sh` line 28 pass `--login-path /login --user … --password fake-mode-any-password`. Running the two scripts is not refused; the same line typed by a run is ("a secret is written on the command line"). Put `Verify:Login:Path` and `Verify:Login:User` in `testsettings.json` and `Verify:Login:Password` in `testsettings.Local.json` (the keys are there, empty), and drop the three options: the screen check reads them from the settings.
6. **Keep the test library inside the project.** `--library test-<name>` makes the library under the app's own data area (`DesktopLibrary.Choose(FileSystem.AppDataDirectory, …)`), which is under your user's Library folder. Since 30 Nov, when a verify starts the Mac app, the framework notes what the app writes there, and the run cannot end while such a folder is listed (`bash .tfcore/utils/tf-resources.sh left` shows it). The Debug app needs a way to keep a test library in a folder the launch arguments name, inside the project, and that folder goes into `Verify:Launch:Arguments`. Read from the rule and from this project's source; not run here.
7. **Nothing to change in the project's own Mac scripts** (`mac-real-app.mjs`, `mac-sweep.mjs`, `mac-after-shots.mjs`, `mac-text-zoom.mjs`). They go through the framework's `openSession`, so from the update on they too stop while your own TrStudio is open.

## Resolution status (TechieFlow team, 2026-11-21)

From `/mnt/c/1MyCode/TrStudio/docs/TrStudio-TechieFlow-Feedback.md`, read on 2026-11-21.

**Not yet in TrStudio's `.tfcore`.** TrStudio was not touched: no file written, nothing run, no framework update (the owner's rule for this run). The fix reaches this project with the next `update-framework.sh`. Its case is in `tests/faults/n21-cases.sh` (run by `tests/faults/run.sh`); it fails on the scripts this project has and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-011 | A drawn slider is matched to the app's range input; a box with no text, no icon and no badge class is not a missing badge. | `ts_011` | Video studio: no `missing` on `card-controls`; then verify REQ-UI-040, REQ-FN-051, 052, 054. |

**The rules that changed, and which way each can move a finding** (mockup check only). (1) Slider: fewer findings, where a mockup draws a slider and the app draws one; a new `missing` finding only where the mockup draws more sliders under a box than the app does. (2) No text, no icon, no badge class: fewer `missing` findings, never more. Nothing else in the check changed.

**The table** (`measure-projects.py --base deployed`: your scripts against this tree, read only), your row: rows whose verdict moves: not measured; tests a phase verify stops running: 0 of 42 stop; findings that appear or go: none; build list and next command: same. The mockup check changed, so a row with a screen reads "not measured" there: the saved records were written by the old check. **The mockup side was measured** by opening your 22 mockups with the old and the new measuring code (read only, 1280 wide): of 349 boxes the old check called a badge, 21 are now slider parts (image-studio, video-studio and voice-studio), 40 have no text, no icon and no badge class and can no longer be reported missing (13 mockups), and 30 textless ones keep their badge by their class. Whether a finding goes on a given screen depends on what the app draws there, which was not run.

## Resolution status (TechieFlow team, 2026-11-19)

From `/mnt/c/1MyCode/TrStudio/docs/TrStudio-TechieFlow-Feedback.md`, read on 2026-11-19.

**Not yet in TrStudio's `.tfcore`.** TrStudio was not touched tonight: no file written, nothing run, no framework update (the owner's rule for this run, while other projects ran their own fixes). The fixes reach this project with the next `update-framework.sh` and ship in the next TechieFlow release. Each has a case in `tests/faults/n19-cases.sh` (run by `tests/faults/run.sh`) that fails on the scripts this project has and passes now, with a control half that shows a real finding is still reported.

| ID | Fix | Case | Check it here |
|---|---|---|---|
| TF-008 | The facts' `current_phase` line fits the guard's 120 characters. | `ts_008` | the facts' line written as printed. |
| TF-009 | `<CodesignProvision>` counts as a profile. | `ts_009` | the boot prints no profile warning. |
| TF-010 | An invisible select is not graded; the label under it is. | `ts_010` | Video studio and Comparison: no `cuts its text`. |
| TF-007 | Fixed and checked on the app on 16 Nov; `ts_007`, `ts_007c`, `ts_007e` still pass tonight. Nothing new. | — | as in its reply. |

**One more change that reaches your verify, not filed by you (TfLens TF-060).** A row of a later phase that no screen of its own phase owns is now resolved against the earlier phases' screens. On your documents (read only), 71 rows gain a screen (phase 2: 26, phase 3: 45), for example REQ-FN-075 on `/admin/registry`; their next verify runs the screen and mockup checks they skipped.

**The table** (`measure-projects.py --base v1.3.1`), your row: rows whose verdict moves: not measured; tests a phase verify stops running: 0 of 40 stop; findings that appear or go: none; build list and next command: same. The screen and mockup checks changed, so a row with a screen reads "not measured" there: the saved records were written by the old checks. What they now do is in the cases above, and the earlier-phase screens (TfLens TF-060) are counted from your documents, not from a verify.

### Mockup check, first run on your mockups (TechieFlow team, 2026-12-04)

The framework now has a mockup check, `bash .tfcore/utils/tf-mockup-check.sh --app TrStudio`, which `*mockups` and `*amend-docs` must pass before they end (the owner's two reviews of AstroLyfe's mockups, 4 Dec 2026). It was run read-only on this project's mockups and source on 4 Dec; nothing here was changed. Wrong flags it gave were faults in the check and are fixed there. These are the ones that hold. Nothing blocks you until your next `*mockups` or `*amend-docs`, which will have to clear them: fix the mockup, or write a deliberate difference in the UI design's "Left out, and why" or "Mockup rules" table (template `app-uidesign-tmpl.md`).

13 findings, by kind:

| What the check found | Count | Where | What to do |
|---|---|---|---|
| Text on a screen that talks about the design | 2 | admin-policy.html: "Only the owner sees this page."; projects.html: a requirement number in brackets, (BRD-48) | take both out of the screens; the guide can say it |
| A field, column or tab the present page has that the mockup lacks | 10 | account, admin-comfy, admin-provider, avatar-studio, image-studio, library, prompt-studio, video-studio, voice-studio (for example Video studio: Motion strength, Aspect ratio, Platform preset, Extend with Venice, Seconds to add, Name) | draw them, or list each in "Left out, and why"; `--list-source` prints what each page has |
| A present page with no screen in the UI design | 1 | / (src/TrStudioUI/Pages/Home.razor) | give it a screen entry, or list it in "Left out, and why" |
