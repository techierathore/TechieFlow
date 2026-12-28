# TechieFlow repairs · GPT Astra · 26 Dec

Session ses_d4e9fa0c2ffeUicTYhyiPjJ61V. Messages and commands only; command output is left out.

## Ravi or Jarvis, 13:33

*maintain-framework feature "Resume tests/.artifacts/maintain/dec26-repairs-after-review at step 3 for the approved repairs, including TrBlazeUI TF-011 and TechieRag TF-014."

Mac mini, ~/MyCode/TechieFlow, OpenCode flow-master, GPT Astra only. On 26 December at 13:00 he named Astra to do this work and Claude to review it. No other model or fallback. The next line is the owner's complete reply. Use exactly that single line as the approval argument, including the double quotes inside it. The instructions below it are separate.
About "TechieFlow, TechieRag and TrBlazeUI: you are right, parking repairs nothing. One answer from you starts the repair of all three." Yes go ahead as recommended , I didn't understand blocking the window also why the hell you are piccking all the runs, share half of them with Astra as suggested I think TrBlazeUI and TechieFlow should now be done by Astra and you review when done and TechieRag you fix it this way limits will be managed properly

Read AGENTS.md, WorkFlow-Context.md and .tfcore/tasks/maintain-framework.md. Run the task's where check. F below means tests/.artifacts/maintain/dec26-repairs-after-review. Read its current proposal.md in full. Confirm state.json is waiting for this feature in a different run and the reviewed originals still match. On a mismatch stop with the evidence. Preserve the proposal, both earlier passes and the original start time. No new proposal, no tf-maintain.py start, no document copy or edits to reviewed documents.

Keep this build's own start time. Before any automatic cleanup, check that the project has no resource record that could touch existing data. If unsafe or unclear, stop. Use the framework-reset phase clock for this separate run. Record the owner's exact line above as one literal argument to python3 .tfcore/utils/tf-maintain.py approve tests/.artifacts/maintain/dec26-repairs-after-review. Do not interpret his words as shell code. Verify the recorded words match before editing. Never edit the state by hand.

Follow proposal sections 2 to 8. Before any repair save the unchanged .tfcore, scripts/tf-real-app-check.sh, scripts/tf-real-app.py and tests/faults/real_app_cases.py under F, preserving earlier evidence. Keep a faithful baseline for section 5's before counts. Log the nine misses in section 4 first, without duplicates. Implement the changes in section 2 directly, within section 6. Assign the next free numbers for FR-a through FR-f. No unrelated proposal, model routing, mockup mover, installer rollout or app change.

The six instructions approved with the plan
1. Leave the published-release comparison pending. The tag is unresolved. No comparison against installed copies in its place. No live app checks, including the six named rows. Test the planned commands with fixtures and list each live result as pending.
2. Only the approved suites may create disposable local test repositories and commit or push between those disposable copies. No agent Git or gh commands, real project history, remote push, publishing, release stamp or .gitignore edits.
3. Repair cleanup and the settings value guard first. Prove startup and shutdown preserve outside data. Deliberate cleanup needs direct proof of exclusive creation and use, including original folder identity. Unreadable evidence, a failed restore or a confirmed leftover must hold. Test with disposable profiles and dummy values only.
4. Repair the chooser, typing helper, list-wrap check and remaining section 2 faults. Run all 77 named cases individually, one name per invocation. Use TF_REGRESSION_UTILS and TF_REGRESSION_HOOKS together on the saved baseline and the actual old project scripts where applicable. Require exit zero and the case's own ok line for a pass. Require the actual named failure for an old failure. Distinguish unavailable, skipped and no old side. The expected 43 failures are predictions. Report the 18 browser cases separately. Include the changed older cases and full suite checks. Correct the old report and replies only to the extent measured. Keep open entries open when proof is missing.
5. Prove both time limits actually fired, test a normal exit 124 at the timer itself, and show a successful retry clears a prior timeout. Never count a stopped run with zero rows as success.
6. Leave every window open. The OpenCode plugin calls guard-run.sh, which reaches the suite guard. A suite command mentioned in an idle window can look live after this session marks a run. Never edit during a suite. Let your own suite finish and recheck. If still blocked, preserve the proof so far, give the refused edit, guard message, matching PID and next step. Stop without killing a process, clearing a marker, changing guards to obtain access or using another edit route.

Keep test work inside TechieFlow, use installed tools and headless tests, and take turns with the other jobs for heavy builds and browser runs. No Windows, phone, simulator, paid service or model download. Do not use TrBlazeUI's demo ports or the speech service.

Finish steps 4 to 6. Put the before and after counts, outputs, failures, skips, replies and deferred checks in F/proof.md. Run the maintenance check, record this run once and give the checked plain-English close with the evidence path and what remains. No release clearance. Claude reviews the result before any further job.


**Astra, 13:33:** 🪈 I’m Madhav, the TechieFlow master. I’ll check the saved review, resource records and run identity before starting the clock or recording approval.

