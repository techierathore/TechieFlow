# tests/faults/d29-cases.sh — sourced by tests/faults/run.sh; the cases of 29 Dec 2026. Uses run.sh's ok/bad/$SCRATCH/$ROOT.
# TF_OLD_TREE=<folder> runs them against the framework as it was, for the proof that each one failed before its fix.

# --- a script that did nothing when its folder was a link or had a space in its name ---------------------------------
# tf-verify-native.mjs compared its own address with the path it was started by, as text. Through a linked folder, or one
# with a space in its name, the two differ, so the Mac screen check printed nothing and exited 0 (26 to 28 Dec 2026).
link_29() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: link_29 — needs node\n'; return; }
  local d="$SCRATCH/link29" u="${TF_OLD_TREE:+$TF_OLD_TREE/.tfcore/utils}" n out rc said=""; u="${u:-$UTILS}"
  rm -rf "$d"; mkdir -p "$d/with a space"
  ln -s "$u" "$d/linked"; cp "$u"/*.mjs "$d/with a space/"
  for n in "$u" "$d/linked" "$d/with a space"; do
    out="$(cd "$d" && node "$n/tf-verify-native.mjs" 2>&1)"; rc=$?
    [[ $rc -eq 3 && "$out" == *"--appium and app required"* ]] || said="$said ${n##*/}: exit $rc '${out:0:60}';"
  done
  [[ -z "$said" ]] && ok link_29a "the Mac screen check runs when its folder is a link and when it has a space in its name: started with nothing to do, it says what is missing and exits 3" \
    || bad link_29a "it did nothing and said nothing:$said"
  out="$(cd "$d" && M="$d/linked/tf-verify-native.mjs" node --input-type=module -e 'await import(process.env.M); console.log("imported")' 2>&1 | tail -1)"
  [[ "$out" == imported ]] && ok link_29b "control: a module that is only imported does not start itself" || bad link_29b "${out:0:200}"
}

# --- a step that ran out of time was reported as "no result" ----------------------------------------------------------
# On a Mac, ending a group whose last member has died and is not collected yet answers "not permitted". tf-limit.sh
# caught only "no such process", so on a busy machine its timer broke off with exit 1 and the unit step said "no result"
# where it had to say STOPPED (28 Dec 2026, ut_26a in UTC, once in four runs). Here that shape is made on purpose: the
# step leaves a dead child in its group whose parent, in a group of its own, does not collect it.
limit_29() {
  local d="$SCRATCH/limit29" u="${TF_OLD_TREE:+$TF_OLD_TREE/.tfcore/utils}" out rc
  rm -rf "$d"; mkdir -p "$d"
  cat > "$d/step.py" <<'PY'
import os, signal, time
group = os.getpgrp()
if os.fork() == 0:                  # the parent that never collects: it has a group of its own
    os.setpgid(0, 0)
    child = os.fork()
    if child == 0:
        os.setpgid(0, group)
        time.sleep(30)
        os._exit(0)
    time.sleep(8)
    os._exit(0)
time.sleep(30)
PY
  out="$(cd "$d" && source "${u:-$UTILS}/tf-limit.sh" && TF_LIMIT_BUILD=1 tf_limited build -- python3 "$d/step.py" 2>&1)"; rc=$?
  [[ $rc -eq 124 && "$out" == *"STOPPED build at its time limit"* && "$out" != *Traceback* ]] \
    && ok limit_29 "a step that reaches its time limit exits 124 and says STOPPED, also when a member of its group is dead and not collected" \
    || bad limit_29 "exit $rc: $(tail -1 <<<"$out" | cut -c1-200)"
}

# --- a mistyped case name passed ------------------------------------------------------------------------------------------
# Both long suites printed "all cases hold" and exited 0 for a name that is no case, so a repair could be "proved" by a
# test that never ran. A line inside a case (ch_016b) is no case name either.
name_29() {
  local r="${TF_OLD_TREE:-$ROOT}" out rc s n said=""
  for s in "faults no_such_case" "regression no_such_case" "regression ch_016b"; do
    n="${s#* }"; out="$(env -u TF_CASE_QUEUE -u TF_CASE_DIR "$BASH" "$r/tests/${s%% *}/run.sh" "$n" 2>&1)"; rc=$?
    [[ $rc -eq 2 && "$out" == *"no case is named $n"* && "$out" != *"cases hold"* ]] || said="$said $s: exit $rc $(tail -1 <<<"$out");"
  done
  [[ -z "$said" ]] && ok name_29 "a name that is no case is refused with exit 2 by both long suites, never reported as holding" || bad name_29 "$said"
}

# --- the cases side by side ---------------------------------------------------------------------------------------------
# tests/cases.sh runs a suite's cases in several copies at once. A small suite of five cases: each runs exactly once, the
# two that belong together stay in one copy and in order, the output keeps the list's order, and one failure fails it.
# A case that ends the copy it runs in did not run once, and is said, with one copy as with three; so are a case that
# says nothing and a name with no function behind it. Two names given as one are no name.
cases_29() {
  local d="$SCRATCH/cases29" out rc
  rm -rf "$d"; mkdir -p "$d/tests/fx"; cp "$ROOT/tests/cases.sh" "$d/tests/"
  cat > "$d/tests/fx/run.sh" <<'SH'
#!/bin/bash
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"; SCRATCH="$ROOT/s.$$"; mkdir -p "$SCRATCH"; fail=0; only="${1:-}"
ok() { echo "ok   $1 — $$"; }; bad() { echo "FAIL $1 — $2"; fail=1; }
one() { t=clobbered; sleep 1; ok one; }; two() { echo x > "$SCRATCH/left"; ok two; }; three() { ok three; }
four() { [ -f "$SCRATCH/left" ] && ok four || bad four "what two left is not there"; }
five() { case "${FX:-}" in fail) bad five "asked to" ;; stop) exit 0 ;; skip) echo "skipped: five — needs luck" ;; *) ok five ;; esac; }
CASE_TOGETHER="two four"; source "$ROOT/tests/cases.sh"; run_cases fx one two three four five
exit $fail
SH
  _fx() { env -u TF_CASE_QUEUE -u TF_CASE_DIR TF_CASE_JOBS=3 "$@" /bin/bash "$d/tests/fx/run.sh" 2>&1; }
  out="$(_fx)"; rc=$?
  [[ $rc -eq 0 && "$(grep '^ok' <<<"$out" | awk '{print $2}' | tr '\n' ' ')" == "one two three four five " \
     && "$(grep '^ok   two' <<<"$out" | awk '{print $4}')" == "$(grep '^ok   four' <<<"$out" | awk '{print $4}')" \
     && "$(grep '^ok   one' <<<"$out" | awk '{print $4}')" != "$(grep '^ok   two' <<<"$out" | awk '{print $4}')" ]] \
    && ok cases_29a "five cases in three copies: each once, printed in the list's order, and the two that belong together in one copy" || bad cases_29a "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  out="$(_fx FX=fail)"; rc=$?
  [[ $rc -eq 1 && "$out" == *"FAIL five — asked to"* ]] && ok cases_29b "a case that fails in one copy fails the suite" || bad cases_29b "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  out="$(_fx FX=stop)"; rc=$?
  [[ $rc -eq 1 && "$out" == *"FAIL five — the case ran 0 time(s), not once"* ]] && ok cases_29c "a case that never finished is a failure that names it, not a gap" || bad cases_29c "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  out="$(_fx FX=stop TF_CASE_JOBS=1)"; rc=$?
  [[ $rc -eq 1 && "$out" == *"FAIL five — the case ran 0 time(s), not once"* ]] && ok cases_29e "the same with one copy: the cases after a stop are never lost in silence" || bad cases_29e "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  sed 's/^CASE_TOGETHER.*/mute() { :; }; source "$ROOT\/tests\/cases.sh"; run_cases fx one mute nobody/' "$d/tests/fx/run.sh" > "$d/tests/fx/odd.sh"
  out="$(env -u TF_CASE_QUEUE -u TF_CASE_DIR /bin/bash "$d/tests/fx/odd.sh" 2>&1)"; rc=$?
  [[ $rc -eq 1 && "$out" == *"FAIL mute — the case ended without saying"* && "$out" == *"FAIL nobody — the list names it and no function"* ]] \
    && ok cases_29f "a case that says nothing, and a listed name with no function behind it, each fail the suite" || bad cases_29f "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  out="$(env -u TF_CASE_QUEUE -u TF_CASE_DIR /bin/bash "$d/tests/fx/run.sh" "one two" 2>&1)"; rc=$?
  [[ $rc -eq 2 && "$out" == *"no case is named one two"* ]] && ok cases_29g "two names given as one are refused" || bad cases_29g "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  # Ubuntu 26.04's mkdir says yes to both of two that race; slowed down here, so that both always do
  mkdir -p "$d/bin"; printf '#!/bin/sh\ncase "$1" in -*) exec /bin/mkdir "$@" ;; esac\n[ -d "$1" ] && exit 1\nsleep 0.3; /bin/mkdir "$1" 2>/dev/null; [ -d "$1" ]\n' > "$d/bin/mkdir"; chmod +x "$d/bin/mkdir"
  out="$(_fx PATH="$d/bin:$PATH")"; rc=$?
  [[ $rc -eq 0 && "$(grep '^ok' <<<"$out" | awk '{print $2}' | tr '\n' ' ')" == "one two three four five " ]] \
    && ok cases_29h "each case still runs once where mkdir tells both of two racing processes that they made the folder" || bad cases_29h "rc=$rc $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  mkdir -p "$d/kept"; out="$(_fx FX=skip TF_CASE_DIR="$d/kept")"; rc=$?
  [[ $rc -eq 0 && "$out" == *"# 1 case(s) skipped, counted as skipped and not as passed: five (luck)"* && "$(ls "$d/kept" | tr '\n' ' ')" == "five.out four.out one.out three.out two.out " ]] \
    && ok cases_29d "a skipped case is counted as skipped, and every case's own output is kept for the requirements" || bad cases_29d "rc=$rc $(ls "$d/kept" | tr '\n' ' ') $(tail -2 <<<"$out" | tr '\n' '/')"
}

