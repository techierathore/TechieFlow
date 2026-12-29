#!/usr/bin/env bash
# tests/run-all.sh — the build: every check GitHub makes, on this machine, side by side (owner, 7 and 29 Dec 2026).
#
#   bash tests/run-all.sh                  the whole build, in both time zones: what must be green before a check-in
#   bash tests/run-all.sh --tz <zone>      one zone of it, Asia/Kolkata or UTC (each of GitHub's jobs runs one:
#                                          .github/workflows/validate.yml)
#        [--only "a b c"]                  the named suites alone, in one zone; the last line says it was a part
#        [--one-by-one]                    one suite after another, for comparing
#        [--need-browser]                  not started without a browser (GitHub's browser job)
#        [--jobs <n>]                      how many lanes run at once (default: by the processors there are)
#
# What runs: `npm run validate`, `npm run test:install` and every tests/<suite>/run.sh. Suites that share something (a
# fixture folder) are one LANE in tests/lanes.txt and run one after another; the lanes run side by side, and the two
# long suites split their own cases (tests/cases.sh). tests/requirements comes last and grades from the results the
# others left (tests/results.py): it does not run them again, and a result that is missing is a failure.
# A suite that reads no clock runs in the first zone only (ONCE below; tests/faults case zone_once checks the list).
#
# Red, whatever the suites' exit codes say: a FAIL line, a suite that did not report, a case skipped for a reason this
# machine does not explain, a file of the repository changed while the suites ran, or results of another run.
# The browser cases need Playwright. It is looked for in TF_PLAYWRIGHT_DIR, here, and in the projects beside this one;
# without it they are skipped, and the last line says how many. One run at a time in one folder: the suites share fixtures.
# Logs: tests/.artifacts/suites/<zone>/<suite>.log. Exit 0 all passed, 1 something failed, 2 not started.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; cd "$ROOT" || exit 2
case "$0" in /*) ;; *) exec "$BASH" "$ROOT/tests/run-all.sh" "$@" ;; esac   # by its full path, so the guard knows it in the process list
HOME_ZONE="Asia/Kolkata"; ONCE="install-scripts mirror requirements npm-test-install npm-validate"
ZONES=(); SERIAL=0; ONLY=""; JOBS=""; ONLY_SAID=0; NEED=0
while [ $# -gt 0 ]; do
  case "$1" in --tz) ZONES=("${2:-}"); shift 2 ;; --one-by-one) SERIAL=1; shift ;; --need-browser) NEED=1; shift ;; --only) ONLY="${2:-}"; ONLY_SAID=1; shift 2 ;; --jobs) JOBS="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,25p' "$0"; exit 0 ;; *) echo "unknown: $1"; exit 2 ;; esac
done
if [ ${#ZONES[@]} -eq 0 ]; then if [ $ONLY_SAID -eq 1 ]; then ZONES=("$HOME_ZONE"); else ZONES=("$HOME_ZONE" UTC); fi; fi
case "${ZONES[0]}" in "$HOME_ZONE"|UTC) ;; *) echo "no such zone in the build: '${ZONES[0]}'; it is $HOME_ZONE or UTC"; exit 2 ;; esac
if [ $ONLY_SAID -eq 1 ]; then
  [ -n "${ONLY// /}" ] || { echo "--only names no suite"; exit 2; }
  for n in $ONLY; do case "$n" in npm-test-install|npm-validate) ;; *) [ -f "tests/$n/run.sh" ] || { echo "no suite is named $n"; exit 2; } ;; esac; done
fi
case "$JOBS" in *[!0-9]*|0) echo "--jobs takes a number"; exit 2 ;; esac
CORES="$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)"
if [ "$CORES" -ge 8 ]; then LANES="${JOBS:-20}"; SPLIT_FAULTS=8; SPLIT_REGRESSION=6; else LANES="${JOBS:-3}"; SPLIT_FAULTS=3; SPLIT_REGRESSION=2; fi
[ $SERIAL -eq 1 ] && { LANES=1; SPLIT_FAULTS=1; SPLIT_REGRESSION=1; }
# an agent's own session settings are not the build's: three cases failed on an inherited TF_HARNESS alone (28 Dec 2026),
# and TF_REGRESSION_UTILS would test another folder's scripts under this one's name. All of them go but the browser's and the owner's hold on the screen.
PLAYWRIGHT="${TF_PLAYWRIGHT_DIR:-}"; for v in ${!TF_@}; do [ "$v" = TF_OWNER_SCREEN ] || unset "$v"; done; unset CLAUDE_PROJECT_DIR
for d in "$PLAYWRIGHT" "$ROOT" "$ROOT"/../*/; do   # a Playwright whose browser is there
  [ -n "$d" ] && [ -d "$d/node_modules/playwright" ] && command -v node >/dev/null 2>&1 || continue
  d="$(cd "$d" && pwd)"; node -e 'process.exit(require("fs").existsSync(require(process.argv[1]).chromium.executablePath()) ? 0 : 1)' "$d/node_modules/playwright" 2>/dev/null || continue
  export TF_PLAYWRIGHT_DIR="$d"; break
