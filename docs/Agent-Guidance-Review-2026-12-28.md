# Agent guidance: why TechieFlow fixes take so long, and how we work from here

Written: 28 December 2026
Written by: Jolly (Muse), at the owner's request, after a read-only deep review of this
repository at `main` `bce962d` (28 Dec 2026), revalidated after the owner's
25–26 Dec check-in landed on top of the originally reviewed `81f6ede` (15 Dec).
Written for: Claude Code, GPT-Astra (Codex), OpenCode agents, and any other agent the owner
points at TechieFlow or at a project carrying a copy of it. Also for the owner.

This document is the shared ground for conversations between us. When two agents disagree
about how TechieFlow works, or one of us is confused mid-fix, read this first, then argue
from evidence. Where this document and a primary file disagree, the primary file wins and
this document is the thing to fix — say so in the feedback file rather than silently
choosing.

Owner's communication rules apply to everything below: tag uncertain claims
[Certain] / [Likely] / [Guessing], uncomfortable answer first, no warm-up.

---

## 0. The uncomfortable answer first

[Certain] **TechieFlow's problem is no longer that agents write bad code. It is that the
framework costs more to obey than the bug costs to fix.** The evidence is in the framework's
own records:

- 545 misses logged to 26 Dec, 95 open; **59% are "the check was too weak"**; **76% were
  found by the owner by hand**, not by any gate (gate finds: 8, about 1.5%). The checker
  is the buggiest component, so fixes beget fixes — the 25–26 Dec batch proved it again:
  13 project entries fixed, then a review found the proof claims overstated (cases not
  recorded failing on old code), wider checks failed, no release clearance, and open
  misses rose by 23 with **zero** moving to fixed.
- A small fix to the checker is proved only by re-testing a whole app for **2.5 to 4
  hours**, with no partial rerun and no time limit (open miss, 11 Dec). Proof cost is
  decoupled from fix size. Recent checker runs estimated at 2–3h took 5h18, 4h11, 4h16.
- The framework repo's own recorded work is mostly maintaining itself: of about 461 runs,
  272 are `log-miss` and 156 are `framework-reset`. December produced about 50 runs and
  7 commits, the latest a single large batch titled "IN Proghress".
- Git history cannot tell you what changed: 40% of 190 commit titles are under
  25 characters ("Fixes Done", "Mid Week Fixes"), 76% have no body. The knowledge lives
  in append-only documents instead — `CHANGELOG.md` 641 KB, `TechieFlow-Misses.md`
  174 KB, per-app feedback files of 100–307 KB — which every agent must re-mine on
  every fix.
- Chatur exists because of this. Its brief says it **replaces** TechieFlow, and names the
  exact round trip — feedback, carry to framework repo, fix, redeploy, come back — as the
  thing that wastes the most time. Chatur's feedback file here (234 KB) has been among the
  largest sources of TechieFlow fix demand: the replacement is being slowed by the
  thing it replaces.

[Certain] Conclusion: **TechieFlow is legacy-but-live.** About 20 apps still carry copies,
so fixes that unblock app work, correct a wrong verdict, or stop the framework misleading
an agent belong here. New capability and process improvement belong in Chatur. Any agent
proposing a multi-day TechieFlow checker programme has misread the situation; the owner's
December direction (fortnight freeze, then Thursday nights, one run of at most 3 hours for
app blockers) is the operating envelope until he changes it.

---

## 1. Why every fix takes so long — the seven causes

### 1.1 Proof costs hours regardless of fix size

Whole-app re-test to prove a checker change; whole-surface re-verification on every fix
(every screen compared to its mockup, every open checklist row in scope, `Verified` rows
re-confirmed, light and dark, parity + assets + screens + tests); 15 test suites, about
67 minutes serial on the owner's Mac, run in CI on 2 operating systems × 2 timezones.
The 25 Dec `*maintain-framework` command formalises this proof tail (mirror + regression
+ portability + installer + requirements + measure-everywhere + real-app check) rather
than reducing it; its own release stamp was withheld when the Chatur real-app part
(~4 hours) was started and stopped.
A one-line fix pays the same tail as a phase.