# --- results that may be used once --------------------------------------------------------------------------------------
# The requirements are graded from what the other suites of the same run left. A result of another run, zone or tree, and
# one that is missing, is never a pass; a skipped case is not graded.
kept_29() {
  local d="$SCRATCH/kept29" k run r="$ROOT/tests/results.py" got
  rm -rf "$d"; mkdir -p "$d/tests" "$d/.tfcore/utils"; cp "$r" "$d/tests/"; echo a > "$d/.tfcore/utils/x.sh"; k="$d/tests/.artifacts/k"
  run="$(TZ=UTC python3 "$d/tests/results.py" start "$k")"; mkdir -p "$k/cases/s"
  echo 's                  exit=1 fail_lines=1 skipped=0 secs=1' > "$k/s.line"; echo 'FAIL s_1 — broken' > "$k/s.log"; echo 't  exit=0 fail_lines=0' > "$k/t.line"
  echo 'ok   s_2a — fine' > "$k/cases/s/s_2.out"; echo 'skipped: s_3 — needs playwright' > "$k/cases/s/s_3.out"
  _k() { TZ="${Z:-UTC}" python3 "$d/tests/results.py" "$@" > "$d/said" 2>&1; echo -n "$? "; }
  got="$(_k match "$k" "$run"; _k match "$k" 1-1; Z=Asia/Kolkata _k match "$k" "$run"; _k suite "$k" t; _k suite "$k" s; _k suite "$k" nothing; _k case "$k" s s_2; _k case "$k" s s_3; _k case "$k" s s_4)"
  [[ "$got" == "0 1 1 0 1 2 0 3 2 " ]] && ok kept_29a "results of this run are used; those of another run or zone are refused; a failure, a missing result and a skipped case are told apart, none a pass" || bad kept_29a "got $got (want 0 1 1 0 1 2 0 3 2)"
  echo b > "$d/.tfcore/utils/x.sh"; got="$(_k match "$k" "$run"; _k unchanged "$k")"
  [[ "$got" == "1 1 " ]] && grep -q '.tfcore/utils/x.sh' "$d/said" && ok kept_29b "once a file changes the results are refused and the run fails, naming the file" || bad kept_29b "got $got $(cat "$d/said")"
}

