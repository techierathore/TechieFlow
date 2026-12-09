#!/usr/bin/env bash
# tf-run-env.sh — the environment every command of a run gets, so the tools it starts keep their temporary files inside
# the project (owner, 29 Nov 2026: about 115 MB in the system temp folder, a build cache under the user's Library).
#
#   bash .tfcore/utils/tf-run-env.sh [<root>]           export lines, for the shell (Claude Code's CLAUDE_ENV_FILE, tf-goal.sh)
#   bash .tfcore/utils/tf-run-env.sh --json [<root>]    the same as a JSON object (the OpenCode plugin's shell.env)
#
# TMPDIR, TMP and TEMP point at <root>/tests/.artifacts/tmp, and npm's and pip's caches sit under it; .NET is told not
# to write its first-run, telemetry and developer-certificate files. On WSL with the project on a Windows drive TMPDIR
# stays /tmp (that drive holds no socket files) and only the Windows tools get the project's (WSLENV TMP/p:TEMP/p). With the owner's screen switch on
# (tf-screen.sh) TF_OWNER_SCREEN=1 is set and, on Linux, DISPLAY and WAYLAND_DISPLAY are cleared, so a browser that
# is not headless cannot open a window on WSLg. Writes <root>/.tfcore/.session/run-env.sh, which tells guard-run.sh
# that $TMPDIR is inside the project. The session-start hook and the OpenCode plugin run it once per session.
set -u
JSON=0
[[ "${1:-}" == "--json" ]] && { JSON=1; shift; }
ROOT="${1:-${TF_PROJECT_DIR:-${CLAUDE_PROJECT_DIR:-$PWD}}}"
ROOT="$(cd "$ROOT" 2>/dev/null && pwd)" || exit 0
T="$ROOT/tests/.artifacts/tmp"
mkdir -p "$T" "$ROOT/.tfcore/.session" 2>/dev/null || exit 0
# WSL with the project on a Windows drive: that drive cannot hold the socket files Linux tools make in their temp folder
# (Chrome stops at start, case lk_040), so Linux tools keep the system's and TMPDIR says so; the Windows tools a run
# starts (dotnet.exe) get the project's through TMP and TEMP (WSLENV). Everywhere else all three point inside.
LT="$T"
if [[ "$ROOT" == /mnt/[a-z]/* ]] && grep -qi microsoft /proc/version 2>/dev/null; then
  LT=/tmp
  case ":${WSLENV:-}:" in *:TMP/p:*) ;; *) WSLV="${WSLENV:+$WSLENV:}TMP/p:TEMP/p" ;; esac
fi
VARS=("TMPDIR=$LT" "TMP=$T" "TEMP=$T" "npm_config_cache=$T/npm-cache" "PIP_CACHE_DIR=$T/pip-cache"
      "DOTNET_CLI_TELEMETRY_OPTOUT=1" "DOTNET_NOLOGO=1" "DOTNET_SKIP_FIRST_TIME_EXPERIENCE=1"
      "DOTNET_GENERATE_ASPNET_CERTIFICATE=false" "TF_RUN_ENV=$ROOT")
[[ -n "${WSLV:-}" ]] && VARS+=("WSLENV=$WSLV")
SCREEN=0
bash "$(dirname "${BASH_SOURCE[0]}")/tf-screen.sh" status >/dev/null 2>&1 && SCREEN=1
if [[ $SCREEN -eq 0 ]]; then
  VARS+=("TF_OWNER_SCREEN=0")   # off by tf-screen.sh off: the session's commands do not inherit a 1 from its start
else
  VARS+=("TF_OWNER_SCREEN=1")
  [[ "$(uname -s)" == Linux ]] && VARS+=("DISPLAY=" "WAYLAND_DISPLAY=")
fi
LINES=""
for v in "${VARS[@]}"; do LINES+="export ${v%%=*}=$(printf '%q' "${v#*=}")"$'\n'; done
# every later command makes the folder again before it runs: a sweep or a clean-up that removed it broke each build
# after it ("Failed to create a temporary folder", TrBlazeUI TF-007)
LINES+="mkdir -p $(printf '%q' "$T") 2>/dev/null"$'\n'
printf '%s' "$LINES" > "$ROOT/.tfcore/.session/run-env.sh" 2>/dev/null
if [[ $JSON -eq 1 ]]; then
  python3 -c 'import json,sys; print(json.dumps(dict(a.split("=", 1) for a in sys.argv[1:])))' "${VARS[@]}"
else
  printf '%s' "$LINES"
fi
