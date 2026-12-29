# tests/cases.sh — runs the cases of a suite, in order or side by side. Sourced by tests/faults/run.sh and
# tests/regression/run.sh (owner, 29 Dec 2026: one after another the faults suite alone took 13 minutes).
#
#   run_cases <suite> <case>...      runs them all, or the one named in $only; sets $fail
#
# Side by side: TF_CASE_JOBS=<n>, or --jobs <n> on the suite's own command line. The suite is started n times over (once,
# when no number is given); each copy has its own scratch folder and takes the next case nobody has taken, so every
# case runs exactly once. The first process runs none: it counts. A case that ran twice or not at all, one that said
# neither ok, FAIL nor skipped, and a name with no function behind it each fail the suite. The output is printed in
# the order of the list, whatever order they ran in.
# CASE_TOGETHER="a b|c d": cases that read what an earlier one left stay in one copy, in order.
# TF_CASE_DIR=<folder>: each case's output is kept there as <case>.out (tests/requirements reads them).
# A name that is no case of the suite is refused with exit 2: it used to print "all cases hold".
_first() {   # <file>: 0 for the one process that makes it. The shell makes it itself (O_EXCL): the mkdir of Ubuntu 26.04 tells
  ( set -C; echo $$ > "$1" ) 2>/dev/null   # both of two that race for a folder that they made it, and a case ran twice (29 Dec 2026)
}
_free_port() {   # a port nothing listens on, and that no other copy was given either
  local p i
  for i in 1 2 3 4 5 6 7 8 9 10; do
    p="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')"
    [[ -z "${TF_CASE_QUEUE:-}" ]] || _first "$TF_CASE_QUEUE/port-$p" || continue
    printf '%s\n' "$p"; return 0
  done
  return 1
}
_case_group() {   # <case> -> the name its group is taken under
  local g IFS='|'
  for g in ${CASE_TOGETHER:-}; do case " $g " in *" $1 "*) printf '%s' "${g%% *}"; return ;; esac; done
  printf '%s' "$1"
}
_case_take() {   # <case>: 0 when this copy runs it
  local g="$TF_CASE_QUEUE/taken-$(_case_group "$1")"
  _first "$g" || [[ "$(cat "$g" 2>/dev/null)" == $$ ]]
}
_case_run() {   # <case>: its output in $SCRATCH/case.out
  "$1" > "$SCRATCH/case.out" 2>&1   # judged by what it says; many end by stopping a server that is gone already, so its exit status is no verdict
  grep -qE '^(ok |FAIL|skipped:)' "$SCRATCH/case.out" || { echo "FAIL $1 — the case ended without saying ok, FAIL or skipped" >> "$SCRATCH/case.out"; fail=1; }
}
run_cases() {
  # names no case uses: a case that sets a plain `t` would change ours
  local _rc_suite="$1" _rc_t _rc_w _rc_a _rc_k _rc_known="" _rc_jobs="${TF_CASE_JOBS:-1}" _rc_pids=(); shift
  if [[ -n "$only" ]]; then
    for _rc_t in "$@"; do [[ "$_rc_t" == "$only" ]] && _rc_known=1; done
    [[ -n "$_rc_known" ]] || { echo "$_rc_suite: no case is named $only; the names are in the list at the end of tests/$_rc_suite/run.sh and its case files"; exit 2; }
    set -- "$only"; _rc_jobs=1
  fi
  if [[ -n "${TF_CASE_QUEUE:-}" ]]; then   # a copy: it runs cases and leaves each one's output
    for _rc_t in "$@"; do
      declare -F "$_rc_t" >/dev/null || continue
      _case_take "$_rc_t" || continue
      _rc_a=$(date +%s); _case_run "$_rc_t"
      cp "$SCRATCH/case.out" "$TF_CASE_QUEUE/$_rc_t.out"; echo "$(( $(date +%s) - _rc_a )) $_rc_t" >> "$TF_CASE_QUEUE/ran"
    done
    exit "$fail"
  fi
  mkdir -p "$SCRATCH/queue" || return 1
  for ((_rc_w = 1; _rc_w <= _rc_jobs; _rc_w++)); do
    TF_CASE_QUEUE="$SCRATCH/queue" "$BASH" "$0" ${only:+"$only"} > "$SCRATCH/queue/copy-$_rc_w.log" 2>&1 & _rc_pids+=($!)
  done
  trap 'kill "${_rc_pids[@]}" 2>/dev/null; exit 143' TERM INT
  for _rc_w in "${_rc_pids[@]}"; do wait "$_rc_w" || fail=1; done
  trap - TERM INT
  for _rc_t in "$@"; do
    declare -F "$_rc_t" >/dev/null || { bad "$_rc_t" "the list names it and no function has that name"; continue; }
    _rc_k="$(awk -v c="$_rc_t" '$2 == c' "$SCRATCH/queue/ran" 2>/dev/null | grep -c .)"
    if [[ "$_rc_k" -ne 1 || ! -f "$SCRATCH/queue/$_rc_t.out" ]]; then bad "$_rc_t" "the case ran $_rc_k time(s), not once"; continue; fi
    cat "$SCRATCH/queue/$_rc_t.out"; grep '^skipped:' "$SCRATCH/queue/$_rc_t.out" >> "$SCRATCH/skipped"
    grep -q '^FAIL' "$SCRATCH/queue/$_rc_t.out" && fail=1
    [[ -z "${TF_CASE_DIR:-}" ]] || cp "$SCRATCH/queue/$_rc_t.out" "$TF_CASE_DIR/$_rc_t.out" || fail=1
  done
  cat "$SCRATCH"/queue/copy-*.log | grep -v '^#' | head -20   # what a copy said outside its cases
  [[ "$_rc_jobs" -gt 1 ]] && echo "# ${_rc_jobs} side by side; the slowest: $(sort -rn "$SCRATCH/queue/ran" 2>/dev/null | head -8 | awk '{printf "%s%s %ss", (NR > 1 ? ", " : ""), $2, $1}')"
  _rc_k="$(grep -c . "$SCRATCH/skipped" 2>/dev/null)"
  [[ "${_rc_k:-0}" -gt 0 ]] && echo "# ${_rc_k} case(s) skipped, counted as skipped and not as passed: $(sed -E 's/^skipped: ([^ ]+) — needs ([^(]*[^ (]).*/\1 (\2)/' "$SCRATCH/skipped" | paste -s -d ' ' -)"
  return 0
}
