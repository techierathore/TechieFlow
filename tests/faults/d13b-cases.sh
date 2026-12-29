# tests/faults/d13b-cases.sh — sourced by tests/faults/run.sh; the owner's run of 12 Dec 2026: one run at a time on the
# Mac screen (item 4) and a time limit on every long step (item 5). Uses run.sh's ok/bad/note/$SCRATCH/$UTILS/N30_CASES.
# Each case fails on the framework of 11 Dec (no tf-appium-lock.sh, no tf-limit.sh) and has a control.

# --- item 4: a second Mac start waits its turn, says who holds the screen and since when, gives up, ends nothing ---------
mac_turn_12() {
  local d="$SCRATCH/d13_turn" out rc holder t0 secs
  rm -rf "$d"; mkdir -p "$d/A/.tfcore" "$d/B/.tfcore"
  cp -r "$UTILS" "$d/A/.tfcore/"; cp -r "$UTILS" "$d/B/.tfcore/"
  [[ -f "$d/A/.tfcore/utils/tf-appium-lock.sh" ]] || { bad mac_turn_12a "no tf-appium-lock.sh: a second Mac start does not wait for the first"; return; }
  export TF_APPIUM_LOCK="$d/screen.lock"
  # first start: project A takes the screen; its run is a process that lives 40 s
  sleep 40 & holder=$!; disown "$holder" 2>/dev/null
  ( cd "$d/A" && bash .tfcore/utils/tf-appium-lock.sh take "verify A" "$holder" )
  # second start: project B, through the real boot, with a 4 s wait
  t0=$(date +%s)
  out="$(cd "$d/B" && TF_LIMIT_APPIUMWAIT=4 TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst 2>&1)"; rc=$?
  secs=$(( $(date +%s) - t0 ))
  grep -q "^wait  the Mac screen is held by $d/A (verify A) since 20" <<<"$out" && grep -q '^NONE head=maccatalyst kind=busy reason=the Mac screen was held by' <<<"$out" \
    && [[ $rc -eq 2 && $secs -ge 4 && $secs -lt 30 ]] && kill -0 "$holder" 2>/dev/null && grep -q "^$holder|$d/A|" "$d/screen.lock" \
    && ok mac_turn_12a "a second Mac start waits its turn, prints who holds the screen and since when, gives up with one plain line at its own limit, and leaves the first run and its hold as they were" \
    || bad mac_turn_12a "rc=$rc secs=$secs holder alive: $(kill -0 "$holder" 2>/dev/null && echo yes || echo no) // $(tr '\n' '/' <<<"$out" | cut -c1-400)"
  # control: the first run ends while the second waits; the second takes the screen within its wait
  ( sleep 3; kill "$holder" 2>/dev/null ) &
  out="$(cd "$d/B" && TF_LIMIT_APPIUMWAIT=30 bash .tfcore/utils/tf-appium-lock.sh take "verify B" $$ 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && grep -q "|$d/B|verify B|" "$d/screen.lock" \
    && ok mac_turn_12b "control: when the first run ends, the waiting one takes the screen; its stop gives back only its own hold" \
    || bad mac_turn_12b "rc=$rc // $out // $(cat "$d/screen.lock" 2>/dev/null)"
  ( cd "$d/A" && bash .tfcore/utils/tf-appium-lock.sh free ); [[ -f "$d/screen.lock" ]] || bad mac_turn_12b "project A's free removed project B's hold"
  ( cd "$d/B" && bash .tfcore/utils/tf-appium-lock.sh free ); [[ -f "$d/screen.lock" ]] && bad mac_turn_12b "project B's free left its hold"
  unset TF_APPIUM_LOCK
}
N30_CASES+=(mac_turn_12)

