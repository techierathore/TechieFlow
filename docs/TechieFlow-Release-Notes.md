# TechieFlow — release notes for the next release

The text to paste into the GitHub release for the next tag, whatever number the owner gives it. It follows v1.3.2.
The full record is the "Not yet tagged (since v1.3.2)" section of `docs/CHANGELOG.md`.

## What is new

- **`*develop-end-to-end` works on an app that already has its documents.** A Day-1 stage whose documents are all
  written is skipped; one with some missing writes only those. A large app is built phase by phase, in the order of
  its Phases table, each phase with its verify, its fixes and its handoff. `--no-git` leaves git to you: no commit,
  no push, every phase still in the Build Report. `--dry-run` shows the plan first and runs nothing.
- **A develop run can be followed, checked and stopped.** The window that starts `*develop-end-to-end` follows the
  run to its end: each step's start and end, each goal cycle, each verify's result, the rows built and verified,
  then the Build Report's result and the next command. `*develop-status {App}` shows it from any window, and says
  `stopped` when its process is gone. `--stop` ends it and every process it started; `--resume` continues from
  there. The run uses the model you name with `--model`, else the model of the window that starts it, on every step.
- **Builds can stay out of your repository.** Set `buildCopy: <folder>` in `.tfcore/core-config.yaml` and the status
  gate's document tests build and run in that copy (or pass `--root <copy>` for one run). A Windows path such as
  `C:\Runs\copy` works from WSL. A copy that does not exist stops the step instead of building in the repository,
  and with no copy named the step says first that it builds in the repository.
- **A verify run from a separate copy writes everything in one place**: the checklist cells, the ledger and the
  telemetry go to the project your session names, so nothing has to be copied back.
- **Rules that were sentences are now guards.** In every mode, an agent's command is refused when it runs git or gh
  (reads included); writes, makes a folder or a temporary file outside the project, also through a path the command
  put in a variable, and on the Windows side; prints or reads a secret (a value reaches a program through
  `tf-secret.sh`); sets a test setting in the environment or writes a password on the command line; builds into the
  repository's `bin` and `obj` (builds go under `tests/.artifacts/build`); edits the BRD, a UI design or a mockup
  inside a build outside its document step; or changes a framework script while a test suite it started is still
  running.
- **Your own copy of an app is never driven.** Name the app's launch arguments in `tests/verify/testsettings.json`
  (`Verify:Launch:Arguments`, and `NeedsArguments` when it must never start without them). The boot and the screen
  check pass them on every start, never restart a running copy, open nothing beside a copy that runs without them,
  and a typed `open` of the app without them is refused. `--published` or `Verify:Published` starts a published
  build instead of building one.
- **A switch keeps runs off your screen**: `bash .tfcore/utils/tf-screen.sh on`, or `TF_OWNER_SCREEN=1` when the
  session starts. No app window, no browser window, no desktop driver, no screenshot; the checks that need one are
  listed as skipped.
- **Before every verify, two checks of the project's test code**: no test, seed or setting can reach your own
  database (`tf-db-reach.py`), and no test reads a setting from the environment (`tf-standards-scan.py`). What a
  test makes (a database, a container, a folder) is recorded and removed when the run ends; a run cannot close
  while something is left.
- **The usage guide has a place for your own test**: an `Owner's test` section, first in the file, once per system
  (`Owner's test (Mac)`), with a limit of 3,600 words that the guide's budget does not count.
- **The screen check finds text that runs out of its box**, at the sizes a project names under
  `Verify:Screens:Sizes`. `tf-long.sh` runs a command past ten minutes and waits for it; `tf-plan-usage.sh` shows the
  week's output tokens by project and model; `setup-machine.sh` sets up a new machine's shell.

## What is fixed

- **Token counts on Claude Code.** A reply with many tool calls was counted once per call. One run showed 772,000
  output tokens for a real 20,000. New records are right; older records run 2 to 5 times high and stay as written.
- **`*estimate-phase`** now prices a phase from what earlier phases really spent, every re-verify and fix included.
  Checking is no longer estimated about 40 times too low, nor fixing about 6 times too high.
- **The mockup check:** a tab drawn as a div in the mockup and as a button in the app is judged by one rule; two
  boxes that measure the same on both sides are never "a badge on one side"; and a switch's empty track is no longer a missing badge where the app draws a
  library switch.
- **A later phase's row on an earlier phase's screen** is now screen-checked on that screen. Rows of phase 2 onward
  that were graded by their tests alone may move on their next verify.
- **The screen check** no longer grades an invisible native select laid over a label; the label is graded.
- **Tests cannot write to your repository.** Seeds, browser tests, unit tests and a booted app run with a guard that
  refuses any git write to the project's own repository, and the artifact sweep removes a test repository whole or
  not at all.
- **Menus:** a keyboard shortcut written for the other system ("Stop Ctrl+Shift+R" against "Stop ⇧⌘R") is no longer
  a different item; a mockup part marked `data-tf-platform="mac"` is not owed on Windows; a menu that opens slowly,
  or stops answering after the walk switched a branch, is tried again on the reopened screen; a trigger hidden at a
  width is "not shown", not a failure.
- **On a Mac:** the install scripts run when typed from zsh or sh; `mktemp` always names its folder; stopping a
  develop run finds its processes on macOS 27; the boot no longer takes Apple's "File Doesn't Exist" message for an
  app's bundle id.
- **A document step started in the same second as its build** no longer takes the build's marker with it.
- **The standards scan** no longer counts a variable a test sets for the app it starts, or Windows' own folders, as
  settings read from the environment.
- **Also fixed:** a gradient is read as the colour a person sees; a progress bar's fill is no badge;
  the dropdown check closes whatever it opened; a first-run screen every address leads back to is compared at
  every width; and the Mac screen checker (TrStudio) scrolls a control into view, starts from the screen the app
  opens on, and reaches screens whose menu is built in code.
- **Smaller fixes:** the test-user script sends no application id beside an API key; the fix close no longer stops
  on a run record with no start time, and writes none itself; the status facts' phase line fits the status guard;
  the Mac check reads `<CodesignProvision>` as a provisioning profile; a compile error an analyzer reports on a source
  line fails the build at once instead of reading as a host problem; and a menu item that opens a second window is no
  longer reported as doing nothing.

## Before you update a project

**The guards stop a project's checks until its tests fit them.** After the update, a verify stops at its first
script while the project's test settings do not name its database (`Verify:Db:Engine`), a test opens a database
without a helper that refuses your own, or test code reads a setting from the environment. A usage guide that tells
a run to type `dotnet build`, `dotnet test` or `BASE_URL=… npx playwright test` needs those lines changed to
`tf-build.sh` and `tf-verify-tests.sh`. An app with data of its own needs `Verify:Launch`, or it still opens on your
data. The two checks print each file and line: `python3 .tfcore/utils/tf-db-reach.py --root . --app <App>` and
`python3 .tfcore/utils/tf-standards-scan.py --root .`.

`BASE_URL` and `CDP_URL` are still set for a test run in this release; they go in a later one.

The screen and mockup checks changed. Run `*verify` on a phase after the update and read the findings that appear
or go before you trust a status that moved.
