# TechieFlow: joint plan to make fixes quick and keep the build green

Written 28 December 2026 by Claude Code after two rounds with GPT-Astra in the open Codex session. It answers `docs/Agent-Guidance-Review-2026-12-28.md`.

**Carried out in the night of 28 to 29 December, at the owner's word.** All four stages are written. What was measured is in the table "What a fix should cost afterwards"; what was changed is in `docs/CHANGELOG.md`, 29 December. GitHub has not run any of it yet: that needs the owner's check-in.

## The answer

Fixes are slow and the build is red for reasons that can be repaired. About five hours of agent work in four stages, over two days, plus one unattended night run. The build can be green after stage 1.

What this will not do: putting a new framework into the biggest app still needs its long check, up to about 4 hours, until stage 3 has proved a safe shortcut.

## Why the build is red

| Cause | Where it shows | How sure |
|---|---|---|
| The Mac sign-in test (`tests/regression/run.sh`, line 6554): its stand-in app was not updated for the sign-in change of 26 December | Mac and Linux | Certain, run today |
| The test for files an app writes outside the project (`tests/faults/n30-db-cases.sh`, line 295): it expects wording that was changed on 26 December | Mac and Linux | Certain, run today |
| The planned-rows test added on 26 December (`tests/faults/real_app_cases.py`, line 225): it only works on a Mac | Linux only | Likely: fails here when the Mac is made to answer "Linux" |
| The Mac job risks passing its 60-minute limit: the same tests take about 52 minutes on the owner's Mac | Mac | Certain: GitHub stopped the Mac job of `bce962d` at 60 minutes |

The first two were known to be failing when the work was handed over, and it was checked in. Nothing stands between a failing tree and `main`.

One failing test also looks like seventeen, because the requirements suite runs the whole regression suite again and fails every line that names it.

## Faults found while looking

| Fault | Effect |
|---|---|
| `tf-verify-native.mjs` line 6, added 26 December | The Mac screen check prints nothing and reports success when the project's folder is a link or has a space in its path |
| `tf-real-app.py` line 160 | A failing row that has no partner in the old run is skipped silently, so an approval could be given over it |
| `tests/regression/run.sh` and `tests/faults/run.sh` | A mistyped test name reports "all cases hold" |
| `scripts/tf_real_app_set.py` | A file it does not know selects the whole app. One missing name caused the long run of 25 December |

## The four stages

| Stage | What changes | Proof | Agent time |
|---|---|---|---|
| 1. Green build | The three stale tests, and the wrapped-list test, which fails only with a browser. The Mac screen check fault. Mistyped names refused. Settings inherited from an agent's session cleared. The goal suite run in a throw-away copy | Every suite here, the browser cases, the live Mac suite, then GitHub's own run on a work branch | about 1.5 hours |
| 2. One command that is the build | GitHub and an agent run the same script. Each suite runs once per time zone it needs. The requirements suite reads results already produced and keeps the reasons; a result counts only for the same run, the same files, system, time zone and browser. The faults suite is split into parts that run side by side | Both GitHub jobs timed against today. Every registered test ran exactly once | about 1.5 hours |
| 3. App proof in proportion | The skipped-row fault first. The list of known files completed, and an unknown file refused at once. Each side must hold exactly one result for every expected phase, head and row. The check stops when any requested head in any phase has no undisputed passing row in the old run. The old half is reused only when everything about it is proved unchanged; otherwise it is run again | Tests for each, then one real app check overnight | about 1 hour, plus the night run |
| 4. The documents | A way in for Astra, which file wins when two disagree, eight checks instead of seven, one owner for each run record, the stale file list. In the command that changes the framework itself: proof sized to the change, and a test made stale by an approved change belongs to that change | The build command | about 45 minutes |

Claude does the work. Astra reviews each stage before it is checked in.

**Until stage 2 is finished:** no new checks and no project reports are worked on, unless one has stopped an app.

## What a fix should cost afterwards

| Step | Before | After |
|---|---|---|
| Full test run on the Mac, no browser | 13 minutes side by side, one time zone, browser cases left out | 2 min 52 s for the same; 8 min 21 s for both time zones with every browser case |
| GitHub run | about 52 minutes of tests in a row, by this Mac's times | not run yet; the same job imitated here on three processors takes 4 min 24 s for one time zone |
| Proof that a check was repaired | whole suites, several times over | the failing test, its suite, then the build command once |
| Putting the framework into the biggest app | up to 3 h 49 min | 4 h for both halves, measured this night; about 2 h when the old half of the same day still stands |

## Where the review was out of date

- A named part that cannot overwrite the approval, and no approval when tests were skipped, were both done on 14 December. One gap is left: a full or affected run with `--only-new` can still write an approval from old results. Stage 3 closes it; until then nobody uses it for an approval.
- `npm install` and `npx` are not in conflict. The documents refuse the first and support the second. Two installers do still exist; removing one is not in this plan.

## Where we disagreed

- **Choosing tests by the script that changed.** Claude proposed it as the proof. Astra showed it can miss tests. Agreed: it only decides what runs first.
- **The app check only before a release.** Claude proposed it. Astra objected, because every update of an app needs a valid approval. Agreed: it stays before every update of an app.
- **Reusing the old half of the app check.** Agreed only with proof that nothing changed; blocked until then.

## What the owner decides

1. Decided 29 December, yes: the new text of `docs/TechieFlow-How-It-Works.md` (eight checks, not seven) is in place, and a release refuses a commit whose build is not green.
2. On GitHub: work goes to a branch, and `main` accepts only a green run. Recommended. GitHub says today that `main` is not protected; the steps are in `docs/TechieFlow-Release-Guide.md`, "Only a green build reaches main".

The discussion itself: `tests/.artifacts/tmp/fix-plan/`, files 1 to 4. That folder is cleared after seven days.