# --- item 5: a long step that reaches its limit says "stopped at its time limit"; the verdict says it too ----------------
limit_12() {
  local d="$SCRATCH/d13_limit" out rc t0 secs
  rm -rf "$d"; mkdir -p "$d/.tfcore" "$d/tests/.artifacts/verify"; cp -r "$UTILS" "$d/.tfcore/"
  [[ -f "$d/.tfcore/utils/tf-limit.sh" ]] || { bad limit_12a "no tf-limit.sh: a step with no end runs for ever"; return; }
  printf 'appPhase: 1\ntimeLimits:\n  screens: 0.05\n  verdict: 5\n' > "$d/.tfcore/core-config.yaml"
  printf 'setTimeout(() => {}, 60000)\n' > "$d/.tfcore/utils/tf-verify-native.mjs"   # a (Mac) screen check that never ends
  t0=$(date +%s)
  out="$(cd "$d" && bash .tfcore/utils/tf-verify-screens.sh --list x.json --appium http://localhost:1 2>&1)"; rc=$?
  secs=$(( $(date +%s) - t0 ))
  [[ $rc -eq 124 && $secs -lt 20 ]] && grep -q '^STOPPED screens at its time limit (3 s; timeLimits.screens in .tfcore/core-config.yaml)' <<<"$out" \
    && grep -q 'STOPPED screens' "$d/tests/.artifacts/verify/limits.txt" && ! pgrep -f "$d/.tfcore/utils/tf-verify-native.mjs" >/dev/null \
    && ok limit_12a "a screen check that never ends is stopped at the limit core-config.yaml gives it, says so in one line, and leaves nothing running" \
    || bad limit_12a "rc=$rc secs=$secs // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  # inside another limited step (the release check runs the faults suite as one): the screen check keeps its own limit
  t0=$(date +%s)
  out="$(cd "$d" && TF_LIMITED=faults bash .tfcore/utils/tf-verify-screens.sh --list x.json --appium http://localhost:1 2>&1)"; rc=$?
  secs=$(( $(date +%s) - t0 ))
  [[ $rc -eq 124 && $secs -lt 20 ]] && grep -q '^STOPPED screens at its time limit' <<<"$out" \
    && ok limit_12d "a screen check started inside another limited step (the faults suite under the release check) keeps its own limit" \
    || bad limit_12d "rc=$rc secs=$secs // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  # TF-093's step: the test-users check run by the verdict
  printf 'import time\ntime.sleep(60)\n' > "$d/.tfcore/utils/tf-test-users-check.py"
  out="$(cd "$d" && TF_LIMIT_TESTUSERS=2 python3 -c "
import importlib.util, sys
sys.path.insert(0, '.tfcore/utils')
s = importlib.util.spec_from_file_location('v', '.tfcore/utils/tf-verify-verdict.py'); m = importlib.util.module_from_spec(s); s.loader.exec_module(m)
by, j = m.test_users('Fx', 'tests/.artifacts/verify'); print('RESULT', by, (j or {}).get('stopped', '')[:40])" 2>&1)"
  grep -q '^STOPPED testUsers at its time limit' <<<"$out" && grep -q "^RESULT {} STOPPED testUsers" <<<"$out" && grep -q 'STOPPED testUsers' "$d/tests/.artifacts/verify/limits.txt" \
    && ok limit_12b "the test-users check (TF-093) is stopped at its own limit and reported as stopped, never as a hang or a silent empty result" \
    || bad limit_12b "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
  # control: a step inside its limit runs to its end and says nothing of a limit
  out="$(cd "$d" && TF_LIMIT_SCREENS=20 bash -c 'source .tfcore/utils/tf-limit.sh; tf_limited screens -- bash -c "sleep 1; echo finished"' 2>&1)"; rc=$?
  [[ $rc -eq 0 && "$out" == finished ]] && ok limit_12c "control: a step that ends inside its limit runs as before" || bad limit_12c "rc=$rc $out"
}
N30_CASES+=(limit_12)

