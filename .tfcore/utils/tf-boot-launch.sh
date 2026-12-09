# tf-boot-launch.sh — sourced by tf-verify-boot.sh (30 Nov 2026): what the app under test is started from, with
# which launch arguments, and when a running copy is attached to instead of a new one started. Sourced, not run; it
# uses the boot script's write_state, set_state, tfset, winarg, $DIR, $PLATFORM and $HERE.
#
# AstroLyfe TF-067, 30 Nov 2026: Sevak's and AstroLyfe's runs built into the repository's bin/ and obj/ while the
# owner's own copy of the app ran from them. Every build the boot asks for goes to tests/.artifacts/build (tf-build.sh
# passes --artifacts-path; the Windows head's `dotnet run` gets it here), and the started app runs from there. A build
# the project published itself is adopted as it is: `start --published <exe|.app|folder>` or the test-settings key
# Verify:Published, never built. `adopt --cdp <url>` records a desktop head started by hand as mode=cdp.
# TrStudio TF-013 and TF-014, Sevak TF-013: on the Mac the boot started the app with no arguments, and a screen check
# closed a running test copy and opened the app on the owner's own library. Verify:Launch:Arguments (one string, or a
# JSON array) goes with every launch; `start --args "…"` gives the same and wins. When Verify:Launch:NeedsArguments is
# true and there are no arguments, the app is never started: a copy already running is attached to (mode as usual,
# "attach": true in the record, and `stop` leaves it running), else NONE kind=launch-args naming the two keys.

BUILD_ART="tests/.artifacts/build"
LARGS=(); LARGS_RUN=(); LNEEDS=0; ATTACH=""

