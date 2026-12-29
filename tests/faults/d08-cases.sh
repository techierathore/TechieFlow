# tests/faults/d08-cases.sh — sourced by tests/faults/run.sh; the cases of 7 Dec 2026, afternoon (owner: a real app is
# the checker's test; one cause must not become dozens of app defects). Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES.
# Each case fails on the framework of that morning and passes now; each carries a control that must read as before.

# --- one same cause, several screens unreachable: NOT-MEASURED, status kept, ONE framework feedback entry -------------
# Every unreachable screen became RENDER-FAIL on each of its rows, so one cause was written into the checklist as dozens
# of app defects. Now, when 3 or more screens of one run are unreachable for the same reason, their rows are not measured
# and keep their status, and --apply writes one entry naming the cause in the project's framework feedback file. The
# same holds for one same finding on 3 or more screens that were reached.
# Controls: a screen unreachable for a reason of its own is still RENDER-FAIL; a row whose test failed keeps FAIL; two
# screens are not "several".
_d08_fx() {   # <dir> <number of screens sharing the cause>
  local d="$1" v="$1/tests/.artifacts/verify"
  rm -rf "$d"; mkdir -p "$d/docs" "$v"
  printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-UI-301 | Plots opens | Verified | 100% | 2026-11-20 verify: PASS — test `REQ-UI-301 opens` | |' \
    '| REQ-UI-302 | Crates opens | Verified | 100% | checked by the owner | |' \
    '| REQ-UI-303 | Pickers opens | Implemented | 75% | | |' \
    '| REQ-UI-304 | Sheds opens | Verified | 100% | 2026-11-20 verify: PASS — test `REQ-UI-304 opens` | |' \
    '| REQ-UI-305 | Plots saves | Verified | 100% | 2026-11-20 verify: PASS — test `REQ-UI-305 saves` | |' > "$d/docs/Fx-Checklist.md"
  python3 - "$v" "$2" <<'PY'
import json, sys
v, n = sys.argv[1], int(sys.argv[2])
names = [("Plots", "/plots/{id}", "REQ-UI-301"), ("Crates", "/crates", "REQ-UI-302"), ("Pickers", "/pickers", "REQ-UI-303"), ("Sheds", "/sheds", "REQ-UI-304")]
rows = [{"id": r, "class": "UI", "title": r, "status_raw": "Implemented" if r.endswith("303") else "Verified", "pct": 100, "remarks": "",
         "screen": s, "route": rt, "mockup": "", "perf_budget": ""} for s, rt, r in names]
rows.append(dict(rows[0], id="REQ-UI-305"))
json.dump({"app": "Fx", "scope": "all", "checklist": "docs/Fx-Checklist.md", "rows": rows,
           "screens": [{"name": s, "route": rt} for s, rt, _ in names]}, open(f"{v}/list.json", "w"))
ok = lambda i: {"result": "PASS", "tests": [f"{i} opens"], "skipped": [], "passed": 1, "failed": 0}
reqs = {r: ok(r) for _, _, r in names}
reqs["REQ-UI-305"] = {"result": "FAIL", "tests": ["REQ-UI-305 saves"], "skipped": [], "passed": 0, "failed": 1, "reason": "expected Saved"}
json.dump({"reqs": reqs}, open(f"{v}/tests.json", "w"))
json.dump({"head": "web", "mode": "base", "url": "http://localhost:1", "rung": "dotnet", "reason": "", "reason_kind": ""}, open(f"{v}/boot.json", "w"))
un = lambda s, d: {"name": s, "render": "UNREACHABLE", "visual": "n/a", "widths": [{"width": 1280, "render": "UNREACHABLE", "findings": [{"check": "render", "class": "other", "detail": d}]}]}
scr = [un(s, f'UNREACHABLE: no menu click reaches {rt.replace("{id}", "4")} (the menu "Orchard" did not open)') for s, rt, _ in names[:n]]
scr += [un(s, f"could not open {rt}: the page answered HTTP 500") for s, rt, _ in names[n:3]]
scr.append(un("Sheds", "could not open /sheds: the page answered HTTP 500") if n < 4 else scr.pop())
json.dump({"screens": scr, "login": {"attempted": True, "ok": True}}, open(f"{v}/screens.json", "w"))
PY
}
cause_08() {
  local d="$SCRATCH/cause08" out fb
  _d08_fx "$d" 3; fb="$d/docs/Fx-TechieFlow-Feedback.md"
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-UI-301 | NOT-MEASURED | - | Verified | ' <<<"$out" && grep -q '^| REQ-UI-302 | NOT-MEASURED | - | Verified | ' <<<"$out" \
    && grep -q '^| REQ-UI-303 | NOT-MEASURED | - | Implemented | ' <<<"$out" \
    && grep -q '^| REQ-UI-302 | Crates opens | Verified | 100% | .*3 screens of this run could not be reached for one same cause' "$d/docs/Fx-Checklist.md" \
    && ok cause_08a "three screens unreachable for one same cause: their rows are NOT-MEASURED and keep Status and %, the Remark names the cause" \
    || bad cause_08a "$(grep '^| REQ-UI-30[123]' <<<"$out" | cut -c1-150 | tr '\n' ' ')"
  [ "$(grep -c '^### TF-' "$fb" 2>/dev/null)" = 1 ] && grep -q '^- \*\*Blocks:\*\* no' "$fb" && grep -q 'Rows not measured:\*\* REQ-UI-301, REQ-UI-302, REQ-UI-303$' "$fb" \
    && grep -q 'Shared cause: 3 row(s) on 3 screens not measured for one same cause; written once as TF-001' <<<"$out" \
    && ok cause_08b "--apply writes ONE framework feedback entry naming the cause, its screens and its rows (Blocks: no)" \
    || bad cause_08b "$(tail -1 <<<"$out" | cut -c1-260); entries: $(grep -c '^### TF-' "$fb" 2>/dev/null)"
  grep -q '^| REQ-UI-304 | RENDER-FAIL | render | ' <<<"$out" && grep -q '^| REQ-UI-305 | FAIL | acceptance | FAIL | ' <<<"$out" \
    && ok cause_08c "control: a screen unreachable for a reason of its own is still RENDER-FAIL, and a row whose test failed is still FAIL" \
    || bad cause_08c "$(grep '^| REQ-UI-30[45]' <<<"$out" | cut -c1-150 | tr '\n' ' ')"
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  [ "$(grep -c '^### TF-' "$fb" 2>/dev/null)" = 1 ] && grep -q 'the framework feedback file already holds it' <<<"$out" \
    && ok cause_08d "a second run with the same cause adds no second entry" || bad cause_08d "entries: $(grep -c '^### TF-' "$fb" 2>/dev/null); $(tail -1 <<<"$out" | cut -c1-200)"
  _d08_fx "$d" 2; out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-UI-301 | RENDER-FAIL | render | ' <<<"$out" && grep -q '^| REQ-UI-302 | RENDER-FAIL | render | ' <<<"$out" && [ ! -f "$d/docs/Fx-TechieFlow-Feedback.md" ] \
    && ok cause_08e "control: two screens are not several: graded RENDER-FAIL as before, no entry" \
    || bad cause_08e "$(grep '^| REQ-UI-30[12]' <<<"$out" | cut -c1-150 | tr '\n' ' ')"
  # owner, 7 Dec (evening): the same for one same finding on three or more REACHED screens
  _d08_fx "$d" 3; python3 - "$d/tests/.artifacts/verify/screens.json" <<'PY'
import json, sys
f = lambda s, d: {"name": s, "render": "OK", "visual": "OK", "widths": [{"width": 1280, "render": "OK", "screenshot": "", "findings": [{"check": "render", "class": "missing", "detail": d}]}]}
same = 'the menu "Help" has no "All orchards" item, which the mockup draws'
json.dump({"screens": [f("Plots", same), f("Crates", same), f("Pickers", same), f("Sheds", 'anchored control "btn-lock" is not on the page')],
           "login": {"attempted": True, "ok": True}}, open(sys.argv[1], "w"))
PY
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-UI-301 | NOT-MEASURED | - | Verified | ' <<<"$out" && grep -q '^| REQ-UI-303 | NOT-MEASURED | - | Implemented | ' <<<"$out" \
    && grep -q '^| REQ-UI-302 | Crates opens | Verified | 100% | .*3 screens of this run show one same finding (the menu "Help" has no "All orchards" item' "$d/docs/Fx-Checklist.md" \
    && grep -q '^### TF-001 — 3 screens of one verify run show one same finding$' "$fb" && grep -q '^- \*\*To judge:\*\* this project.s agent decides whose fault it is' "$fb" \
    && ok cause_08f "one same finding on three reached screens: the rows are NOT-MEASURED and keep their status, and one entry asks the app's agent to judge whose fault it is" \
    || bad cause_08f "$(grep '^| REQ-UI-30[123]' <<<"$out" | cut -c1-150 | tr '\n' ' ')"
  grep -q '^| REQ-UI-304 | RENDER-FAIL | render | ' <<<"$out" && grep -q '^| REQ-UI-305 | FAIL | acceptance | FAIL | ' <<<"$out" \
    && ok cause_08g "control: a finding only one screen shows is still RENDER-FAIL, and a row whose test failed is still FAIL" \
    || bad cause_08g "$(grep '^| REQ-UI-30[45]' <<<"$out" | cut -c1-150 | tr '\n' ' ')"
}
N30_CASES+=(cause_08)

# --- a real app is the checker's test: a row that passes on the app's framework and fails on the new one stops the release
# Nothing ran the verify, the screen check and the mockup check against a real app before a framework version went into
# one, so each checker fault was found by an app in the middle of its own work. scripts/tf-real-app-check.sh runs the
# whole verify twice on one copy of an app, with the framework the app has and with the new one; scripts/tf-real-app.py
# sorts the rows and update-framework.sh asks it before it writes.
# Controls: a row that fails on both is listed for the app and stops nothing; a result with no stop lets the update
# through; a preview is never refused.
real_app_08() {
  local d="$SCRATCH/realapp08" py="${TF_REAL_APP_PY:-$ROOT/scripts/tf-real-app.py}" up="${TF_REAL_APP_UPDATE:-$ROOT/update-framework.sh}" out rc
  rm -rf "$d"; mkdir -p "$d/app"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
row = lambda i, v, gate=None, was="Verified": {"id": i, "class": "UI", "verdict": v, "gate": gate, "prior_verdict": was, "status": "x", "remark": f"2026-12-07 verify: x — detail of {i}"}
old = [row("REQ-UI-401", "PASS"), row("REQ-UI-402", "PASS"), row("REQ-UI-403", "PASS"), row("REQ-UI-404", "MOCKUP-FAIL", "mockup-parity"),
       row("REQ-UI-405", "NOT-OBSERVABLE"), row("REQ-UI-406", "RENDER-FAIL", "render", "Implemented"), row("REQ-UI-407", "RENDER-FAIL", "render"), row("REQ-UI-408", "NOT-MEASURED")]
bad = [row("REQ-UI-401", "PASS"), row("REQ-UI-402", "MOCKUP-FAIL", "mockup-parity"), row("REQ-UI-403", "NOT-DRIVEN"), row("REQ-UI-404", "MOCKUP-FAIL", "mockup-parity"),
       row("REQ-UI-405", "NOT-OBSERVABLE"), row("REQ-UI-406", "RENDER-FAIL", "render", "Implemented"), row("REQ-UI-407", "PASS"), row("REQ-UI-408", "MOCKUP-FAIL", "mockup-parity")]
good = [dict(x) for x in old]; good[6] = row("REQ-UI-407", "PASS")
for n, rows in (("old", old), ("bad", bad), ("good", good)):
    json.dump({"app": "Fx", "phase": 1, "rows": rows}, open(f"{d}/{n}.json", "w"))
PY
  if [ ! -f "$py" ]; then bad real_app_08a "no $py: nothing compares a framework version with a real app's rows"; return; fi
  realapp_test_proof "$py"; realapp_parts "$d" "$d/old.json" -- "$d/bad.json"
  out="$(TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" compare Fx --old "$d/old.json" --new "$d/bad.json" --secs 61 --write "${TEST_PARTS[@]}" --set "$d/parts/set.json" "${TEST_PROOF[@]}" 2>&1)"; rc=$?
  [ $rc = 1 ] && grep -q 'Only this framework fails (stops the release): 2\. Fails on both .*: 3\. Only this framework passes: 1\.' <<<"$out" \
    && grep -q '^| REQ-UI-402 | web | 1 | PASS | MOCKUP-FAIL | ' <<<"$out" && grep -q '^| REQ-UI-403 | web | 1 | PASS | NOT-DRIVEN | ' <<<"$out" && grep -q '^STOP: ' <<<"$out" \
    && [ "$(sed -n '/^## For the app/,$p' <<<"$out" | grep -c '^| REQ-UI-40[456] ')" = 3 ] && ! sed -n '/^## Stops/,/^## For the app/p' <<<"$out" | grep -q 'REQ-UI-404' \
    && grep -q 'Not sorted, stops the release (the old run did not measure the row, this one fails it): 1\.' <<<"$out" && sed -n '/^## Not sorted/,$p' <<<"$out" | grep -q '^| REQ-UI-408 ' \
    && ok real_app_08a "a row that passes on the app's framework and fails on the new one stops the release (exit 1); a row that fails on both is listed for the app and stops nothing" \
    || bad real_app_08a "rc=$rc $(sed -n '3p' <<<"$out" | cut -c1-220)"
  out="$(cd "$d/app" && TF_REAL_APP_CHECK=on TF_REAL_APP_STAMP="$d/stamp.json" bash "$up" "$d/app" 2>&1)"; rc=$?
  [ $rc = 3 ] && grep -q 'Refusing to put this framework into app: .*found 2 row(s) that pass on the framework the app has and fail on this one: REQ-UI-402, REQ-UI-403' <<<"$out" && [ ! -d "$d/app/.tfcore" ] \
    && ok real_app_08b "update-framework.sh refuses a framework whose real-app check stopped, names the rows, and writes nothing" \
    || bad real_app_08b "rc=$rc $(head -1 <<<"$out" | cut -c1-220)"
  out="$(TF_REAL_APP_CHECK=on TF_REAL_APP_STAMP="$d/none.json" bash "$up" "$d/app" 2>&1)"; rc=$?
  [ $rc = 3 ] && grep -q 'no real-app check is on record' <<<"$out" \
    && python3 -c "import json,sys; s=json.load(open(sys.argv[1])); s['framework']='0000'; json.dump(s, open(sys.argv[1],'w'))" "$d/stamp.json" \
    && out="$(TF_REAL_APP_CHECK=on TF_REAL_APP_STAMP="$d/stamp.json" bash "$up" "$d/app" 2>&1)" ; rc=$?
  [ $rc = 3 ] && grep -q 'was of another framework version' <<<"$out" \
    && ok real_app_08c "it also refuses when no check is on record, and when the check on record was of another framework version" \
    || bad real_app_08c "rc=$rc $(head -1 <<<"$out" | cut -c1-220)"
  printf '%s' '{"login":{"driven":true},"screens":[{"name":"Home","render":"OK"}]}' > "$d/mac-p1.json"   # signed in through the form and reached Home (TF-063)
  realapp_parts "$d" "$d/old.json" -- "$d/good.json"
  TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" compare Fx --old "$d/old.json" --new "$d/good.json" --write --mac-login "$d/mac-p1.json" "${TEST_PARTS[@]}" --set "$d/parts/set.json" "${TEST_PROOF[@]}" > "$d/good.out" 2>&1; rc=$?
  out="$(TF_REAL_APP_CHECK=on TF_REAL_APP_STAMP="$d/stamp.json" bash "$up" "$d/app" 2>&1)"
  [ $rc = 0 ] && grep -q '^CLEAN: ' "$d/good.out" && grep -q 'Fails on both .*: 4\.' "$d/good.out" && grep -q 'real-app check clean: Fx' <<<"$out" && ! grep -q 'Refusing to put' <<<"$out" \
    && ok real_app_08d "control: rows that fail on both stop nothing: the update goes through and says which app it was checked on" \
    || bad real_app_08d "rc=$rc $(head -2 <<<"$out" | cut -c1-200 | tr '\n' ' ')"
  TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" compare "project P" --old "$d/old.json" --new "$d/bad.json" --write --private > /dev/null 2>&1
  python3 -c "import json,sys; a=json.load(open(sys.argv[1]))['apps']; sys.exit(0 if set(a)=={'Fx','project P'} and a['project P']['fails_on_both']==3 and 'detail' not in json.dumps(a) else 1)" "$d/stamp.json" \
    && ok real_app_08f "a second app is recorded beside the first; a private one by its label, with counts and row ids only" || bad real_app_08f "$(cut -c1-200 "$d/stamp.json" | head -3 | tr '\n' ' ')"
  out="$(TF_REAL_APP_CHECK=on TF_REAL_APP_STAMP="$d/none.json" bash "$up" "$d/app" --dry-run 2>&1)"
  ! grep -q 'Refusing to put' <<<"$out" && ok real_app_08e "control: a preview (--dry-run) is never refused" || bad real_app_08e "$(head -1 <<<"$out" | cut -c1-200)"
}
N30_CASES+=(real_app_08)