# --- item 2: a fix to a checker is proved by the part it touched -----------------------------------------------------------
# The release check ran every phase on both heads (2.5 to 4 hours) whatever changed, and any listed screen left ungraded
# stopped it. Now it works out the set from the changed files, compares the two frameworks on that set only, and a screen
# outside the set stops nothing. Control: a screen inside the set that was not graded still stops it.
realapp_13() {
  local d="$SCRATCH/realapp13" py="$ROOT/scripts/tf-real-app.py" out rc
  rm -rf "$d"; mkdir -p "$d"
  printf '{"phases": ["1", "2", "3", "4"]}\n' > "$d/cfg.json"; realapp_proved "$d/proved.json"
  out="$(TF_REAL_APP_STAMP="$d/proved.json" python3 "$py" affected "$d/cfg.json" --changed .tfcore/utils/tf-native-reach.mjs --out "$d/set.json" 2>&1)"; rc=$?
  # 12 Dec evening: every Mac screen is graded inside the Mac app, so a Mac-only file is the Mac head, every phase
  [ $rc = 0 ] && grep -q '^The set this proof covers: Mac head phase(s) 1, 2, 3, 4' <<<"$out" \
    && python3 -c "import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if s['heads']=={'mac':['1','2','3','4']} and s['screens']['mac']==[] else 1)" "$d/set.json" \
    && ok realapp_13a "a one-line change in tf-native-reach.mjs: the set is the Mac head, every phase (each screen is graded inside the Mac app), and it is printed" \
    || bad realapp_13a "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  out="$(python3 "$py" affected "$d/cfg.json" --changed .tfcore/utils/tf-verify-verdict.py .tfcore/tasks/verify-phase.md --out "$d/set2.json" 2>&1)"
  python3 -c "import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if s['heads']=={'web':['1','2','3','4'],'mac':['1','2','3','4']} else 1)" "$d/set2.json" \
    && grep -q 'verify-phase.md: no verify reads it' <<<"$out" \
    && ok realapp_13b "control: a file both heads read is every phase on both heads; a task file is the faults suite's alone" || bad realapp_13b "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
lst = {"phase": 1, "after_sign_in": "/start", "screens": [{"name": "Sign in", "route": "/sign-in", "rows": ["REQ-UI-001"]},
       {"name": "Register", "route": "/register", "rows": ["REQ-UI-002"]}, {"name": "Start", "route": "/start", "rows": ["REQ-UI-003"]}]}
lst["rows"] = [{"id": f"REQ-UI-00{n}"} for n in (1, 2, 3)]
json.dump(lst, open(f"{d}/new-mac-p1-list.json", "w"))
json.dump({"login": {"driven": True, "reason": "signed in"}, "screens": [{"name": "Sign in", "render": "OK"}, {"name": "Register", "render": "UNREACHABLE"}, {"name": "Start", "render": "OK"}]}, open(f"{d}/screens.json", "w"))
json.dump({"screens": [{"name": "Sign in", "render": "OK"}, {"name": "Register", "render": "OK"}, {"name": "Start", "render": "UNREACHABLE"}]}, open(f"{d}/screens-bad.json", "w"))
row = lambda i, v: {"id": i, "verdict": v, "gate": None if v == "PASS" else "render", "prior_verdict": "Verified", "remark": "2026-12-12 verify: x — y"}
json.dump({"phase": 1, "rows": [row("REQ-UI-001", "PASS"), row("REQ-UI-002", "NOT-DRIVEN"), row("REQ-UI-003", "PASS")]}, open(f"{d}/old-mac-p1-verdicts.json", "w"))
json.dump({"phase": 1, "rows": [row("REQ-UI-001", "NOT-DRIVEN"), row("REQ-UI-002", "PASS"), row("REQ-UI-003", "PASS")]}, open(f"{d}/new-mac-p1-verdicts.json", "w"))
PY
  out="$(python3 "$py" coverage "$d/new-mac-p1-list.json" "$d/screens.json" --head mac --screens "@start" --out "$d/new-mac-p1-coverage.json" 2>&1)"
  local out2; out2="$(python3 "$py" coverage "$d/new-mac-p1-list.json" "$d/screens-bad.json" --head mac --screens "@start" --out "$d/bad-cov.json" 2>&1)"
  [ -z "$out" ] && [ "$out2" = "UNGRADED mac screen: Start (UNREACHABLE)" ] \
    && ok realapp_13c "a screen outside the set this proof covers (Register) stops nothing; one inside it (Start) that was not graded still does" \
    || bad realapp_13c "outside: '$out' // inside: '$out2'"
  # a set that names its Mac screens (12 Dec evening: an --affected Mac set is every screen; one that names screens still
  # compares those screens' rows only)
  python3 -c "import json,sys; s=json.load(open(sys.argv[1])); s['heads']={'mac':['1']}; s['screens']={'mac':['Start']}; json.dump(s,open(sys.argv[1],'w'))" "$d/set.json"
  realapp_test_proof "$py"; realapp_parts "$d" "$d/old-mac-p1-verdicts.json" --
  out="$(TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" compare Fx --old "$d/old-mac-p1-verdicts.json" --new "$d/new-mac-p1-verdicts.json" \
        --coverage "$d/new-mac-p1-coverage.json" "$d/parts/old-mac-p1-coverage.json" --old-lists "$d/parts/old-mac-p1-list.json" --mac-login "$d/screens.json" --lists "$d/new-mac-p1-list.json" --set "$d/set.json" "${TEST_PROOF[@]}" --write 2>&1)"; rc=$?
  [ $rc = 0 ] && grep -q 'Rows graded: 1\.' <<<"$out" && grep -q '"proof": "affected"' "$d/stamp.json" && grep -q '"base_files"' "$d/stamp.json" \
    && TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" stamp-ok >/dev/null \
    && ok realapp_13d "the two frameworks are compared on the set's rows only (Sign in's row, outside it, stops nothing); with the faults suite passing the stamp is given and the next base recorded" \
    || bad realapp_13d "rc=$rc $(head -4 <<<"$out" | tr '\n' '/' | cut -c1-300)"
  TF_REAL_APP_STAMP="$d/stamp2.json" python3 "$py" compare Fx --old "$d/old-mac-p1-verdicts.json" --new "$d/new-mac-p1-verdicts.json" \
     --coverage "$d/new-mac-p1-coverage.json" "$d/parts/old-mac-p1-coverage.json" --old-lists "$d/parts/old-mac-p1-list.json" \
     --mac-login "$d/screens.json" --lists "$d/new-mac-p1-list.json" --set "$d/set.json" "${TEST_PROOF[@]:0:5}" 1 "${TEST_PROOF[@]:6}" --write >/dev/null 2>&1; rc=$?
  out="$(TF_REAL_APP_STAMP="$d/stamp2.json" python3 "$py" stamp-ok 2>&1)"
  python3 -c "import json,sys; s=json.load(open(sys.argv[1])); s['apps']['Fx']['proof']='named'; s['apps']['Fx']['faults']='pass'; json.dump(s,open(sys.argv[2],'w'))" "$d/stamp2.json" "$d/stamp3.json"
  local out3; out3="$(TF_REAL_APP_STAMP="$d/stamp3.json" python3 "$py" stamp-ok 2>&1)"
  [ $rc = 1 ] && grep -q 'no passing faults suite beside it' <<<"$out" && grep -q 'ran a part named by hand' <<<"$out3" \
    && TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" last-full | grep -q '^Last full run (every phase, both heads): none on record' \
    && ok realapp_13e "no stamp without the faults suite passing, none from a part named by hand; the tool says when the last full run was" \
    || bad realapp_13e "rc=$rc // $out // $out3"
}
N30_CASES+=(realapp_13)