# --- the app check compared two runs that could show nothing ----------------------------------------------
# On 25 Dec 2026 one missing package made every row of TrStudio read BUILD-FAIL with both frameworks: 186 rows, none passing on
# either side, and none reported worse. Rows were also matched without their phase, a row the new run
# left out was dropped in silence, and so was a failing one the old run had never graded.
pairs_29() {
  local d="$SCRATCH/pairs29" py="${TF_OLD_TREE:-$ROOT}/scripts/tf-real-app.py" out rc
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
def put(name, phase, **rows):
    json.dump({"phase": phase, "rows": [{"id": k, "verdict": v, "gate": None if v == "PASS" else "build", "prior_verdict": "Verified", "remark": "2026-12-25 verify: x — a package is missing"} for k, v in rows.items()]}, open(f"{d}/{name}.json", "w"))
put("old-p1", 1, R="PASS", S="PASS"); put("old-p2", 2, R="FAIL", S="PASS")
put("new-p1", 1, R="FAIL", S="PASS"); put("new-p2", 2, R="PASS", S="PASS")
put("less-p1", 1, S="PASS"); put("more-p1", 1, R="PASS", S="PASS", T="FAIL"); put("fresh-p1", 1, R="PASS", S="PASS", T="PASS")
put("half-p1", 1, S="PASS")
put("bf-old", 1, R="BUILD-FAIL", S="BUILD-FAIL"); put("bf-new", 1, R="BUILD-FAIL", S="BUILD-FAIL")
json.dump({"mode": "affected", "heads": {"web": ["1", "2"]}}, open(f"{d}/two.json", "w"))
json.dump({"mode": "affected", "heads": {"web": ["1"]}}, open(f"{d}/one.json", "w"))
json.dump({"mode": "affected", "heads": {}}, open(f"{d}/none.json", "w"))
PY
  realapp_test_proof "$py"
  _p29() {   # <stamp> <set> <old,old> <new,new> [more]: each run listed what it graded, unless LISTED names other files
    local st="$1" set="$2" o n; IFS=, read -ra o <<<"$3"; IFS=, read -ra n <<<"$4"; shift 4
    realapp_parts "$d" ${LISTED_OLD:-${o[@]+"${o[@]}"}} -- ${LISTED_NEW:-${n[@]+"${n[@]}"}}
    out="$(cd "$d" && TF_REAL_APP_STAMP="$d/$st" python3 "$py" compare Fx --old ${o[@]+"${o[@]}"} --new ${n[@]+"${n[@]}"} "${TEST_PARTS[@]}" --set "$set" "$@" "${TEST_PROOF[@]}" --write 2>&1)"; rc=$?
  }
  _p29 s1 two.json old-p1.json,old-p2.json new-p1.json,new-p2.json
  [[ $rc -eq 1 && "$out" == *"| R | web | 1 | PASS | FAIL |"* ]] && ok pairs_29a "a row is compared with the same row of its own phase: phase 1 got worse, and phase 2 getting better does not hide it" \
    || bad pairs_29a "exit $rc: $(tail -1 <<<"$out" | cut -c1-200)"
  LISTED_NEW=old-p1.json _p29 s2 one.json old-p1.json less-p1.json; local a="$rc $(grep -c '^| R | web | 1 | PASS | no result |' <<<"$out")"
  _p29 s3 one.json old-p1.json more-p1.json; a="$a / $rc $(grep -c '^| T | web | 1 | no result | FAIL |' <<<"$out")"
  _p29 s4 one.json old-p1.json new-p1.json,new-p1.json; a="$a / $rc $(grep -c 'graded twice in one phase' <<<"$out")"
  [[ "$a" == "1 1 / 1 1 / 1 2" ]] && ok pairs_29b "a row that lost its result, a failing one never graded before and one graded twice each stop the release" || bad pairs_29b "got $a (want 1 1 / 1 1 / 1 2)"
  _p29 s5 one.json bf-old.json bf-new.json; a="$rc $(grep -c '^| web | 1 | with the framework the app has no row passes (2 BUILD-FAIL)' <<<"$out")"
  _p29 s6 two.json old-p1.json fresh-p1.json; a="$a / $rc $(grep -c '^| web | 2 | the run of this framework left no verdict' <<<"$out")"
  [[ "$a" == "1 1 / 1 1" ]] && ok pairs_29c "a phase in which no row passes with the app's own framework, and one that left no verdict, have nothing to compare and stop the release" || bad pairs_29c "got $a (want 1 1 / 1 1)"
  _p29 s7 one.json old-p1.json fresh-p1.json; a="$rc"; _p29 s8 none.json "" ""; a="$a $rc"
  out="$(TF_REAL_APP_STAMP="$d/s8" python3 "$py" stamp-ok 2>&1)"; a="$a $?"
  out="$(TF_REAL_APP_STAMP="$d/s7" python3 "$py" stamp-ok 2>&1)"; a="$a $?"
  python3 -c "import json,sys; s=json.load(open(sys.argv[1])); r=s['apps']['Fx']; r['passed_old']=0; [r.pop(k,None) for k in ('one_side','nothing_to_compare')]; json.dump(s,open(sys.argv[2],'w'))" "$d/s7" "$d/s9"
  out="$(TF_REAL_APP_STAMP="$d/s9" python3 "$py" stamp-ok 2>&1)"; a="$a $?"
  [[ "$a" == "0 0 0 0 1" && "$out" == *"could not have shown a difference"* ]] && ok pairs_29d "control: a new row that passes stops nothing, a change no verify reads is proved by the faults suite alone, and a record in which no row passed (25 Dec 2026) is no approval" \
    || bad pairs_29d "got $a (want 0 0 0 0 1): ${out:0:200}"
  # what an approval must show (29 Dec 2026, second review): each of these alone refuses it
  printf '{"R web 1 FAIL": "measured", "R web 1 no result": "measured"}\n' > "$d/acc.json"; printf '{"R web 1 RENDER-FAIL": "measured", "R": "measured", "R web 1": "measured"}\n' > "$d/acc2.json"; a=""
  LISTED_OLD=old-p1.json LISTED_NEW=old-p1.json _p29 t1 one.json half-p1.json less-p1.json;  a="$a$rc $(grep -c 'listed, and neither run graded it' <<<"$out") / "
  LISTED_NEW=old-p1.json _p29 t2 one.json old-p1.json less-p1.json --accept acc.json;         a="$a$rc $(grep -c 'the new run gave no result for it' <<<"$out") / "
  _p29 t3 one.json old-p1.json new-p1.json --accept acc.json;                                 a="$a$rc / "
  _p29 t4 one.json old-p1.json new-p1.json --accept acc2.json;                                a="$a$rc / "
  _p29 t8 one.json old-p1.json new-p1.json,new-p1.json --accept acc.json;                     a="$a$rc $(grep -c 'graded twice in one phase' <<<"$out") / "
  local keep=("${TEST_PROOF[@]}"); TEST_PROOF=("${keep[@]:0:6}" --framework "$(python3 "$py" hash)" 0000); _p29 t5 one.json old-p1.json old-p1.json; a="$a$rc $(grep -c 'the framework changed while the check ran' <<<"$out") / "
  TEST_PROOF=("${keep[@]}"); python3 -c "import json,sys; json.dump({'mode':'affected','unproved_base':True,'heads':{'web':['1']}}, open(sys.argv[1],'w'))" "$d/hand.json"
  _p29 t6 hand.json old-p1.json old-p1.json; a="$a$rc $(grep -c 'named by hand, with no proved framework' <<<"$out") / "
  out="$(cd "$d" && TF_REAL_APP_STAMP="$d/t7" python3 "$py" compare Fx --old old-p1.json --new old-p1.json --set one.json "${TEST_PROOF[@]}" --write 2>&1)"; a="$a$? $(grep -c 'no coverage report' <<<"$out") /"
  printf '{"R web 1 FAIL": " "}\n' > "$d/acc3.json"; _p29 t9 one.json old-p1.json new-p1.json --accept acc3.json; a="$a $rc $(grep -c 'no measurement written down' <<<"$out")"
  cp "$d/t3" "$d/t10"; _p29 t10 one.json old-p1.json new-p1.json; a="$a $rc $(grep -c '"base_files"' "$d/t10") /"   # proved, then found worse: no longer a base
  local t; for t in t5 t6 t7 t3; do a="$a $(TF_REAL_APP_STAMP="$d/$t" python3 "$py" stamp-ok >/dev/null 2>&1; echo $?)"; done   # the update's own question gets the same answer
  a="$a $(for t in t5 t6 t7; do grep -c '"base_files"' "$d/$t"; done | tr '\n' ' ')$(grep -c '"base_files"' "$d/t3")"         # and none of the refused ones is a base for the next check
  [[ "$a" == "1 1 / 1 1 / 0 / 1 / 1 2 / 1 1 / 1 1 / 1 1 / 1 1 1 0 / 1 1 1 0 0 0 0 1" ]] && ok pairs_29e "each alone refuses the approval, on the spot and when an update asks: a row neither run graded, a lost or a double result somebody accepted, a failure accepted under another verdict, a framework that changed meanwhile, a set named by hand, a part with no coverage report; a measured failure may be accepted" \
    || bad pairs_29e "got $a (want 1 1 / 1 1 / 0 / 1 / 1 2 / 1 1 / 1 1 / 1 1 / 1 1 1 0 / 1 1 1 0 0 0 0 1)"
  # evidence missing on one side: a check that left no report, a failure in a check the old run never made, tests that did not run
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
def put(name, tests, **rows):
    json.dump({"phase": 1, "rows": [dict({"id": k, "prior_verdict": "Verified", "remark": "2026-12-29 verify: x — y"}, **v) for k, v in rows.items()]}, open(f"{d}/{name}-verdicts.json", "w"))
    json.dump({t: {"ran": True} for t in tests}, open(f"{d}/{name}-tests.json", "w"))
ok = lambda *g: {"verdict": "PASS", "gate": None, "gates_run": list(g)}
bad = lambda v, gate, *g: {"verdict": v, "gate": gate, "gates_run": list(g)}
both = ("unit", "browser")
put("old-p1", both, R=ok("build", "acceptance", "assets"), S=bad("FAIL", "acceptance", "build", "acceptance"))
put("new-a-p1", both, R=ok("build", "acceptance"), S=bad("FAIL", "acceptance", "build", "acceptance"))
put("new-b-p1", both, R=ok("build", "acceptance", "assets"), S=bad("RENDER-FAIL", "render", "build", "acceptance", "render"))
put("new-c-p1", ("unit",), R=ok("build", "acceptance", "assets"), S=bad("FAIL", "acceptance", "build", "acceptance"))
put("new-d-p1", both, R=ok("build", "acceptance", "assets", "visual"), S=bad("FAIL", "acceptance", "build", "acceptance"))
PY
  a=""; local n; for n in a b c d; do _p29 "u$n" one.json old-p1-verdicts.json "new-$n-p1-verdicts.json"; a="$a$rc $(grep -Ec 'PASS without assets|^[|] S [|] web [|] 1 [|] FAIL [|] RENDER-FAIL|the tests ran on one side only' <<<"$out") / "; done
  [[ "$a" == "1 1 / 1 1 / 1 1 / 0 0 / " ]] && ok pairs_29f "a row that passes on fewer checks than before, one that fails a check the old run never made, and browser tests that ran on one side only each stop the release; control: one more check on this side does not" \
    || bad pairs_29f "got $a (want 1 1 / 1 1 / 1 1 / 0 0 /): $(tail -1 <<<"$out" | cut -c1-200)"
}
kept_half_29() {
  local out
  if out="$(python3 -B "$ROOT/tests/faults/real_app_cases.py" kept "$SCRATCH/kepthalf" 2>&1)"; then ok kept_half_29 "$out"; else bad kept_half_29 "$(tail -3 <<<"$out" | tr '\n' ' ' | cut -c1-600)"; fi
}
set_29() {   # which head a file can touch: every script is listed, an unlisted one is refused before anything runs
  local d="$SCRATCH/set29" s="${TF_OLD_TREE:-$ROOT}/scripts" out rc
  rm -rf "$d"; mkdir -p "$d"; printf '{"phases": ["1"], "mac_boot": ["x"]}\n' > "$d/cfg.json"
  cat > "$d/listed.py" <<'PY'
import os, re, sys
sys.path.insert(0, sys.argv[2])
import tf_real_app_set as s
root, bad = sys.argv[1], []
names = {os.path.basename(p): p for p in s.files(root) if p.startswith(".tfcore/utils/")}
bad += ["not listed: " + n for n, p in names.items() if s.kind(p) in ("unknown",) or s.kind(p) == "both" and n not in getattr(s, "BOTH", ())]
# what a head's check imports, that head reads
for n, p in names.items():
    if n.endswith(".mjs") and s.kind(p) in ("web", "mac", "both"):
        for m in re.findall(r"(?:from|import\()\s*'\./([\w.-]+\.mjs)'", open(os.path.join(root, p), encoding="utf-8").read()):
            if s.kind(names[m]) not in (s.kind(p), "both") and s.kind(p) != "both":
                bad.append(f"{n} ({s.kind(p)}) imports {m} ({s.kind(names[m])})")
# and a script one of them starts is not "read by no verify"; tf-emit.sh and tf-verify-emit.sh only write the record down
for n, p in names.items():
    if s.kind(p) in ("web", "mac", "both"):
        text = "\n".join(l for l in open(os.path.join(root, p), encoding="utf-8", errors="replace").read().splitlines() if not l.lstrip().startswith("#"))
        for m in set(re.findall(r"(?:\$\{?HERE\}?\"?/|HERE,\s*\")([\w.-]+\.(?:sh|py|mjs))", text)):
            if m in names and s.kind(names[m]) == "none" and m not in ("tf-emit.sh", "tf-verify-emit.sh"):
                bad.append(f"{n} ({s.kind(p)}) starts {m}, listed as read by no verify")
print("; ".join(bad) or "good")
PY
  out="$(python3 -B "$d/listed.py" "$ROOT" "$s" 2>&1 | tail -1)"
  [[ "$out" == good ]] && ok set_29a "every script a project receives is listed by the head that runs it, and no head imports a module listed for the other head only" || bad set_29a "${out:0:400}"
  export TF_REAL_APP_STAMP="$d/proved.json"; realapp_proved "$TF_REAL_APP_STAMP"
  out="$(cd "$d" && python3 -B "$s/tf-real-app.py" affected cfg.json --changed tf-brand-new.mjs --out a.json 2>&1)"; rc=$?
  local m c; m="$(cd "$d" && python3 -B "$s/tf-real-app.py" affected cfg.json --changed tf-maintain.py --out b.json 2>&1 | tail -1)"; c="$(cd "$d" && python3 -B "$s/tf-real-app.py" affected cfg.json --changed tf-close.mjs --out c.json 2>&1 | tail -1)"
  [[ $rc -eq 2 && "$out" == *"not listed in scripts/tf_real_app_set.py"* && "$m" == *"no head"* && "$c" == *"web head phase(s) 1, and the faults suite"* ]] \
    && ok set_29b "an unlisted script is refused at once; tf-maintain.py, which no verify reads, costs no head; tf-close.mjs costs the web head only" || bad set_29b "exit $rc; maintain: $m; close: $c"
  python3 -c "import json,sys; f=sys.argv[1]; d=json.load(open(f)); k='.tfcore/utils/tf-native-reach.mjs'; assert k in d['base_files']; d['base_files'][k]='0'; json.dump(d, open(f,'w'))" "$TF_REAL_APP_STAMP"
  c="$(cd "$d" && python3 -B "$s/tf-real-app.py" affected cfg.json --changed tf-close.mjs --out e.json 2>&1 | tail -1)"; unset TF_REAL_APP_STAMP
  [[ "$c" == *"Mac head phase(s) 1"* && "$c" == *"web head phase(s) 1"* ]] && ok set_29c "a file named by hand does not hide another one that changed: the Mac script is in the set too" || bad set_29c "$c"
}