| Command | What it does | Task file |
|---|---|---|
| `*develop-end-to-end {App} [{brief}] [--no-git] [--model <id>]` | Build through UAT | `develop-end-to-end.md` |
| `*develop-end-to-end {App} --follow` | Follow a run | `develop-end-to-end.md` |
| `*develop-end-to-end {App} --stop` | Stop a run | `develop-end-to-end.md` |
| `*develop-end-to-end {App} --resume [--model <id>]` | Resume a run | `develop-end-to-end.md` |
| `*develop-status {App}` | Check a run | `develop-status.md` |
| `*estimate-phase {App} [family repos]` | Estimate time and tokens | `estimate-phase.md` |
| `*build-phase {App}` | Build and check a phase | `build-phase.md` |
| `*fix-issues {App} {folder}` | Fix reported bugs | `fix-issues.md` |
| `*triage-issues {App} {evidence} [verify]` | Log bugs without fixes | `triage-issues.md` |
| `*log-miss {App} "sentence" [--fixed]` | Record a miss | `log-miss.md` |
| `*triage-and-fix {App} {evidence}` | Log and fix bugs | `triage-and-fix.md` |
| `*owner-findings {App} {findings}` | Process changes and faults | `owner-findings.md` |
| `*amend-docs {App} {change}` | Update requirements | `amend-docs.md` |
| `*devguide {App} [--update]` | Map screens to code | `devguide.md` |
| `*productguide {App}` | Write the user manual | `productguide.md` |
| `*handoff-phase {App}` | Prepare handoff | `handoff-phase.md` |
| `*deploy-checklist {App} {pipeline-document}` | Prepare deployment checklist | `deploy-checklist.md` |
| `*refresh-status {App} [verify]` | Rebuild status | `refresh-status.md` |
| `*metrics {App}` | Report metrics | `metrics-report.md` |
| `*generate-html <path>` | Render Markdown | `generate-html.md` |
| `*render-workflow-docs {App}` | Render workflow documents | `render-workflow-docs.md` |
| `*maintain-framework {kind} {change}` | Make one approved framework change | `maintain-framework.md` |
| `*yolo` | Toggle unattended mode | `_yolo-mode.md` |
| `*help` | Show commands | |
| `*exit` | Leave persona | |

    shell: date -u; pwd; uname; wc -l .tfcore/core-config.yaml AGENTS.md WorkFlow-Context.md .tfcore/tasks/maintain-framework.md tests/.artifacts/maintain/dec26-repairs-after-review/*md; cat .tfcore/core-config.yaml >/dev/null; cat AGENTS.md .tfcore/tasks/maintain-framework.md

    shell: python3 .tfcore/utils/tf-maintain.py where && cat WorkFlow-Context.md; F=tests/.artifacts/maintain/dec26-repairs-after-review; ls -la $F; cat $F/state.json; rg -n 'resource|clean|sweep|start\)' .tfcore/utils/tf-phase.sh

    shell: python3 - <<'PY' import os,hashlib,json,pathlib s=json.load(open('tests/.artifacts/maintain/dec26-repairs-after-review/state.json')); print([(f,hashlib.sha256(open(f,'rb').read()).hexdigest()==h) for f,h in s['baseline'].items()]);print(os.getenv('TF_PROJECT_DIR'));print([str(p) for p in pathlib.Pat

    shell: cat .tfcore/.session/phase.json; ls tests/verify/testsettings*; rg -n 'suite' .tfcore/hooks/{guard-run.sh,tf_guard.py}; sed -n '1,190p' tests/.artifacts/maintain/dec26-repairs-after-review/proposal.md

    shell: sed -n '191,415p' tests/.artifacts/maintain/dec26-repairs-after-review/proposal.md

    shell: sed -n '416,635p' tests/.artifacts/maintain/dec26-repairs-after-review/proposal.md

    shell: sed -n '636,$p' tests/.artifacts/maintain/dec26-repairs-after-review/proposal.md; cat .tfcore/hooks/tf_guard_suite.py

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; cat .tfcore/.session/suite-run.json; rg 'approv|started' .tfcore/utils/tf-maintain.py; ls tests/.artifacts; tail -2 docs/metrics/misses.jsonl; du -sh .tfcore tests scripts docs

    shell: test ! -e tests/.artifacts/resources.jsonl && test ! -L tests/.artifacts/resources.jsonl && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-phase.sh start framework-reset TechieFlow

    shell: python3 - <<'PY' from pathlib import Path import json,hashlib,subprocess f=Path('tests/.artifacts/maintain/dec26-repairs-after-review'); s=json.loads((f/'state.json').read_text()); t='2026-12-26T08:04:31Z'; assert s['state']=='waiting' and s['kind']=='feature' and s['proposed_in']!=t==json.load(open

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; B=$F/before; mkdir -p $B/scripts $B/tests/faults $B/tests/requirements && cp -pR .tfcore $B/ && cp -p scripts/tf-real-app{.py,-check.sh} $B/scripts/ && cp -p tests/faults/{real_app_cases.py,d25-fb-cases.sh,n30-guard-cases.sh} $B/tests/faults &&

    shell: rg -n 'run_record|no-run|runs|framework-reset' .tfcore/utils/tf-log-miss.py; rg -n 'defaults|TF_PROFILE_ROOTS|tr_012|git ' tests/{regression,portability,mirror,requirements,verify}/*.sh | grep -E 'defaults delete|TF_PROFILE_ROOTS|tr_012|git (log|diff|archive|show|rev-parse|status)' | head; python3 -

    shell: sed -n '225,252p' .tfcore/utils/tf-log-miss.py; cat .tfcore/hooks/guard-run.sh; cat .tfcore/utils/tf-resources.py | sed -n '50,76p;250,312p;465,493p'; rg -n 'watch|Arguments|PROFILE|APP_PID' .tfcore/utils/tf-verify-boot.sh

**Astra, 13:35:** [Certain] All five reviewed originals match. I recorded the 450-character approval as one argument and verified it word for word. The proposal still has its original start time; this run started at 08:04:31 UTC. I found no project resource record. The saved framework copy matches the original.

    shell: python3 - <<'PY' from pathlib import Path import re,subprocess,json f=Path('tests/.artifacts/maintain/dec26-repairs-after-review'); rows=re.findall(r'^\d\. (Weak check|Unsaid): (.*)$',(f/'proposal.md').read_text().split('## 4. Misses')[1].split('## 5.')[0],re.M);assert len(rows)==9 for k,w in rows: 

    shell: ps -axo comm= | grep -Ei 'dotnet|chromium|headless|msbuild' | sort | uniq -c; rg -n 'mktemp|tmpdir|tmpDir' scripts/test-install.mjs; cat .tfcore/.session/suite-run.json; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'

    shell: unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT; export TMPDIR=$PWD/tests/.artifacts/tmp; F=tests/.artifacts/maintain/dec26-repairs-after-review; for s in mirror portability install; do if [ "$s" = install ]; then npm run test:install; else bash tests/$s/run.sh; fi >$F/before-$s.log 2>&1; ec

    shell: unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT; export TMPDIR=$PWD/tests/.artifacts/tmp; F=tests/.artifacts/maintain/dec26-repairs-after-review; for s in regression utc requirements; do case $s in regression) bash tests/regression/run.sh;; utc) TZ=UTC bash tests/regression/run.sh;; requirem

    shell: cat .tfcore/utils/tf-profile-watch.py | tail -166; sed -n '510,535p' .tfcore/utils/tf-verify-boot.sh; sed -n '526,605p' .tfcore/hooks/tf_guard.py; sed -n '237,304p' tests/faults/d25-fb-cases.sh; cat .tfcore/utils/tf-limit.sh

    shell: head -90 tests/mirror/size-check.py; cat .tfcore/utils/tf-chooser.mjs .tfcore/utils/tf-dropdowns.mjs; sed -n '90,162p' .tfcore/utils/tf-appium.mjs; sed -n '181,225p' .tfcore/utils/tf-verify-native.mjs; rg -n 'verdict|result.json|phase|argparse|affected|^def ' scripts/tf-real-app.py | tail -78

    shell: wc -lc .tfcore/utils/{tf-verify-tests.sh,tf-verify-boot.sh,tf-verify-verdict.py,tf-verify-native.mjs} .tfcore/hooks/tf_guard.py; grep -E 'tf-verify|tf_guard' tests/mirror/size-ceilings.txt; rg -n 'merge|JSON_OUT|tf_self_limit|ran_any|exit |--json-out' .tfcore/utils/tf-verify-tests.sh | tail -44; rg 

**Astra, 13:36:** [Certain] The nine misses are recorded once, numbered `MISS-TechieFlow-20261226-01` through `-09`. Before repairs, 22 mirror checks, 65 portability checks and 32 installer checks passed. The local-time and UTC regression runs and the requirements check are queued in sequence. I’ll leave the files untouched until those finish.

**Astra, 13:36:** The remaining baseline checks are running. I’ll resume when they finish, recheck the suite guard, and start with cleanup and settings protection. No repairs or release checks have run yet.

## Ravi or Jarvis, 13:36

[TechieFlow harness — guard-status-html.sh]
BLOCKED by TechieFlow policy: 2 entries the projects filed against TechieFlow are open and not answered here; a run here does not report done while one is unanswered (owner, 4 Dec 2026).
  TechieRag TF-015: the build list sends a library's own RAG rows to the `techierag` builder, whose persona is only deployed in ap
  TrBlazeUI TF-012: A restore-only test command prints PASS
Fix or answer each, with a case, and write the reply under the entry in docs/<App>-TechieFlow-Feedback.md here ("- **Reply (TechieFlow team, <date>):** …"); the list: python3 scripts/tf-upstream-feedback.py

This is the policy operating correctly, not an obstacle: do what each line above says, then finish.

    shell: python3 scripts/tf-upstream-feedback.py; tail -14 docs/TechieRag-TechieFlow-Feedback.md; tail -14 docs/TrBlazeUI-TechieFlow-Feedback.md; rg -n 'techierag|REQ-RAG' .tfcore/utils/tf-build-list*; rg -n 'PASS|restore|test\)' .tfcore/utils/tf-build.sh | tail -20

    shell: rg -n 'TF-015|TF-014|TF-012|TF-011' docs/{TechieRag,TrBlazeUI}-TechieFlow-Feedback.md | cut -c1-155 | head -16; head -87 scripts/tf-upstream-feedback.py; rg -n 'BUILDER|builder =' .tfcore/utils/tf-build-list.py; sed -n '403,415p' .tfcore/utils/tf-build.sh; sed -n '110,125p' tests/faults/d25-fb-cases

    shell: sed -n '211,230p' .tfcore/utils/tf-build-list.py; python3 -B - <<'PY' import sys,pathlib sys.path.insert(0,'scripts');import importlib m=importlib.import_module('tf-upstream-feedback') for x in m.unanswered('..','.'):  p=pathlib.Path(x['file']);e=next(e for e in m.F.entries(str(p)) if e['id']==x['id

**Astra, 13:36:** [Certain] Both new reports say “Blocks: no.” I’ll answer each with its reported case and leave it open. TechieRag’s library routing and TrBlazeUI’s restore-only result are separate from the approved repairs. In particular, no tests executed is different from completed tests that match no requirements.

**Astra, 13:36:** The baseline suites are still running. I’ll add both replies once they finish, then recheck the guard before editing framework code.

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; F=tests/.artifacts/maintain/dec26-repairs-after-review; for s in regression utc requirements; do grep -c '^ok ' $F/before-$s.log; grep '^FAIL' $F/before-$s.log | cut -c1-120 | head -20; do

    patch: {"patchText": "*** Begin Patch\n*** Update File: docs/TechieRag-TechieFlow-Feedback.md\n@@\n+### TF-015 — The library’s own RAG rows go to a package-only builder\n+\n+- **Blocks:** no.\n+- **Reply (TechieFlow team, 2026-12-26):** Open. Reported case: in TechieRag phase 3, REQ-RAG-182 goes to `techie

    shell: python3 scripts/tf-upstream-feedback.py; head -9 docs/TechieRag-TechieFlow-Feedback.md; sed -n '158,171p' .tfcore/hooks/tf_guard_data.py; head -20 .tfcore/utils/tf-verify-boot.sh; sed -n '337,351p;421,428p' .tfcore/utils/tf-resources.py; rg -n 'def say' .tfcore/hooks/tf_guard.py; rg 'FAIL' tests/.ar

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-resources.py\n@@\n-        w = json.load(open(os.path.join(root, OUTSIDE), encoding=\"utf-8\"))\n-        return [x for x in w if isinstance(x, dict)] if isinstance(w, list) else []\n+        path = os.path.join(root, OUTSIDE)\n+     

    shell: sed -n '65,75p' .tfcore/hooks/tf_guard.py; sed -n '23,46p;142,157p;282,295p' .tfcore/utils/tf-verify-boot.sh; sed -n '318,333p' .tfcore/utils/tf-resources.py; cat .tfcore/.session/phase.json; head -45 tests/faults/run.sh

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-profile-watch.py\n@@\n-entry that did not exist when the boot started (TechieRag TF-012), never one that did. Prints no file content. Exit 0 always.\n+unchanged private profile the boot created and handed to one process. Prints no fil

    shell: rg -n 'def run|def profile|def main|__main__|^THEIRS|settings backup' .tfcore/utils/tf-profile-watch.py; head -4 tests/faults/guard-shapes*.txt; cat .tfcore/.session/suite-run.json; rg 'tf_guard|guard-run' tests/faults/n30-guard-cases.sh | head

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-profile-watch.py\n@@\n-if __name__ == \"__main__\":\n-    sys.exit(main(sys.argv))\n def run():\n@@\n     finally:\n         os.close(fd)\n     return \"\"\n+\n+\n+if __name__ == \"__main__\":\n+    sys.exit(main(sys.argv))\n*** Updat

    shell: tail -8 .tfcore/utils/tf-profile-watch.py; sed -n '257,302p' .tfcore/utils/tf-profile-watch.py; head -25 tests/faults/n30-guard-cases.sh; sed -n '1439,1470p' tests/faults/run.sh; rg -n 'tf-verify-native|^if |^const |^let |main\(' .tfcore/utils/tf-verify-native.mjs | head -35; which node; npm root -g

    shell: rg -A8 '^_pw_dir' tests/faults/*.sh | head -18; ls /opt/homebrew/lib/node_modules; find ~/.npm/_npx -name playwright -type d 2>/dev/null | head; rg -n '^(if|try|let s|const USER|const PASSWORD|await|process.exit|writeFile)' .tfcore/utils/tf-verify-native.mjs | tail -16; head -18 .tfcore/utils/tf-ver

    patch: {"patchText": "*** Begin Patch\n*** Add File: tests/faults/d26-cleanup-cases.sh\n+_res26() {\n+  local name=\"$1\" key=\"$2\" msg rc\n+  msg=\"$(python3 - \"$SCRATCH\" \"$UTILS\" \"$key\" <<'PY'\n+import sys,os,subprocess,json,shutil,tempfile\n+from pathlib import Path\n+scratch,tools,k=sys.argv[1:]

    shell: export TMPDIR=$PWD/tests/.artifacts/tmp; F=tests/.artifacts/maintain/dec26-repairs-after-review; mkdir -p $F/{old,new}; for n in res_26{a..p} guard_26{a..k} tr_012 sv_065; do for side in old new; do if [ $side = old ]; then export TF_REGRESSION_UTILS=$PWD/$F/before/.tfcore/utils TF_REGRESSION_HOOKS=

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; cat $F/new/res_26k.log; sed -n '98,128p' .tfcore/utils/tf-profile-watch.py; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; python3 tests/mirror/size-check.py | head; sed -n '154,1

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/d26-cleanup-cases.sh\n@@\n-if k=='k': p.mkdir(); f.write_text('old')\n+if k=='k': p.mkdir(); f.write_text('original')\n*** Update File: .tfcore/utils/tf-profile-watch.py\n@@\n-                files[\"\"] = [int(st.st_mtime), st.st_size]\n

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; cp -R $F/new $F/initial-new; cp -R $F/old $F/initial-old; for n in res_26k tr_012; do for side in old new; do if [ $side = old ]; then export TF_REGRESSION_UTILS=$PWD/$F/before/.tfcore/utils TF_REGRESSION_HOOKS=$PWD/$F/before/.tfcore/hooks; els

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; cat .tfcore/.session/suite-run.json; sed -n '24,37p;130,143p;455,474p' .tfcore/utils/tf-verify-native.mjs; cat tests/.artifacts/maintain/dec26-repairs-after-review/old/res_26a.log; rg 'gua

**Astra, 13:53:** [Certain] Both new reports now have replies, and the upstream checker finds none unanswered. All 16 cleanup cases and 11 guard cases passed after I corrected a fixture that rewrote a file with the same size in the same second. The baseline regression runs each had three failures and 54 browser skips. I found an installed Playwright copy for the separate browser checks.

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-chooser.mjs\n@@\n-  const values = [...new Set([...pat.flatMap((p, i) => (/^\\{/.test(p) && got[i] ? [decodeURIComponent(got[i])] : [])), ...Object.values(s.route_values || {}).map(String)])].filter(Boolean);\n+  const parts = pat.fla

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-appium.mjs\n@@\n-// twice. Returns whether the field holds that many characters (unknown: true).\n-export async function typeInto(s, el, text, wait = 400) {\n+// twice. Never record the value, including when the driver fails.\n+export

    shell: rg -n 'PID|\bR\.|\bwidth\b|\bresults\b' .tfcore/utils/tf-verify-native.mjs | head -20; node --check .tfcore/utils/tf-verify-native.mjs; python3 tests/mirror/size-check.py; sed -n '35,96p' scripts/tf-real-app-check.sh; rg -n 'LIST|list.json|screens.json|result.json|verdicts.json|compare|stamp|^for ' 

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-verify-native.mjs\n@@\n-export async function signIn(session, USER=arg('--user') || setting('Verify:Login:User'), PASSWORD=arg('--password') || setting('Verify:Login:Password')) {\n+export async function signIn(session, username=USER,

    shell: sed -n '30,56p' .tfcore/utils/tf-verify-verdict.py; sed -n '73,81p' scripts/tf-real-app.py; sed -n '263,278p;287,316p' scripts/tf-real-app-check.sh; rg -n 'tf_self_limit|tf_limited' .tfcore/utils/tf-build.sh; head -19 tests/faults/real_app_cases.py; tail -12 tests/faults/real_app_cases.py; rg 'FR-10

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-limit.sh\n@@\n-  printf '%s\\n' \"$line\"\n+  line=\"$line run=${TF_TEST_RUN:-none} step=${TF_TEST_STEP:-$1}\"\n+  printf '%s\\n' \"$line\"\n@@\n-tf_limited() {   # <step> -- cmd...\n+tf_timer() {\n+  # A separate timer result, never 

    shell: sed -n '20,31p;149,169p' .tfcore/utils/tf-verify-tests.sh; rg -n 'def die|limit_said' .tfcore/utils/tf-verify-verdict.py; python3 tests/mirror/size-check.py; rg -n 'def (named|fixture|run)|affected' tests/faults/real_app_cases.py | head -16; sed -n '18,50p' tests/faults/real_app_cases.py

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-verify-tests.sh\n@@\n-  [[ -n \"$FROMLOG\" ]] || tf_self_limit \"$step\" ${ORIGINAL[@]+\"${ORIGINAL[@]}\"}\n+  [[ -n \"${FROMLOG:-}\" ]] || tf_self_limit \"$step\" ${ORIGINAL[@]+\"${ORIGINAL[@]}\"}\n*** Update File: .tfcore/utils/tf-v

    shell: rg 'def load|def die|^if __name__|^from ' .tfcore/utils/tf-verify-verdict.py; sed -n '324,332p' .tfcore/utils/tf-verify-tests.sh; sed -n '50,72p' tests/faults/real_app_cases.py; rg -n 'tf-verify-tests|tests.json' scripts/tf-real-app-check.sh | head; wc -lc .tfcore/utils/tf-verify-{tests.sh,verdict.p

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/d25-fb-cases.sh\n@@\n-tr_013() {\n+_tr13_judge() {\n+  local count\n+  [[ \"$1\" == 0 ]] || { echo \"exit $1\"; return 1; }\n+  count=\"$(grep -c '^PASS' \"$2\")\"\n+  [[ $count == 1 ]] || { if [[ $count == 0 ]]; then echo \"no PASS\"; el

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp; for n in ut_26{a..j} ci_26{a..d} tr_013; do for side in old new; do if [ $side = old ]; then export TF_OLD_PROJECT=$PWD/$F/before TF_REGRESSION_UTILS=$PWD/$F/before/.tfcore/utils TF_REGRESSION_HOOKS=$PWD

    shell: cat tests/.artifacts/maintain/dec26-repairs-after-review/new/ut_26j.log; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; rg 'lst.get\("rows"|no rows|or die' .tfcore/utils/tf-verify-verdict.py | head; rg '^def|import ' scripts/tf-real-ap

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/d26-tests-cases.sh\n@@\n-if [[ $MODE == sleep ]]; then sleep 15; fi\n-if [[ $MODE == fail ]]; then echo \"Failed REQ-FN-001 test\"; echo 'Failed!'; exit 1; fi\n+if [[ $FX_MODE == sleep ]]; then sleep 15; fi\n+if [[ $FX_MODE == fail ]]; th

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp; for n in ut_26{a..j}; do for side in old new; do cp $F/$side/$n.log $F/initial-$side/; if [ $side = old ]; then export TF_REGRESSION_UTILS=$PWD/$F/before/.tfcore/utils TF_REGRESSION_HOOKS=$PWD/$F/before/

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; ps -axo comm= | grep -Ei 'headless|chromium' | head; sed -n '30,38p' .tfcore/utils/tf-verify-verdict.py; rg -n 'rows|phase|head|screens' scripts/tf-real-app-check.sh | grep 'cp .*list\|cp 

    patch: {"patchText": "*** Begin Patch\n*** Add File: tests/faults/d26-screen-cases.sh\n+_screen26() {\n+  local n=\"$1\" pw rc\n+  pw=\"$(_pw_dir)\"\n+  if [[ $n != ty_* && -z \"$pw\" ]]; then echo \"skipped: $n — needs playwright\"; return; fi\n+  (cd \"$SCRATCH\" && node --input-type=module - \"$UTILS\" 

    shell: sed -n '111,134p;235,244p;249,256p;277,285p' scripts/tf-real-app-check.sh; sed -n '242,250p' scripts/tf-real-app.py; sed -n '286,310p' tests/requirements/checks.sh; grep -n 'fr_\|FR-' tests/requirements/run.sh | tail -10; ps -axo comm= | grep -c 'chrome-headless'

    patch: {"patchText": "*** Begin Patch\n*** Update File: scripts/tf-real-app-check.sh\n@@\n source \"$ROOT/.tfcore/utils/tf-limit.sh\"\n+ROWS=(); SHOTARGS=()\n@@\n   case \"$1\" in\n+    --rows) shift; while [[ $# -gt 0 && \"$1\" != --* ]]; do ROWS+=(\"$1\"); shift; done\n+      [[ ${#ROWS[@]} -gt 0 ]] || {

    shell: sed -n '146,151p' scripts/tf-real-app.py; sed -n '80,98p' tests/faults/real_app_cases.py; grep -n 'tf-real-app\|shots-dir' .tfcore/utils/tf-verify-screens.mjs | head; ps -axo etime=,comm= | grep 'chrome-headless' | head -3; rg -n 'main\(sys' scripts/tf-real-app.py; rg -n 'tf-limit|tf_timer' tests/fa

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/real_app_cases.py\n@@\n-if __name__ == \"__main__\":\n+def row_case(k,d):\n+    # Use the old fixture and both old project scripts for the existing-option control.\n+    import runpy\n+    old=os.getenv(\"TF_OLD_PROJECT\")\n+    if k==\"j

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp; for n in rows_26{a..j} ty_26{a..h} ts_026; do for side in old new; do if [ $side = old ]; then case $n in rows_26[a-i]|ty_26f) continue;; esac; export TF_OLD_PROJECT=$PWD/$F/before TF_REGRESSION_UTILS=$P

    shell: ps -axo pid=,ppid=,%cpu=,etime=,comm= | grep -Ei 'chrome-headless|node$|dotnet$' | cut -c1-90 | head -26; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; F=tests/.artifacts/maintain/dec26-repairs-after-review; cat $F/old/ty_26g.log | he

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; sed -n '70,93p' tests/requirements/run.sh; rg 'TF-014|Reply .*2026-12-26' docs/TechieRag-TechieFlow-Feedback.md | head -3 | cut -c1-190; head -10 tests/faults/guard-shapes-30.txt; head -10

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; sed -n '20,32p' docs/TechieRag-TechieFlow-Feedback.md; rg 'TF-011|Open. On /verify' docs/TrBlazeUI-TechieFlow-Feedback.md | head -2; tail -5 tests/requirements/checks.sh; rg 'fr_10[2-9]' t

    shell: rg '^\| FR-10[2-9]' tests/.artifacts/maintain/*/proposal.md | cut -c1-118 | head; rg -n '^(## |\| FR-101)' docs/TechieFlow-Requirements.md | tail -8; rg -n 'test:|tf-build' .tfcore/utils/tf-verify-tests.sh | head; rg -n 'tf-verify-native.mjs|tf-verify-verdict.py|tf-verify-tests.sh' tests/mirror/size

    patch: {"patchText": "*** Begin Patch\n*** Update File: docs/TechieFlow-Requirements.md\n@@\n-| FR-101 | **reaches a screen that opens only from a chooser.** A screen a menu click cannot reach, because it opens from a list's row action (Charts › Read on the chosen person's row), is reached through the choo

    shell: ps -axo etime=,comm= | grep 'chrome-headless' | head -2; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; cat .tfcore/.session/phase.json; rg 'FR-102' tests/.artifacts/maintain/dec26-approval-check/proposal.md | head -1; sed -n '45,58p' 

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp; python3 -B - <<'PY' | tee $F/guard-sample.log from pathlib import Path import tempfile,json,subprocess,os with tempfile.TemporaryDirectory(dir='tests/.artifacts/tmp') as tmp:  d=Path(tmp).resolve(); hook

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; rg -n '^(\s*)(cd |.*rsync|.*mkdir|.*mac_boot|.*mac_start)' scripts/tf-real-app-check.sh | head -20; cat tests/.artifacts/maintain/dec26-repairs-after-review/new/ut_26f.log | tail -18; sed 

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/real_app_cases.py\n@@\n-def row_case(k,d):\n+def planned(d):\n+    cases=[(\"AstroLyfe\",4,[\"REQ-FN-116\",\"REQ-FN-121\",\"REQ-RAG-022\",\"REQ-UI-177\"]),\n+           (\"Chatur\",3,[\"REQ-UI-079\"]),(\"TrStudio\",6,[\"REQ-FN-171\"])]\n+

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp; cp $F/new/rows_26b.log $F/initial-new/; for n in rows_26b res_26{a..p} tr_012 limit_12; do bash tests/faults/run.sh $n >$F/new/$n.log 2>&1; echo $? >$F/new/$n.rc; grep '^FAIL' $F/new/$n.log; done; tail -

    shell: rg -n 'defaults (delete|write)|TF_PROFILE_ROOTS|TF_INSTALLED_APPS|mac2|tf-real-app-check.sh.*--(affected|full)' tests/faults/*.sh | head -24; cat tests/.artifacts/maintain/dec26-repairs-after-review/new/limit_12.log | head -8; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_gu

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; env | cut -d= -f1 | grep -E 'HARNESS|OPENCODE|CLAUDE'; sed -n '185,225p' tests/faults/d07-cases.sh; rg 'TF_OUT|TF_TEST_' .tfcore/utils/tf-verify-tests.sh | tail -6; cat tests/.artifacts/ma

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; sed -n '185,213p' tests/faults/d07-cases.sh; rg 'TF_OUT|TF_TEST_' .tfcore/utils/tf-verify-tests.sh | tail -6; grep -E 'fixture:|^REQ' tests/.artifacts/maintain/dec26-repairs-after-review/n

**Astra, 14:03:** [Certain] Both two-second limits fired independently. Each run exited 124 and printed one stop message naming the right limit. A command that returned 124 on its own produced no timeout message. The retry completed and was graded. The three planned commands also ran against fixtures; the Mac fixture correctly refused to pass without exact typing evidence. All six live rows remain pending.

    shell: unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT; export TMPDIR=$PWD/tests/.artifacts/tmp; F=tests/.artifacts/maintain/dec26-repairs-after-review; for s in mirror portability install regression utc requirements; do case $s in install) npm run test:install;; utc) TZ=UTC bash tests/regression/r

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; grep -A3 '^FAIL' $F/after-{mirror,portability}.log | cut -c1-250; grep -A6 'FAIL tr_008b' $F/after-regression.log; grep '^FR-1.*FAIL' $F/after-requirements.log; grep -nE 'ch_016b|attribute/value|TF_OUT=.*map' tests/regression/run.sh | head -12;

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; grep -v '^ok ' $F/after-portability.log | head -12; grep -A1 'FAIL ch_016b' $F/after-regression.log; sed -n '6516,6556p' tests/regression/run.sh; grep -E 'FAIL|failed' $F/after-requirements.log | tail -14; sed -n '205,222p' tests/faults/d07-cas

    shell: rg -n 'res_30h\(|ok res_30h' tests/faults/n30* -B4 -A10 | tail -24; rg 'attribute|typed|value' tests/maccatalyst/fake-appium.mjs | tail -10; rg 'TF_.*RUN|TF_OUT' .tfcore/utils/tf-verify-tests.sh | tail -8; rg 'TF_PROJECT_DIR|TF_HARNESS' tests/regression/run.sh | tail -4; python3 -B -c 'import sys;sy

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-verify-tests.sh\n@@\n-TF_UNNUM=\"${UNNUM:-}\" TF_HERE=\"$HERE\" TF_LIST=\"$LIST\" TF_PWJSON=\"$PWJSON\" TF_UNITLOG=\"$UNITLOG\" TF_UNITLINE=\"$UNITLINE\" TF_TRX=\"${TRX:-}\" TF_OUT=\"$OUT\" python3 - <<'PY'\n+TF_UNNUM=\"${UNNUM:-}\" T

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; ps -axo etime=,%cpu=,comm= | grep 'chrome-headless' | head -7; bash tests/portability/run.sh >$F/port-retry.log 2>&1; head -3 $F/port-retry.log; rg -n 'TF_HARNESS|TF_.*MODE|TF_.*CODE' .tfcore/hooks/guard-status-html.sh | head -9; rg -n 'tf-veri

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/d26-screen-cases.sh\n@@\n-   const row=(id,key=id,more='')=>`<tr ${key?`data-key=\"${key}\"`:''}><td>${id}</td><td>${more} <button>Read</button></td></tr>`;\n+   const row=(id,key=id,more='')=>`<tr ${key?`data-key=\"${key}\"`:''}><td>`+id

    shell: ps -axo pid=,ppid=,%cpu=,etime=,comm= | grep -Ei 'chrome-headless|node$' | cut -c1-70 | head -18; F=tests/.artifacts/maintain/dec26-repairs-after-review; sed -n '87,105p' .tfcore/hooks/guard-status-html.sh; rg '(^[[:space:]]*[^#].*defaults (write|delete|read)|TF_PROFILE_ROOTS=)' tests/faults/*.sh | 

    shell: unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT; export TMPDIR=$PWD/tests/.artifacts/tmp; F=tests/.artifacts/maintain/dec26-repairs-after-review; for s in mirror portability; do bash tests/$s/run.sh >$F/retest-$s.log 2>&1; echo $s $?; grep -E 'FAIL|non-portable' $F/retest-$s.log; done; for n

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; sed -n '204,226p' tests/faults/d07-cases.sh | tail -8; rg -n 'tf-profile-watch|defaults' tests/faults/*sh | grep -v 'guard\|#\|d26\|d07' | head -6; rg 'TEST_RUN|TF_HARNESS|0 passed' tests/

    patch: {"patchText": "*** Begin Patch\n*** Add File: tests/.artifacts/maintain/dec26-repairs-after-review/standins/defaults\n+#!/usr/bin/env python3\n+\"\"\"Disposable preferences only; no domain operations.\"\"\"\n+from pathlib import Path\n+import plistlib,sys\n+base=Path(__file__).resolve().parents[3]\n

    shell: F=$PWD/tests/.artifacts/maintain/dec26-repairs-after-review; chmod +x $F/standins/defaults; export PATH=$F/standins:$PATH TMPDIR=$PWD/tests/.artifacts/tmp; unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT TF_HARNESS; command -v defaults; ps -axo comm= | grep -c chrome-headless; bash tests/fau

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; grep -E 'tf_test_start|tf-limit.sh|FAIL ch_063|FAIL ts_007' $F/faults-first.log | cut -c1-390 | head -12; ps -axo etime=,%cpu=,comm= | grep 'chrome-headless' | head -4; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guar

    shell: F=$PWD/tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp TF_PLAYWRIGHT_DIR=$HOME/.npm/_npx/e41f203b7505f1fb; for n in ch_26{a..h} dd_26{a..j} al_099 al_100 al_122 tb_010; do for side in old new; do if [ $side = old ]; then export TF_OLD_PROJECT=$F/before T

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; rg -n 'ts_007d' tests/faults/ts-cases.sh -B6; sed -n '20,33p' .tfcore/utils/tf-verify-tests.sh; sed -n '155,169p' .tfcore/utils/tf-verify-tests.sh; head -14 .tfcore/utils/tf-limit.sh; sed 

    shell: rg -n 'macos: keys|attribute/value|keys taken|SecureTextField' tests/maccatalyst/*.mjs | head -20; sed -n '1,23p' .tfcore/utils/tf-verify-tests.sh; rg -n 'tf_test_inputs|^tf_test_start' .tfcore/utils/tf-limit.sh; rg -n 'tf-verify-verdict.py|tf-limit.sh' tests/faults/{ts-cases.sh,n16-cases.sh} | head

    shell: rg -n 'macos: keys|attribute/value|keys taken' tests/faults -g '*mjs' -g '*py' | head -14; sed -n '68,80p' tests/maccatalyst/fake-appium.mjs; sed -n '36,45p' .tfcore/utils/tf-verify-tests.sh; rg 'tf-verify-tests.sh|tf_self_limit' tests/faults/d13b-cases.sh | head -3; rg 'tf-verify-verdict.py' .tfcor

    shell: rg -n 'value|keys|focus|typed|clear' tests/faults/fake-mac2.mjs | head -24; rg -n 'fr_.*|TF_HARNESS' .tfcore/utils/tf-em*sh | grep HARNESS | head -2; rg 'astrol|project a' -i tests/mirror/*py | head -2

    patch: {"patchText": "*** Begin Patch\n*** Update File: .tfcore/utils/tf-appium.mjs\n@@\n   await s.click(el);\n+  if (masked) {\n+    attempts++;\n+    try {\n+      await s.call('POST','/execute/sync',{script:'macos: keys',args:[{elementId:el,keys:[...t]}]});\n+    } catch { throw new Error('the masked f

    shell: F=$PWD/tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp PATH=$F/standins:$PATH; unset TF_HARNESS TF_PROJECT_DIR CLAUDE_PROJECT_DIR; for n in sv_026 sv_031 as_001 setup_first ch_050 ts_007e ch_063 ty_26g ty_26h; do bash tests/faults/run.sh $n >$F/retest-$n

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; grep 'Reply (TechieFlow team, 2026-12-25)' docs/{AstroLyfe,Chatur,TechieRag,Sevak,TrBlazeUI,TrStudio}-TechieFlow-Feedback.md | cut -d: -f2-; sed -n '1,4p;22,24p' tests/.artifacts/maintain/

    patch: {"patchText": "*** Begin Patch\n*** Update File: docs/AstroLyfe-TechieFlow-Feedback.md\n@@\n-- **Reply (TechieFlow team, 2026-12-25):** fixed upstream 2026-12-25, in `.tfcore/` from your next `update-framework.sh`; not yet re-checked on your app. With no project named, the boot now picks the web hos

    patch: {"patchText": "*** Begin Patch\n*** Update File: docs/TechieRag-TechieFlow-Feedback.md\n@@\n-- **Reply (TechieFlow team, 26 December 2026):** Open. The outer unit-test limit already reports STOPPED and exits 124. When the inner build times out, the unit wrapper drops its STOPPED line and exit code a

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; cat tests/.artifacts/maintain/2026-12-25-maintain-framework/fb13/REPORT.md | sed -n '7,21p'; ps -axo etime=,comm= | grep chrome-headless | head -2; python3 scripts/tf-upstream-feedback.py; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/ho

    shell: F=$PWD/tests/.artifacts/maintain/dec26-repairs-after-review; export PATH=$F/standins:$PATH TMPDIR=$PWD/tests/.artifacts/tmp TF_PLAYWRIGHT_DIR=$HOME/.npm/_npx/e41f203b7505f1fb; unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT TF_HARNESS; bash tests/faults/run.sh >$F/faults-browser.log 2>&1; ec

    shell: rg -n 'ch_031a|start-project' tests/faults/run.sh | head -6; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; date -u; sed -n '48,60p' .tfcore/utils/tf-verify-tests.sh; rg -n 'tf-verify-native|tf-verify-tests' tests/.artifacts/maintain/d

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; cat tests/.artifacts/maintain/dec26-repairs-after-review/new/ty_26g.log | head -4; grep 'FAIL ch_031a' tests/.artifacts/maintain/dec26-repairs-after-review/faults-browser.log; ls -l tests/

**Astra, 15:08:** [Certain] All 77 new cases passed individually, including all 18 headless browser cases. The full fault suite had 608 passes, two failures and no skips. One older test expects a fully visible wrap at a fixed width to fail. The other expects a newly observed folder to be called the app’s own. Both expectations conflict with the approved rules. I’ll keep those failures visible rather than weaken the repairs or edit tests outside the approved files.

    shell: python3 - <<'PY' from pathlib import Path import re,collections f=Path('tests/.artifacts/maintain/dec26-repairs-after-review'); for side in ('old','new'):  print(side)  for prefix in ['res','guard','ch','ty','dd','ci','rows','ut']:   r=[]   for file in sorted((f/side).glob(prefix+'_26?.log')):    s=

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/.artifacts/maintain/2026-12-25-maintain-framework/fb13/REPORT.md\n@@\n # The 13 project entries: fixed and answered (25–26 Dec 2026)\n+\n+Corrected 26 December after review. The original account overstated the old failures, what the fixtures pro

    shell: python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as g;print(g._suites("."))'; grep 'tf-.*\.sh' .tfcore/utils/tf-phase.sh | tail -13; rg -n 'new_folder|outside_writes|stop_gate' .tfcore/utils/tf-resources.py; sed -n '75,97p' .tfcore/utils/tf-verify-native.mjs | head 

    shell: sed -n '167,210p' .tfcore/utils/tf-resources.py; tail -17 .tfcore/utils/tf-verify-verdict.py; cat .tfcore/.session/phase.json; rg 'tf-test-guard.sh|tf-limit.sh' .tfcore/utils/tf-verify-tests.sh; rg -n 'tf-verify-native.mjs|\.type\(' .tfcore/utils/tf-appium.mjs | head -6; rg 'TF-015|TF-012 — A restor

    patch: {"patchText": "*** Begin Patch\n*** Update File: tests/faults/d26-cleanup-cases.sh\n@@\n if k=='a' and 'def profile(' in watch.read_text():\n- check('cleanup','--quiet');assert f.exists()\n+ # Use the real startup hook with a disposable ledger. The unchanged outside\n+ # profile would qualify for ex

    shell: F=$PWD/tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp PATH=$F/standins:$PATH; unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT; for n in res_26a tr_012; do bash tests/faults/run.sh $n >$F/test-$n.log 2>&1; head -14 $F/test-$n.log; done; python3 t

    shell: F=$PWD/tests/.artifacts/maintain/dec26-repairs-after-review; export TMPDIR=$PWD/tests/.artifacts/tmp PATH=$F/standins:$PATH; unset TF_PROJECT_DIR CLAUDE_PROJECT_DIR TF_METRICS_ROOT; mkdir $F/final; for n in res_26{a..p} guard_26{a..k} ty_26{a..h} ci_26{a..d} rows_26{a..j} ut_26{a..j} tr_012 tr_013 s

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; for a in before final; do for s in regression utc; do echo $a $s $(grep -c '^ok ' $F/$a-$s.log); grep '^# .*case(s) skipped' $F/$a-$s.log | cut -c1-35; done; done; grep ' FAIL ' $F/final-requirements.log | tail -4; grep '^FR-1' $F/final-require

    patch: {"patchText": "*** Begin Patch\n*** Update File: WorkFlow-Context.md\n@@\n-| Last updated | 2026-12-26, Mac mini. 13 project entries fixed; `*maintain-framework` added; suites green; stamp waits on Chatur. |\n+| Last updated | 2026-12-26, Mac mini. Repairs after review: 77/77 new cases passed; wider

    shell: grep -E 'Mirror parity|four wirings|Last updated|101 lines|13 entries fixed|When you change|v1.3.3|One checklist' WorkFlow-Context.md; wc -w WorkFlow-Context.md; head -15 docs/CHANGELOG.md | tail -5 | cut -c1-120; python3 -B -c 'import sys;sys.path.insert(0,".tfcore/hooks");import tf_guard_suite as 

    patch: {"patchText": "*** Begin Patch\n*** Update File: WorkFlow-Context.md\n@@\n-| Last updated | 2026-12-26, Mac mini. 13 project entries fixed; `*maintain-framework` added; suites green; stamp waits on Chatur. |\n+| Last updated | 2026-12-26, Mac mini. 77/77 new cases passed; wider checks failed. Claude

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; wc -w WorkFlow-Context.md; python3 .tfcore/utils/tf-maintain.py check $F; python3 scripts/tf-upstream-feedback.py; node scripts/workflow-page.mjs; bash .tfcore/utils/tf-doc-check.sh docs/TechieFlow-{Requirements,Misses}.md docs/{TechieRag,TrBla

    shell: grep '^FAIL' tests/.artifacts/maintain/dec26-repairs-after-review/doc-check.log | cut -c1-178; python3 -B - <<'PY' import sys,pathlib,importlib sys.path.insert(0,'scripts');m=importlib.import_module('tf-upstream-feedback') for x in m.unanswered('..','.'):  p=pathlib.Path(x['file']);e=next(e for e in

    shell: for a in TechieRag TrBlazeUI TrStudio AstroLyfe Sevak Chatur; do echo $a; grep -A4 '^## Summary' docs/$a-TechieFlow-Feedback.md; done; sed -n '52,62p' docs/TrBlazeUI-TechieFlow-Feedback.md; tail -6 docs/TechieRag-TechieFlow-Feedback.md; grep 'Summary' tests/.artifacts/maintain/dec26-repairs-after-re

    patch: {"patchText": "*** Begin Patch\n*** Update File: docs/TechieRag-TechieFlow-Feedback.md\n@@\n-- 0 blockers, 2 majors, 8 minors, 0 nice-to-haves; all 10 closed\n-- Last consolidated: 2026-11-08\n+16 entries: 2 open, 4 fixed upstream and not yet re-checked, 10 closed. Nothing is blocked.\n@@\n-### TF-0

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; bash .tfcore/utils/tf-doc-check.sh docs/TechieFlow-{Requirements,Misses}.md docs/{TechieRag,TrBlazeUI,TrStudio,AstroLyfe,Sevak,Chatur}-TechieFlow-Feedback.md docs/CHANGELOG.md WorkFlow-Context.md >$F/doc-final.log 2>&1; grep '^FAIL' $F/doc-fina

    shell: rg -n '^## ' docs/TechieRag-TechieFlow-Feedback.md; sed -n '1,14p' tests/.artifacts/maintain/dec26-repairs-after-review/old/guard_26k.log; cat tests/.artifacts/maintain/dec26-repairs-after-review/final/ut_26i.log; rg -n 'build_result|framework-reset' .tfcore/tasks/_metrics-emit-gate.md | head -3 | c

    shell: sed -n '306,$p' docs/TechieRag-TechieFlow-Feedback.md; sed -n '14,21p' docs/TechieRag-TechieFlow-Feedback.md; ls -a tests/.artifacts/maintain/dec26-repairs-after-review | head -55

    patch: {"patchText": "*** Begin Patch\n*** Update File: docs/TechieRag-TechieFlow-Feedback.md\n@@\n-Nothing is blocked. Every entry was re-checked here and closed; TF-007 was re-checked by reading the hook, the others by running the scripts.\n+The first ten entries were closed. The latest two reports remai

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; bash .tfcore/utils/tf-doc-check.sh docs/TechieFlow-{Requirements,Misses}.md docs/{TechieRag,TrBlazeUI,TrStudio,AstroLyfe,Sevak,Chatur}-TechieFlow-Feedback.md docs/CHANGELOG.md WorkFlow-Context.md >$F/document-result.log 2>&1; tail -1 $F/documen

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; python3 - <<'PY' from pathlib import Path import re,json f=Path('tests/.artifacts/maintain/dec26-repairs-after-review');p=(f/'proposal.md').read_text();files=re.findall(r'`([^`]+)`',p.split('## 6. Every')[1].split('## 7.')[0]);print(len(files),

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; python3 - <<'PY' >$F/case-output.log from pathlib import Path from collections import Counter import re,json f=Path('tests/.artifacts/maintain/dec26-repairs-after-review');c=Counter();b=Counter();allcases=[] for prefix,end,errors in [('res','p'

    patch: {"patchText": "*** Begin Patch\n*** Add File: tests/.artifacts/maintain/dec26-repairs-after-review/proof.md\n+# Repairs after review — 26 December 2026, Mac mini\n+\n+**Not release clearance.** All 77 new cases passed separately. The wider checks still fail. Claude reviews this work before any furth

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; python3 .tfcore/utils/tf-maintain.py check $F; python3 scripts/tf-upstream-feedback.py; bash .tfcore/utils/tf-owner-text.sh --final --stdin <<'TEXT' [Certain] All 77 new cases passed, including 18 browser cases. The wider checks still failed. N

    shell: F=tests/.artifacts/maintain/dec26-repairs-after-review; bash .tfcore/utils/tf-owner-text.sh --final --stdin <<'TEXT' [Certain] **The wider checks still fail. No release clearance.** All 77 new cases passed individually, including 18 browser cases. The maintenance check passed.  - Four regression che

    shell: python3 - <<'PY' import json,datetime,subprocess,pathlib f=pathlib.Path('tests/.artifacts/maintain/dec26-repairs-after-review');s=json.load(open(f/'state.json'));t=s['approved']['run'];assert t==json.load(open('.tfcore/.session/phase.json'))['started']=='2026-12-26T08:04:31Z';p=pathlib.Path('docs/me

**Astra, 15:29:** [Certain] **The wider checks still fail. No release clearance.** All 77 new cases passed individually, including 18 browser cases. The maintenance check passed.

- Four regression checks failed in each time zone. Three already failed before the repairs. Each run skipped 54 browser cases.
- The full fault suite passed 608 checks and failed two older tests whose expectations conflict with the approved repairs.
- Six document findings remain. The published comparison and all six live rows are pending.

All nine misses were logged. The run was recorded once.

**Evidence:** `tests/.artifacts/maintain/dec26-repairs-after-review/proof.md`

```text
Claude: Review the repairs and proof before any further job. Do not change files or run live checks.
```