# --- item 3: the Mac head is checked by starting it, not by clicking through it ----------------------------------------
# Three release checks stopped on two Mac screens no click could reach (Chatur TF-063: Register, Start). Now the app is
# started, signed in, the screen on view graded against the web head's list of controls (the user's name and a label's
# data apart), and every other screen takes the web head's grade, never "unreachable" or "not measured" on the Mac.
# Control: a window that lacks one of the web head's controls fails the start check, and every row says so.
mac_start_12() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_start_12 — needs node\n'; return; }
  local d="$SCRATCH/d13_start" out
  rm -rf "$d"; mkdir -p "$d"
  [[ -f "$UTILS/tf-mac-start.mjs" ]] || { bad mac_start_12a "no tf-mac-start.mjs: the Mac head clicks through every screen"; return; }
  printf '{"after_sign_in": "/start", "screens": [{"name": "Sign in", "route": "/sign-in", "rows": ["REQ-UI-001"]}, {"name": "Register", "route": "/register", "rows": ["REQ-UI-002"]}, {"name": "Start", "route": "/start", "rows": ["REQ-UI-003"]}, {"name": "Workbench", "route": "/", "rows": ["REQ-UI-004"]}]}\n' > "$d/list.json"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
ctl = lambda *xs: [{"kind": "button", "label": x} for x in xs]
ok = lambda n, c: {"name": n, "render": "OK", "visual": "OK", "controls": c, "widths": [{"width": 1280, "render": "OK", "visual": "OK", "findings": []}]}
json.dump({"screens": [ok("Sign in", ctl("Sign in")), ok("Register", ctl("Create")), ok("Start", ctl("Open a folder")),
           ok("Workbench", ctl("CO Fx Owner", "Run", "Build", "Project: DefaultApp", "WbaFilesApp · Release"))]}, open(f"{d}/screens-web.json", "w"))