# --- the build says green only for what ran --------------------------------------------------------------------------------
# tests/run-all.sh went by the suites' exit codes and took any zone and any suite name. A FAIL line under exit 0, a skip
# this machine does not explain, a mistyped zone or suite, a second run in the same folder: none may end green.
green_29() {
  local d="$SCRATCH/green29" out rc said="" run="$ROOT/tests/run-all.sh" k
  rm -rf "$d"; mkdir -p "$d/tests/a" "$d/tests/liar" "$d/tests/skips"; cp "$run" "$d/tests/"
  printf 'echo "ok   a"; echo "own ${TF_REGRESSION_UTILS:-none} ${TF_HARNESS:-none}"\n' > "$d/tests/a/run.sh"
  printf 'echo "FAIL x — broken"; exit 0\n' > "$d/tests/liar/run.sh"; printf 'echo "skipped: x — needs a full moon"\n' > "$d/tests/skips/run.sh"
  _g29() { out="$(cd "$d" && TF_REGRESSION_UTILS=/elsewhere TF_HARNESS=opencode "$BASH" tests/run-all.sh "$@" 2>&1)"; rc=$?; }
  _g29 --only liar;  [[ $rc -eq 1 && "$out" == *"THE BUILD IS RED"* && "$out" == *"FAIL x — broken"* ]] || said="$said a FAIL line under exit 0 gave $rc;"
  _g29 --only skips; [[ $rc -eq 1 && "$out" == *"does not explain it: skipped: x"* ]] || said="$said an unexplained skip gave $rc;"
  for k in "--tz Asia/Kolkatta" "--tz Mars" "--only nosuch" "--jobs none"; do _g29 $k; [[ $rc -eq 2 ]] || said="$said $k gave $rc;"; done
  _g29 --only ""; [[ $rc -eq 2 ]] || said="$said --only with no name gave $rc;"
  [[ -z "$said" ]] && ok green_29a "a FAIL line under exit 0 and a skip nobody can explain are red; a mistyped zone, suite or number is refused" || bad green_29a "$said"
  mkdir -p "$d/tests/.artifacts"; echo $$ > "$d/tests/.artifacts/build-running"; _g29 --only a
  [[ $rc -eq 2 && "$out" == *"another build is running in this folder"* ]] && ok green_29b "a second run in the same folder is refused while the first one goes" || bad green_29b "exit $rc $(tail -1 <<<"$out")"
  echo 999999 > "$d/tests/.artifacts/build-running"; _g29 --only a
  [[ $rc -eq 0 && "$out" == *"GREEN, BUT ONLY A PART OF THE BUILD: a, "* && ! -e "$d/tests/.artifacts/build-running" ]] && grep -q '^own none none$' "$d/tests/.artifacts/suites/Asia_Kolkata/a.log" \
    && ok green_29c "control: after a run that was killed the next one starts; it says it was a part, and a setting that points at other scripts is dropped" || bad green_29c "exit $rc $(tail -1 <<<"$out")"
}

