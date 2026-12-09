#!/usr/bin/env bash
# tests/run-all.sh — every suite, side by side (owner, 7 Dec 2026).
#
# One after another the suites took about 67 minutes on the owner's Mac; faults, regression and requirements were
# 59 of them, and each works in a scratch folder of its own. This starts every tests/<suite>/run.sh at once, each
# with its own log, waits for them all and prints one line per suite and the time the whole run took.
#
#   bash tests/run-all.sh [--tz <zone>] [--one-by-one] [--only "a b c"]
#
# Suites that share something (a fixture folder, a port) are named in one LANE and run one after another inside it;
# the lanes run side by side. --one-by-one is the old order, for comparing. Logs: tests/.artifacts/suites/<zone>/.
# Also runs `npm run test:install` (its own lane). Exit 0 all passed, 1 a suite failed.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"; cd "$ROOT" || exit 2
ZONE="${TZ:-}"; SERIAL=0; ONLY=""
while [ $# -gt 0 ]; do
  case "$1" in --tz) ZONE="${2:-}"; shift 2 ;; --one-by-one) SERIAL=1; shift ;; --only) ONLY="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;; *) echo "unknown: $1"; exit 2 ;; esac
done
[ -n "$ZONE" ] && export TZ="$ZONE"
OUT="tests/.artifacts/suites/$(printf '%s' "${ZONE:-local}" | tr '/' '_')"; rm -rf "$OUT"; mkdir -p "$OUT"
# suites that must not overlap, one lane per line; every suite not named here is a lane of its own
LANES_FILE="$ROOT/tests/lanes.txt"
ALL=(); for s in tests/*/run.sh; do ALL+=("$(basename "$(dirname "$s")")"); done; ALL+=(npm-test-install)
if [ -n "$ONLY" ]; then read -r -a ALL <<< "$ONLY"; fi
one() {   # <suite>: runs it, writes its line
  local n="$1" a rc; a=$(date +%s)
  if [ "$n" = npm-test-install ]; then npm run test:install > "$OUT/$n.log" 2>&1; else /bin/bash "tests/$n/run.sh" > "$OUT/$n.log" 2>&1; fi; rc=$?
  printf '%-18s exit=%s fail_lines=%s skipped=%s secs=%s\n' "$n" "$rc" "$(grep -c '^FAIL' "$OUT/$n.log")" "$(grep -c '^skipped:' "$OUT/$n.log")" "$(( $(date +%s) - a ))" > "$OUT/$n.line"
}
T0=$(date +%s)
if [ $SERIAL -eq 1 ]; then
  for n in "${ALL[@]}"; do one "$n"; done
else
  USED=" "; PIDS=()
  if [ -f "$LANES_FILE" ]; then
    while IFS= read -r lane; do
      case "$lane" in ''|'#'*) continue ;; esac
      MEMBERS=(); for n in $lane; do case " ${ALL[*]} " in *" $n "*) MEMBERS+=("$n"); USED="$USED$n " ;; esac; done
      [ ${#MEMBERS[@]} -gt 0 ] && { ( for n in "${MEMBERS[@]}"; do one "$n"; done ) & PIDS+=($!); }
    done < "$LANES_FILE"
  fi
  for n in "${ALL[@]}"; do case "$USED" in *" $n "*) ;; *) one "$n" & PIDS+=($!) ;; esac; done
  for p in "${PIDS[@]}"; do wait "$p"; done
fi
SECS=$(( $(date +%s) - T0 )); RC=0; SUM=0
for n in "${ALL[@]}"; do
  cat "$OUT/$n.line" 2>/dev/null || { echo "$n did not report"; RC=1; }
  grep -q ' exit=0 ' "$OUT/$n.line" 2>/dev/null || RC=1
  SUM=$(( SUM + $(sed -n 's/.* secs=\([0-9]*\).*/\1/p' "$OUT/$n.line" 2>/dev/null || echo 0) ))
done | tee "$OUT/summary.txt"
grep -q -v ' exit=0 ' "$OUT/summary.txt" && RC=1
SUM=$(awk '{ for (i = 1; i <= NF; i++) if ($i ~ /^secs=/) { sub("secs=", "", $i); t += $i } } END { print t + 0 }' "$OUT/summary.txt")
MODE="side by side"; [ $SERIAL -eq 1 ] && MODE="one by one"
echo "all suites, $MODE, zone ${ZONE:-local}: $(( SECS / 60 )) min $(( SECS % 60 )) s on the clock; the suites' own times add up to $(( SUM / 60 )) min $(( SUM % 60 )) s" | tee -a "$OUT/summary.txt"
exit $RC