form = [{"type": "TextField", "label": "Email", "y": 200}, {"type": "SecureTextField", "label": "Password", "y": 240},
        {"type": "Button", "label": "Sign in", "y": 280, "login": {"user": "owner@fx.test", "pass": "pw12345", "to": "work"}}]
work = [{"type": "Button", "label": "CO Fx Owner", "y": 100}, {"type": "Button", "label": "Run", "y": 140}, {"type": "Button", "label": "Build", "y": 180}, {"type": "Button", "label": "Project: SeedApp", "y": 220}, {"type": "PopUpButton", "label": "Mac Catalyst · Debug", "y": 260}]
json.dump({"start": "login", "pages": {"login": form, "work": work}}, open(f"{d}/model.json", "w"))
work2 = [c for c in work if c["label"] != "Build"]
json.dump({"start": "login", "pages": {"login": form, "work": work2}}, open(f"{d}/model2.json", "w"))
PY
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json")"
  # an app that does not declare Verify:OpenScreen (no request file in the boot record): the afternoon's rule, its other
  # screens graded on the web head (12 Dec, late; d13c-cases.sh mac_open_12 has the app that declares and opens them)
  grep -q '^Register|OK|graded on the web head; Mac start check passed' <<<"$out" && ! grep -q 'not opened on the Mac' <<<"$out" \
    && ! grep -qE '\|(UNREACHABLE|NOT-MEASURED)\|' <<<"$out" && grep -q 'Mac start check: signed in as owner@fx.test' "$d/run.log" && grep -q 'project: "defaultapp" on the web, "seedapp" on the Mac' "$d/run.log" && grep -q '"wbafilesapp · release" on the web, "mac catalyst · debug" on the Mac' "$d/run.log" \
    && ok mac_start_12a "the Mac app is started and signed in, the screen on view (Workbench) matches the web head's controls apart from the user's name and its data (the open project, the picked run target); an app that cannot open a screen by its address has the rest graded on the web head" \
    || bad mac_start_12a "$(tr '\n' '/' <<<"$out" | cut -c1-400) // $(grep -m1 'start check' "$d/run.log")"
  cp "$d/model2.json" "$d/model.json"
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json")"
  grep -q "missing on the Mac \"build\"" "$d/run.log" && grep -q '^Register|ERROR|graded on the web head; Mac start check failed' <<<"$out" \
    && ok mac_start_12b "control: a window lacking one of the web head's controls is said in the start check's line, and no row passes on the web head's word" \
    || bad mac_start_12b "$(tr '\n' '/' <<<"$out" | cut -c1-400) // $(grep -m1 'start check' "$d/run.log")"
}
N30_CASES+=(mac_start_12)