# --- the guard took reading a suite for running it ------------------------------------------------------------------------
# A command that only named tests/<suite>/run.sh (grep, sed, wc) marked the session as running it, and every edit under
# .tfcore was refused for ten seconds. Now only a command that runs one marks it; tests/run-all.sh counts as one.
suite_29() {
  local h="${TF_OLD_TREE:+$TF_OLD_TREE/.tfcore/hooks}" out
  out="$(python3 -B - "${h:-$HOOKS}" "$SCRATCH/suite29" <<'PY'
import os, sys
sys.path.insert(0, sys.argv[1])
import tf_guard_suite as g
root, bad = sys.argv[2], []
os.makedirs(root, exist_ok=True)
session = os.path.join(root, ".tfcore", ".session")
def marks():   # one file for each session now, one file for all before 29 Dec 2026
    return [os.path.join(d, f) for d, _, fs in os.walk(session) for f in fs if "suite-run" in os.path.join(d, f)]
runs = ["bash tests/a/run.sh x", "cd /p && tests/a/run.sh", "TZ=UTC tests/a/run.sh", '/bin/bash "$R/tests/run-all.sh"', "(time bash tests/run-all.sh --tz UTC) 2>&1", "bash /x/tests/a/run.sh",
        "/bin/bash --noprofile --norc -eo pipefail tests/run-all.sh", 'for s in tests/*/run.sh; do TZ=UTC bash "$s"; done', "tf-long.sh start b -- bash tests/run-all.sh",
        "cd tests && bash run-all.sh", "cd /p/tests/faults; TZ=UTC bash run.sh limit_29", "cd tests && ./faults/run.sh x"]
reads = ["grep x tests/a/run.sh", "sed -n 1,5p tests/a/run.sh | head", "cat tests/run-all.sh", "wc -l tests/a/run.sh; ls", "bash -n tests/a/run.sh", "wc tests/cases.sh tests/a/run.sh",
         "cd tests && cat run-all.sh", "cd scripts && bash run.sh",
         "for f in tests/run-all.sh tests/a/run.sh; do wc $f; done"]
for want, cmds in ((True, runs), (False, reads)):
    for c in cmds:
        for m in marks():
            os.remove(m)
        g.note(root, "s", c)
        if bool(marks()) != want:
            bad.append(("not marked: " if want else "marked: ") + c)
g.note(root, "one", runs[0]); g.note(root, "two", runs[0])   # a second session's run does not hide the first one's
if not (g.going(root, "one") and g.going(root, "two")) or g.going(root, "three"):
    bad.append("two sessions: one of them is no longer seen, or a third one is")
from concurrent.futures import ThreadPoolExecutor
with ThreadPoolExecutor(16) as pool:   # sixteen sessions at the same moment: every one is still marked
    list(pool.map(lambda n: g.note(root, f"s{n}", runs[0]), range(16)))
g._suites = lambda root: []   # sixteen looks at every process would outlast the ten seconds a mark stands alone
lost = [n for n in range(16) if not g.going(root, f"s{n}")]
if lost:
    bad.append(f"sixteen sessions at once: {len(lost)} lost their mark")
print("; ".join(bad) or "good")
PY
)"
  [[ "$out" == good ]] && ok suite_29 "a command that runs a suite, or the whole build, marks the session; one that only reads a suite's file does not" || bad suite_29 "$out"
}

# --- a release was published whatever its build had said ----------------------------------------------------------------
# release.yml ran two of the build's checks and published; the Validate run of the same commit could be red, still going
# or never started (owner, 29 Dec 2026: "make release refuse a red build"). A stand-in answers as GitHub does; each tag
# below is one state of the build.
release_29() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: release_29 — needs node\n'; return; }
  local d="$SCRATCH/release29" r="${TF_OLD_TREE:-$ROOT}" srv port="" n t want out rc said="" sha
  rm -rf "$d"; mkdir -p "$d"
  cat > "$d/github.py" <<'PY'
import hashlib, http.server, json, sys, urllib.parse
asked = {}   # commit -> [tag, times asked]
def run(sha, conclusion, started="2026-12-29T01:00:00Z", event="push", status="completed"):
    return {"head_sha": sha, "event": event, "status": status, "conclusion": conclusion, "created_at": "2026-12-29T01:00:00Z",
            "run_started_at": started, "html_url": "https://github.example/run"}
def runs(tag, sha, n):
    late = "2026-12-29T02:00:00Z"
    going = run(sha, None, status="in_progress")
    return {"v-green": [run(sha, "success")], "v-red": [run(sha, "failure")], "v-stopped": [run(sha, "cancelled")], "v-none": [],
            "v-waits-green": [run(sha, "success")] if n > 3 else [going], "v-waits-red": [run(sha, "failure")] if n > 3 else [going],
            "v-late": [run(sha, "success")] if n > 2 else [], "v-never-ends": [going],
            "v-now-red": [run(sha, "success"), run(sha, "failure", late)], "v-red-then-green": [run(sha, "failure"), run(sha, "success", late, "workflow_dispatch")],
            "v-pull": [run(sha, "success", event="pull_request")], "v-other": [run("0" * 40, "success")],
            "v-many": [run(sha, "success")] * 100 + [run(sha, "failure", late)]}.get(tag, [])
for name in sys.argv[2:]:
    asked[hashlib.sha1(name.encode()).hexdigest()] = [name, 0]
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def do_GET(self):
        u = urllib.parse.urlparse(self.path); q = urllib.parse.parse_qs(u.query); code, body = 404, {}
        if u.path.startswith("/repos/o/r/commits/tags/"):
            tag = u.path.rsplit("/", 1)[1]; code = 422 if tag == "v-no-tag" else 200
            sha = hashlib.sha1(tag.encode()).hexdigest(); asked[sha] = [tag, 0]; body = {"sha": sha}
        elif u.path == "/repos/o/r/actions/workflows/validate.yml/runs":
            a = asked[q["head_sha"][0]]; a[1] += 1
            code = 500 if a[0] == "v-down" else 200; p = int(q.get("page", ["1"])[0]); body = {"workflow_runs": runs(a[0], q["head_sha"][0], a[1])[100 * p - 100:100 * p]}
        data = json.dumps(body).encode()
        self.send_response(code); self.send_header("content-length", str(len(data))); self.end_headers(); self.wfile.write(data)
s = http.server.ThreadingHTTPServer(("127.0.0.1", 0), H)
open(sys.argv[1], "w").write(str(s.server_port) + "\n"); s.serve_forever()
PY
  python3 -B "$d/github.py" "$d/port" v-green v-red & srv=$!
  for n in $(seq 1 100); do [[ -s "$d/port" ]] && break; sleep 0.1; done; port="$(cat "$d/port" 2>/dev/null)"
  _r29() {   # <tag> [<commit>] -> $rc, $out, and what went to the job's output
    : > "$d/output"
    out="$(env -u GITHUB_ACTIONS -u GITHUB_TOKEN GITHUB_API_URL="http://127.0.0.1:$port" GITHUB_REPOSITORY=o/r GITHUB_OUTPUT="$d/output" TF_BUILD_POLL_S=0.05 \
      TF_BUILD_APPEAR_MIN=0.01 TF_BUILD_WAIT_MIN=0.03 node "$r/scripts/require-green-build.mjs" "$@" 2>&1)"; rc=$?; }
  _s29() { python3 -c 'import hashlib,sys; print(hashlib.sha1(sys.argv[1].encode()).hexdigest())' "$1"; }
  for t in v-green v-waits-green v-late v-red-then-green; do
    _r29 "$t"; sha="$(_s29 "$t")"
    [[ $rc -eq 0 && "$(cat "$d/output")" == "sha=$sha" ]] || said="$said $t: exit $rc $(tail -1 <<<"$out" | cut -c1-120);"
  done
  [[ -z "$said" ]] && ok release_29a "a green build is let through with its commit: at once, after waiting for it, when it is listed late, and when a second run of a red one is green" || bad release_29a "$said"
  said=""
  while IFS='|' read -r t want; do
    _r29 "$t"; [[ $rc -eq 1 && "$out" == *"NOT PUBLISHED: "*"$want"* && ! -s "$d/output" ]] || said="$said $t: exit $rc $(tail -1 <<<"$out" | cut -c1-120);"
  done <<'EOF'
v-red|ended "failure"
v-waits-red|ended "failure"
v-now-red|ended "failure"
v-many|ended "failure"
v-stopped|ended "cancelled"
v-none|never ran
v-pull|never ran
v-other|never ran
v-never-ends|still going
v-down|did not say
v-no-tag|there is no tag
EOF
  [[ -z "$said" ]] && ok release_29b "a red, stopped, missing or endless build is refused, and so is a green one that was a pull request's or another commit's, a tag that is not there, and GitHub not answering" || bad release_29b "$said"
  # the publish job's own question: the commit it was given, whatever the tag points at now
  said=""; _r29 v-red "$(_s29 v-green)"; [[ $rc -eq 0 ]] || said="$said a green commit under a moved tag: exit $rc;"
  _r29 v-green "$(_s29 v-red)"; [[ $rc -eq 1 && "$out" == *'ended "failure"'* ]] || said="$said a commit that is red by now: exit $rc;"
  _r29 v-green ""; [[ $rc -eq 2 ]] || said="$said no commit handed on: exit $rc;"
  kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
  [[ -z "$said" ]] && ok release_29d "asked again for the commit it was given, it judges that commit and not the tag, and an empty commit is refused" || bad release_29d "$said"
  out="$(python3 - "$r/.github/workflows/release.yml" <<'PY'