# --- the suites run side by side ---------------------------------------------------------------------------------------
# One after another the full run took about 67 minutes. tests/run-all.sh starts every suite at once, keeps the suites
# of one lane (tests/lanes.txt: they share a fixture) one after another, and reports each suite's line and the time
# on the clock. Here: three stand-in suites, two of them in one lane, write when they start and end. The two of the lane
# never overlap; the third overlaps the first; a failing suite still fails the run. Control: --one-by-one, no overlap.
_overlap() {   # <times file> <a> <b>: 0 when a and b ran at the same moment for a while
  python3 -c '
import sys
t = {}
for l in open(sys.argv[1]):
    n, k, v = l.split(); t[(n, k)] = float(v)
a, b = sys.argv[2:]
sys.exit(0 if max(t[(a, "start")], t[(b, "start")]) < min(t[(a, "end")], t[(b, "end")]) else 1)' "$1" "$2" "$3"
}
par_08() {
  local d="$SCRATCH/par08" run="${TF_RUN_ALL:-$ROOT/tests/run-all.sh}" out rc n
  rm -rf "$d"; mkdir -p "$d/tests/a" "$d/tests/b" "$d/tests/c" "$d/tests/z"
  if [ ! -f "$run" ]; then bad par_08a "no $run: the suites can only be run one after another"; return; fi
  cp "$run" "$d/tests/run-all.sh"
  for n in a b c; do printf '%s\n' '#!/bin/bash' "now() { python3 -c 'import time; print(time.time())'; }" "echo \"$n start \$(now)\" >> '$d/times'; sleep 2; echo \"$n end \$(now)\" >> '$d/times'; echo \"ok   $n\"" > "$d/tests/$n/run.sh"; done
  printf '%s\n' '#!/bin/bash' 'echo "FAIL z"; exit 1' > "$d/tests/z/run.sh"
  printf '%s\n' '# lanes' 'a c' > "$d/tests/lanes.txt"
  out="$(bash "$d/tests/run-all.sh" --only "a b c" 2>&1)"; rc=$?
  [ $rc = 0 ] && _overlap "$d/times" a b && ! _overlap "$d/times" a c && [ "$(grep -c ' exit=0 fail_lines=0 ' <<<"$out")" = 3 ] && grep -q 'all suites, side by side: .* on the clock' <<<"$out" \
    && ok par_08a "of three suites the two that share a lane never run at the same moment and the third runs beside them, each with its own line and log" \
    || bad par_08a "rc=$rc $(tr '\n' ' ' < "$d/times" | cut -c1-200) $(tail -1 <<<"$out" | cut -c1-160)"
  out="$(bash "$d/tests/run-all.sh" --only "a z" 2>&1)"; rc=$?
  [ $rc = 1 ] && grep -q '^z  *exit=1 fail_lines=1 ' <<<"$out" && grep -q '^a  *exit=0 ' <<<"$out" && grep -q '^   FAIL z' <<<"$out" && grep -q '^THE BUILD IS RED' <<<"$out" \
    && ok par_08b "a failing suite fails the whole run and is named with its failing line; the others still report" || bad par_08b "rc=$rc $(head -2 <<<"$out" | tr '\n' ' ' | cut -c1-160)"
  rm -f "$d/times"; out="$(bash "$d/tests/run-all.sh" --one-by-one --only "a b c" 2>&1)"; rc=$?
  [ $rc = 0 ] && ! _overlap "$d/times" a b && ! _overlap "$d/times" b c && ! _overlap "$d/times" a c && grep -q 'all suites, one by one' <<<"$out" \
    && ok par_08c "control: --one-by-one runs them in the old order, no two at the same moment" || bad par_08c "rc=$rc $(tr '\n' ' ' < "$d/times" | cut -c1-200)"
}
N30_CASES+=(par_08)
