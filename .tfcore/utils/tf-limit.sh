# tf-limit.sh — every long step has a time limit of its own (owner, 12 Dec 2026). Sourced, not run.
#   source "$HERE/tf-limit.sh"
#   tf_self_limit <step> "$@"     near the top of a script: runs the rest of it again under <step>'s limit, once
#   tf_limit_secs <step>          the limit in seconds (0: none)
#   tf_limited <step> -- cmd...   runs cmd under <step>'s limit
# The limits are minutes, under `timeLimits:` in .tfcore/core-config.yaml; TF_LIMIT_<STEP> (seconds, the step's name
# in capitals) overrides one, for the self-tests. A step that reaches its limit is ended with everything it started
# and says so in one line, "STOPPED <step> at its time limit (<n> min)", exit 124, and the line is kept in
# tests/.artifacts/verify/limits.txt for the verdict: a step that ran out of time is reported as that, never as a hang
# (project A TF-093: the test-users check ran for hours and nothing said why). Each step keeps its own limit inside
# another's (12 Dec 2026: a screen check run by the faults suite, itself a limited step of the release check, ran with
# none); only a script's own re-run under its limit (TF_LIMITED="<step>:<script>") does not limit itself again.
source "$(dirname "${BASH_SOURCE[0]}")/tf-portable.sh"
TF_LIMIT_DEFAULTS="build=20 unitTests=25 browserTests=40 boot=15 screens=40 macStart=10 assets=10 mockup=25 verdict=5 testUsers=5 appiumWait=30 macFront=2 faults=45 releaseStep=45 releaseCheck=240"
tf_limit_secs() {
  local step="$1" up v
  up="$(printf '%s' "$step" | tr '[:lower:]' '[:upper:]')"
  eval "v=\${TF_LIMIT_$up:-}"
  [[ -n "$v" ]] && { printf '%s\n' "$v"; return 0; }
  python3 - "$step" "$TF_LIMIT_DEFAULTS" <<'PY' 2>/dev/null || printf '0\n'
import os, re, sys
step, defaults = sys.argv[1], dict(x.split("=") for x in sys.argv[2].split())
mins = defaults.get(step, defaults["releaseStep"])
p = os.path.join(os.getcwd(), ".tfcore", "core-config.yaml")
if os.path.isfile(p):
    m = re.search(r"(?m)^timeLimits:[ \t]*\n((?:[ \t]+.*\n?)*)", open(p, encoding="utf-8").read())
    k = m and re.search(r"(?m)^[ \t]+%s:[ \t]*([0-9.]+)" % re.escape(step), m.group(1))
    if k:
        mins = k.group(1)
print(int(float(mins) * 60))
PY
}
tf_limit_say() {   # <step> <secs> [what]
  local line m=$(( $2 / 60 ))
  line="STOPPED $1 at its time limit ($([[ $m -gt 0 ]] && echo "$m min" || echo "$2 s"); timeLimits.$1 in .tfcore/core-config.yaml)${3:+: $3}. It was ended, with what it started; it did not hang."
  line="$line run=${TF_TEST_RUN:-none} step=${TF_TEST_STEP:-$1}"
  printf '%s\n' "$line"
  mkdir -p tests/.artifacts/verify 2>/dev/null && printf '%s %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$line" >> tests/.artifacts/verify/limits.txt 2>/dev/null
  return 0
}
tf_timer() {
  # A separate timer result, never a guess based on the child's exit code.
  local marker rc
  marker="$(mktemp "${TMPDIR:-.}/tf-limit.XXXXXXXX")" || return 2
  python3 -c '
import os,signal,subprocess,sys
mark,secs,*args=sys.argv[1:]
p=subprocess.Popen(args,start_new_session=True)
def stop(*_):
    try: os.killpg(p.pid,signal.SIGTERM)
    except OSError: pass   # gone, or (macOS) dead and not collected yet: "not permitted"
    try: p.wait(timeout=1)
    except subprocess.TimeoutExpired: pass
    try: os.killpg(p.pid,signal.SIGKILL)
    except OSError: pass   # gone, or (macOS) dead and not collected yet: "not permitted"
    sys.exit(124)
signal.signal(signal.SIGTERM,stop)
try: sys.exit(p.wait(timeout=int(secs)))
except subprocess.TimeoutExpired:
    with open(mark,"w") as f: f.write("expired")
    stop()
' "$marker" "$2" "${@:3}"
  rc=$?
  if [[ -s "$marker" ]]; then tf_limit_say "$1" "$2" "$(basename "$3")"; rc=124; fi   # it ran out of time, whatever ending it said
  rm -f "$marker"
  return "$rc"
}
tf_limited() {   # <step> -- cmd...
  local step="$1" secs rc; shift; [[ "${1:-}" == "--" ]] && shift
  secs="$(tf_limit_secs "$step")"
  if [[ ! "$secs" =~ ^[0-9]+$ || "$secs" -eq 0 ]]; then "$@"; return $?; fi
  tf_timer "$step" "$secs" "$@"
}
tf_self_limit() {   # <step> "$@": returns at once inside a limit; else runs this script again under the limit and exits
  local step="$1" secs rc; shift
  [[ "${TF_LIMITED:-}" == "$step:$0" ]] && return 0
  secs="$(tf_limit_secs "$step")"
  [[ "$secs" =~ ^[0-9]+$ && "$secs" -gt 0 ]] || return 0
  ( export TF_LIMITED="$step:$0"; tf_timer "$step" "$secs" bash "$0" "$@" ); rc=$?
  exit $rc
}

tf_test_inputs() {
  python3 - "$HERE" "$@" <<'PY'
import sys,runpy
check=runpy.run_path(sys.argv[1]+"/tf-verify-verdict.py")["test_result"]
for name in sys.argv[2:]: check(name)
PY
}