# --- power cut, 12 Dec 2026: `stop` ended the pids a boot record named, though after a restart those numbers belong
# to other programs. A pid whose process started after the record is left alone. Control: one started before it ends.
boot_pid_12() {
  local d="$SCRATCH/d13_pid" p1 p2
  rm -rf "$d"; mkdir -p "$d/tests/.artifacts/verify"; ( cd "$d" && git init -q 2>/dev/null; true )
  sleep 300 & p1=$!
  sleep 2   # the process starts after the record's own time
  printf '{"head": "web", "mode": "base", "url": "http://localhost:59991", "pids": [%s], "started": "%s", "stopped": false}\n' "$p1" "$(python3 -c 'import datetime as d; print((d.datetime.now(d.timezone.utc) - d.timedelta(hours=1)).strftime("%Y-%m-%dT%H:%M:%SZ"))')" > "$d/tests/.artifacts/verify/boot-59991.json"
  ( cd "$d" && bash "$UTILS/tf-verify-boot.sh" stop --port 59991 >/dev/null 2>&1 )
  kill -0 "$p1" 2>/dev/null && ok boot_pid_12a "a pid a boot record names but which started after the record (a restart gave the number to another program) is not ended by stop" \
    || bad boot_pid_12a "stop ended a process that started after its boot record"
  kill "$p1" 2>/dev/null; wait "$p1" 2>/dev/null
  sleep 300 & p2=$!; sleep 1
  printf '{"head": "web", "mode": "base", "url": "http://localhost:59991", "pids": [%s], "started": "%s", "stopped": false}\n' "$p2" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$d/tests/.artifacts/verify/boot-59991.json"
  ( cd "$d" && bash "$UTILS/tf-verify-boot.sh" stop --port 59991 >/dev/null 2>&1 )
  sleep 1; kill -0 "$p2" 2>/dev/null && { bad boot_pid_12b "stop left running a process its own record started"; kill "$p2" 2>/dev/null; } \
    || ok boot_pid_12b "control: a process started before its record is ended by stop as before"
  wait "$p2" 2>/dev/null
}
N30_CASES+=(boot_pid_12)

# --- 12 Dec 2026: `tf-long.sh stop` ended the run's own process group only; a step under its time limit runs in a group
# of its own (tf_timeout), so the release check's screen check went on after its run was stopped. Control: a plain
# command is ended as before.
long_stop_12() {
  local d="$SCRATCH/d13_long" mk
  rm -rf "$d"; mkdir -p "$d"; mk="d13-long-$$-$RANDOM"
  # two limits deep, as the release check's step runs a screen check that limits itself
  printf '#!/bin/bash\nsource "%s/tf-portable.sh"; tf_timeout 300 bash inner.sh\n' "$UTILS" > "$d/limited.sh"
  printf '#!/bin/bash\nsource "%s/tf-portable.sh"; tf_timeout 300 bash -c "sleep 299; : %s-a"\n' "$UTILS" "$mk" > "$d/inner.sh"
  ( cd "$d" && bash "$UTILS/tf-long.sh" start la -- bash limited.sh >/dev/null 2>&1
    bash "$UTILS/tf-long.sh" start lb -- bash -c "sleep 298; : $mk-b" >/dev/null 2>&1 )
  for _ in 1 2 3 4 5 6 7 8 9 10; do pgrep -f "$mk-a" >/dev/null && pgrep -f "$mk-b" >/dev/null && break; sleep 0.5; done
  pgrep -f "$mk-a" >/dev/null && pgrep -f "$mk-b" >/dev/null || { bad long_stop_12a "the two runs did not start (tf-long start in $d)"; pkill -f "$mk-"; return; }
  ( cd "$d" && bash "$UTILS/tf-long.sh" stop la >/dev/null 2>&1; bash "$UTILS/tf-long.sh" stop lb >/dev/null 2>&1 )
  sleep 1
  if pgrep -f "$mk-a" >/dev/null; then bad long_stop_12a "a time-limited step outlived tf-long stop"; pkill -f "$mk-a"
  else ok long_stop_12a "tf-long stop ends a step that runs under its time limit in a process group of its own"; fi
  if pgrep -f "$mk-b" >/dev/null; then bad long_stop_12b "a plain command outlived tf-long stop"; pkill -f "$mk-b"
  else ok long_stop_12b "control: a plain command is ended by tf-long stop as before"; fi
}
N30_CASES+=(long_stop_12)

