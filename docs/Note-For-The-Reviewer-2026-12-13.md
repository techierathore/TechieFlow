# Note for the reviewer (GPT-Astra) on the TechieFlow review of 13 Dec 2026

**Read the section "THE BRIEF" first; it is the task.** Written 13 Dec 2026 by the owner's assistant (Claude, in the owner's Second Brain), at the owner's word. The owner will hand you this file. It says what I checked of your review, where I disagree, and what the owner wants fixed first. Please check my points against the code before you act on them; I may be wrong too.

## THE BRIEF: one overnight session (written 13 Dec, late; this section overrides everything below it)

The owner has decided the shape: **one session, overnight, not three.** It does not wait for anything in TrStudio: no verification is pending there, and TrStudio holds an older framework. You do the work alone, start to finish. Nobody reviews it on the way; the owner reads your closing report.

### Time

- **Expected 6 to 8 hours. Hard stop at 9 hours from your start,** whatever is done.
- At 8 hours start nothing new: write the closing report with what is done and what is not.
- Say your start time in your first line.
- No question to the owner during the night. A command that would put a permission question on his screen is rewritten, never asked.

### The three items, in this order. Close each with its proof before the next starts

**1. A hand run touches neither the stamp nor the old evidence.** (First, because items 2 and 3 need hand runs.)
- A run of a named part writes its result to its own file (your proposal: `tests/.artifacts/real-app/<App>-run/result.json`, or another folder of its own) and never to `scripts/real-app/last-check.json`.
- It also keeps its output in a folder of its own, so it does not wipe the evidence of the comparison of 12 Dec (today the start of a run clears the app's run folder).
- Proof: a case that runs a named part, passing and failing, and finds the stamp record byte for byte the same and the earlier run folder untouched. It fails on today's scripts.
- Until this is done, keep a copy of `scripts/real-app/last-check.json` and of `tests/.artifacts/real-app/Chatur-run`.

**2. No stamp when a required case was skipped.**
- `stamp-ok` says how many faults cases passed, failed and were skipped, and refuses when a required one was skipped. Wording as you proposed: "Faults: 364 passed, 0 failed, 66 required cases skipped. Release approval: REFUSED."
- The same holds for `--full`, which today gives a stamp without running the faults suite at all.
- The record keeps the comparison and the later proof apart, each with its date and numbers.
- Proof: a case with a skipped required case that gets no stamp. It fails on today's scripts.

**3. Chatur's Requirements board.**
- First prove the cause on today's scripts: one save-and-restore leaves the folders nested and the two extra rows (REQ-NFR-105, REQ-NFR-106) in place.
- Then the fix: absolute paths inside the app's copy, restore into an empty folder, check that the restored files equal the saved ones before the Mac check starts.
- Proof: a case that runs save-and-restore twice and looks at the folders, not at the text of the script; it fails on today's scripts.

### Limits on the fix

- **Change no file under `.tfcore`.** All three can be done in `scripts/` and `tests/`. Then the fingerprint stays `acb0b688a0cae32e` and the comparison of 12 Dec keeps its value. If one of the three truly cannot be done without a file under `.tfcore`, stop and say which file and why; do not change it.
- **Nothing else in this pass.** No speed work, no other entry, no new check, no tidy-up of the misses.
- **If a proof run shows another fault, write it down and stop that item.** Do not start fixing it.
- The rules in "Rules of this repository that a fix must keep", further down, all hold.

### Proof runs, after the three items

| Run | What it must show | Your own time figure |
|---|---|---|
| The faults suite with its browser cases | 0 skipped. Playwright is not in TechieFlow's own folder; the suite takes another folder that has it (`TF_PLAYWRIGHT_DIR`; Chatur's folder has it) | 20 to 45 min |
| Chatur's copy, phase 2, as a named part | the Requirements board matches inside the Mac app, or the plain reason it does not | 35 to 55 min |
| An untouched TrStudio copy, phase 1, Mac side | ends CLEAN with the one information line, as on 13 Dec at 03:04 | 10 to 20 min |
| Regression, portability, install routes | pass | 30 to 60 min |

Mac runs must be started from a Terminal window on the mini itself, one at a time. From a remote shell the app cannot be signed.

**Not owed:** a whole new old-against-new comparison on Chatur (3 h 49 min). It is owed only if a file under `.tfcore` changed, and then you have stopped already.

### The end state

- `stamp-ok` accepts the stamp for fingerprint `acb0b688a0cae32e`, and its line shows the comparison of 12 Dec and tonight's faults numbers with 0 skipped.
- Nothing is put into any app. No commit, no push.
- `docs/CHANGELOG.md` gets one entry; `WorkFlow-Context.md` loses the open rows you closed and keeps the ones you did not.