done
[ $NEED -eq 0 ] || [ -n "${TF_PLAYWRIGHT_DIR:-}" ] || { echo "--need-browser, and no Playwright with a browser was found"; exit 2; }
# what may be skipped here: only what this machine has not got
MAY="nothing"
[ -n "${TF_PLAYWRIGHT_DIR:-}" ] || MAY="$MAY|playwright"
[ "$(uname -s)" = Darwin ] || MAY="$MAY|a Mac"
command -v dotnet >/dev/null 2>&1 || MAY="$MAY|dotnet"
MAY="$MAY|a \.NET 8 or later SDK|the screen, which the owner is using"
command -v appium >/dev/null 2>&1 || MAY="$MAY|appium|the mac2 driver"
# one run at a time in this folder
mkdir -p tests/.artifacts; LOCK="tests/.artifacts/build-running"
first() { ( set -C; echo $$ > "$1" ) 2>/dev/null; }   # <file>: 0 for the one process that makes it (not mkdir: tests/cases.sh says why)
echo $$ > "$LOCK.$$"   # the number is in the file before it becomes the lock: a link is made in one move, by one process only
until ln "$LOCK.$$" "$LOCK" 2>/dev/null; do
  p="$(cat "$LOCK" 2>/dev/null)"
  if [ -n "$p" ] && kill -0 "$p" 2>/dev/null; then rm -f "$LOCK.$$"; echo "another build is running in this folder (process $p); this one was not started"; exit 2; fi
  tries=$(( ${tries:-0} + 1 ))   # its process has ended: one taker at a time looks again and removes it, so a lock just made is never taken away
  if first "$LOCK.old"; then
    p="$(cat "$LOCK" 2>/dev/null)"; [ -n "$p" ] && kill -0 "$p" 2>/dev/null || rm -f "$LOCK"
    rm -f "$LOCK.old"
  elif [ $tries -gt 50 ]; then rm -f "$LOCK.$$"; echo "the lock of an earlier build cannot be taken away: remove tests/.artifacts/$(basename "$LOCK").old"; exit 2
  else sleep 0.1; fi