# --- item 2: the tool finds the changed files itself, against a folder holding the framework as it was (--base): a copy
# kept before a change. Control: the same folder with nothing changed gives no head.
realapp_13f() {
  local d="$SCRATCH/realapp13f" py="$ROOT/scripts/tf-real-app.py" out
  rm -rf "$d"; mkdir -p "$d/base"; cp -R "$ROOT/.tfcore" "$d/base/"
  printf '{"phases": ["1", "2", "3", "4"]}\n' > "$d/cfg.json"; realapp_proved "$d/proved.json"; local TF_REAL_APP_STAMP="$d/proved.json"; export TF_REAL_APP_STAMP
  out="$(python3 "$py" affected "$d/cfg.json" --base "$d/base" --out "$d/s0.json" 2>&1)"
  grep -q '0 file(s)' <<<"$out" && grep -q 'no head' <<<"$out" && ok realapp_13f_b "control: against a copy of the same framework nothing changed and no head is run" \
    || bad realapp_13f_b "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
  printf '\n// a one-line change\n' >> "$d/base/.tfcore/utils/tf-native-reach.mjs"
  out="$(python3 "$py" affected "$d/cfg.json" --base "$d/base" --out "$d/s1.json" 2>&1)"
  grep -q '1 file(s)' <<<"$out" && grep -q 'tf-native-reach.mjs' <<<"$out" && python3 -c "import json,sys; s=json.load(open(sys.argv[1])); sys.exit(0 if s['heads']=={'mac':['1','2','3','4']} else 1)" "$d/s1.json" \
    && ok realapp_13f_a "the tool finds the one changed file (tf-native-reach.mjs) against the framework as it was, and picks the Mac head, every phase" \
    || bad realapp_13f_a "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(realapp_13f)

# --- 12 Dec 2026: a stamp written for a new framework dropped the last full run when it was found only from older
# records (a full run before 12 Dec carried no "proof"), so the tool then said "none on record". Control: a stamp with
# no full run on record still says none.
realapp_13g() {
  local d="$SCRATCH/realapp13" py="$ROOT/scripts/tf-real-app.py" out
  [ -f "$d/new-mac-p1-verdicts.json" ] || realapp_13 >/dev/null   # its run, when this case runs alone
  [ -f "$d/new-mac-p1-verdicts.json" ] || { bad realapp_13g "realapp_13 did not leave its run behind"; return; }
  printf '{"framework": "0000", "date": "2026-12-05", "apps": {"Old": {"date": "2026-12-05", "rows": 3}}}\n' > "$d/stamp-g.json"
  realapp_test_proof "$py"
  TF_REAL_APP_STAMP="$d/stamp-g.json" python3 "$py" compare Fx --old "$d/old-mac-p1-verdicts.json" --new "$d/new-mac-p1-verdicts.json" \
      --coverage "$d/new-mac-p1-coverage.json" --mac-login "$d/screens.json" --lists "$d/new-mac-p1-list.json" --set "$d/set.json" "${TEST_PROOF[@]}" --write >/dev/null 2>&1
  out="$(TF_REAL_APP_STAMP="$d/stamp-g.json" python3 "$py" last-full 2>&1)"
  grep -q '2026-12-05 on Old' <<<"$out" && ok realapp_13g_a "a full run found from older records outlives the stamp of a new framework" || bad realapp_13g_a "$out"
  out="$(TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" last-full 2>&1)"
  grep -q 'none on record' <<<"$out" && ok realapp_13g_b "control: with no full run on record the tool still says none" || bad realapp_13g_b "$out"
}
N30_CASES+=(realapp_13g)

