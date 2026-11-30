# WorkFlow-Context — the briefing for this repository

> **Read this first, and read only this.** It says what this repository is, how the framework is used, the rules that are not negotiable, where everything lives, what is still open, and what you must keep in step when you change something. It is under 3,000 words on purpose. The six-month history that used to sit here is in **`docs/CHANGELOG.md`** and is not session reading.

| | |
|---|---|
| Repo | `/mnt/c/3AIGenCode/TechieFlow` on Windows/WSL and `/Users/MyCode/TechieFlow` on the owner's Mac, synced through GitHub. This is the framework template, not an application. |
| Last updated | 2026-11-30, Windows (the owner's data rules as guards; the Linux pipeline case). |
| Branch | Work since Session 3 is on `dev`. The owner commits. |

---

## 1. What this repository is

TechieFlow is a software development harness companion. One person with domain knowledge takes a product through the whole life cycle, with AI agents doing the work and the person managing and reviewing every output. It is the template copied into each application, not an application itself.

It runs in two harnesses, **Claude Code** and **OpenCode**, and must behave the same in both. Nothing else is supported.

The owner's portfolio is .NET, Blazor, TrBlazeUI and MAUI, but **the framework itself is technology-neutral**. No persona, task or shared rule names a language, database, UI library or host. Those facts live in a stack answer set (`docs/TechieFlow-Stack-Defaults-DotNet.md` is the owner's) and in each project's Architecture document.

Alongside the work the framework measures the work: five append-only streams under each project's `docs/metrics/`. `docs/TechieFlow-Telemetry-Explained.md` is the readable version.

**The documents that explain the framework**, in reading order:

| Document | What it answers |
|---|---|
| `docs/TechieFlow-How-It-Works.md` | What every command does, what surrounds it, what it costs, where the design falls short. |
| `docs/TechieFlow-Document-Schemas.md` | The required shape, size and row rules of every document the framework produces. |
| `docs/TechieFlow-Requirements.md` | The framework's own checklist: 99 lines, each with a way to check it, 65 of them proved by a script. Agent document. |
| `docs/TechieFlow-Telemetry-Explained.md` | The five report numbers, with real figures and the sentence to say about each. |
| `docs/TechieFlow-Reset-Plan-2026-09-04.md` | The seven sessions that shrank the framework, one Done line each. |
| `README.md` | How a person installs it and drives it. |
| `docs/CHANGELOG.md` | Everything that has been done to it, newest first. |

---

## 2. How the framework is used

Four personas: **analyst** (documents), **flow-master** (build, bugs, guides, status), **verifier** (verdicts), **architect** (optional deep dive). Two library agents, **trblazeui** and **techierag**, are deployed by their NuGet packages and are called as sub-agents, never directly.

1. **Scaffold.** `scaffold-greenfield.sh` or `scaffold-brownfield.sh` copies the framework into a project; `update-framework.sh` refreshes one already scaffolded. Never `npm install`.
2. **Day-1, stage 1.** `*day1-greenfield <App>` or `*day1-brownfield <App>` asks the stack questions and the application's size and kind, then produces the Architecture, the BRD and the mockups, linked to each other. It runs to completion in YOLO mode and stops there, because the next thing is the owner's review.
3. **Day-1, stage 2.** On the owner's go-ahead: the checklist through `*split-brd`, then Coding Standards, PROJECT-STATUS, CLAUDE.md, AGENTS.md and the UsageGuide. The owner never types `*split-brd` by hand.
4. **Build.** After `*estimate-phase`, `*build-phase <App>` clusters every open row, routes `REQ-UI-` to trblazeui and `REQ-RAG-` to techierag, builds the rest itself, smoke-tests each screen it touched, then chains the verifier. A pass ends when every row is at least Implemented, never with "run me again".
5. **Verify.** `*verify ui|functional|all|<REQ list> [--phase N|all]` boots the application, drives it, and applies seven checks in a fixed order: build, acceptance, data, visual, assets, speed, standards. The first that fails is recorded. Only a verify run may write `Verified`.
6. **Bugs.** `*triage-issues` analyses and never touches code. `*fix-issues` repairs. `*triage-and-fix` runs the owner's whole sequence unattended. `*log-miss` records one sentence.
7. **Ship.** `*handoff-phase`, then the owner's testing, then `*deploy-checklist <App> <pipeline-document>` after UAT.
8. **Anytime.** `*amend-docs` for a change, `*refresh-status` after an interrupted run, `*devguide` and `*productguide` for the guides, `*metrics` for the report.
9. **All of it in one go.** `*develop-end-to-end <App> [<brief>] [--no-git]` runs steps 2 to 7 unattended, every phase in order, skipping documents already written; it alone commits and pushes, unless `--no-git`. It runs in its own process; `*develop-status <App>` checks it, `--follow`/`--stop`/`--resume` act on it (`develop-end-to-end.md`).

