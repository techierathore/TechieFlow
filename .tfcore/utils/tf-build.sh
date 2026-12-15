#!/usr/bin/env bash
# tf-build.sh — build, test or run a .NET target on whatever host this is, trying the
# invocation rungs in order and stopping at the first that works (Sitting 4b, 2026-09-05;
# replaces the prose ladder build-invocation-ladder.md §0 to §C).
#
#   bash .tfcore/utils/tf-build.sh [build] [<target>] [-- <extra dotnet args>]
#   bash .tfcore/utils/tf-build.sh test  [<target>] [-- <extra dotnet args>]
#   bash .tfcore/utils/tf-build.sh run   <project>  [-- <extra dotnet args>]
#   bash .tfcore/utils/tf-build.sh publish <project> -- -o <dir> [-c <config>]   # tf-verify-boot.sh's
#   bash .tfcore/utils/tf-build.sh probe                 # print the platform and the rungs, run nothing
#   bash .tfcore/utils/tf-build.sh --print [build|test]  # print the command this repository uses, run nothing
#
# <target> is a .sln, .slnx or .csproj relative to the current folder (default: the one
# solution or project found here). Output goes to tests/.artifacts/build/<UTC time>.log.
# Every build, test, publish and run writes its bin/ and obj/ under tests/.artifacts/build (dotnet
# --artifacts-path, .NET SDK 8 or later; the Windows form of the path on the Windows rungs), never into the
# project's own bin/ and obj/: Sevak's and AstroLyfe's runs built there while the owner's own copy of the
# app ran from them and held them (AstroLyfe TF-067, 30 Nov 2026). An SDK older than 8 is NOT-RUN, naming
# that. `--print` shows the command a person types, without the framework's folder.
#
# Prints ONE verdict line the agent copies into the status log row:
#   PASS  built on wsl via cmd.exe /c dotnet (rung 4) — 0 warnings
#   FAIL  real compile errors on wsl via ~/.dotnet/dotnet (rung 2): 3 CS errors, first: …
#   NOT-RUN no rung could run dotnet on wsl; tried: dotnet, ~/.dotnet/dotnet, cmd.exe, winrun, powershell.exe
# Before a build or test, the changed test files go through tf-test-users-check.py (FW-001): a test
# that creates an account on a shared AppManager is a FAIL line, exit 1, like a compile error.
# Exit 0 PASS · 1 FAIL (the code is wrong: fix it) · 2 NOT-RUN (the host is wrong: never a
# project blocker; say which rungs were tried).
# Extra arguments holding anything but plain characters (a test filter with a space, |, a quote) reach
# dotnet on the Windows rungs in a file, one argument a line (`dotnet test <target> @file`), so no shell
# splits them. Arguments dotnet refuses are FAIL, exit 1, and no other rung is tried (Lekhak TF-044).
#
# Rungs by host (docs/TechieFlow-How-It-Works.md; build-invocation-ladder.md §D keeps the
# runtime-driver table, which this script does not replace):
#   macOS / native Linux / native Windows:  dotnet
#   WSL, no MAUI head in the target:        dotnet · ~/.dotnet/dotnet · winrun · cmd.exe /c dotnet · powershell.exe dotnet
#   WSL, a MAUI head in the target:         cmd.exe /c dotnet · winrun · powershell.exe dotnet   (workloads live Windows-side)
#   OpenCode Docker (TF_OPENCODE_DOCKER=1 or winrun + TF_WINDOWS_APP_PATH): MAUI → winrun; else dotnet
# A workload / SDK-missing error (NETSDK1178, Microsoft.iOS/Android/MacCatalyst.Sdk, Workload ID,
# WindowsAppSDK, command not found) means the wrong rung: the next one is tried, nothing is logged
# as a blocker. A CS#### error means the code is wrong: the rung stays and the script exits 1.
# A locked output file (MSB3021, MSB3027, "being used by another process") is neither: the same
# rung waits and tries again, then says NOT-RUN naming the lock; it never falls to the next rung
# (TF-035). On WSL a build that changes side -- a WSL rung, then a Windows one, over the same obj/,
# in this run or since the last -- first clears obj/**/scopedcss: a Blazor build names each scoped
# stylesheet by a hash of the path, the two sides hash differently, and the incremental target
# kept the old names, so every page's own styles stopped applying (TfLens, 2026-09-11).
# One build, test or publish at a time per repository: a second one waits for the first
# (tests/.artifacts/build/.lock names who holds it). Builders side by side each rebuilt the same
# obj/ under the others: a running app lost its stylesheet or its process, and a publish carried a
# dll older than its own source (TF-043). A lock whose process has gone is taken over.
# On WSL a WSL-side rung that fails with Razor (RZ) errors shuts the build servers down and runs once
# more before it reports anything: a stale compiler server gave them on unchanged files (Chatur TF-024).
set -u
# mapfile and the other bash-4 / GNU-only spellings go through the shim (a stock Mac has bash 3.2).
source "$(dirname "${BASH_SOURCE[0]}")/tf-portable.sh"
source "$(dirname "${BASH_SOURCE[0]}")/tf-limit.sh"; tf_self_limit build "$@"   # its time limit (owner, 12 Dec 2026)

