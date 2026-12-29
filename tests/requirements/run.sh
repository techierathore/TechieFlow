#!/usr/bin/env bash
# tests/requirements/run.sh — grade the framework against its OWN checklist.
#
# `docs/TechieFlow-Requirements.md` is the framework's checklist: 63 lines, each with a stated
# way to prove it. Until 2026-09-07 nothing ever ran it, so the framework demanded of every
# application a verification it never performed on itself, and its metrics reported "no data"
# for first-pass rate as though it had no requirements at all. It has 63.
#
# WHAT THIS GRADES, and what it refuses to grade. A line is graded ONLY when its own Check
# column names something runnable — a self-test, a utility script, or an npm script. That
# artefact is run, and its exit status is the line's verdict. A line whose check is a fixture
# run (a real command on a real project) or a review (a person reads something) is NOT graded:
# it is reported as ungraded with the reason. Guessing there would be worse than the silence it
# replaces, and the ungraded count is the honest measure of how much of this checklist still
# rests on someone remembering.
#
#   bash tests/requirements/run.sh            grade and print (tests/run-all.sh starts it last, on the results of the others)
#   bash tests/requirements/run.sh --emit     also append one gate record per graded line
#
# Exit 0 when no graded line failed.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; ROOT="$(cd "$HERE/../.." && pwd)"
# a check's records go to its own fixture: under Claude Code tf-emit would follow CLAUDE_PROJECT_DIR into this
# repository's docs/metrics (FR-35 and FR-55 wrote two Fx records there on 2026-11-16); --emit names ROOT itself
unset CLAUDE_PROJECT_DIR TF_METRICS_ROOT TF_PROJECT_DIR
EMIT=0; [[ "${1:-}" == "--emit" ]] && EMIT=1
cd "$ROOT" || exit 2

REQ_DOC="docs/TechieFlow-Requirements.md"
[[ -f $REQ_DOC ]] || { echo "no $REQ_DOC"; exit 2; }

# ---- the result behind a line ------------------------------------------------------------
# Inside a whole run (tests/run-all.sh) the other suites have just run: their results are read (tests/results.py), never
# made a second time. They count only when they are of this run, of these files, and of this system, zone and browser;
# one that is missing is a failure (owner, 29 Dec 2026: one failing case of regression had read as seventeen failing
# requirements, and every suite ran twice). Started on its own, this suite runs what it needs, once each.
KEPT="${TF_RUN_RESULTS:-}"
if [[ -n "$KEPT" ]]; then
  why="$(python3 tests/results.py match "$KEPT" "${TF_RUN_NUMBER:-}")" || { echo "FAIL  $why"; exit 1; }