**Unattended runs go through the supervisor**, never a bare harness command: `bash .tfcore/utils/tf-goal.sh [--harness opencode] [--model <id>] [--tier <tier>] <app-folder> "<goal>"`. It retries a crash, re-prompts an agent that stopped early, and on a usage limit moves to the next model the tier's `fallbacks:` chain names — waiting for the reset only when every model in the chain is limited (`--no-fallback` restores the old always-wait behaviour).

---

## 3. Conventions an agent must honour

- **Every command opens with a framework self-check.** `tf-phase.sh start` runs `tf-selfcheck.sh`, which points the framework's own scripts at this project's real files. A FAIL is the framework's, never the project's: log it in the project's framework-feedback file and carry on. It never blocks, writes nothing and grades nothing. `--report` prints the entry to paste; `TF_SKIP_SELFCHECK=1` skips it.
- **Rules are hooks and checks, not sentences** (owner, 29-30 Nov 2026): no git; nothing outside the project, the Windows side included (the one exception is the project's install script, `Verify:InstallScript`); nothing on the screen while `tf-screen.sh` is on; secrets used, never shown (`tf-secret.sh` hands one to a program); test settings only from the test settings file; no build into the repository's bin and obj; the BRD, UI design and mockups edited inside a build only in its document step. `block-git.sh` and `guard-run.sh` read `tf_guard.py` and `tf_guard_data.py`. Every verify starts with `tf-db-reach.py` and `tf-standards-scan.py`; `tf-resources.sh` drops what tests made, and the closing check refuses while anything is left. A rule a hook enforces is not repeated in prose.
- **One checklist per application**, `docs/<App>-Checklist.md`, one table, the single source of truth. Never rendered to HTML. Never a dated `docs/qa/` or `docs/verify/` file, never a `-v2` copy.
- **Every command ends at the status gate**: PROJECT-STATUS rewritten in its fixed shape, the documents it wrote checked by `tf-doc-check.sh`, the HTML re-rendered, one run record appended. A hook refuses to end the turn while any of that is undone.
- **`Verified` is written only by an executed verify run.** A build's own smoke test cannot go past Implemented.
- **Every human document has a schema** and a budget for the application's size. The checker blocks the phase on a broken shape and on the maximum budget; `--warn` is report mode for an existing project.
- **Every acceptance line reads "When `<actor>` `<does what>` on `<screen>`, then `<observable result>`"**, at most 30 words, one behaviour.
- **Telemetry is emitted by script, never assembled by hand**, and has no veto: a failed write never blocks anything. Never edit a stream. **A run's `started` is measured or taken from the previous run's `ended` — never typed.** The emitter refuses a run that begins before the last one ended (SCHEMA §2.7b, FR-72); `--allow-overlap` is for two machines on one stream, nothing else. A **wrong** record is voided, not edited: `tf-emit.sh --void-run <cmd> <started> "<why>"` keeps both records and takes the named one out of every figure (SCHEMA §2.7, FR-69).
- **Records hold tokens; money is worked out by the report.** A run record carries tokens per model and whatever cost the provider itself reported, never a computed price: pricing is the report's job (`tf-metrics.sh`, TfLens). It also carries `billing_mode`, resolved by `tf-model-pick.sh`, never by an agent, so a flat fee, a monthly plan's allowance and a real invoice are never added together (SCHEMA §2.5b).
- **Run material lives under `tests/.artifacts/`**, never at the repository root. It is swept after seven days, except a file a test names by path.
- **A library gap is logged in that library's feedback file and the row is blocked.** Never work around it silently, never merge the two files.
- **The framework tree is invisible to file search.** `.tfcore/` is hidden and git-ignored, so Grep and Glob return nothing for files that are there. Confirm a file by reading its literal path, and never write "not present" without naming the path tried.
- **Every miss is logged through `tf-log-miss.sh` with its sort** — whose gap it was: `spec`, `unsaid`, `weak-check` or `ignored`. The maintainer's own misses included.
- **Owner-reviewed documents change only after the owner says yes.** `TechieFlow-How-It-Works.md`, the Stack documents, the Reset Plan, the README, and any BRD or mockup. Propose in plain words first. **This file is not one of them** — it is the agent's briefing, kept current without asking (owner, 2026-09-09). The owner reads output, the productivity figures and the readable documents; those are what a change must be worth.
- **Plain English to the owner; a decision goes in a file, not the conversation; an upstream defect is always filed, `Blocks: yes|no` first, and `no` never stops the run.** `.tfcore/tasks/_owner-language.md`. Since 2026-09-11 the closing message of a command, and any free-form document it hands over, is checked by the Stop hook through `tf-owner-text.sh` (FR-74): no word from `.tfcore/standards/owner-words.txt`, every open upstream problem with what it affects and its prompt, none fixed upstream called open, every command still to run as a line to paste, the next prompt in a code block. Add a word to that list when the owner has to ask what one means.
- **An agent document is never rendered to HTML.** The checklist, the miss list and feedback files are refused by name; anything else whose only reader is an agent stays markdown.
- **A rule is a script, and it is written once.** `tests/mirror/run.sh` refuses the same sentence in two rule files (32 deliberate ones baselined) and holds the word caps. When a cap is reached, delete prose a check has replaced; never raise the cap.
- **No test creates an account on a shared AppManager**: gate `test-users`, in the verdict and `tf-build.sh`.
- **TF-NNN is TfLens's numbering; the framework's own defects are FW-NNN.**
- **Public documents name only public repositories**: TechieRag, TechieDesk, TrBlazeUI, TfLens, TechieBlog, TrStudio, TrSetup, Xpenser.

---

## 4. Repo map

| Path | What it is |
|---|---|
| `WorkFlow-Context.md` | This briefing. |
| `README.md` | How a person installs and drives the framework. |
| `docs/CHANGELOG.md` | The full maintenance log and the 2026-06-12 audit register. |
| `docs/` | The framework's own documents (the table in §1), plus its telemetry under `docs/metrics/`. |
| `.tfcore/agents/` | The four personas. |
| `.tfcore/tasks/` | One file per command, plus the three shared rule files every command loads (`_status-update-gate`, `_smoke-test-policy`, `_metrics-emit-gate`) and `_yolo-mode`. |
| `.tfcore/templates/v4custom/` | Twenty-four templates, sixteen carrying a schema block. Each human document's template opens with its own; phase 2 onward of a Large project has its own BRD and UIDesign templates (`app-phase-brd-tmpl.md`, `app-phase-uidesign-tmpl.md`). |
| `.tfcore/standards/` | The technology-neutral coding standards and the .NET set. |
| `.tfcore/hooks/` | Fourteen shell hooks and `tf_guard.py` with `tf_guard_data.py`, which two share. Ten refuse; four keep house. |
| `.tfcore/utils/` | The scripts, `tf-*`. Every mechanical step of every task is one of these. |
| `.tfcore/telemetry/` | `SCHEMA.md` (read before emitting), `install-metrics.sh`, `tf-metrics.sh`, the `pre-commit` template the owner installs. |
| `.tfcore/core-config.yaml` | Per-project settings: application name, size, kind, phase, which documents load. |
| `.tfcore/routing.yaml` | Which model tier runs which command, per harness; the fallback chain each tier drops to when a model is limited; how each harness is paid for. Per project, owner-tuned. `docs/TechieFlow-Routing-Guide.md` is the plain version. |
| `.claude/commands/TechieFlow/` | The Claude Code mirror of the personas and tasks. Byte-identical to `.tfcore/`. |
| `opencode.jsonc`, `.opencode/` | OpenCode's registrations and its guard-bridge plugin. There is no OpenCode mirror; it reads `.tfcore/` through file references. |
| `tests/` | The self-tests: `mirror`, `doc-check`, `bugs`, `verify`, `goal`, `routing`, `requirements`, `portability` (stock-Mac shell), and `regression` — one case per defect a real project found in a shipped script, each required to fail against the script as that project found it. |
| `scaffold-*.sh`, `update-framework.sh` | Deploy the framework into a project, or refresh it. |

---

## 5. Recovering an interrupted session

If a run died mid-phase, the status gate never ran and `PROJECT-STATUS.md` is stale. Do not trust it. Run `*refresh-status <App>`; it rebuilds the status from the checklist, the working tree and a fresh build, writes a dated recovery note, and prints the command to resume with. It never reads git and never edits source. An unattended run resumes instead with `tf-goal.sh --resume <app-folder>`.

---

## 6. Open items

| Item | Whose |
|---|---|
| **Distribution**: an npm package with a validation workflow; publishing it remains (FR-48 to FR-52). | Owner action |
| Three requirements name a **script that has not been written**: FR-58, FR-60, FR-61. The idea-stage commands still emit no run record (FR-34, FR-60). | Maintainer |
| **Model routing is enabled in three repositories.** Turn one on with `bash .tfcore/utils/tf-routing.sh on` (Routing-Guide §2b). | Owner decision, per project |
| **Open misses**: `docs/TechieFlow-Misses.md`. | Maintainer |
| **Not proved on real machines**: window restore, Mac `--env`, NAT fallback. The check fixes since 2026-11-10: fixtures only. | Maintainer |
| **TfLens** must read the miss stream before its figures are quotable. | Separate repo |
| **The untagged changes to 19 Nov night are in seven projects** since 20 Nov, replies merged; not TrStudio. **21 Nov's six fixes**: in no project. **28 Nov's**: in two private apps, replies merged. | Owner (tag, deploy) |
| **Seeds and tests run under `tf-test-guard.sh`**: no write to the project's repository. Windows-side dotnet rungs uncovered. | Maintainer |
| Linux CI has no Playwright: every browser case is counted skipped. Install it in `validate.yml`? | Owner decision |
| `tests/requirements` grades FR lines naming one regression case by the whole suite. | Maintainer |
| Drop `BASE_URL`/`CDP_URL` from `tf-verify-tests.sh` at the next minor release; `testsettings.Local.json` carries the address (14 Nov). | Maintainer |
| **TrBlazeUI TR-004**: disabled menu items lack `aria-disabled`; the menu bar ignores Escape. `tf-menus.mjs` works around both. | TrBlazeUI |
| **Mockup parity pairs live rows with sample rows by position** (MISS-TechieFlow-20261003-02), so data in another order gives row-level icon findings; Chatur's Repository rows are blocked on it. | Maintainer |
| **Blazor Hybrid heads owe OS zoom** (standards §9b): TrSetup lacks it and the macOS 27 scene rule; TrStudio's is unbuilt (GitHub Packages 401); one private project unchecked. | Those projects |
| Eighteen `.gitignore` files repeat framework blocks (harmless; FR-76). | Owner decision |
| **TrSetup tracks thousands of build-output files**; `bash .tfcore/utils/tf-gitignore-audit.sh <repo>` prints the fix. | Owner action |
| **Both library packages need republishing** so the persona fixes reach consumers (TR-002, TR-RAG-002). | Owner action |
| **TechieRag holds two products in one repository**, which the one-checklist assumption cannot resolve: split the repo, or teach telemetry about it. | Owner decision |
| **Mockup parity needs anchored mockups.** A project whose mockups carry no `data-testid` is reported ungradeable, never passed. Per-project work. | Per project |
| **The scripts are not technology-neutral, though the personas and tasks are**: `tf-build.sh` is .NET's and the browser layer Playwright's, so another stack gets only the documents and telemetry (MISS-TechieFlow-20260912-06). | Owner decision |
| Two owner-owned HTML documents name the pre-2026 layout (reported, never edited). | Owner action |


---

## 7. Maintenance contract

When you change the framework, change all of these together.

1. **Mirror parity.** Any edit to `.tfcore/agents/` or `.tfcore/tasks/` is copied byte-for-byte to `.claude/commands/TechieFlow/`. Prove it with `bash tests/mirror/run.sh`. Never create `.opencode/command/TechieFlow/`.
2. **A new task needs four wirings**: the file under `.tfcore/tasks/`, the mirror, the command registered on its owning persona (mirrored too), and an entry in `opencode.jsonc`.
2b. **Anything that changes what a project receives goes into both delivery routes**: the shell scripts and `scripts/install.mjs`. A hook registration, a new folder under `.tfcore/`, a change to how an existing project is refreshed. `npm run test:install` compares the two routes, before a release, on a normal filesystem (a Windows mount yields one false difference).
3. **A new rule is a script or a hook, not a paragraph.** A rule ignored twice never gets a third paragraph. Task files hold steps only; explanation and history belong in the documents of §1 and in the changelog.
4. **Prove every script by running it.** A script not run on a real project is not done. Both harnesses. After each fix, run `tests/regression/run.sh` once in the machine's own time zone, again with `TZ=UTC` only when a script listed at its top changed; and on every fix `bash tests/portability/run.sh` and `npm run test:install` (owner, 2026-11-11). New cases go in `tests/faults/run.sh`: `tests/mirror/size-check.py` caps script and test sizes, and the regression file is over its cap.
4b. **Measure a change on every project before a deploy or release**: `python3 scripts/measure-projects.py --base <last tag>` prints per project the rows whose verdict moves, the tests that stop running and the findings that appear or go. Its table goes in every fix reply.
5. **Log every gap as a miss** through `tf-log-miss.sh`, with its sort, before proposing the fix.
5b. **Answer every fix in the project's feedback file.** A problem a project filed is answered by a row in a `## Resolution status (TechieFlow team, <date>)` table in `docs/<App>-TechieFlow-Feedback.md` here, which the owner copies across. `tests/regression/run.sh replies_complete` fails while a problem the suite holds a case for still reads open there. `bash .tfcore/utils/tf-feedback.sh <App>` (run in the project) is the one reading of those files: open, fixed upstream and not yet re-checked, closed.
6. **Record the work.** A maintenance session ends with one `framework-reset` run record in this repository's own metrics, a dated entry in `docs/CHANGELOG.md`, and this file's open items and date refreshed.
7. **Session memory is keyed on the repository path**, so it does not follow a move. This file is the durable record.