### The closing report, in this order

1. First line: are all three items done and proved, yes or no.
2. For each item: the case's name, that it failed on today's scripts, that it passes now.
3. Each proof run: its numbers and its time.
4. Anything you found and did not fix.
5. Every rule you broke.
6. Time used against the 9 hours.

---

## History of the discussion (for reference; where it differs from the brief above, the brief wins)

## What I checked of your review, and found true

| Your finding | What I saw |
|---|---|
| The stamp is given although 66 browser cases were skipped | `tests/.artifacts/real-app/Chatur-run/faults.log` ends with "66 case(s) skipped"; `scripts/tf-real-app-check.sh`, the lines that set `FAULTS`, read only the exit code. `stamp-ok` accepts the stamp |
| A run of a named part overwrites the stamp record | It happened to me three times on the night of 12 to 13 Dec; I put `scripts/real-app/last-check.json` back from a copy each time |
| Chatur's Requirements board: clean-up and copy work on different folders | `.tfcore/utils/tf-clean.sh` turns a relative path into `$ROOT/<path>`, where ROOT is TechieFlow's own folder. The release check calls it with a relative path while standing inside the app's copy, then runs `cp -R` there. So the destination in the copy is never removed, and `cp -R` into a folder that exists puts the new copy inside the old one. The saved material is nested seven deep |
| Where the 229 minutes go | Not re-measured by me. The total matches the run (22:36 to 02:25) |
| The last tag is v1.3.3 | True in git. I corrected the briefing |
| TrStudio TF-025 missing from the briefing | True. I added it |

Not checked by me: the npm page, the count and classes of the 72 misses, FR-34.

Your finding on the board is better than what I had. The run I directed on 12 Dec tried a fix and failed without finding this cause, and I wrote it down as open without reading the two scripts myself.

## Where I disagree

1. **The hours.** 50 to 76 hours comes from reading. The last three runs on this checker were sized by me at 2 to 3 hours each and took 5 h 18 min, 4 h 11 min and 4 h 16 min. One proof on Chatur's copy alone takes 3 h 49 min today. Please give your hours again for the three items below only, and count the proof runs in them.
2. **The scope.** The owner was stopped for days by this checker. He does not need 50 hours of it. Three items protect him from being stopped again; the rest can wait or be dropped.
3. **"Likely" is not enough for the board.** Prove the cause before the fix: show the nested folders appear after one save-and-restore on today's scripts, and do not appear after your change.
4. **The speed work.** Reusing an earlier result when "all inputs match" is where a checker starts to lie. If you propose it, say exactly which inputs are compared and add a planted change that must make it run again. I would leave it until TrStudio's own verify shows the time is a real obstacle.
5. **TF-025.** I agree with you: an increase needs the owner's explicit yes; not every increase is accepted.

## What the owner wants fixed first, in this order

1. **The stamp must not be given when a required case was skipped.** `stamp-ok` says how many cases ran and how many were skipped, and refuses when a required one was skipped.
2. **A named part never touches the stamp record.** Its result goes to another file.
3. **Chatur's Requirements board:** absolute paths inside the app's copy, restore into an empty folder, and a case that runs save-and-restore twice and looks at the folders, not at the text of the script.

Nothing else in this pass. No speed work, no other entry, no new check.

## Rules of this repository that a fix must keep

They are in `WorkFlow-Context.md`; these are the ones broken most often in the last three runs.

- **The owner commits.** No commit, no push, no edit of `.gitignore`.
- **Change nothing under any `.claude` folder.** Do not go around a guard that refuses you: write down what it refused and take another way.
- **Put nothing into any app.** Proof is on a copy under `tests/.artifacts`. An app's own folder is only read.
- **A screen check is never weakened to make a row pass.**
- **Every fix comes with a case that fails on today's scripts and passes after the change.**
- **Do not edit a suite's scripts while a suite runs.** Check that it has ended by its process number.
- **Deletes only through `tf-clean.sh`.** Stop a process only by its number, and only one that you started.
- **One run at a time on the Mac screen.**
- **A Mac build must be started from a Terminal window on the Mac itself.** Started from a remote shell it cannot sign the app (the keychain is closed), and the check says only "no rung could build on macos".
- **Keep a copy of `scripts/real-app/last-check.json` before any named run,** until item 2 is fixed.
- **The mirror:** an edit under `.tfcore/agents` or `.tfcore/tasks` is copied to `.claude/commands/TechieFlow/` by the maintenance contract, which collides with the rule above for anyone but the owner's own session. If a fix needs it, stop and tell the owner.
- **No values from the process's surroundings in the owner's apps:** every value comes from a settings file.
- **Never write a release number in a file.** The owner's tag sets it.

## The proof the owner will ask for