launch_setup() { # LARGS from --args (LARGS_CLI) or Verify:Launch:Arguments; LARGS_RUN the same after `--`; LNEEDS
  local s="${LARGS_CLI:-}" n
  [[ -n "$s" ]] || s="$(tfset Verify:Launch:Arguments)"
  if [[ -n "${s//[[:space:]]/}" ]]; then
    tf_read_lines LARGS < <(python3 -c 'import json, shlex, sys
s = sys.argv[1].strip()
for a in (json.loads(s) if s.startswith("[") else shlex.split(s)):
    print(a)' "$s")
    [[ ${#LARGS[@]} -gt 0 ]] && LARGS_RUN=(-- "${LARGS[@]}")
  fi
  n="$(tfset Verify:Launch:NeedsArguments | tr 'A-Z' 'a-z')"
  case "$n" in true|1|yes) LNEEDS=1 ;; esac
  return 0
}
needs_refused() { [[ $LNEEDS -eq 1 && ${#LARGS[@]} -eq 0 ]]; }   # the app may not be started at all
launch_refuse() { # head project [what was looked for]: NONE kind=launch-args, exit 2
  write_state "$1" none "" "" "" "$2" "not started: the project marks the app as needing launch arguments and none are set${3:+; $3}" launch-args "$PLATFORM"
  echo "NONE head=$1 kind=launch-args reason=not started: this project marks the app as needing launch arguments (Verify:Launch:NeedsArguments is true in tests/verify/testsettings.json) and Verify:Launch:Arguments is empty${3:+; $3}. Set Verify:Launch:Arguments (for example \"--library test-verify\") or pass --args \"…\"; or start the test copy yourself with its arguments and run start again, which attaches to it"
  exit 2
}
save_launch() { # into the boot record, so tf-appium.mjs openSession() never starts the app without them
  set_state launch_args "$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1:]))' ${LARGS[@]+"${LARGS[@]}"})"
  set_state needs_args "$([[ $LNEEDS -eq 1 ]] && echo true || echo false)"
  [[ -n "$ATTACH" ]] && set_state attach true
  return 0
}
win_args() { local a out=""; for a in ${LARGS[@]+"${LARGS[@]}"}; do out+=" $(winarg "$a")"; done; printf '%s' "$out"; }

# resolve_published head: PUB = the published build to start (an .exe on Windows, an .app on a Mac), from --published
# or Verify:Published; a folder is searched for <assembly>.exe or the one .app in it. Empty when neither names one.
resolve_published() {
  local p="${PUBLISHED:-$(tfset Verify:Published)}" hit=""
  PUB=""; [[ -n "$p" ]] || return 0
  [[ "$p" =~ ^[A-Za-z]:[\\/] ]] && command -v wslpath >/dev/null 2>&1 && p="$(wslpath -u "$p" 2>/dev/null || echo "$p")"
  if [[ "$1" == windows ]]; then
    if [[ -f "$p" && "$p" == *.exe ]]; then hit="$p"
    elif [[ -d "$p" ]]; then hit="$(ls -1 "$p/$ASM.exe" 2>/dev/null || find "$p" -maxdepth 1 -name '*.exe' ! -name 'createdump.exe' | head -1)"; fi
  else
    if [[ -d "$p" && "$p" == *.app ]]; then hit="$p"
    elif [[ -d "$p" ]]; then hit="$(find "$p" -maxdepth 2 -type d -name '*.app' | head -1)"; fi
  fi
  if [[ -z "$hit" ]]; then
    write_state "$1" none "" "" "published build" "$PROJECT" "the published build $p holds no $([[ $1 == windows ]] && echo "$ASM.exe" || echo .app)" host "$PLATFORM"
    echo "NONE head=$1 kind=host reason=the published build named by --published or Verify:Published, $p, holds no $([[ $1 == windows ]] && echo "$ASM.exe" || echo .app); nothing was built or started"; exit 2
  fi
  PUB="$(cd "$(dirname "$hit")" && pwd)/$(basename "$hit")"
  [[ "$1" == windows ]] && ASM="$(basename "$PUB" .exe)"   # the process name its copies run under
  return 0
}

# plist_get <key> <.app>: a value from the app's Info.plist, or nothing. PlistBuddy asked about a file that is not
# there prints "File Doesn't Exist, Will Create: <path>" on stdout with exit 1, and that sentence went to the mac2
# session as the bundle id (la_013mb failed on every Mac, 30 Nov 2026). No file, or a failed read, is an empty value:
# the session then reads the id of the running copy itself.
plist_get() {
  local f="$2/Contents/Info.plist" v
  [[ -f "$f" ]] || return 1
  v="$(/usr/libexec/PlistBuddy -c "Print $1" "$f" 2>/dev/null)" || return 1
  printf '%s' "$v"
}
# mac_stray_refuse: with launch arguments set, a copy of the app running without them is the owner's own, on the
# owner's own data, and mac2 could hand the session that copy instead of the test copy. Then NONE kind=launch-args:
# nothing is opened beside it and nothing is quit (owner, 1 Dec 2026). Reads $APP, $BUNDLE, $LARGS; tf-appium.mjs
# strayCopies() does the looking, as it does before every session.
mac_stray_refuse() {
  [[ ${#LARGS[@]} -gt 0 ]] || return 0
  local stray why
  stray="$(TF_B="$BUNDLE" TF_P="$APP" TF_L="$(python3 -c 'import json,sys; print(json.dumps(sys.argv[1:]))' "${LARGS[@]}")" node --input-type=module -e "
import { strayCopies } from '$HERE/tf-appium.mjs';
console.log(strayCopies(process.env.TF_B, process.env.TF_P, JSON.parse(process.env.TF_L)).map((c) => c.app + (c.pid ? ' (pid ' + c.pid + ')' : '')).join(', '));" 2>/dev/null | tail -1)"
  [[ -n "$stray" ]] || return 0
  stop_appium; why="$stray is running without the project's launch arguments (${LARGS[*]}), so it is on the owner's own data"
  write_state maccatalyst none "" "" "" "$PROJECT" "not started: $why" launch-args "$PLATFORM"
  echo "NONE head=maccatalyst kind=launch-args reason=not started: $why, and a mac2 session could pick it up instead of the test copy. Nothing was opened and nothing was quit; quit that copy, then start again"
  exit 2
}
# the .app a running copy of <executable> was started from, on a Mac (empty when none runs)
mac_running() { ps -A -ww -o command= 2>/dev/null | grep -E "\.app/Contents/MacOS/${1//./\\.}( |\$)" | head -1 | sed -E 's#(\.app)/Contents/MacOS/.*#\1#'; }
# mac_ours exe: the running copy to attach to, only one built inside this project (a test copy started by hand with its
# arguments). A copy anywhere else is the owner's own, started without them (/Applications): never attached to (9 Dec).
mac_ours() { ps -A -ww -o command= 2>/dev/null | grep -E "\.app/Contents/MacOS/${1//./\\.}( |\$)" | sed -E 's#(\.app)/Contents/MacOS/.*#\1#' \
  | grep -E "^($(printf '%s' "$PWD" | sed 's/[.[\*^$()+?{|]/\\&/g')|$(pwd -P | sed 's/[.[\*^$()+?{|]/\\&/g'))/" | head -1; }

# win_attach: NeedsArguments with no arguments on the Windows head. A running copy whose web view answers on a
# DevTools port this boot would use is recorded as mode=cdp with no process of its own, so `stop` never closes it.
win_attach() {
  local h p url=""
  [[ -n "$(win_ids)" ]] || launch_refuse windows "$PROJECT" "no copy of $ASM.exe is running to attach to"
  for p in "$RELAY_PORT" "$CDP_PORT"; do for h in localhost $(ip route 2>/dev/null | awk '/default/{print $3; exit}'); do
    [[ -z "$url" ]] && curl -s -m 2 "http://$h:$p/json/version" 2>/dev/null | grep -q '"webSocketDebuggerUrl"' && url="http://$h:$p"
  done; done
  [[ -n "$url" ]] || launch_refuse windows "$PROJECT" "$ASM.exe is running but no DevTools port answers on $RELAY_PORT or $CDP_PORT; adopt it with: bash .tfcore/utils/tf-verify-boot.sh adopt --cdp <its DevTools address>"
  ATTACH=1
  write_state windows cdp "$url" "" "attached to a running copy" "$PROJECT" "" "" "$PLATFORM"
  set_state cdp_port "${url##*:}"; save_launch
  echo "BOOTED head=windows mode=cdp attach=yes url=$url project=$PROJECT image=$ASM.exe log=$LOG (a copy already running; stop leaves it running)"
  exit 0
}

# web_attach: NeedsArguments with no arguments on the web head. A copy already answering on its port is recorded with
# no process of its own (stop leaves it running); with none, nothing is started.
web_attach() {
  curl -s -o /dev/null -m 2 "http://localhost:$PORT/" 2>/dev/null || launch_refuse web "$PROJECT" "nothing answers on port $PORT to attach to"
  ATTACH=1; keyed "$PORT"
  write_state web base "http://localhost:$PORT" "" "attached to a running copy" "$PROJECT" "" "" "$PLATFORM"; save_launch
  echo "BOOTED head=web mode=base attach=yes url=http://localhost:$PORT project=$PROJECT log=$LOG (a copy already running; stop leaves it running)"
  exit 0
}

# `adopt`: a head started by hand gets a boot record like start's, so the verdict, the tests and `stop` treat it as
# booted. --port: a web head (stop stops its process). --cdp <url>: an embedded-browser desktop head reached over its
# DevTools address (AstroLyfe TF-067), recorded as head=windows mode=cdp with no process, so stop leaves it running.
boot_adopt() {
  local APORT="" APID="" AURL="" APROJ="" CDP=""
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --port) APORT="${2:-}"; shift 2 ;;
      --pid) APID="${2:-}"; shift 2 ;;
      --project) APROJ="${2:-}"; shift 2 ;;
      --cdp) CDP="${2%/}"; shift 2 ;;
      *) echo "tf-verify-boot: unknown argument $1" >&2; exit 3 ;;
    esac
  done
  if [[ -n "$CDP" ]]; then
    [[ "$CDP" =~ ^https?://[^/]+:([0-9]+)$ ]] || { echo "tf-verify-boot: adopt --cdp takes the DevTools address, http://<host>:<port>" >&2; exit 3; }
    APORT="${APORT:-${BASH_REMATCH[1]}}"
    curl -s -m 3 "$CDP/json/version" 2>/dev/null | grep -q '"webSocketDebuggerUrl"' || { echo "NONE kind=host reason=nothing answers as a DevTools endpoint at $CDP/json/version; start the app with WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--remote-debugging-port=<port> and name that address"; exit 2; }
    KEYED="$DIR/boot-$APORT.json"; LOG="$DIR/app-$APORT.log"
    write_state windows cdp "$CDP" "" "started by hand (adopted)" "$APROJ" "" "" "$PLATFORM"
    set_state adopted true; set_state attach true
    echo "BOOTED head=windows mode=cdp url=$CDP rung=adopted log=$LOG stop=\"bash .tfcore/utils/tf-verify-boot.sh stop --port $APORT\" (stop leaves a hand-started app running)"; exit 0
  fi
  [[ "$APORT" =~ ^[0-9]+$ ]] || { echo "tf-verify-boot: adopt needs --port N (the port the hand-started head listens on) or --cdp <DevTools address>" >&2; exit 3; }
  AURL="http://localhost:$APORT"
  if [[ -z "$APID" ]]; then
    command -v lsof >/dev/null 2>&1 && APID="$(lsof -t -iTCP:"$APORT" -sTCP:LISTEN 2>/dev/null | head -1)"
    [[ -z "$APID" ]] && command -v ss >/dev/null 2>&1 && APID="$(ss -ltnpH "sport = :$APORT" 2>/dev/null | grep -oE 'pid=[0-9]+' | head -1 | cut -d= -f2)"
  fi
  if [[ ! "$APID" =~ ^[0-9]+$ ]] || ! kill -0 "$APID" 2>/dev/null; then
    echo "NONE kind=host reason=no process of this machine found listening on port $APORT${APID:+ (pid $APID is not running)}; pass --pid <the head's pid>"; exit 2
  fi
  poll_http "$AURL/" 6 "$APID" || { echo "NONE kind=host reason=pid $APID is running but $AURL/ does not answer"; exit 2; }
  KEYED="$DIR/boot-$APORT.json"; LOG="$DIR/app-$APORT.log"
  write_state web base "$AURL" "$APID" "started by hand (adopted)" "$APROJ" "" "" "$PLATFORM"
  set_state adopted true
  echo "BOOTED head=web mode=base url=$AURL rung=adopted pid=$APID log=$LOG stop=\"bash .tfcore/utils/tf-verify-boot.sh stop --port $APORT\""; exit 0
}
