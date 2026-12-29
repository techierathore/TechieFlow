# maintain-framework

`*maintain-framework {kind} {change}`: one approved change to TechieFlow itself. `{kind}` is `documents` or `feature`; `{change}` is the change in the owner's words. `M` below is `python3 .tfcore/utils/tf-maintain.py`.

First: `M where`. Exit 3 means this is an app: print its message and stop; nothing else runs.

## Steps

1. **Start.** `TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-phase.sh start framework-reset TechieFlow`; keep the time. `M start {kind} "{change}"` prints the run-output folder, `F` below. Read `WorkFlow-Context.md`. Where the change repairs a gap, log the miss first: `bash .tfcore/utils/tf-log-miss.sh TechieFlow --what "<the gap>" --sort <sort> …`.
2. **Proposal.** Write `F/proposal.md`: every file that will change, each in backticks; every new line for `docs/TechieFlow-Requirements.md` with the script that checks it; for a document the owner reviews (`README.md`, `docs/TechieFlow-How-It-Works.md`, the Stack documents, the Reset Plan), its full proposed text at `F/proposed/<its path>`. `M propose F`. Stop and wait for the owner's yes. An unattended run ends here, with the proposal and the line that applies it.
3. **Change**, after the yes: `M approve F "<the owner's words>"` (refused without a proposal, and in the unattended run that wrote it).
   - A reviewed document changes only through `M apply F`.
   - A new rule is a script or a hook, never a paragraph.
   - A new task gets its four wirings: `.tfcore/tasks/`, its copy under `.claude/commands/TechieFlow/tasks/`, its line on the owning persona and that persona's copy, its entry in `opencode.jsonc`.
   - What a project receives goes into both delivery routes: the shell scripts and `scripts/install.mjs`.
   - New cases go in a `tests/faults/d*-cases.sh` file. No edit while a suite run is going.
4. **Proof**, sized to the change, counts before and after, into `F/proof.md`. A case the approved change makes stale belongs to that change: correct it now. No failing case is handed over.
   - First the case alone, by name in its own suite, `bash tests/<suite>/run.sh <case>`: failing on the files as they were, passing now.
   - Then `node scripts/workflow-page.mjs` and the documents of step 5; the build watches them too.
   - Then the build, once, after the last edit: `bash tests/run-all.sh`. Its last line is THE BUILD IS GREEN, with no case skipped on the owner's Mac.
   - A change to what projects receive: `python3 scripts/measure-projects.py --base <last published tag>`, and before a project is updated `bash scripts/tf-real-app-check.sh <App> --affected`, which runs only the heads the changed files can touch.
   - Kind `documents` with no script changed: `bash tests/mirror/run.sh` and `node scripts/workflow-page.mjs --check`.
   - `M check F` passes.
5. **Record.** One `framework-reset` run record through `bash .tfcore/utils/tf-emit.sh runs`, `"mode":"maintain-{kind}"`, started at step 1's time. A dated entry under "Not yet tagged" in `docs/CHANGELOG.md`, no version number. `WorkFlow-Context.md`: its date, its open items, its counts.
6. **Close.** The closing message in the owner's language (`.tfcore/tasks/_owner-language.md`), checked by `bash .tfcore/utils/tf-owner-text.sh`: what changed, the proof with its numbers, what is left for the owner.