fi
WHY=""
# Two plain arrays, key i <-> status i (bash 3.2 on a Mac has no associative arrays).
ARTEFACT_KEYS=(); ARTEFACT_RCS=(); ARTEFACT_WHY=()
run_artefact() {   # <key> <command> <suite> [case…]: 0 passed, 1 failed, 3 a named case was skipped; WHY says why
  local key="$1" cmd="$2" suite="$3" i=0 rc out; shift 3
  while [[ $i -lt ${#ARTEFACT_KEYS[@]} ]]; do
    [[ "${ARTEFACT_KEYS[$i]}" == "$key" ]] && { WHY="${ARTEFACT_WHY[$i]}"; return "${ARTEFACT_RCS[$i]}"; }
    i=$((i + 1))
  done
  if [[ -n "$KEPT" ]]; then
    if [[ $# -gt 0 ]]; then out="$(python3 tests/results.py case "$KEPT" "$suite" "$@")"; rc=$?
    else out="$(python3 tests/results.py suite "$KEPT" "$suite")"; rc=$?; fi
    [[ $rc -eq 0 || $rc -eq 3 ]] || rc=1
  else
    # no stdin: the loop below reads the FR list from it, and a suite that reads stdin swallowed FR-27 to FR-72 (CI, 0c8158f)
    out="$(bash -c "$cmd" </dev/null 2>&1)" && rc=0 || rc=1
    [[ $rc -eq 0 && $# -gt 0 ]] && grep -q '^skipped:' <<<"$out" && rc=3
    out="$(grep -m1 -E '^(FAIL|skipped:)' <<<"$out" || grep -v '^[[:space:]]*$' <<<"$out" | tail -1)"
    echo "  ran ${key} -> $([[ $rc -eq 0 ]] && echo pass || echo FAIL)" >&2
  fi
  [[ $rc -eq 0 ]] && WHY="" || WHY="$(head -1 <<<"$out" | cut -c1-240)"
  ARTEFACT_KEYS[$i]="$key"; ARTEFACT_RCS[$i]="$rc"; ARTEFACT_WHY[$i]="$WHY"
  return "$rc"
}

# The Check column names these; each maps to the command that runs it.
artefact_cmd() {
  case "$1" in
    tests/mirror/run.sh|tests/doc-check/run.sh|tests/bugs/run.sh|tests/verify/run.sh|tests/goal/run.sh|tests/regression/run.sh|tests/faults/run.sh|tests/routing/run.sh|tests/estimate/run.sh)
                             echo "bash $1" ;;
    "npm run test:install")  echo "npm run test:install" ;;
    *)                       echo "" ;;
  esac
}

echo "Grading the framework against $REQ_DOC"
echo ""

graded=0; passed=0; failed=0; ungraded=0
declare -a EMIT_LINES=()
RUN_ID="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

# The purpose-built checks for lines whose Check column described a script nobody had written.
# shellcheck source=/dev/null
source "$HERE/checks.sh"

while IFS=$'\t' read -r fid kind artefact cases; do
  [[ -n "$fid" ]] || continue

  # A purpose-built check wins: it proves the line directly.
  fn="fr_$(tr -d 'FR-' <<<"$fid")"
  if declare -F "$fn" >/dev/null; then
    graded=$((graded+1))
    if "$fn" </dev/null 2>"$SCRATCH/check.err"; then
      verdict="Verified"; gate="null"; passed=$((passed+1))
    else
      verdict="FAIL"; gate='"acceptance"'; failed=$((failed+1))
    fi
    printf '%-7s %-11s %-22s %s\n' "$fid" "$verdict" "checks.sh:$fn" "purpose-built check"
    # why it failed, on the indented line the pipeline's annotation picks up (FR-89 failed silently, 30 Nov 2026)
    [[ "$verdict" == FAIL && -s "$SCRATCH/check.err" ]] && printf '     %s\n' "$(grep -v '^[[:space:]]*$' "$SCRATCH/check.err" | tail -1 | cut -c1-200)"
    EMIT_LINES+=("{\"kind\":\"gate\",\"run_id\":\"$RUN_ID\",\"req_id\":\"$fid\",\"req_class\":\"FR\",\"verdict\":\"$verdict\",\"gate\":$gate,\"gates_run\":[\"acceptance\"],\"proof\":\"tests/requirements/checks.sh:$fn\"}")
    continue
  fi
  # FR-63's own check says to run it on a normal filesystem: on a Windows mount every file
  # reports mode 777, so the installer marks a file executable where the shell route does not
  # and the comparison shows one false difference. Grading it here would record a failure the
  # code does not have, so it is reported ungraded with the reason instead.
  if [[ "$artefact" == "npm run test:install" && "$ROOT" == /mnt/* ]]; then
    ungraded=$((ungraded+1))
    printf '%-7s %-11s %-22s %s\n' "$fid" "ungraded" "-" "needs a normal filesystem, not a Windows mount"
    continue
  fi
  # FR-47's check reads a list only the owner's machines have; without it nothing was checked, which is no pass
  if [[ "$fid" == FR-47 && ! -f "$HOME/.techieflow/private-names.txt" ]]; then
    ungraded=$((ungraded+1)); printf '%-7s %-11s %-22s %s\n' "$fid" "ungraded" "-" "needs the owner's list of private names, which is in no repository"; continue
  fi
  if [[ -n "$artefact" ]]; then
    cmd="$(artefact_cmd "$artefact")"
    if [[ -n "$cmd" ]]; then
      # a line whose check names its cases is graded on those cases, not on the whole suite
      suite="npm-test-install"; [[ "$artefact" == tests/* ]] && { suite="${artefact#tests/}"; suite="${suite%/run.sh}"; }
      if [[ -n "$cases" ]]; then cmd=""; for c in $cases; do cmd="$cmd${cmd:+ && }bash $artefact $c"; done; fi
      # shellcheck disable=SC2086
      run_artefact "$artefact${cases:+ $cases}" "$cmd" "$suite" $cases; rc=$?
      if [[ $rc -eq 3 ]]; then
        ungraded=$((ungraded+1)); printf '%-7s %-11s %-22s %s\n' "$fid" "ungraded" "$artefact $cases" "${WHY#skipped: }"; continue
      fi
      graded=$((graded+1))
      if [[ $rc -eq 0 ]]; then
        verdict="Verified"; gate="null"; passed=$((passed+1))
      else
        verdict="FAIL"; gate='"acceptance"'; failed=$((failed+1))
      fi
      printf '%-7s %-11s %-22s %s\n' "$fid" "$verdict" "$artefact${cases:+ $cases}" "$kind"
      [[ "$verdict" == FAIL && -n "$WHY" ]] && printf '     %s\n' "$WHY"
      EMIT_LINES+=("{\"kind\":\"gate\",\"run_id\":\"$RUN_ID\",\"req_id\":\"$fid\",\"req_class\":\"FR\",\"verdict\":\"$verdict\",\"gate\":$gate,\"gates_run\":[\"acceptance\"],\"proof\":\"$artefact${cases:+ $cases}\"}")
      continue
    fi
  fi
  ungraded=$((ungraded+1))
  printf '%-7s %-11s %-22s %s\n' "$fid" "ungraded" "-" "$kind"
done < <(python3 - "$REQ_DOC" <<'PY'
import re, sys
for line in open(sys.argv[1]):
    m = re.match(r'^\|\s*(FR-\d+)\s*\|(.*)$', line)
    if not m: continue
    cells = [c.strip() for c in m.group(2).split('|')]
    check = cells[1] if len(cells) > 1 else ""
    low = check.lower()
    if "script candidate" in low:            kind = "script candidate, not built"
    elif low.startswith("fixture run"):      kind = "needs a fixture run"
    elif low.startswith("review"):           kind = "needs a review"
    elif low.startswith("script"):           kind = "script"
    else:                                     kind = "other"
    art = ""
    for cand in ("tests/mirror/run.sh", "tests/doc-check/run.sh", "tests/bugs/run.sh",
                 "tests/verify/run.sh", "tests/goal/run.sh", "tests/regression/run.sh",
                 "tests/faults/run.sh", "tests/routing/run.sh", "tests/estimate/run.sh", "npm run test:install"):
        if cand in check:
            art = cand; break
    if "not graded by the requirements suite" in check:   # so the line says: its cases need a browser and are run by name
        kind, art = "needs Playwright: run the cases its check names", ""
    elif not art and kind == "script":
        kind = "script described, no runnable artefact named"
    # `bash tests/regression/run.sh tf_048`: the cases the line names, in every such command of the column
    named = re.findall(r"`(?:bash )?" + re.escape(art) + r"((?: +[a-z][a-z0-9_]*)+)`", check) if art in ("tests/regression/run.sh", "tests/faults/run.sh") else []
    # FR-87 names one case in its command and a second one after it; both are owed
    named += re.findall(r"`([a-z]{2}_[0-9][a-z0-9_]*)`", check) if named else []
    cases = " ".join(dict.fromkeys(" ".join(named).split()))
    print(f"{m.group(1)}\t{kind}\t{art}\t{cases}")
PY
)

total=$((graded + ungraded))
echo ""
echo "framework requirements: $total lines · graded $graded (passed $passed, failed $failed) · ungraded $ungraded"
echo "  ungraded means the line's own check is a fixture run, a review, or a script that was"
echo "  described but never written. It is not a pass and it is not a failure."

if [[ $EMIT -eq 1 && ${#EMIT_LINES[@]} -gt 0 ]]; then
  printf '%s\n' ${EMIT_LINES[@]+"${EMIT_LINES[@]}"} | CLAUDE_PROJECT_DIR="$ROOT" bash "$ROOT/.tfcore/utils/tf-emit.sh" gates
  echo "emitted ${#EMIT_LINES[@]} gate record(s) under run_id $RUN_ID"
fi

# every FR line of the document read and reported: a line the loop never reached is no pass
want="$(grep -c '^| *FR-[0-9]' "$REQ_DOC")"
[[ "$total" -eq "$want" ]] || { echo "FAIL  only $total of the $want FR lines in $REQ_DOC were read; the rest were never graded"; failed=$((failed + 1)); }
[[ $failed -eq 0 ]]
