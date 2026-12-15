#!/usr/bin/env bash
# tf-long.sh — run a command that takes longer than one ten-minute tool call (a full test suite) to its end,
# and read its result (Sevak TF-061, 2026-11-28).
#
#   bash .tfcore/utils/tf-long.sh start <name> -- <command ...>   # starts it in a session of its own; returns at once
#   bash .tfcore/utils/tf-long.sh wait  <name> [--max <seconds>]  # waits in the foreground (default 540 s)
#   bash .tfcore/utils/tf-long.sh status [<name>]                 # what is running or finished, one line each
#   bash .tfcore/utils/tf-long.sh stop  <name>                    # ends the run and everything it started
#
# Why: in YOLO the build guard refuses a build or test started in the background (run_in_background, nohup,
# a trailing &), because a turn that ends "waiting for it" loses the job. A suite longer than ten minutes then
# could not run at all: the foreground call was cut at ten minutes and the test process went on unseen.
# `start` runs the command in a new session, so the end of a tool call does not end it; `wait` is a foreground
# call that reads it until it ends or --max passes. The agent calls `wait` again until it prints DONE, and never
# ends the turn on RUNNING. Nothing here is a background job of the agent's shell, so the guard lets both through.
#
# Files: tests/.artifacts/long/<name>/ (cmd.sh, log, pid, started, exit, ended). The log is the command's own
# output; the last PASS / FAIL / NOT-RUN line in it (tf-build.sh's verdict) is printed with the result.
# Exit codes of `wait`: the command's own exit code when it has ended; 3 still running (call wait again);
# 4 no such run; 5 the run died without an exit code (killed, or the machine slept). Python 3 standard library.
set -u
DIR_ROOT="${TF_LONG_DIR:-tests/.artifacts/long}"
usage() { sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'; exit 4; }
cmd="${1:-}"; shift || true
name="${1:-}"
[[ "$cmd" == status && -z "$name" ]] || { [[ -n "$name" ]] || usage; shift; }
[[ -z "$name" || "$name" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "tf-long: a name is letters, digits, . _ - only" >&2; exit 4; }
D="$DIR_ROOT/$name"
alive() { local p; p="$(cat "$1/pid" 2>/dev/null)"; [[ -n "$p" ]] && kill -0 "$p" 2>/dev/null; }
secs() { python3 -c 'import sys,time,datetime as d; s=d.datetime.strptime(sys.argv[1],"%Y-%m-%dT%H:%M:%SZ").replace(tzinfo=d.timezone.utc); print(int(time.time()-s.timestamp()))' "$1"; }
mins() { printf '%dm %02ds' $(($1 / 60)) $(($1 % 60)); }
verdict() { grep -E '^(PASS|FAIL|NOT-RUN)( |$)' "$1/log" 2>/dev/null | tail -1; }

case "$cmd" in
start)
  [[ "${1:-}" == "--" ]] && shift
  [[ $# -gt 0 ]] || usage
  if [[ -d "$D" ]] && alive "$D" && [[ ! -f "$D/exit" ]]; then
    echo "tf-long: $name is already running (pid $(cat "$D/pid")); wait for it: bash .tfcore/utils/tf-long.sh wait $name" >&2; exit 4
  fi
  # under tests/.artifacts the framework's clean-up tool removes the old run (owner, 11 Dec 2026); TF_LONG_DIR elsewhere: rm
  case "$D" in /*) A="$D" ;; *) A="$PWD/$D" ;; esac
  case "/$D/" in */tests/.artifacts/*) bash "$(dirname "${BASH_SOURCE[0]}")/tf-clean.sh" "$A" >/dev/null || exit 4 ;;
                 *) rm -rf "$D" ;; esac
  mkdir -p "$D"
  { printf 'cd %q || exit 4\n' "$PWD"; printf '%q ' "$@"; printf '\n'; } > "$D/cmd.sh"
  date -u +%Y-%m-%dT%H:%M:%SZ > "$D/started"
  # a new session of its own: the end of this tool call, and its process group, do not reach it
  python3 - "$D" <<'PY'
import os, sys
d = os.path.abspath(sys.argv[1])
if os.fork():
    sys.exit(0)
os.setsid()
log = os.open(os.path.join(d, "log"), os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o644)
nul = os.open(os.devnull, os.O_RDONLY)
os.dup2(nul, 0); os.dup2(log, 1); os.dup2(log, 2)
open(os.path.join(d, "pid"), "w").write(str(os.getpid()))
script = ('bash "$1/cmd.sh"; rc=$?; echo $rc > "$1/exit.tmp"; mv "$1/exit.tmp" "$1/exit"; '
          'date -u +%Y-%m-%dT%H:%M:%SZ > "$1/ended"')
os.execvp("bash", ["bash", "-c", script, "tf-long", d])
PY
  for _ in 1 2 3 4 5 6 7 8 9 10; do [[ -s "$D/pid" ]] && break; sleep 0.2; done
  echo "STARTED $name (pid $(cat "$D/pid" 2>/dev/null)) — log $D/log"
  echo "next: bash .tfcore/utils/tf-long.sh wait $name   (again on RUNNING; never end the turn on RUNNING)"
  ;;
wait)
  max=540
  [[ "${1:-}" == "--max" ]] && { max="${2:-540}"; shift 2; }
  [[ -d "$D" ]] || { echo "NO-RUN $name — nothing started under that name ($D)"; exit 4; }
  waited=0; next=60
  while [[ ! -f "$D/exit" ]]; do
    if ! alive "$D"; then
      sleep 1; [[ -f "$D/exit" ]] && break
      echo "DIED $name after $(mins "$(secs "$(cat "$D/started")")") — no exit code (stopped, killed or the machine slept); log $D/log"
      tail -n 15 "$D/log" 2>/dev/null; exit 5
    fi
    if [[ $waited -ge $max ]]; then
      echo "RUNNING $name for $(mins "$(secs "$(cat "$D/started")")") — last line: $(tail -n 1 "$D/log" 2>/dev/null | cut -c1-160)"
      echo "next: bash .tfcore/utils/tf-long.sh wait $name"
      exit 3
    fi
    if [[ $waited -ge $next ]]; then echo "... $name running $(mins "$(secs "$(cat "$D/started")")"): $(tail -n 1 "$D/log" 2>/dev/null | cut -c1-120)"; next=$((next + 60)); fi
    sleep 2; waited=$((waited + 2))
  done
  rc="$(cat "$D/exit")"
  took=$(( $(secs "$(cat "$D/started")") - $(secs "$(cat "$D/ended" 2>/dev/null || cat "$D/started")") ))
  echo "DONE $name exit $rc after $(mins "$took") — log $D/log"
  v="$(verdict "$D")"; [[ -n "$v" ]] && echo "$v"
  tail -n 15 "$D/log"
  exit "$rc"
  ;;
status)
  for d in "$DIR_ROOT"/${name:-*}; do
    [[ -d "$d" ]] || continue
    n="$(basename "$d")"
    if [[ -f "$d/exit" ]]; then echo "done    $n exit $(cat "$d/exit") ended $(cat "$d/ended" 2>/dev/null) $(verdict "$d")"
    elif alive "$d"; then echo "running $n since $(cat "$d/started") ($(mins "$(secs "$(cat "$d/started")")"))"
    else echo "died    $n started $(cat "$d/started" 2>/dev/null), no exit code"; fi
  done
  ;;
stop)
  [[ -d "$D" ]] || { echo "NO-RUN $name"; exit 4; }
  p="$(cat "$D/pid" 2>/dev/null)"
  # a step under its time limit runs in a process group of its own (tf_timeout): those groups end too (12 Dec 2026)
  gs="$([[ -n "$p" ]] && ps -A -o pid=,ppid=,pgid= | awk -v r="$p" '{par[$1]=$2; grp[$1]=$3} END {for (x in par) {y=x; n=0; while (y != r && y > 1 && n++ < 64) y=par[y]; if (y == r) print grp[x]}}' | sort -u)"
  [[ -n "$p" ]] && kill -TERM -- "-$p" 2>/dev/null
  for g in $gs; do [[ "$g" != "$p" ]] && kill -TERM -- "-$g" 2>/dev/null; done
  echo "STOPPED $name (session $p)"
  ;;
*) usage ;;
esac