# --- 12 Dec 2026 (owner, Sat): a label's data is set aside only when the same control stands on both heads. A control
# missing on one head still fails the start check, a data-shaped one ("A · B") included; and every pair set aside is
# printed in the release check's report under its own heading.
mac_start_12c() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_start_12c — needs node\n'; return; }
  local d="$SCRATCH/d13_start_c" out
  rm -rf "$d"; mkdir -p "$d"
  printf '{"after_sign_in": "/", "screens": [{"name": "Workbench", "route": "/", "rows": ["REQ-UI-004"]}, {"name": "Register", "route": "/register", "rows": ["REQ-UI-002"]}]}\n' > "$d/list.json"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
ctl = lambda *xs: [{"kind": "button", "label": x} for x in xs]
ok = lambda n, c: {"name": n, "render": "OK", "visual": "OK", "controls": c, "widths": [{"width": 1280, "render": "OK", "visual": "OK", "findings": []}]}
json.dump({"screens": [ok("Workbench", ctl("Run", "Build", "Find", "WbaFilesApp · Release")), ok("Register", ctl("Create"))]}, open(f"{d}/screens-web.json", "w"))
form = [{"type": "TextField", "label": "Email", "y": 200}, {"type": "SecureTextField", "label": "Password", "y": 240},
        {"type": "Button", "label": "Sign in", "y": 280, "login": {"user": "owner@fx.test", "pass": "pw12345", "to": "work"}}]
work = [{"type": "Button", "label": "Run", "y": 100}, {"type": "Button", "label": "Build", "y": 140}, {"type": "Button", "label": "Find", "y": 180}]
json.dump({"start": "login", "pages": {"login": form, "work": work}}, open(f"{d}/model.json", "w"))
PY
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json")"
  grep -q 'missing on the Mac "wbafilesapp · release"' "$d/run.log" && grep -q '^Register|ERROR|graded on the web head; Mac start check failed' <<<"$out" \
    && ok mac_start_12c "a data-shaped control (a picker) missing on the Mac fails the start check: data is set aside only when the same control stands on both heads" \
    || bad mac_start_12c "$(tr '\n' '/' <<<"$out" | cut -c1-300) // $(grep -m1 'start check' "$d/run.log")"
}
N30_CASES+=(mac_start_12c)

realapp_13h() {
  local d="$SCRATCH/realapp13" py="$ROOT/scripts/tf-real-app.py" out
  [ -f "$d/new-mac-p1-verdicts.json" ] || realapp_13 >/dev/null
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]; s = json.load(open(f"{d}/screens.json"))
s["start_check"] = {"screen": "Workbench", "passed": True, "controls": {"data": ['"wbafilesapp · release" on the web, "alphaapp · debug" on the Mac']}}
json.dump(s, open(f"{d}/new-mac-p1-screens.json", "w"))
PY
  out="$(TF_REAL_APP_STAMP="$d/stamp-h.json" python3 "$py" compare Fx --old "$d/old-mac-p1-verdicts.json" --new "$d/new-mac-p1-verdicts.json" \
     --coverage "$d/new-mac-p1-coverage.json" --mac-login "$d/new-mac-p1-screens.json" --lists "$d/new-mac-p1-list.json" --set "$d/set.json" --faults pass 2>&1)"
  grep -q '^## Set aside by the Mac start check' <<<"$out" && grep -q '| 1 | Workbench | "wbafilesapp · release" on the web, "alphaapp · debug" on the Mac |' <<<"$out" \
    && ok realapp_13h_a "every pair the Mac start check set aside is printed in the report under its own heading" || bad realapp_13h_a "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
  out="$(TF_REAL_APP_STAMP="$d/stamp-h.json" python3 "$py" compare Fx --old "$d/old-mac-p1-verdicts.json" --new "$d/new-mac-p1-verdicts.json" \
     --coverage "$d/new-mac-p1-coverage.json" --mac-login "$d/screens.json" --lists "$d/new-mac-p1-list.json" --set "$d/set.json" --faults pass 2>&1)"
  grep -q 'Set aside by the Mac start check' <<<"$out" && bad realapp_13h_b "the heading shows with nothing set aside" \
    || ok realapp_13h_b "control: with nothing set aside the report has no such heading"
}
N30_CASES+=(realapp_13h)