import re, sys
text = "\n".join(l for l in open(sys.argv[1], encoding="utf-8").read().split("\njobs:\n", 1)[1].splitlines() if not l.lstrip().startswith("#"))
jobs = dict(re.findall(r"^  ([\w-]+):\n((?:    .*\n|\n)+)", text + "\n", re.M))
bad = []
if "node scripts/require-green-build.mjs" not in jobs.get("green", ""):
    bad.append("no job asks for the green build")
if "sha: ${{ steps.build.outputs.sha }}" not in jobs.get("green", "") or "actions: read" not in jobs.get("green", ""):
    bad.append("the first job does not hand on its commit, or may not read the runs")
for name, job in jobs.items():
    if name != "green":
        needs = re.search(r"^    needs: (.*)$", job, re.M)
        if not needs or "green" not in re.findall(r"[\w-]+", needs.group(1)):
            bad.append(f"{name} does not wait for it")
        if "ref: ${{ needs.green.outputs.sha }}" not in job.rsplit("actions/checkout@", 1)[-1]:
            bad.append(f"{name} takes something other than the green commit")
    if "continue-on-error" in job or re.search(r"^    if:", job, re.M):
        bad.append(f"{name} can go on after a refusal")
last = jobs.get("publish", "")   # a retry of this job alone: it asks again, then takes the commit, then publishes
steps = [last.find(t) for t in ('require-green-build.mjs "$RELEASE_TAG" "$SHA"', "ref: ${{ needs.green.outputs.sha }}", "npm publish --access")]
if -1 in steps or steps != sorted(steps) or "actions: read" not in last:
    bad.append("publish does not ask again before it publishes")
print("; ".join(bad) or f"good {len(jobs)}")
PY
)"
  [[ "$out" == "good 3" ]] && ok release_29c "in release.yml the test and the publish job both need the green build and take its commit, and the publish job asks again first" || bad release_29c "$out"
}