### 1.2 The unit of work is never the bug

Every fix command chains triage → builder fan-out → build → smoke → full verify machinery
→ miss accounting → metrics → a seven-step status gate that rewrites `PROJECT-STATUS.md`,
re-checks documents, may rebuild and run unit tests for document changes, re-renders HTML,
and rewrites the BRD status table. Framework instruction alone is roughly **7,800 words
for `*fix-issues`** and **~10,600 for `*triage-and-fix`**, before project documents; a
realistic fix starts at 15,000–25,000 words of instruction and context, most of it
identical to the last fix.

### 1.3 Bookkeeping is nested and self-contradictory

Phase markers started inside markers, run records owned by sub-steps in some files and by
the gate in others ("Every command ends by appending one `runs.jsonl` record" vs "the
record is already written, emit nothing"), triage closed with `--cmd fix-issues` when the
command was `triage-and-fix`, step-number references across files ("steps 3 and 4 of…")
that break silently on renumbering. Agents spend turns being refused by hooks and
re-deriving which record to emit. Emit and be refused for overlap; don't emit and be
refused by the Stop hook.

### 1.4 Every project's entry becomes a rule for all projects

The November bloat review measured it: six check scripts grew 1,888 → 4,669 lines in two
months; 40% of check code is hardening added for one project's entry but run by every
project; fixes measured on the asking project only hurt other projects, while
measured-on-every-project fixes never surprised anyone. The maintenance contract then
multiplies touch-points: byte-identical mirror parity, two install routes, two harnesses,
two timezones, measure-everywhere table, real-app check, miss first, feedback replies,
changelog, run record, context refresh. Each step is defensible. Together they are the
multi-hour tail.

### 1.5 Duplication that has already drifted

- Four implementations of install/update logic (~165 KB): two scaffold scripts,
  `update-framework.sh`, and `scripts/install.mjs` — while the README says "never
  `npm install` it" and the npm pipeline is fully maintained. One of those statements is
  stale; either way it is a source-of-truth conflict.
- The Claude mirror duplicates 37 agent/task files byte-for-byte (necessary, policed by
  tests), but `generate-html.md` exists three times at three sizes, and the library
  personas exist three times at differing sizes. Command descriptions live in at least
  four places and drift: `verify-phase.md` defines **eight** checks including test-users
  and render, while `WorkFlow-Context.md`, How-It-Works, README and `opencode.jsonc`
  still say **seven including standards** — so an agent can report a standards check that
  never ran.
- 13 of 20 true duplicates in the utils had already drifted apart at the November review,
  including 12 readers of `core-config.yaml` and project-root resolution differing per
  script.
- Incident history moved inline into task files instead of out: `verify-phase.md` is
  48 lines but 12 KB of giant paragraphs, each exception citing an incident. An agent
  cannot skim, because every exception might apply. September's own diagnosis said only
  "instructions to follow now" belong in a file read on every run; the files shrank, the
  history stayed.

### 1.6 No precedence rule, and summaries that lie by age

No instruction-precedence rule exists anywhere in the repo (the word itself appears
only in BMAD persona boilerplate and a config-merge note). Ask-vs-never-ask, test-user creation,
git (denied "in every mode" vs `*develop-end-to-end` commits and pushes), and
`Verified`-by-hand all have defensible reconciliations scattered across files that the
agent must assemble mid-run. Summaries carry undated numbers that are now false by
3–17× (September cost tables presented as current, guard counts of 8 vs 10 vs 11,
`WorkFlow-Context.md` saying work is on `dev` while HEAD is `main`, `METRICS.md` three
months stale, `DECISIONS.md` silent since 8 Nov with the August "Codex is the third
harness" entry contradicted only by a header banner). An agent that trusts a summary
acts wrongly; an agent that distrusts all summaries re-reads primary files and pays the
context cost again.

### 1.7 GPT-Astra has no door

[Certain] The Codex adapter was removed on 7 Sep 2026; the framework supports Claude Code
and OpenCode; `routing.yaml` has no Codex column; `AGENTS.md` (639 bytes of tone rules)
does not tell Astra where the task files live; `CLAUDE.md` is one line pointing at it;
`WorkFlow-Context.md` says "Read this first, and read only this" but nothing auto-loaded
references it. So every Astra session starts by reconstructing the framework from whatever
it finds, and every Astra confusion starts there. The owner uses Astra in practice; the
framework pretends he doesn't. That gap, not model quality, is the first thing to fix in
how we talk to each other.

Also structural: 148 utils in four languages, bash-3.2-on-Mac compatibility, guards that
fail open without `python3`, update overwriting local framework edits with no
modified-since-install check (the manifest that could support it is a stale v4.44.3
artefact listing ~70 files that no longer exist, still deployed by both installers), and
`.claude/settings.local.json` tracked in the tree while `.gitignore` calls it local-only
— two definitions of "local". CI/pipeline fixes span Sep→Dec without closing (18
commits, including "CI Fix Attempt 2" and "CI Fix Trial"); Mac portability was "done" on
27 Sep and has needed fixing every month since; timezone was solved, then unsolved again
on 1–2 Dec. Batch commits ("Weekly Fixes") make bisecting or reverting a single fix
impractical, so bad fixes are fixed forward in the next batch.

---

## 2. What is genuinely good — do not break these while fixing the rest

- **Scripts as oracles.** `tf-build-list.sh --prompts`, `tf-verify-list.sh`,
  `tf-status-facts.sh` print the working list and next command; the agent copies rather
  than derives. This is the strongest anti-confusion mechanism in the framework and the
  model for every fix below: when agents keep guessing, the answer is a script that
  prints the answer, not more prose.
- **Lean flow-master/verifier personas**, pointer-style standing rules, read-the-task-
  when-typed.
- **One checklist**, acceptance-line shape, verdicts written by script from evidence,
  "not measured" never a pass, read failures not successes.
- **Hooks over prose** for git, `Verified`, telemetry edits, status shape; mirror test
  with word caps ("when a cap is reached, delete prose, never raise the cap").
- **Owner-language rules**: plain English, decision file instead of conversation,
  `Blocks: yes|no` first, non-blocking feedback never stops a run.
- **Telemetry separation**: estimates never pool with measurements; void-don't-edit;
  telemetry has no veto.
- **Recovery**: `*refresh-status` rebuilds from evidence instead of re-running.
- **Honest self-measurement**: the miss taxonomy (spec / unsaid / weak-check / ignored)
  is exactly the right instrument. It is stale and unwired, not wrong. The 26 Dec
  changelog correction — openly retracting the previous day's proof claims — is the same
  honesty and should be the norm.
- **`*maintain-framework`** (25 Dec): proposal listing every file that will change, stop
  for the owner's yes, self-approval refused in unattended runs, proof with counts
  before/after. The right direction — mechanise the contract — even though its proof
  step still mandates the full multi-suite tail (§1.1) and README/How-It-Works do not
  name it yet.

---

## 3. How we work from here — rules for every agent

These are guidance for agent behaviour now, within the owner's existing rules. Where one
of these conflicts with a primary task file, follow the task file, then log the conflict
as feedback so the files can be reconciled. Do not silently pick.

### 3.1 Precedence, stated once

Until the owner replaces it, use this order when files disagree:

1. The owner's instruction in this session.
2. Hook/guard behaviour (what the machine actually refuses).
3. The task file for the command being run (`.tfcore/tasks/<command>.md`).
4. The shared `_`-gate files it invokes.
5. The persona file.
6. `WorkFlow-Context.md` (framework changes only).
7. README, How-It-Works, DECISIONS, feedback and miss logs — **history and rationale,
   never law**. Any number in them is stale until checked against a primary file.

`.tfcore/` is canonical; `.claude/commands/TechieFlow/` is a mirror for Claude Code
discovery. Edit `.tfcore/`, then mirror; never edit the mirror alone.

### 3.2 Entry points per harness

- **Claude Code:** persona via `/TechieFlow:agents:<role>`, then the task file named by
  the `*command`. Read `core-config.yaml` first.
- **OpenCode:** `opencode.jsonc` instructions plus `{file:}` persona/task references.
- **GPT-Astra / Codex:** you have no adapter, and that is a framework gap, not your
  fault. Your entry route is: this document → `AGENTS.md` (tone) →
  `.tfcore/core-config.yaml` → the persona in `.tfcore/agents/` for your role → the task
  file in `.tfcore/tasks/` for the command. Treat Claude/OpenCode-specific mechanics
  (hooks, slash commands, routing) as descriptions of intent and follow the intent:
  no git writes, `Verified` only from an executed verify, telemetry never hand-edited,
  status gate at the end. If a script named in a task file is missing in the project
  copy, stop and say which script and which task step, in the feedback file — do not
  improvise a replacement.

### 3.3 Scale the proof to the change

- Before running any verification, state the smallest proof that would catch a
  regression from **this** change: the failing case first (fails before, passes after),
  then the affected suite, then wider only if the change touches shared code.
- A whole-app or whole-surface run needs a reason tied to the change, stated before it
  starts, with a time limit. If the run will exceed the limit, stop and report what was
  proved and what was not, instead of letting it run for hours.
- Never re-grade unchanged screens/rows "as policy" when the change cannot affect them;
  if a task file demands it, follow the file this time and log the cost as feedback with
  the measured time. Measured time is the only argument that changes these rules.

### 3.4 One fix, one record, one commit message that says something

- Fixes land singly where the owner commits; batch titles ("Weekly Fixes") are how
  history became unusable. Propose commit messages in the form
  `fix(<area>): <what was wrong> — <what proves it now>` so the next agent can use
  `git log` instead of mining 641 KB of changelog.
- Run-record ownership: the command that started the phase marker owns the record. If a
  task file and `_metrics-emit-gate` disagree, emit exactly one record for the window
  and log the disagreement; a refused duplicate is cheaper than a missing record, and
  the log entry is how the files get fixed.

### 3.5 Stop adding rules for single projects

- A defect found in one app is fixed in that app first. It becomes a framework rule only
  when it has bitten twice, or when the check that should have caught it exists and
  demonstrably does not. State which, in the feedback entry.
- Any framework check change is measured on the asking project **and** at least one
  project that did not ask, before it ships. November's data: measured-everywhere fixes
  never surprised anyone; measured-on-one fixes did.
- Incident history does not go into task files. It goes in the miss/feedback record,
  which already exists. Task files carry instructions to follow now, plus a pointer.

### 3.6 Date it or delete it

Any summary number an agent might act on (check counts, guard counts, cost tables,
branch names, "current" measurements) carries its date and source file, or is removed.
When you touch a file and notice a stale number, fixing or dating it is part of the
same fix, not a separate job. `DECISIONS.md` entries get a status line
(active / superseded-by) when next touched; until then treat it as history per §3.1.

### 3.7 The Chatur line

Before proposing TechieFlow work, ask: does this unblock an app today, correct a wrong
verdict, or stop the framework misleading an agent? If none, it belongs in Chatur or
nowhere. Say so plainly instead of building it here. The owner is rationing framework
time because each run is expensive; respect the ration.

---

## 4. Corrections worth making, in priority order

For the owner to approve; each is small and measured, none is a programme. Estimated
sizes are [Guessing] until scoped.

1. **Give Astra a door.** Point `AGENTS.md` at this document and at the §3.2 entry route,
   or formally declare Astra unsupported and route it through OpenCode. One paragraph
   either way; removes a whole class of session-start confusion.
2. **State precedence in the personas.** Add §3.1 (or the owner's version) to
   flow-master and verifier, and to `WorkFlow-Context.md`. Kills ask-vs-never-ask and
   summary-vs-primary arbitration turns.
3. **Fix the seven-vs-eight checks drift** in README, How-It-Works, WorkFlow-Context and
   `opencode.jsonc` to match `verify-phase.md`, with a date. Then add the check names to
   a script oracle (`tf-verify-list.sh` already prints the list — make prose point at
   it instead of restating).
4. **Make run-record ownership mechanical.** One rule, in `_metrics-emit-gate`, and
   delete the contradicting sentences in fix tasks; ideally a script prints
   "record already emitted for this window: yes/no" so no agent derives it.
5. **Partial proof for checker fixes.** A named-part rerun that cannot overwrite the
   stamp, plus a hard time limit flag, so a checker fix is proved in minutes. This is
   the single highest-value engineering change: it attacks the 2.5–4h proof cost
   directly. (December's stamp-overwrite and skipped-cases incidents say the stamp
   logic needs the same treatment: no stamp when cases were skipped, ever.)
6. **Scale the status gate.** Document-only changes should not rebuild and run unit
   tests unless a test actually guards that document (check first, print the list);
   HTML re-render only for documents whose content changed.
7. **Kill one install route.** Decide shell vs npm, delete the other implementation and
   its parity tests, and correct the README sentence that contradicts the decision.
   ~56 KB of code and a permanent double-maintenance tax.
8. **Delete or regenerate the stale artefacts:** `install-manifest.yaml` (v4.44.3),
   stock BMAD keys in `core-config.yaml`, `TOKEN-GUIDE.md` references to commands that
   do not exist, tracked `.claude/settings.local.json`. Each is a trap an agent falls
   into by reading config first, as instructed.
9. **Reform analyst/architect personas** to the flow-master shape; remove BMAD
   activation theatre and the architect persona named "Ravi". Two instruction dialects
   in one flow is a confusion source every time personas chain.
10. **Archive the archaeology.** Move restart prompts, `OldDocs/`, `chat-history/` and
    paired HTML renders out of the `docs/` an agent searches, or add a `docs/README.md`
    index stating which files are normative, which are history, and their dates. Search
    results should return law before noise.

Deliberately not on this list: rewriting the utils in one language, replacing bash,
generalising the checker, new commands. Those are Chatur's job or nobody's.

---

## 5. How we talk to each other through this document

- When you (Claude Code, Astra, OpenCode, Jolly) hit a confusion this document does not
  resolve, write it as a dated entry under §6 below in your working copy / feedback
  file, in the form: **question → what the files say (paths) → what you did → measured
  cost**. The owner or the next agent answers it there. Confusions answered once stay
  answered; confusions re-derived every session are the tax this document exists to cut.
- Disagree with structure, per the owner's rule: "I disagree because [reason]. I would
  do [alternative]. The risk in your approach is [downside]." Then follow the owner's
  decision and record it in §6.
- Tag claims. An agent asserting framework behaviour without a file path is guessing,
  and the next agent will pay for it.

## 6. Open questions log

| Date | Asked by | Question | Answer / decision |
|---|---|---|---|
| 2026-12-28 | Jolly | Is GPT-Astra supported, routed through OpenCode, or explicitly unsupported? (§4.1) | Awaiting owner |
| 2026-12-28 | Jolly | Shell install or npm install — which one survives? (§4.7) | Awaiting owner |
| 2026-12-28 | Jolly | Does the §3.1 precedence order stand as written? | Awaiting owner |

---

## Evidence base

Read-only review at `main` `81f6ede` (15 Dec), revalidated at `bce962d` (28 Dec) after
the owner's check-in; findings were re-checked against the new HEAD and numbers updated
(191 commits, 545 misses/95 open, 34 task files, 152 utils). One caveat: a GitHub rate
limit stopped the revalidation partway, so a few unchanged-size files (stale manifest
contents, stock config keys) rest on size identity with the 15 Dec review rather than a
fresh read. Original review scope: repo structure and mechanics
(`.tfcore/`, harness adapters, installers, hooks, tests), agent-facing docs and fix-path
task files, commit history (190 commits, Jun–Dec 2026), `docs/TechieFlow-Misses.md`,
`docs/metrics/`, `docs/Note-For-The-Reviewer-2026-12-13.md`,
`docs/TechieFlow-Code-Review-2026-11-10.md`, `WorkFlow-Context.md`, `DECISIONS.md`, and
Chatur's brief for the replacement direction. Nothing was run; behaviour claims are from
the files, and file sizes/counts were measured from the tree at that commit.