MODE="build"; TARGET=""; EXTRA=(); PRINT=0
[[ "${1:-}" == "--print" ]] && { PRINT=1; shift; }   # print the resolved command, run nothing (TfLens TF-049)
case "${1:-}" in
  build|test|run|publish|probe) MODE="$1"; shift ;;
esac
while [[ $# -gt 0 ]]; do
  if [[ "$1" == "--" ]]; then shift; EXTRA=("$@"); break; fi
  if [[ "$1" == "--print" ]]; then PRINT=1; shift; continue; fi
  TARGET="$1"; shift
done

# ---- platform -------------------------------------------------------------------------
PLATFORM="linux"
U="$(uname -s 2>/dev/null || echo windows)"
if [[ "$U" == Darwin* ]]; then PLATFORM="macos"
elif [[ "$U" == Linux* ]]; then
  if grep -qiE "microsoft|wsl" /proc/version 2>/dev/null; then PLATFORM="wsl"
  elif [[ "${TF_OPENCODE_DOCKER:-}" == "1" ]] || { [[ -x /usr/local/bin/winrun ]] && [[ -n "${TF_WINDOWS_APP_PATH:-}" ]]; }; then PLATFORM="docker"
  fi
elif [[ "$U" == windows || "$U" == MINGW* || "$U" == MSYS* || "$U" == CYGWIN* ]]; then PLATFORM="windows"
fi
PLATFORM="${TF_BUILD_PLATFORM:-$PLATFORM}"   # the self-tests only
# a unit test cannot write to the project's own git repository (Chatur TF-037); the Windows rungs are not covered
if [[ "$MODE" == test ]]; then source "$(dirname "${BASH_SOURCE[0]}")/tf-test-guard.sh"; tf_test_guard "$PWD"; fi

# ---- target ---------------------------------------------------------------------------
if [[ -z "$TARGET" && "$MODE" != "probe" ]]; then
  tf_read_lines CANDS < <(ls -1 *.slnx *.sln 2>/dev/null; ls -1 *.csproj 2>/dev/null)
  if [[ ${#CANDS[@]} -eq 1 ]]; then TARGET="${CANDS[0]}"
  elif [[ ${#CANDS[@]} -gt 1 ]]; then echo "NOT-RUN more than one solution or project here; name one: ${CANDS[*]}"; exit 2
  fi
fi

# ---- does the target include a MAUI head? ----------------------------------------------
maui=0
projects=()
if [[ -n "$TARGET" ]]; then
  case "$TARGET" in
    *.csproj) projects=("$TARGET") ;;
    *.sln)  tf_read_lines projects < <(grep -oE '"[^"]+\.csproj"' "$TARGET" 2>/dev/null | tr -d '"' | tr '\\' '/') ;;
    *.slnx) tf_read_lines projects < <(grep -oE 'Path="[^"]+\.csproj"' "$TARGET" 2>/dev/null | sed 's/Path="//; s/"$//' | tr '\\' '/') ;;
  esac
  base="$(dirname "$TARGET")"
  for p in ${projects[@]+"${projects[@]}"}; do   # the +form: an empty array under set -u (bash 3.2)
    f="$p"; [[ -f "$f" ]] || f="$base/$p"
    [[ -f "$f" ]] || continue
    if grep -qiE '<UseMaui>[[:space:]]*true|Microsoft\.NET\.Sdk\.Maui|net[0-9.]+-(android|ios|maccatalyst|windows10)' "$f"; then maui=1; fi
  done
fi

# ---- rungs -----------------------------------------------------------------------------
rungs=()
case "$PLATFORM" in
  macos|linux|windows) rungs=("dotnet") ;;
  docker) if [[ $maui -eq 1 ]]; then rungs=("winrun"); else rungs=("dotnet" "winrun"); fi ;;
  wsl)
    if [[ $maui -eq 1 ]]; then rungs=("cmd.exe" "winrun" "powershell.exe")
    else rungs=("dotnet" "$HOME/.dotnet/dotnet" "winrun" "cmd.exe" "powershell.exe"); fi ;;
esac

if [[ "$MODE" == "probe" ]]; then
  echo "platform: $PLATFORM · target: ${TARGET:-none} · maui head: $([[ $maui -eq 1 ]] && echo yes || echo no)"
  echo "rungs, in order: ${rungs[*]}"
  exit 0
fi
[[ -z "$TARGET" && "$MODE" != "run" ]] && { echo "NOT-RUN no .sln, .slnx or .csproj here; name the target"; exit 2; }

# ---- test-users: a changed test never creates an account on a shared AppManager (FW-001) ----------
# The builder's changed and new test files (git, read-only) are scanned before anything is built: a test
# that registers an account or builds an address at run time fails the build line, and each row it
# belongs to gets a gate record on gate test-users. TF_TEST_USERS=0 skips it (the self-tests only).
if [[ ( "$MODE" == "build" || "$MODE" == "test" ) && $PRINT -eq 0 && "${TF_TEST_USERS:-1}" != "0" && "${TF_TEST_TOGETHER:-0}" != "1" ]]; then
  tu_out="$(python3 "$(dirname "${BASH_SOURCE[0]}")/tf-test-users-check.py" --changed --emit build-phase 2>&1)"; tu_rc=$?
  if [[ $tu_rc -eq 1 ]]; then
    grep -E '^FAIL  [^ ]+:[0-9]+ ' <<<"$tu_out" | head -10
    echo "FAIL  test-users: $(grep -E '^FAIL  test-users' <<<"$tu_out" | sed 's/^FAIL  test-users — //')"
    grep -E '^telemetry:' <<<"$tu_out"
    exit 1
  fi
fi

# ---- test on a solution: one test project at a time (TechieRag TF-004) ----------------------------
# `dotnet test <solution>` runs every test project at once. On a 7.8 GB WSL machine TechieRag's local-
# model tests took the memory while TechieRag.Tests walked folders, and a test that passes alone failed
# with "Cannot allocate memory", twice in one day. Each test project now runs on its own, through this
# same script, and the verdicts are merged into one line naming one joined log: FAIL if any failed
# (naming which), else NOT-RUN if any could not run, else PASS. TF_TEST_TOGETHER=1 runs them together.
if [[ "$MODE" == "test" && "${TF_TEST_TOGETHER:-0}" != "1" && "$TARGET" == *.sln* ]]; then
  tests=()
  for p in ${projects[@]+"${projects[@]}"}; do
    f="$p"; [[ -f "$f" ]] || f="$base/$p"
    [[ -f "$f" ]] || continue
    grep -qiE 'Microsoft\.NET\.Test\.Sdk|<IsTestProject>[[:space:]]*true|"(xunit|xunit\.v3|NUnit|MSTest(\.TestFramework)?|TUnit)"|Include="(xunit|xunit\.v3|NUnit|MSTest|TUnit)' "$f" && tests+=("$f")
  done
  if [[ ${#tests[@]} -gt 1 ]]; then
    if [[ $PRINT -eq 1 ]]; then
      for t in "${tests[@]}"; do echo "dotnet test $t ${EXTRA[*]:-}"; done; exit 0
    fi
    mkdir -p tests/.artifacts/build
    JOINED="tests/.artifacts/build/$(date -u +%Y%m%dT%H%M%SZ)-test-split-$$.log"; : > "$JOINED"
    fails=(); notrun=(); passed=0; lines=(); pass=()
    [[ ${#EXTRA[@]} -gt 0 ]] && pass=(-- "${EXTRA[@]}")
    for t in "${tests[@]}"; do
      out="$(TF_TEST_TOGETHER=1 bash "${BASH_SOURCE[0]}" test "$t" ${pass[@]+"${pass[@]}"} 2>&1)"
      v="$(grep -m1 -E '^(PASS|FAIL|NOT-RUN)' <<<"$out")"
      [[ "$v" == *"refused its arguments"* ]] && { echo "$v"; exit 1; }   # the other projects would be refused the same
      lg="$(sed -n 's/.*log \(tests\/\.artifacts\/build\/[^ ;]*\).*/\1/p' <<<"$v" | head -1)"
      { echo "### test project: $t"; [[ -n "$lg" && -f "$lg" ]] && cat "$lg" || echo "$out"; } >> "$JOINED"
      lines+=("  $(basename "$t" .csproj): $v")
      case "$v" in PASS*) passed=$((passed+1)) ;; FAIL*) fails+=("$(basename "$t" .csproj)") ;; *) notrun+=("$(basename "$t" .csproj)") ;; esac
    done
    if [[ ${#fails[@]} -gt 0 ]]; then
      echo "FAIL  tests failed in ${fails[*]} (${#tests[@]} test projects, each run on its own; $passed passed); log $JOINED"; rc=1
    elif [[ ${#notrun[@]} -gt 0 ]]; then
      echo "NOT-RUN ${notrun[*]} could not run (${#tests[@]} test projects, each run on its own; $passed passed); log $JOINED"; rc=2
    else
      echo "PASS  test on $PLATFORM — ${#tests[@]} test projects, each run on its own, all passed; log $JOINED"; rc=0
    fi
    printf '%s\n' "${lines[@]}"
    exit $rc
  fi
fi

# ---- the dotnet verb -------------------------------------------------------------------
verb="$MODE"
args=("$verb")
[[ -n "$TARGET" ]] && args+=("$TARGET")
[[ "$MODE" == "run" ]] && args=("run" "--project" "$TARGET")
lead=${#args[@]}   # the verb and the target: --artifacts-path goes after them, before the caller's arguments
# Lekhak TF-044: a double quote in a test filter goes as %22, which MSBuild reads back as the quote. dotnet
# hands the filter on as -property:VSTestTestCaseFilter="…" and a quote inside it ended the value there
# (MSB4177 on dotnet 10, with no shell between). An argument holding a line break can go on no command line.
xa=(); prev=""
for a in ${EXTRA[@]+"${EXTRA[@]}"}; do [[ "$prev" == --filter ]] && a="${a//\"/%22}"; xa+=("$a"); prev="$a"; done
[[ "${xa[*]-}" == *$'\n'* ]] && { echo "FAIL  dotnet was not started: an extra argument holds a line break, which no command line can carry. Nothing ran."; exit 1; }
args+=(${xa[@]+"${xa[@]}"})
[[ $PRINT -eq 1 ]] && { echo "dotnet ${args[*]}"; exit 0; }

ART="tests/.artifacts/build"; mkdir -p "$ART"
LOG="$ART/$(date -u +%Y%m%dT%H%M%SZ)-$MODE-$$.log"   # two builds in one second never share a log
# AstroLyfe TF-067: the build's own folder, absolute (the WSL rungs) and in Windows form (cmd.exe, PowerShell);
# winrun runs in the project folder on the Windows side, where the relative form names the same place
ART_W="$ART"; command -v wslpath >/dev/null 2>&1 && [[ "$PLATFORM" == wsl ]] && ART_W="$(wslpath -w "$PWD/$ART" 2>/dev/null || echo "$ART")"
args=("${args[@]:0:$lead}" --artifacts-path "$PWD/$ART" ${xa[@]+"${xa[@]}"})
# Lekhak TF-044: on a Windows rung a shell stands between this script and dotnet. cmd.exe split a filter at
# its space ("DisplayName~REQ-RAG-114 TestDbChapterOne" became a second project: MSB1008) and no escaping
# holds for every character. So when an extra argument holds anything but plain characters, the extra
# arguments go in a file, one per line, and the Windows rungs run `dotnet test <target> @file`: dotnet reads
# each line as one argument (proved on cmd.exe and powershell.exe with dotnet 10: a space, |, ~, ' and ").
wargs=("${args[@]:0:$lead}" --artifacts-path "$ART_W" ${xa[@]+"${xa[@]}"})
if [[ "$MODE" != run ]] && printf '%s\n' ${xa[@]+"${xa[@]}"} | grep -qvE '^[A-Za-z0-9_./:=,~+%;\\-]*$'; then
  RSP="${LOG%.log}.rsp"; printf '%s\n' "${xa[@]}" > "$RSP"
  wargs=("$verb" ${TARGET:+"$TARGET"} --artifacts-path "$ART_W" "@$RSP")
fi
# dotnet refusing its arguments (one read as a second project, an unknown switch, a broken property) is the
# arguments' failure. No other rung is tried: in Lekhak the next rung ran the whole suite, paid tests included.
REFUSED='error MSB(1001|1006|1008|4177)|Unrecognized command or argument|Unrecognized option'

# ---- one build or browser check at a time (TF-043, TF-048): tf-lock.sh. `run` does not take it.
source "$(dirname "${BASH_SOURCE[0]}")/tf-lock.sh"
LOCK="$TF_LOCK"
[[ "$MODE" != "run" ]] && tf_take_lock "$MODE"
LOCKED='error MSB302[17]|being used by another process|Access to the path .* is denied'
# which side of a WSL machine a rung builds on, and the project folders whose obj/ it writes
side_of() { case "$1" in winrun|cmd.exe|powershell.exe) echo windows ;; *) echo wsl ;; esac; }
# the projects the target builds, and every project they reference: a web head's static assets come
# from the library it references, whose obj/ the other side may have written (AppManager TF-004)
# by project name: with --artifacts-path their obj/ and bin/ are $ART/obj/<name> and $ART/bin/<name>
tf_read_lines pdirs < <(python3 - "${base:-.}" ${projects[@]+"${projects[@]}"} <<'PY'
import os, re, sys
base, todo, seen, names = sys.argv[1], [], [], []
for p in sys.argv[2:]:
    todo.append(p if os.path.isfile(p) else os.path.join(base, p))
while todo:
    f = os.path.normpath(todo.pop())
    if not os.path.isfile(f) or f in seen:
        continue
    seen.append(f)
    names.append(os.path.splitext(os.path.basename(f))[0])
    for ref in re.findall(r'<ProjectReference\s+Include="([^"]+)"', open(f, encoding="utf-8", errors="replace").read()):
        todo.append(os.path.join(os.path.dirname(f), ref.replace("\\", "/")))
print("\n".join(names))
PY
)
cross_side() { # side: clear what another side built with its own paths in it, then mark this side
  local n d b cleared=0
  for n in ${pdirs[@]+"${pdirs[@]}"}; do
    d="$ART/obj/$n"; b="$ART/bin/$n"
    [[ -n "$n" && -d "$d" ]] || continue
    if [[ "$(cat "$d/.tf-build-side" 2>/dev/null)" != "$1" ]]; then
      # the scoped stylesheets (TF-035) and the static web asset lists: each side writes its own absolute
      # paths into those, and a Windows-written one (461 C:\ paths in AppManagerUI's) stopped the WSL
      # host at startup with "The path must be absolute (Parameter 'root')" (AppManager TF-004)
      if [[ -n "$(find "$d" -type d -name scopedcss -print -quit 2>/dev/null)" || -n "$(find "$d" "$b" -name '*staticwebassets*.json' -print -quit 2>/dev/null)" ]]; then
        find "$d" -type d -name scopedcss -prune -exec rm -rf {} + 2>/dev/null
        find "$d" "$b" -name '*staticwebassets*.json' -delete 2>/dev/null; cleared=1
      fi
    fi
    echo "$1" > "$d/.tf-build-side"
  done
  [[ $cleared -eq 1 ]] && echo "note  the scoped stylesheets and static asset lists were built on the other side of this machine; cleared so the $1 build writes them itself"
}
# Lekhak TF-036: on WSL a target with no MAUI head starts on the WSL rungs. A test project inside a solution
# that has a MAUI head is built Windows-side with that solution, and ~/.dotnet/dotnet then could not write
# the obj/ Windows owns (MSB3491): tf-doc-tests.sh said NOT-RUN where `tf-build.sh test` on the solution
# had just passed. Such a target starts on the side its solution builds on, the Windows side. Outside such
# a solution, a target whose obj/ (or a referenced project's) was last built Windows-side starts there.
# The record alone is not enough: a failed WSL attempt writes it before it fails.
if [[ "$PLATFORM" == "wsl" && $maui -eq 0 && "$TARGET" == *.csproj ]]; then
  won=""; tname="$(basename "$TARGET")"
  for sln in *.slnx *.sln; do
    [[ -f "$sln" ]] && grep -q "$tname" "$sln" || continue
    while IFS= read -r p; do
      [[ -f "$p" ]] && grep -qiE '<UseMaui>[[:space:]]*true|Microsoft\.NET\.Sdk\.Maui|net[0-9.]+-(android|ios|maccatalyst|windows10)' "$p" \
        && { won="$sln has a MAUI head, so it builds on the Windows side"; break 2; }
    done < <(grep -oE '"[^"]+\.csproj"|Path="[^"]+\.csproj"' "$sln" | sed 's/^Path=//' | tr -d '"' | tr '\\' '/')
  done
  if [[ -z "$won" ]]; then
    for d in ${pdirs[@]+"${pdirs[@]}"}; do
      [[ -n "$d" && "$(cat "$ART/obj/$d/.tf-build-side" 2>/dev/null)" == windows ]] && { won="$ART/obj/$d was last built on the Windows side"; break; }
    done
  fi
  if [[ -n "$won" ]]; then
    rungs=("cmd.exe" "winrun" "powershell.exe" "dotnet" "$HOME/.dotnet/dotnet")
    echo "note  $won; this $MODE starts there too (rungs: cmd.exe, winrun, powershell.exe, then the WSL ones)"
  fi
fi
# TF_BUILD_SIDE=wsl|windows: the caller names the side of a WSL machine, overriding the choices above.
# tf-verify-boot.sh passes it for a web head: a web project with no MAUI target of its own, in a solution
# that has one, was published Windows-side (the Lekhak TF-036 rule above) and run there, where WSL could
# not reach it (AppManager TF-030, TechieBlog TF-002, Chatur TF-018).
if [[ "$PLATFORM" == "wsl" ]]; then
  case "${TF_BUILD_SIDE:-}" in
    wsl)     rungs=("dotnet" "$HOME/.dotnet/dotnet"); echo "note  TF_BUILD_SIDE=wsl: this $MODE runs on the WSL rungs only (dotnet, ~/.dotnet/dotnet)" ;;
    windows) rungs=("cmd.exe" "winrun" "powershell.exe"); echo "note  TF_BUILD_SIDE=windows: this $MODE runs on the Windows rungs only (cmd.exe, winrun, powershell.exe)" ;;
  esac
fi
WRONG_RUNG='NETSDK1178|Microsoft\.(iOS|Android|MacCatalyst|tvOS)\.Sdk|Workload ID|not recognized|WindowsAppSDK|command not found|No such file or directory|is not recognized as an internal or external command|The term .* is not recognized|workload.*not installed|Inadequate permissions'

# A Mac Catalyst build after Platforms/MacCatalyst/Info.plist (or an .entitlements file) changed: the
# incremental build refreshed the DLLs and kept the .app's old Info.plist, so a fix that lives there
# looked as if it had failed (Lekhak TF-026: the scene manifest was in the source and not in the
# bundle). When such a file is newer than the bundle, that target's bin/ and obj/ are cleared first.
mac_tfm="$(printf '%s\n' ${EXTRA[@]+"${EXTRA[@]}"} | grep -oE '^net[0-9.]+-maccatalyst[0-9.]*$' | head -1)"
if [[ -n "$mac_tfm" && "$MODE" == build && "$TARGET" == *.csproj ]]; then
  pd="$(dirname "$TARGET")"; pn="$(basename "$TARGET" .csproj)"
  for cfgdir in "$ART/bin/$pn"/*; do   # debug_net10.0-maccatalyst, or debug alone for one target
    [[ -d "$cfgdir" ]] || continue
    plist="$(ls -t "$cfgdir"/*.app/Contents/Info.plist "$cfgdir"/*/*.app/Contents/Info.plist 2>/dev/null | head -1)"
    [[ -n "$plist" ]] || continue
    newer="$(find "$pd/Platforms/MacCatalyst" -maxdepth 1 \( -name '*.plist' -o -name '*.entitlements' \) -newer "$plist" 2>/dev/null | head -1)"
    if [[ -n "$newer" ]]; then
      rm -rf "$cfgdir" "$ART/obj/$pn/$(basename "$cfgdir")"
      echo "note  $newer is newer than the built app ($plist); cleared $cfgdir and its obj/ so the bundle is built again"
    fi
  done
fi

# Chatur TF-029, Sevak TF-037: the extra arguments reached cmd.exe and PowerShell unquoted, so a test filter
# "A|B" was cut at the `|` ("'B' is not recognized ...") on every Windows rung and the run fell to the WSL
# one. Each argument is passed as written: for cmd.exe ^ & | < > are escaped with ^; for PowerShell (and
# winrun, which runs it) an argument holding anything but plain characters is put in single quotes.
win_cmd() { local a out=""; for a in "$@"; do [[ "$a" == *" "* ]] && a="\"$a\""; a="${a//^/^^}"; a="${a//&/^&}"; a="${a//|/^|}"; a="${a//</^<}"; a="${a//>/^>}"; out+="${out:+ }$a"; done; printf '%s' "$out"; }
win_ps() { local a out="" q="'"; for a in "$@"; do [[ "$a" =~ ^[A-Za-z0-9_./:=,~+%\\-]*$ ]] || a="$q${a//$q/$q$q}$q"; out+="${out:+ }$a"; done; printf '%s' "$out"; }
# A WSL rung run on a tree the Windows side also builds (a MAUI head in it, or an obj/ last built there)
# restores the shared obj/ with Linux package paths, and the next Windows build (the boot's own
# `cmd.exe /c dotnet run` included) failed with NETSDK1064 until a Windows restore (Sevak TF-037). The
# restore files a WSL rung wrote are removed as it finishes, so the next build on either side restores
# again; what it built stays.
prior_win=0; [[ $maui -eq 1 || -n "${won:-}" ]] && prior_win=1
for d in ${pdirs[@]+"${pdirs[@]}"}; do [[ -n "$d" && "$(cat "$ART/obj/$d/.tf-build-side" 2>/dev/null)" == windows ]] && prior_win=1; done
last_side=""
finish() {
  if [[ "$PLATFORM" == wsl && "$last_side" == wsl && $prior_win -eq 1 ]] && ! printf '%s\n' ${EXTRA[@]+"${EXTRA[@]}"} | grep -qx -- '--no-restore'; then
    local d f k=0
    for d in ${pdirs[@]+"${pdirs[@]}"}; do
      [[ -n "$d" ]] && d="$ART/obj/$d" || continue
      for f in "$d"/project.assets.json "$d"/project.nuget.cache "$d"/*.nuget.dgspec.json "$d"/*.nuget.g.props "$d"/*.nuget.g.targets; do
        [[ -f "$f" ]] && rm -f "$f" && k=$((k+1))
      done
    done
    [[ $k -gt 0 ]] && echo "note  this $MODE ran on the WSL side of a tree the Windows side also builds; its $k restore file(s) under obj/ were removed so the next Windows build restores with its own paths"
  fi
  exit "$1"
}
tried=(); oldsdk=()
n=0
for r in "${rungs[@]}"; do
  n=$((n+1))
  case "$r" in
    dotnet)          cmd=(dotnet "${args[@]}"); label="dotnet" ;;
    */.dotnet/dotnet) cmd=("$r" "${args[@]}"); label="~/.dotnet/dotnet" ;;
    winrun)          cmd=(winrun "dotnet $(win_ps "${wargs[@]}")"); label="winrun dotnet" ;;
    cmd.exe)         cmd=(cmd.exe /c "dotnet $(win_cmd "${wargs[@]}")"); label="cmd.exe /c dotnet" ;;
    powershell.exe)  cmd=(powershell.exe -Command "dotnet $(win_ps "${wargs[@]}")"); label="powershell.exe dotnet" ;;
  esac
  tried+=("$label"); last_side="$(side_of "$r")"
  [[ "$PLATFORM" == "wsl" ]] && cross_side "$(side_of "$r")"
  for attempt in $(seq 0 "${TF_BUILD_LOCK_RETRIES:-2}"); do
    from=1; [[ -f "$LOG" ]] && from=$(( $(wc -l < "$LOG") + 1 ))   # the redirection itself fails on a log not yet written (TF-037)
    { echo "### rung $n: ${cmd[*]}"; "${cmd[@]}" 2>&1; echo "### exit $?"; } >> "$LOG" 2>&1
    rc="$(tail -1 "$LOG" | sed 's/### exit //')"
    seg="$(tail -n +"$from" "$LOG")"      # this attempt's lines only
    [[ "$rc" != "0" ]] && grep -qE "$LOCKED" <<<"$seg" || break
    [[ $attempt -lt ${TF_BUILD_LOCK_RETRIES:-2} ]] && sleep "${TF_BUILD_LOCK_WAIT:-15}"
  done
  # A Mac Catalyst SDK names the one Xcode it was made for and refuses a newer one ("requires Xcode
  # 26.6. The current version of Xcode is 27.0"): not the code, not the rung, so it fell through to
  # NOT-RUN, while tf-verify-boot.sh built the same head with the check off (Lekhak TF-032). The same
  # rung runs once more with the check off, and a note line says so before the verdict.
  if [[ "$rc" != "0" && "$PLATFORM" == macos ]] && grep -qE 'requires Xcode [0-9.]+[.] The current version of Xcode is' <<<"$seg" \
     && [[ " ${cmd[*]} " != *ValidateXcodeVersion* ]]; then
    xnote="$(grep -oE 'requires Xcode [0-9.]+[.] The current version of Xcode is [0-9.]+' <<<"$seg" | head -1 | sed 's/[.]$//')"
    echo "note  the Mac Catalyst SDK $xnote; built again with -p:ValidateXcodeVersion=false (xcode-check=off)"
    cmd+=(-p:ValidateXcodeVersion=false)
    from=$(( $(wc -l < "$LOG") + 1 ))
    { echo "### rung $n, Xcode check off: ${cmd[*]}"; "${cmd[@]}" 2>&1; echo "### exit $?"; } >> "$LOG" 2>&1
    rc="$(tail -1 "$LOG" | sed 's/### exit //')"
    seg="$(tail -n +"$from" "$LOG")"
  fi
  # Chatur TF-024: on WSL, a build on a WSL rung failed with Razor parse errors (RZ1021, RZ1009 at a valid
  # @(…)) on files nobody had changed and the Windows rung had just built: 122 error lines, twice in a
  # row, and a PASS straight after `dotnet build-server shutdown`. The compiler server kept by the WSL
  # side had gone stale once the Windows side built the same tree. So a WSL-side rung that fails with any
  # RZ error shuts the build servers down and runs once more before anything is reported; the verdict
  # line says it did. Errors that are still there are real and are reported as before.
  retried=""
  if [[ "$rc" != "0" && "$PLATFORM" == wsl && "$(side_of "$r")" == wsl ]] && grep -qE 'error RZ[0-9]{3,5}' <<<"$seg" && ! grep -qE "$WRONG_RUNG" <<<"$seg"; then
    rz="$(grep -cE 'error RZ[0-9]+' <<<"$seg" || true)"
    { echo "### rung $n: ${cmd[0]} build-server shutdown (after $rz Razor error line(s))"; "${cmd[0]}" build-server shutdown 2>&1; echo "### shutdown exit $?"; } >> "$LOG" 2>&1
    from=$(( $(wc -l < "$LOG") + 1 ))
    { echo "### rung $n, after the build servers were shut down: ${cmd[*]}"; "${cmd[@]}" 2>&1; echo "### exit $?"; } >> "$LOG" 2>&1
    rc="$(tail -1 "$LOG" | sed 's/### exit //')"
    seg="$(tail -n +"$from" "$LOG")"
    retried="$rz"; how="the build servers were shut down"
  # TrStudio TF-015 (30 Nov 2026): on a Mac where another project built at the same time, a stale shared compiler
  # server failed every Razor file (RZ1021, CS0246 in untouched files). Shutting the servers down would break that
  # other build, so off WSL the same command runs once more without them, for this build only.
  elif [[ "$rc" != "0" && "$PLATFORM" != wsl ]] && grep -qE 'error RZ[0-9]{3,5}' <<<"$seg" && ! grep -qE "$WRONG_RUNG" <<<"$seg"; then
    rz="$(grep -cE 'error RZ[0-9]+' <<<"$seg" || true)"
    alone=(); put=0
    for a in "${cmd[@]}"; do [[ "$a" == "--" && $put -eq 0 ]] && { alone+=(-p:UseSharedCompilation=false -nodeReuse:false); put=1; }; alone+=("$a"); done
    [[ $put -eq 0 ]] && alone+=(-p:UseSharedCompilation=false -nodeReuse:false)
    from=$(( $(wc -l < "$LOG") + 1 ))
    { echo "### rung $n, again without a shared compiler server (after $rz Razor error line(s)): ${alone[*]}"
      MSBUILDDISABLENODEREUSE=1 UseSharedCompilation=false "${alone[@]}" 2>&1; echo "### exit $?"; } >> "$LOG" 2>&1
    rc="$(tail -1 "$LOG" | sed 's/### exit //')"
    seg="$(tail -n +"$from" "$LOG")"
    retried="$rz"; how="it ran without a shared compiler server"
  fi
  if [[ "$rc" == "0" ]]; then
    warns="$(grep -cE 'warning [A-Z]+[0-9]+' <<<"$seg" || true)"
    echo "PASS  $MODE on $PLATFORM via $label (rung $n) — $warns warning line(s)${retried:+; the first try failed on $retried Razor error line(s) from a stale compiler server, and it passed once $how}; log $LOG"
    finish 0
  fi
  # an SDK older than 8 has no --artifacts-path: the next rung may have a newer one; none is built in place
  if [[ "$rc" != "0" ]] && grep -qE "Switch: --artifacts-path|(Unrecognized|Unknown).*artifacts-path" <<<"$seg"; then oldsdk+=("$label"); continue; fi
  if grep -qE "$REFUSED" <<<"$seg"; then
    first="$(grep -E "$REFUSED" <<<"$seg" | head -1 | sed 's/^[[:space:]]*//; s/[.][[:space:]]*$//' | cut -c1-200)"; first="${first%.}"
    echo "FAIL  dotnet refused its arguments on $label (rung $n): $first. Nothing ran, and no other rung was tried: it would be handed the same arguments. Correct the arguments after -- and run again; log $LOG"
    finish 1
  fi
  # Code errors: C# (CS), Razor (RZ), Blazor (BL), XAML (XC, XLS), missing reference (MSB/NU).
  # Until 2026-09-06 only CS counted, so a build failing on sixteen Razor RZ9991 errors was
  # taken for a wrong rung and reported NOT-RUN "host issue" (MISS-TechieFlow-20260906-03).
  # Any error that points at a line of a source file is the code's too, whatever raised it: an analyzer or a source
  # generator (Chatur TF-046: CsWinRT1032 on a .cs line was tried on every rung and called a host issue).
  src='\.(cs|razor|xaml|cshtml)\([0-9]+,[0-9]+(,[0-9]+,[0-9]+)?\): error [A-Za-z]+[0-9]+'
  if grep -qE "error (CS|RZ|BL|XC|XLS)[0-9]{3,5}|error MSB[0-9]{4}: .*(does not exist|could not be found)|error NU1|$src" <<<"$seg" && ! grep -qE "$WRONG_RUNG" <<<"$seg"; then
    errs="$(grep -cE "error (CS|RZ|BL|XC|XLS|MSB|NU)[0-9]+|$src" <<<"$seg" || true)"
    first="$(grep -E "error (CS|RZ|BL|XC|XLS|MSB|NU)[0-9]+|$src" <<<"$seg" | head -1 | sed 's/^[[:space:]]*//' | cut -c1-160)"
    echo "FAIL  real errors on $PLATFORM via $label (rung $n): $errs error line(s), first: $first${retried:+; still there after $how and the $MODE was run again}; log $LOG"
    grep -E "error (CS|RZ|BL|XC|XLS|MSB|NU)[0-9]+|$src" <<<"$seg" | sed 's/^[[:space:]]*//' | sort -u | head -10
    finish 1
  fi
  if [[ "$MODE" == "test" ]] && grep -qE 'Failed!|Failed:[[:space:]]+[1-9]|Tests? failed' <<<"$seg"; then
    echo "FAIL  tests failed on $PLATFORM via $label (rung $n); log $LOG"
    grep -E 'Failed |Failed!|Error Message|Total tests|Passed!' <<<"$seg" | head -12
    finish 1
  fi
  # a locked output file: the rung is right and the code is fine; another rung over the same obj/
  # is exactly what broke the stylesheets (TF-035), so stop here and name the lock
  if grep -qE "$LOCKED" <<<"$seg"; then
    first="$(grep -E "$LOCKED" <<<"$seg" | head -1 | sed 's/^[[:space:]]*//' | cut -c1-200)"
    echo "NOT-RUN the build output is held by a running process (still after $((${TF_BUILD_LOCK_RETRIES:-2} + 1)) tries on $label): $first. Stop that app -- bash .tfcore/utils/tf-verify-boot.sh stop --port <its port> -- and build again. Not a code error; log $LOG"
    finish 2
  fi
  # A Windows shell that cut an extra argument (one of them named as an unknown command) is the arguments'
  # failure, never the wrong rung: the next rung would get them cut the same way (Sevak TF-037).
  cut="$(grep -oE "'[^']+' is not recognized as an internal or external command|The term '[^']+' is not recognized" <<<"$seg" | head -1 | sed -E "s/^[^']*'([^']+)'.*/\\1/")"
  if [[ "$(side_of "$r")" == windows && -n "$cut" ]] && printf '%s\n' ${EXTRA[@]+"${EXTRA[@]}"} | grep -qF -- "$cut"; then
    echo "NOT-RUN the Windows shell cut the extra arguments on $label (rung $n): '$cut' was read as a command. The next rung would cut them the same way, so none was tried; give the argument without that shell character, or report it as a framework fault; log $LOG"
    finish 2
  fi
  # anything else (workload, wrong rung, tool absent): try the next rung
done
[[ ${#oldsdk[@]} -gt 0 ]] && { echo "NOT-RUN the .NET SDK on ${oldsdk[*]} is older than 8 and cannot build into tests/.artifacts/build (--artifacts-path); the framework never builds into the project's own bin/ and obj/ (AstroLyfe TF-067). Install the .NET 8 SDK or later; tried: ${tried[*]}; log $LOG"; finish 2; }
echo "NOT-RUN no rung could $MODE on $PLATFORM; tried: ${tried[*]}. This is a host issue, never a project blocker; log $LOG"
finish 2