# --- Sevak TF-066: a fix that turns out to be missing could not be opened again -----------------------------------------
# The reader took the reply's words as the state for good, so TF-063 went on counting as fixed after Sevak's re-check
# showed it was not there, and this repository's list of unanswered entries never showed it: the old reply answered it.
# Each line below is one order of events; the last event decides (GPT-Astra's review found three orders that did not).
sv_066() {
  local d="$SCRATCH/sv066" u="${TF_OLD_TREE:+$TF_OLD_TREE/.tfcore/utils}" r="${TF_OLD_TREE:-$ROOT}" f out said="" today later rc copy fence='```'; u="${u:-$UTILS}"
  today="$(date +%Y-%m-%d)"; later="$(tf_date_from '+2 days' +%Y-%m-%d)"
  rm -rf "$d"; mkdir -p "$d/my/Fx/docs" "$d/my/TechieFlow/docs" "$d/run/scripts" "$d/run/.tfcore"; f="$d/my/Fx/docs/Fx-TechieFlow-Feedback.md"
  _e66() { printf '# TechieFlow feedback\n\n## Entries\n\n'   # <Status> <more lines> <date of the table>
    printf '### TF-001 — The sweep\n\n%s\n- **Status:** %s\n- **Blocks:** no\n- **Reply (TechieFlow team, 2026-12-05):** Fixed upstream in `x.sh`.\n%s\n' "${4:-}" "$1" "${2:-}"
    printf '### TF-002 — Another\n\n- **Status:** fixed upstream 2026-12-05\n- **Blocks:** no\n\n## Resolution status (TechieFlow team, %s)\n\n| ID | Fix |\n|---|---|\n| TF-001 | kept |\n' "${3:-2026-12-05}"; }
  _s66() { (cd "$d/my/Fx" && bash "$u/tf-feedback.sh" Fx "$@" 2>&1); }
  _is66() { _s66 | grep -q "^  $1 *$2 " || said="$said $3: $(_s66 | grep "^  $1" | tr -s ' ' | cut -c1-60);"; }
  _e66 "fixed upstream 2026-12-05" > "$f"; _is66 TF-001 fixed "before"
  _s66 --reopen TF-001 "" > /dev/null; _is66 TF-001 fixed "with no evidence"
  _s66 --reopen TF-001 "ran the sweep; the file was gone" > /dev/null; _is66 TF-001 open "after --reopen"; _is66 TF-002 fixed "the entry beside it"
  out="$(_s66)"; [[ "$out" == *"1 open · 1 fixed upstream"* && "$(_s66 --waiting)" != *TF-001* ]] || said="$said the counts did not follow;"
  _s66 --close TF-001 "ran it again; the file stays" > /dev/null; _is66 TF-001 closed "after --close on the same day"
  _s66 --reopen TF-001 "gone again" > /dev/null; _is66 TF-001 open "opened a second time"
  _e66 "open again $today: the fix is not here" > "$f"; _is66 TF-001 open "written by hand in the Status line"
  _e66 "open again $today: the fix is not here" "" "$today" > "$f"; _is66 TF-001 open "a table of the same day"
  [[ -z "$said" ]] && ok sv_066a "an entry whose fix is missing opens again, by --reopen with evidence or by its Status line, and the counts follow; a new --close closes it" || bad sv_066a "$said"
  said=""; local up="> ↩ **Reopened $today** — re-checked here: gone" was="> ✅ **Closed 2026-12-06** — re-checked here: fine"
  _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $later):** Fixed upstream in \`y.sh\`." "" "$up"$'\n\n'"$was" > "$f"; _is66 TF-001 fixed "closed, opened again, then fixed"
  [[ "$(_s66 --waiting)" == *"TF-001  fixed upstream $later"* ]] || said="$said the new fix does not wait for a re-check;"
  _s66 --close TF-001 "ran it" > /dev/null; sed "s/Closed $today/Closed $later/" "$f" > "$d/f2" && cp "$d/f2" "$f"; _is66 TF-001 closed "re-checked on the day of the new fix"
  _e66 "open again $today: gone" "- **Reply (TechieFlow team, $later):** It is not fixed upstream yet." > "$f"; _is66 TF-001 open "a later reply that denies the fix"
  _e66 "open again $today: gone" "- **Reply (TechieFlow team, $today):** Fixed upstream in \`y.sh\`." > "$f"; _is66 TF-001 open "a reply of the same day that names no reopening"
  _e66 "open again $today: gone" "- **Reply (TechieFlow team, $today, to the reopening):** Fixed upstream in \`y.sh\`." > "$f"; _is66 TF-001 fixed "the same, headed to the reopening"
  _s66 --close TF-001 "ran it" > /dev/null; _is66 TF-001 closed "and closed that same day"
  _s66 --reopen TF-001 "gone again" > /dev/null; _is66 TF-001 open "and opened a second time that day: the first answer is not the second"
  _e66 "open again $today: gone" "- **Reply (TechieFlow team, $later):** It was never fixed upstream." > "$f"; _is66 TF-001 open "a later reply: never fixed"
  _e66 "open again $today: gone" "It was \"closed $later\" somebody wrote."$'\n'"$fence"$'\n'"> ✅ **Closed $later** — an example"$'\n'"$fence" > "$f"; _is66 TF-001 open "a quoted closing and one in an example"
  [[ -z "$said" ]] && ok sv_066c "the last event decides: a later fix waits for a new re-check although an old closing stands there; a denial, a quotation, an example and a reply of the same day that names no reopening change nothing" || bad sv_066c "$said"
  said=""; cp "$r/scripts/tf-upstream-feedback.py" "$d/run/scripts/"; ln -s "$u" "$d/run/.tfcore/utils"; copy="$d/my/TechieFlow/docs/Fx-TechieFlow-Feedback.md"
  _up66() { out="$(python3 -B "$d/run/scripts/tf-upstream-feedback.py" --projects "$d/my" --repo "$d/my/TechieFlow" 2>&1)"; rc=$?; }
  _e66 "fixed upstream 2026-12-05" > "$f"; cp "$f" "$copy"; _up66; [[ $rc -eq 0 ]] || said="$said an answered one is listed;"
  _e66 "open again $today: the fix is not here" > "$f"; _up66; [[ $rc -eq 1 && "$out" == *"Fx TF-001"* && "$out" != *TF-002* ]] || said="$said opened again, it is not listed (exit $rc);"
  _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $today):** the morning's." "$today" > "$copy"; _up66; [[ $rc -eq 1 ]] || said="$said the morning's reply and table answer the afternoon's reopening;"
  _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $today, to the reopening):** update the project." > "$copy"; _up66; [[ $rc -eq 0 ]] || said="$said answered to the reopening, it is still listed;"
  _e66 "fixed upstream 2026-12-05" "We wrote **Reply (TechieFlow team, $later):** soon."$'\n'"$fence"$'\n'"- **Reply (TechieFlow team, $later):** an example"$'\n'"$fence" > "$copy"; _up66; [[ $rc -eq 1 ]] || said="$said a quoted reply or an example answers it;"
  _e66 "open again $today: gone" "" "" "$up" > "$f"; _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $today, to the reopening):** update the project." > "$copy"; _up66; [[ $rc -eq 1 && "$out" == *"to reopening 2"* ]] || said="$said the first answer answers the second reopening;"
  _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $later, to the reopening):** update the project." > "$copy"; _up66; [[ $rc -eq 1 ]] || said="$said a later answer to the first one answers the second;"
  _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $today, to reopening 2):** update the project." > "$copy"; _up66; [[ $rc -eq 0 ]] || said="$said the second reopening, answered, is still listed;"
  _e66 "fixed upstream 2026-12-05" "- **Reply (TechieFlow team, $later):** update the project." > "$copy"; _up66; [[ $rc -eq 0 ]] || said="$said answered on a later day, it is still listed;"
  [[ -z "$said" ]] && ok sv_066b "an entry a project opened again is listed here until that reopening is answered; the reply it found wrong, or one of that morning, does not count" || bad sv_066b "$said"
}

# --- four hours of app check for a file the app never runs ----------------------------------------------------------------
# tf_feedback.py changed; of a whole verify only the grading reads it, for a second per phase, yet both heads were owed
# (29 Dec 2026, the owner: "why the hell is that"). Now what the grading is told is compared, old with new, in every app.
reads_29() {
  local d="$SCRATCH/reads29" said="" out rc p="$ROOT/scripts/tf-real-app.py"
  [[ -f "$ROOT/scripts/tf_real_app_reads.py" ]] || { bad reads_29 "nothing compares what the grading reads"; return; }
  rm -rf "$d"; mkdir -p "$d/my/Fx/docs" "$d/my/Fx/.tfcore/utils" "$d/fw/scripts" "$d/fw/.tfcore"
  cp "$ROOT/scripts/tf-real-app.py" "$ROOT/scripts/tf_real_app_set.py" "$ROOT/scripts/tf_real_app_reads.py" "$d/fw/scripts/"; cp -R "$UTILS" "$d/fw/.tfcore/utils"; rm -rf "$d/fw/.tfcore/utils/__pycache__"
  p="$d/fw/scripts/tf-real-app.py"; printf '{"phases": ["1"], "mac_boot": ["x"]}\n' > "$d/cfg.json"
  printf '# F\n\n## Entries\n\n### TF-001 — The screen check is wrong\n\n- **Status:** open\n- **Blocks:** no\n- REQ-UI-001\n\n### TF-002 — The mockup check is wrong\n\n- **Status:** open\n- **Blocks:** no\n- REQ-UI-002\n' > "$d/my/Fx/docs/Fx-TechieFlow-Feedback.md"
  _r29s() {   # <what the approved reader had at its end> [more to add to --changed]: the approved pair is the app's, the record holds its hashes
    cp "$UTILS/tf_dispute.py" "$d/my/Fx/.tfcore/utils/"; { cat "$UTILS/tf_feedback.py"; printf '%s\n' "$1"; } > "$d/my/Fx/.tfcore/utils/tf_feedback.py"
    python3 -B - "$d" <<'PY'
import json, sys
d = sys.argv[1]; sys.path.insert(0, d + "/fw/scripts")
import tf_real_app_set as s, tf_real_app_reads as r
b = s.files(d + "/fw"); b[r.COMPARED] = r.sha(d + "/my/Fx/" + r.COMPARED)
json.dump({"framework": "x", "apps": {}, "base_date": "2026-12-29", "base_rules": 2, "base_files": b}, open(d + "/stamp.json", "w"))
PY
    shift; [[ -z "${BREAK:-}" ]] || eval "$BREAK"
    out="$(cd "$d" && TF_REAL_APP_STAMP="$d/stamp.json" TF_PROJECTS_ROOT="$d/my" python3 -B "$p" affected cfg.json ${1+--changed "$@"} --out set.json 2>&1)"; rc=$?; }
  _r29s "# as approved"; [[ $rc -eq 0 && "$out" == *"covers: no head"* && "$out" == *"1 feedback file(s), 2 entries: no head"* ]] || said="$said the same answer: exit $rc $(tail -1 <<<"$out" | cut -c1-160);"
  _r29s "# as approved" tf-close.mjs; [[ $rc -eq 0 && "$out" == *"covers: web head phase(s) 1, and"* ]] || said="$said with a web script: $(tail -1 <<<"$out" | cut -c1-160);"
  _r29s "_e = entries
def entries(p): return _e(p)[::-1]"; [[ $rc -eq 2 && "$out" == *"STOP"*"Fx: the same entries in another order"* ]] || said="$said another order: exit $rc $(tail -1 <<<"$out" | cut -c1-160);"
  _r29s "_e = entries
def entries(p): return [dict(x, id=x['id'].replace('TF-001', 'TF-009')) for x in _e(p)]"; [[ $rc -eq 2 && "$out" == *"Fx: TF-009, TF-001"* ]] || said="$said other ids, as many: exit $rc $(tail -1 <<<"$out" | cut -c1-160);"
  [[ -z "$said" ]] && ok reads_29a "the reader of the feedback files costs no head while it tells the grading the same as the approved one in every app; another order or other ids stop the check and name the app; a web script beside it still costs the web head" || bad reads_29a "$said"
  said=""
  for BREAK in 'echo "# newer" >> "$d/my/Fx/.tfcore/utils/tf_feedback.py"' \
      'mv "$d/my/Fx/docs/Fx-TechieFlow-Feedback.md" "$d/aside.md"' 'mkdir -p "$d/my/Gx/docs/Gx-TechieFlow-Feedback.md" "$d/my/Gx/.tfcore"'; do
    _r29s "# as approved"; [[ $rc -eq 2 && "$out" == *"STOP: tf_feedback.py changed, and that the grading is told the same by it cannot be shown: "*"--full"* ]] || said="$said ${BREAK:0:40}: exit $rc $(tail -1 <<<"$out" | cut -c1-160);"
    [[ ! -f "$d/aside.md" ]] || mv "$d/aside.md" "$d/my/Fx/docs/Fx-TechieFlow-Feedback.md"
  done; rm -rf "$d/my/Gx"; BREAK='mkdir -p "$d/my/Ax/docs/Ax-TechieFlow-Feedback.md" "$d/my/Zx/docs/Zx-TechieFlow-Feedback.md" "$d/my/Zx/.tfcore"'
  _r29s "_e = entries
def entries(p): return _e(p)[::-1]"; [[ $rc -eq 2 && "$out" == *"told something else in Fx"* ]] || said="$said an error after a difference hides it: $(tail -1 <<<"$out" | cut -c1-160);"
  BREAK=""; rm -rf "$d/my/Ax" "$d/my/Zx"
  BREAK='python3 -c "import json,sys; f=sys.argv[1]; s=json.load(open(f)); s[\"base_files\"][\".tfcore/utils/tf_dispute.py\"]=\"0\"; json.dump(s,open(f,\"w\"))" "$d/stamp.json"'
  _r29s "# as approved"; [[ $rc -eq 0 && "$out" == *"web head phase(s) 1"*"Mac head phase(s) 1"* ]] || said="$said the grading changed too: exit $rc $(tail -1 <<<"$out" | cut -c1-160);"; BREAK=""
  mkdir -p "$d/fw/scripts/real-app/private"; python3 -c "import json,sys; json.dump({'Fx': {'reader': sys.argv[1], 'input': sys.argv[2], 'found': 'looked at both'}}, open(sys.argv[3], 'w'))" \
    "$(python3 -B -c "import sys; sys.path.insert(0,sys.argv[1]); import tf_real_app_reads as r; print(r.sha(sys.argv[2]))" "$d/fw/scripts" "$UTILS/tf_feedback.py")" "$(python3 -B -c "import sys; sys.path.insert(0,sys.argv[1]); import tf_real_app_reads as r; print(r.sha(sys.argv[2]))" "$d/fw/scripts" "$d/my/Fx/docs/Fx-TechieFlow-Feedback.md")" "$d/fw/scripts/real-app/private/reads-accepted.json"
  _r29s "_e = entries
def entries(p): return _e(p)[::-1]"; [[ $rc -eq 0 && "$out" == *"covers: no head"* ]] || said="$said a difference looked at and written down: exit $rc $(tail -1 <<<"$out" | cut -c1-160);"
  python3 -c "import json,sys; f=sys.argv[1]; s=json.load(open(f)); s['Fx']['found']=True; json.dump(s,open(f,'w'))" "$d/fw/scripts/real-app/private/reads-accepted.json"
  _r29s "_e = entries
def entries(p): return _e(p)[::-1]"; [[ $rc -eq 2 ]] || said="$said a difference accepted with nothing written: exit $rc;"
  rm -rf "$d/fw/scripts/real-app"
  out="$(python3 -B - "$d/fw/scripts" "$d/fw" <<'PY'
import sys; sys.path.insert(0, sys.argv[1])
import tf_real_app_reads as r
now = r.sha(sys.argv[2] + "/" + r.COMPARED); good = {"same": True, "old": "a", "new": now, "count": 1, "files": [{"input": "b", "entries": 1}]}
rec = lambda heads, reads, changed=(r.COMPARED,): {"changed": list(changed), "set": {"heads": heads}, "reads": reads}
both = {"web": ["1"], "mac": ["1"]}
got = [bool(r.lacking(x, now)) for x in (rec({}, good), rec(both, None), rec({}, None, ()), rec({}, None), rec({"web": ["1"]}, None), rec({}, dict(good, files=[])), rec({}, dict(good, same=False)), rec({}, dict(good, new="0")), rec({}, dict(good, count=2)))]
print("good" if got == [False, False, False, True, True, True, True, True, True] else got)
PY
)"; [[ "$out" == good ]] || said="$said a record: $out;"
  [[ -z "$said" ]] && ok reads_29b "with the approved scripts not found, no feedback file or one that cannot be read, the check stops and says why, and starts no run of both heads; with the grading changed too both are owed; a difference somebody looked at and wrote down stops nothing; a record without the comparison, or with a part of it, approves nothing" || bad reads_29b "$said"
  # the whole way to an approval, twice: the second check finds nothing changed and must not lose what the first compared
  said=""; local now; now="$(python3 -B "$p" hash)"; printf 'ok   x — ran\n# full faults suite finished\n# all fault cases hold\n' > "$d/faults.log"
  _r29b() { python3 -c "import json,sys; print(json.load(open(sys.argv[1]))['apps']['Fx']['blockers'])" "$d/stamp.json"; }   # why the record is no approval
  _r29w() { (cd "$d" && TF_REAL_APP_STAMP="$d/stamp.json" TF_PROJECTS_ROOT="$d/my" python3 -B "$p" "$@" 2>&1); }
  _r29s "# as approved"
  for n in first second; do
    [[ $n == first ]] || _r29w affected cfg.json --out set.json > /dev/null
    out="$(_r29w compare Fx --old --new --set set.json --framework "$now" "$now" --faults-hash "$now" --faults-log faults.log --faults-exit 0 --write)"
    [[ "$out" == *"Approval: given."* ]] && _r29w stamp-ok > /dev/null && python3 -c "import json,sys; r=json.load(open(sys.argv[1]))['apps']['Fx']; sys.exit(0 if r['reads']['same'] and r['reads']['count']==1 and '.tfcore/utils/tf_feedback.py' in r['changed'] else 1)" "$d/stamp.json" \
      || said="$said the $n check: $(tail -2 <<<"$out" | tr '\n' ' ' | cut -c1-240);"
  done
  # named by hand on the same framework, with the app updated and its entries read differently: still compared with the first reader
  cp "$d/fw/tests/.artifacts/real-app/reads/approved/tf_feedback.py" "$d/aside.py"; cp "$d/fw/.tfcore/utils/tf_feedback.py" "$d/my/Fx/.tfcore/utils/"
  _r29w affected cfg.json --changed tf_feedback.py --out set.json > /dev/null; python3 -c "import json,sys; r=json.load(open(sys.argv[1]))['reads']; sys.exit(0 if r['old']!=r['new'] else 1)" "$d/set.json" || said="$said named by hand it is compared with itself;"
  # a check of both heads on one app, and another app that cannot be read or is told something else
  mkdir -p "$d/my/Gx/docs/Gx-TechieFlow-Feedback.md" "$d/my/Gx/.tfcore"; _r29s "# as approved"; printf '{"mode": "full", "heads": {"web": ["1"], "mac": ["1"]}, "screens": {}, "why": []}' > "$d/full.json"
  out="$(_r29w compare Fx --old --new --set full.json --framework "$now" "$now" --faults-hash "$now" --faults-log faults.log --faults-exit 0 --write)"; [[ "$(_r29b)" == *"could not be read"* && "$out" != *"Approval: given."* ]] || said="$said --full with an app that cannot be read: $(_r29b | cut -c1-160);"
  rm -rf "$d/my/Gx"; _r29s "_e = entries
def entries(p): return _e(p)[::-1]"; out="$(_r29w compare Fx --old --new --set full.json --framework "$now" "$now" --faults-hash "$now" --faults-log faults.log --faults-exit 0 --write)"; [[ "$(_r29b)" == *"told something else in Fx"* && "$out" != *"Approval: given."* ]] || said="$said --full over a difference: $(_r29b | cut -c1-160);"
  _r29s "# as approved"; _r29w affected cfg.json --out set.json > /dev/null; _r29w compare Fx --old --new --set set.json --framework "$now" "$now" --faults-hash "$now" --faults-log faults.log --faults-exit 0 --write > /dev/null
  python3 -c "import json,sys; f=sys.argv[1]; s=json.load(open(f)); s['apps']['Fx'].pop('reads',None); json.dump(s,open(f,'w'))" "$d/stamp.json"
  out="$(_r29w stamp-ok)" && said="$said approved with its comparison gone;"
  _r29s "# as approved"; _r29w affected cfg.json --out set.json > /dev/null; _r29w compare Fx --old --new --set set.json --framework "$now" "$now" --faults-hash "$now" --faults-log faults.log --faults-exit 0 --write > /dev/null
  printf '%s\n' "def entries(p): return []" >> "$d/fw/tests/.artifacts/real-app/reads/approved/tf_feedback.py"; cp "$UTILS/tf_feedback.py" "$d/my/Fx/.tfcore/utils/"
  out="$(_r29w affected cfg.json --out set.json)"; [[ "$out" == *"STOP: tf_feedback.py changed, and that the grading"* ]] || said="$said a second check after the apps were updated, its approved pair gone: $(tail -1 <<<"$out" | cut -c1-160);"
  _r29s "# as approved"; printf '\n### TF-003 — The screen check again\n\n- **Status:** open\n- **Blocks:** no\n- REQ-UI-003\n' >> "$d/my/Fx/docs/Fx-TechieFlow-Feedback.md"
  out="$(_r29w compare Fx --old --new --set set.json --framework "$now" "$now" --faults-hash "$now" --faults-log faults.log --faults-exit 0 --write)"; [[ "$out" == *"is not what it was when the check began"* ]] || said="$said a feedback file changed meanwhile: $(tail -1 <<<"$out" | cut -c1-160);"
  [[ -z "$said" ]] && ok reads_29c "two checks one after the other both approve and keep what was compared, named by hand too; --full gives no approval over a difference in any app or an app it cannot read; without the comparison, or when a feedback file changed while the check ran, nothing is approved" || bad reads_29c "$said"
}

N30_CASES+=(link_29 limit_29 name_29 cases_29 kept_29 pairs_29 kept_half_29 set_29 green_29 suite_29 release_29 sv_066 reads_29)