done
rm -f "$LOCK.$$"; trap 'rm -f "$LOCK"' EXIT
say_failures() {   # <suite> <exit>: the failing lines, each with the note under it; on GitHub as annotations (a log needs a sign-in, those do not)
  local log="$OUT/$1.log" l
  awk '/^FAIL/ || /^[A-Z]+-[0-9]+ +FAIL / {if (l != "") print l; l = $0; n = 0; next}
       l != "" && /^     +[^ ]/ && n < 3 {sub(/^ +/, ""); l = l " | " $0; n++; next}
       {if (l != "") print l; l = ""}
       END {if (l != "") print l}' "$log" | head -8 > "$OUT/$1.fails"
  # a suite that stops without a FAIL line (set -u on an unset variable, 30 Nov 2026) still names itself
  [ -s "$OUT/$1.fails" ] || printf 'exit %s with no FAIL line; last line: %s\n' "$2" "$(grep -v '^[[:space:]]*$' "$log" | tail -1 | cut -c1-200)" > "$OUT/$1.fails"
  while IFS= read -r l; do
    printf '   %s\n' "$(printf '%s' "$l" | cut -c1-300)"
    [ -z "${GITHUB_ACTIONS:-}" ] || echo "::error title=$1 ($ZONE)::$l"
  done < "$OUT/$1.fails"
}
one() {   # <suite>: runs it, writes its line
  local n="$1" a rc; a=$(date +%s)
  case "$n" in
    npm-test-install) npm run test:install > "$OUT/$n.log" 2>&1 ;;
    npm-validate) TF_BUILD_SUITES="$SUITES" npm run validate > "$OUT/$n.log" 2>&1 ;;
    faults) mkdir -p "$OUT/cases/faults"; TF_CASE_DIR="$ROOT/$OUT/cases/faults" TF_CASE_JOBS=$SPLIT_FAULTS "$BASH" tests/faults/run.sh > "$OUT/$n.log" 2>&1 ;;
    regression) mkdir -p "$OUT/cases/regression"; TF_CASE_DIR="$ROOT/$OUT/cases/regression" TF_CASE_JOBS=$SPLIT_REGRESSION "$BASH" tests/regression/run.sh > "$OUT/$n.log" 2>&1 ;;
    requirements) if [ -z "$ONLY" ]; then TF_RUN_RESULTS="$ROOT/$OUT" TF_RUN_NUMBER="$RUN" "$BASH" tests/requirements/run.sh > "$OUT/$n.log" 2>&1
                  else "$BASH" tests/requirements/run.sh > "$OUT/$n.log" 2>&1; fi ;;
    *) "$BASH" "tests/$n/run.sh" > "$OUT/$n.log" 2>&1 ;;
  esac; rc=$?
  printf '%-18s exit=%s fail_lines=%s skipped=%s secs=%s\n' "$n" "$rc" "$(grep -cE '^FAIL|^[A-Z]+-[0-9]+ +FAIL ' "$OUT/$n.log")" "$(grep -c '^skipped:' "$OUT/$n.log")" "$(( $(date +%s) - a ))" > "$OUT/$n.line"
}
worker() {   # takes the next lane nobody has taken, until none is left
  local i=0 n
  while [ $i -lt ${#LANE[@]} ]; do
    if first "$OUT/lane-$i"; then for n in ${LANE[$i]}; do one "$n"; done; fi
    i=$((i + 1))
  done
}
zone_run() {   # <zone>: 0 when everything passed
  ZONE="$1"; export TZ="$ZONE"
  OUT="tests/.artifacts/suites/$(printf '%s' "$ZONE" | tr '/' '_')"; rm -rf "$OUT"; mkdir -p "$OUT" || return 2
  local all=() s n lane members used=" " last="" t0 secs sum rc=0 p pids=() skipped="" odd
  if [ -n "$ONLY" ]; then read -r -a all <<< "$ONLY"
  else
    for s in tests/*/run.sh; do n="$(basename "$(dirname "$s")")"; all+=("$n"); done; all+=(npm-test-install npm-validate)
    if [ "$ZONE" != "$HOME_ZONE" ]; then
      members=(); for n in "${all[@]}"; do case " $ONCE " in *" $n "*) skipped="$skipped $n" ;; *) members+=("$n") ;; esac; done; all=("${members[@]}")
    fi
  fi
  SUITES="${all[*]}"
  RUN=""; if [ -f tests/results.py ]; then RUN="$(python3 tests/results.py start "$OUT")" && [ -n "$RUN" ] || { echo "the files could not be read before the run (tests/results.py)"; return 1; }; fi
  # the lanes, the longest first, so nothing long is left to start when the others are done
  LANE=(); [ -n "$ONLY" ] || case " ${all[*]} " in *" requirements "*) last=requirements; used=" requirements " ;; esac
  for n in faults regression goal; do case " ${all[*]} " in *" $n "*) LANE+=("$n"); used="$used$n " ;; esac; done
  if [ -f tests/lanes.txt ]; then
    while IFS= read -r lane; do
      case "$lane" in ''|'#'*) continue ;; esac
      members=(); for n in $lane; do case "$used" in *" $n "*) continue ;; esac; case " ${all[*]} " in *" $n "*) members+=("$n"); used="$used$n " ;; esac; done
      [ ${#members[@]} -gt 0 ] && LANE+=("${members[*]}")
    done < tests/lanes.txt
  fi
  for n in "${all[@]}"; do case "$used" in *" $n "*) ;; *) LANE+=("$n") ;; esac; done
  t0=$(date +%s)
  p=0; while [ $p -lt "$LANES" ] && [ $p -lt ${#LANE[@]} ]; do worker & pids+=($!); p=$((p + 1)); done
  trap 'kill "${pids[@]}" 2>/dev/null; exit 143' TERM INT
  for p in ${pids[@]+"${pids[@]}"}; do wait "$p"; done
  trap - TERM INT
  [ -z "$last" ] || one "$last"
  secs=$(( $(date +%s) - t0 ))
  for n in "${all[@]}"; do
    if [ ! -f "$OUT/$n.line" ]; then echo "$n did not report" | tee -a "$OUT/summary.txt"; rc=1; continue; fi
    tee -a "$OUT/summary.txt" < "$OUT/$n.line"
    grep -q ' exit=0 fail_lines=0 ' "$OUT/$n.line" || { rc=1; say_failures "$n" "$(sed -n 's/.* exit=\([0-9]*\) .*/\1/p' "$OUT/$n.line")"; }
    odd="$(grep '^skipped:' "$OUT/$n.log" | grep -vE " needs ($MAY)")"
    [ -z "$odd" ] || { rc=1; echo "   skipped, and this machine does not explain it: $(head -3 <<<"$odd" | tr '\n' ' ' | cut -c1-300)"; [ -z "${GITHUB_ACTIONS:-}" ] || echo "::error title=$n ($ZONE)::unexpected skip: $(head -1 <<<"$odd")"; }
    SKIPS=$(( SKIPS + $(grep -c '^skipped:' "$OUT/$n.log") ))
    if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::group::$n, the whole log"; cat "$OUT/$n.log"; echo "::endgroup::"; fi
  done
  [ -z "$skipped" ] || echo "not run in $ZONE, for they read no clock (they run in $HOME_ZONE):$skipped"
  if [ -n "$RUN" ] && ! python3 tests/results.py match "$OUT" "$RUN"; then rc=1; fi   # of this run, and no file changed meanwhile
  sum=$(awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^secs=/) { sub("secs=", "", $i); t += $i } } END { print t + 0 }' "$OUT/summary.txt")
  n="side by side"; [ $SERIAL -eq 1 ] && n="one by one"
  echo "all suites, $n, zone $ZONE: $(( secs / 60 )) min $(( secs % 60 )) s on the clock; the suites' own times add up to $(( sum / 60 )) min $(( sum % 60 )) s" | tee -a "$OUT/summary.txt"
  return $rc
}
RC=0; SKIPS=0
for z in "${ZONES[@]}"; do zone_run "$z" || RC=1; done
WITH="the browser cases included"; [ -n "${TF_PLAYWRIGHT_DIR:-}" ] || WITH="no browser on this machine"
[ $SKIPS -eq 0 ] || WITH="$WITH, $SKIPS case(s) skipped"
if [ $RC -ne 0 ]; then echo "THE BUILD IS RED"
elif [ -n "$ONLY" ]; then echo "GREEN, BUT ONLY A PART OF THE BUILD: $ONLY, ${ZONES[*]}, $WITH"
else echo "THE BUILD IS GREEN: every check, ${ZONES[*]}, $WITH"; fi
exit $RC