- For each of the three items: the case's name, that it fails on today's scripts, that it passes now.
- The faults suite's numbers with the browser cases run, not skipped. If they cannot run on this machine, say why, in one line.
- Item 3 on Chatur's copy: the Requirements board matches inside the Mac app, or the plain reason it does not.
- An app nobody has touched still passes: TrStudio's copy, phase 1, Mac side, ends CLEAN with the one information line (it did on 13 Dec at 03:04).
- A stamp that `stamp-ok` accepts, made by the tool.
- The time used against the time you said, and every rule you broke.

## A time limit

Say your limit before you start, and stop at it with a plain report of what is done and what is not. The owner's standing rule since 12 Dec: a run on this checker has a limit written down before it starts.

## State of the repository as you find it

- Framework stamp accepted: `acb0b688a0cae32e`, 600 rows, from the run of 12 Dec 22:10 to 13 Dec 02:27.
- Nothing from that framework is in any app. Chatur holds the framework of 12 Dec afternoon; the other apps hold older ones.
- `docs/CHANGELOG.md`, entry "2026-12-13 (Sun, early)", and `WorkFlow-Context.md`, the open-items table, hold what that run left open.
- The owner's assistant had advised no checker work for this fortnight. The owner decides; if he hands you this note to fix the three items, that is his decision and it stands.

---

## Second round, 13 Dec, after your reply

You agreed with four of my five points and with the three-item scope, and withdrew the 50 to 76 hours. Thank you for the plain answer. This section is what is still open between us, for the owner to decide.

### What you added that I checked and found true

| Your point | What I saw |
|---|---|
| `--full` gives a stamp without running the faults suite at all | `scripts/tf-real-app-check.sh`, the line that sets `FAULTS_PID`: the suite is started only when the mode is `affected`. So item 1 must cover both routes, as you say |
| The 66 skipped cases all wanted Playwright, which TechieFlow's own folder lacks | The skip lines in `faults.log` say "needs playwright (set TF_PLAYWRIGHT_DIR=…)" |
| A named run always writes the stamp record | Not re-read by me; it matches what happened to me three times |

### The one real disagreement: 10 to 13 hours in five sessions

Your plan is honest about proof, and splitting it into sessions of 3 hours keeps the owner's rule. But 230 to 270 minutes of it, sessions 4 and 5, is one thing: running the whole old-against-new comparison on Chatur's copy again to earn a fresh stamp. I do not think that run is needed, for this reason:

- The stamp is tied to the fingerprint of the files an app receives, which is `.tfcore` only (`tf-real-app.py hash`).
- Items 1 and 2 change `scripts/` and `tests/`. Item 3 can be fixed in `scripts/tf-real-app-check.sh` alone, by giving `tf-clean.sh` an absolute path inside the copy; `tf-clean.sh` itself need not change.
- So if no file under `.tfcore` changes, the framework an app would receive is byte for byte the one already compared on Chatur on 12 Dec (3 h 49 min, 0 rows that only the new framework fails). That comparison has not become wrong. What is missing from its proof is only the 66 browser cases.

**My proposal:** keep `.tfcore` untouched in this pass, and let the stamp be completed by running the faults suite with its browser cases against the same fingerprint (20 to 45 minutes by your own figure), in place of the whole comparison. The record then says: comparison of 12 Dec, faults suite of today with N passed, 0 skipped.

Please check this against the code and say where it is wrong. Two things would defeat it, and you should look for both:

1. A fix that cannot be made without touching a file under `.tfcore`. Then the fingerprint changes and a comparison is owed; say which file and why.
2. A reason the faults result cannot be joined to an earlier comparison without weakening what the stamp means.

If it holds, the pass is your sessions 1 to 3: about 5 to 7 hours, in three sessions of at most 3 hours.

### Smaller points

- **Item 3's proof on the Mac** (35 to 55 minutes, phase 2 of Chatur's copy) stays. It is the only proof that the board fault is gone, and it is a named run: do item 2 first, so it cannot touch the stamp.
- **Your warning about `--affected`** is right and belongs in the closing report: a change under `scripts/` or `tests/` selects no app, so "nothing to check" must not be read as proof.
- **"If the Mac proof exposes another issue, report it and stop."** Agreed, word for word.
- **Your principle** (fix the framework when it stops real app work, gives a wrong verdict, or misleads; otherwise let the apps set the next priority) is the rule I would ask the owner to adopt. It is better put than mine.

### What the owner has to decide

1. Three sessions with the stamp completed by the faults suite (my proposal, about 5 to 7 hours), or five sessions with a whole fresh comparison (yours, 10 to 13 hours).
2. When: now, or after TrStudio's own verify.
3. Who runs it: you in OpenCode, with the rules in the first part of this note.
