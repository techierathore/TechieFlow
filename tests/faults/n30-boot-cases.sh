# tests/faults/n30-boot-cases.sh — sourced by tests/faults/run.sh; two owner rules of 30 Nov 2026 about building and
# starting the app under test. Each case fails on the scripts of 29 Nov (tests/.artifacts/tmp/orig-30) and passes now,
# with a control half. Stand-in dotnet, cmd.exe, powershell.exe, open, pgrep, ps and a stand-in Appium on PATH: nothing
# is really built, launched or shown. Uses run.sh's ok/bad/note/$SCRATCH/$UTILS/tf_timeout/_free_port.

# A stand-in dotnet: writes its bin/ and obj/ where a real one would (under --artifacts-path when given, else beside the
# project), logs where it ran and with what, and with FX_OLD_SDK=1 refuses --artifacts-path as an SDK 7 does.
_n30_dotnet() {   # <dir> <path of the stand-in>
  cat > "$2" <<'SH'
#!/usr/bin/env bash
echo "$(pwd) :: $*" >> "__D__/dotnet.log"
art=""; proj=""; prev=""; tfm=""
for a in "$@"; do
  [[ "$prev" == --artifacts-path ]] && art="$a"
  [[ "$prev" == -f ]] && tfm="$a"
  [[ -z "$proj" && ( "$a" == *.csproj || "$a" == *.sln || "$a" == *.slnx ) ]] && proj="$a"
  prev="$a"
done
[[ -n "${FX_OLD_SDK:-}" && -n "$art" ]] && { echo "MSBUILD : error MSB1001: Unknown switch."; echo "Switch: --artifacts-path"; exit 1; }
n="$(basename "${proj%.*}")"
if [[ -n "$art" ]]; then out="$art/bin/$n/debug${tfm:+_$tfm}"; mkdir -p "$art/obj/$n"
else out="$(dirname "$proj")/bin/Debug/$tfm"; mkdir -p "$(dirname "$proj")/obj"; fi
mkdir -p "$out"; echo dll > "$out/$n.dll"
[[ "$tfm" == *maccatalyst* ]] && mkdir -p "$out/Fx.app/Contents/MacOS"
echo "  $n -> $out/$n.dll"; echo "Build succeeded."
[[ "$1" == test ]] && echo "Passed!  - Failed:     0, Passed:     1, Skipped:     0, Total:     1"
exit 0
SH
  tf_sed_inplace "s#__D__#$1#g" "$2"; chmod +x "$2"
}
# a DevTools endpoint: answers /json/version as a WebView2 does
_n30_cdp() {   # <path>
  cat > "$1" <<'PY'
#!/usr/bin/env python3
import http.server, sys
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        b = b'{"Browser":"Edg/1","webSocketDebuggerUrl":"ws://127.0.0.1/devtools/browser/1"}'
        self.send_response(200); self.send_header("Content-Type", "application/json"); self.end_headers(); self.wfile.write(b)
    def log_message(self, *a):
        pass
http.server.HTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
PY
  chmod +x "$1"
}
_n30_wait_port() { local i=0; while [[ $i -lt 30 ]] && ! curl -s -o /dev/null -m 1 "http://127.0.0.1:$1/" 2>/dev/null; do sleep 0.2; i=$((i+1)); done; }

# A MAUI Blazor Hybrid project with a Windows target, and the Windows tools as stand-ins: cmd.exe logs what it is asked
# to run and returns; the relay that powershell.exe starts answers as a DevTools endpoint; win.ids, when present, are
# the ids Get-Process reports for the app (a copy already running).
_n30_win_fx() {   # <name> -> fixture dir
  local d="$SCRATCH/$1"; rm -rf "$d"; mkdir -p "$d/bin" "$d/home" "$d/src/Fx" "$d/pub" "$d/tests/verify"
  printf '<Project Sdk="Microsoft.NET.Sdk.Razor"><PropertyGroup><TargetFrameworks>net10.0-windows10.0.19041.0</TargetFrameworks><UseMaui>true</UseMaui></PropertyGroup><ItemGroup><PackageReference Include="Microsoft.AspNetCore.Components.WebView.Maui" /></ItemGroup></Project>\n' > "$d/src/Fx/Fx.csproj"
  echo exe > "$d/pub/Fx.exe"
  cat > "$d/bin/cmd.exe" <<'SH'
#!/usr/bin/env bash
[[ "$1" == /c ]] && shift
printf '%s\n' "$*" >> "__D__/cmd.log"
exit 0
SH
  cat > "$d/bin/powershell.exe" <<'SH'
#!/usr/bin/env bash
a="$*"
case "$a" in
  *-ListenPort*) exec python3 "__D__/bin/fx-cdp" "$(sed -E 's/.*-ListenPort ([0-9]+).*/\1/' <<<"$a")" ;;
  *Get-Process*) [[ -f "__D__/win.ids" ]] && cat "__D__/win.ids" ;;
esac
exit 0
SH
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s/taskkill.log"\n' "$d" > "$d/bin/taskkill.exe"
  printf '#!/usr/bin/env bash\n[[ "$1" == -w || "$1" == -u ]] && shift\necho "$1"\n' > "$d/bin/wslpath"
  printf '#!/usr/bin/env bash\nexit 0\n' > "$d/bin/ip"
  _n30_cdp "$d/bin/fx-cdp"
  tf_sed_inplace "s#__D__#$d#g" "$d/bin/cmd.exe"; tf_sed_inplace "s#__D__#$d#g" "$d/bin/powershell.exe"
  chmod +x "$d/bin/"*
  printf '%s' "$d"
}
_n30_wboot() {   # <dir> <port> [boot args…] -> the start's output
  local d="$1" p="$2"; shift 2
  tf_timeout 120 cat < <(cd "$d" && TF_BOOT_PLATFORM=wsl HOME="$d/home" PATH="$d/bin:/usr/bin:/bin" bash "$UTILS/tf-verify-boot.sh" start --head windows --port "$p" "$@" 2>&1)
}
_n30_logged() { local i=0; while [[ $i -lt 50 && ! -s "$1" ]]; do sleep 0.1; i=$((i+1)); done; }   # <file>: wait until the stand-in has written it
_n30_stop() { ( cd "$1" && HOME="$1/home" PATH="$1/bin:/usr/bin:/bin" bash "$UTILS/tf-verify-boot.sh" stop --port "$2" ) >/dev/null 2>&1; }
_n30_rec() {   # <boot record> <python expression over s> -> its value
  python3 -c 'import json,sys
try: s = json.load(open(sys.argv[1]))
except Exception: s = {}
print(eval(sys.argv[2]))' "$1" "$2" 2>&1
}

# --- project A TF-067 (rule d): builds wrote into the folder the owner's own copy of the app runs from -------------------
# Sevak's and project A's runs built into the repository's bin/ and obj/ while the owner's app held them: tf-build.sh
# built in place, so `tf-verify-tests.sh` (its unit step) and `tf-doc-tests.sh` did too. Now every build, test and
# publish passes --artifacts-path <root>/tests/.artifacts/build (the Windows form on cmd.exe), and an SDK too old for it
# is NOT-RUN, never a build in place. Controls: the build still PASSes; doc-tests' buildCopy still builds in the copy.
bd_067() {
  local d="$SCRATCH/bd067" out rc line
  rm -rf "$d"; mkdir -p "$d/bin" "$d/src/A" "$d/tests/Fx.Tests"
  printf '<Project Sdk="Microsoft.NET.Sdk"></Project>\n' > "$d/src/A/A.csproj"
  _n30_dotnet "$d" "$d/bin/dotnet"
  out="$(cd "$d" && TF_BUILD_PLATFORM=linux TF_TEST_USERS=0 PATH="$d/bin:/usr/bin:/bin" bash "$UTILS/tf-build.sh" build src/A/A.csproj -- -c Debug 2>&1)"; rc=$?
  [[ $rc -eq 0 && "$out" == PASS* && -f "$d/tests/.artifacts/build/bin/A/debug/A.dll" && ! -e "$d/src/A/bin" && ! -e "$d/src/A/obj" ]] \
    && grep -q -- "--artifacts-path $d/tests/.artifacts/build" "$d/dotnet.log" \
    && ok bd_067a "a build passes and writes its bin/ and obj/ under tests/.artifacts/build, none beside the project" \
    || bad bd_067a "exit $rc: $(head -1 <<<"$out" | cut -c1-140) // $(tail -1 "$d/dotnet.log" 2>/dev/null) // in place: $(ls "$d/src/A" | tr '\n' ' ')"
  # WSL, a MAUI head: the Windows rung gets the Windows form of the path
  mkdir -p "$d/m"; printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFrameworks>net10.0-windows10.0.19041.0</TargetFrameworks><UseMaui>true</UseMaui></PropertyGroup></Project>\n' > "$d/m/M.csproj"
  printf '#!/usr/bin/env bash\n[[ "$1" == /c ]] && shift\nprintf "%%s\\n" "$*" >> "%s/cmd.log"\necho "Build succeeded."\n' "$d" > "$d/bin/cmd.exe"
  printf '#!/usr/bin/env bash\n[[ "$1" == -w ]] && { echo "C:${2//\\//\\\\}"; exit 0; }\necho "$2"\n' > "$d/bin/wslpath"; chmod +x "$d/bin/"*
  out="$(cd "$d" && TF_BUILD_PLATFORM=wsl TF_TEST_USERS=0 PATH="$d/bin:/usr/bin:/bin" bash "$UTILS/tf-build.sh" build m/M.csproj 2>&1)"
  line="$(tail -1 "$d/cmd.log" 2>/dev/null)"
  [[ "$out" == PASS*cmd.exe* && "$line" == "dotnet build m/M.csproj --artifacts-path C:"*'\tests\.artifacts\build'* ]] \
    && ok bd_067b "on WSL the cmd.exe rung builds into the same folder, named in its Windows form" \
    || bad bd_067b "$(head -1 <<<"$out" | cut -c1-120) // cmd.exe ran: $line"
  # an SDK older than 8: NOT-RUN naming it, nothing built in place
  rm -rf "$d/src/A/bin" "$d/src/A/obj"
  out="$(cd "$d" && FX_OLD_SDK=1 TF_BUILD_PLATFORM=linux TF_TEST_USERS=0 PATH="$d/bin:/usr/bin:/bin" bash "$UTILS/tf-build.sh" build src/A/A.csproj 2>&1)"; rc=$?
  [[ $rc -eq 2 && "$out" == "NOT-RUN the .NET SDK on dotnet is older than 8"* && ! -e "$d/src/A/bin" ]] \
    && ok bd_067c "an SDK with no --artifacts-path is NOT-RUN, naming it; nothing is built beside the project" \
    || bad bd_067c "exit $rc: $(head -1 <<<"$out" | cut -c1-160)"
  # tf-verify-tests.sh's unit step (no --no-unit) on a solution
  local e="$SCRATCH/bd067v"; rm -rf "$e"; mkdir -p "$e/bin" "$e/tests/Fx.Tests"
  printf '<Project Sdk="Microsoft.NET.Sdk"><ItemGroup><PackageReference Include="xunit" /></ItemGroup></Project>\n' > "$e/tests/Fx.Tests/Fx.Tests.csproj"
  printf 'Microsoft Visual Studio Solution File\nProject("{X}") = "Fx.Tests", "tests\\Fx.Tests\\Fx.Tests.csproj", "{Y}"\nEndProject\n' > "$e/Fx.sln"
  _n30_dotnet "$e" "$e/bin/dotnet"
  out="$(cd "$e" && TF_BUILD_PLATFORM=linux TF_TEST_USERS=0 PATH="$e/bin:$(dirname "$(command -v node)"):/usr/bin:/bin" tf_timeout 120 bash "$UTILS/tf-verify-tests.sh" --no-browser 2>&1)"
  grep -q '^unit tests: PASS' <<<"$out" && grep -q -- "--artifacts-path $e/tests/.artifacts/build" "$e/dotnet.log" && [[ ! -e "$e/tests/Fx.Tests/bin" && ! -e "$e/tests/Fx.Tests/obj" ]] \
    && ok bd_067d "tf-verify-tests.sh's unit step builds and runs the tests under tests/.artifacts/build, and passes" \
    || bad bd_067d "$(grep -m1 '^unit tests: [PFN]' <<<"$out" | cut -c1-140) // $(tail -1 "$e/dotnet.log" 2>/dev/null | cut -c1-200)"
  # tf-doc-tests.sh with buildCopy: built in the copy as before, and inside the copy under its own tests/.artifacts/build
  local f="$SCRATCH/bd067c" c="$SCRATCH/bd067c-copy"; rm -rf "$f" "$c"; mkdir -p "$f/bin" "$f/docs" "$f/.tfcore" "$f/tests/Fx.Tests" "$c/tests/Fx.Tests" "$c/docs"
  echo '# Guide' > "$f/docs/Fx-UsageGuide.md"; printf 'buildCopy: %s\n' "$c" > "$f/.tfcore/core-config.yaml"
  for x in "$f" "$c"; do
    printf 'class G { string p = "docs/Fx-UsageGuide.md"; }\n' > "$x/tests/Fx.Tests/GuideTests.cs"
    printf '<Project Sdk="Microsoft.NET.Sdk"></Project>\n' > "$x/tests/Fx.Tests/Fx.Tests.csproj"
  done
  _n30_dotnet "$f" "$f/bin/dotnet"
  out="$(cd "$f" && TF_BUILD_PLATFORM=linux TF_TEST_USERS=0 PATH="$f/bin:/usr/bin:/bin" bash "$UTILS/tf-doc-tests.sh" docs/Fx-UsageGuide.md 2>&1)"
  line="$(tail -1 "$f/dotnet.log" 2>/dev/null)"
  [[ "$line" == "$c :: test tests/Fx.Tests/Fx.Tests.csproj"* ]] && grep -q '^PASS ' <<<"$out" && [[ ! -e "$f/tests/Fx.Tests/bin" && ! -e "$f/tests/Fx.Tests/obj" ]] \
    && ok bd_067e "control: tf-doc-tests.sh with buildCopy still builds and runs the tests in the copy, and passes" \
    || bad bd_067e "$(tail -1 <<<"$out" | cut -c1-140) // dotnet ran: $line"
  [[ "$line" == *"--artifacts-path $c/tests/.artifacts/build"* && ! -e "$c/tests/Fx.Tests/bin" ]] \
    && ok bd_067f "inside the copy too, the build goes under its tests/.artifacts/build" \
    || bad bd_067f "dotnet ran: $line"
}

# --- project A TF-067 (rule d): the Windows head ran `dotnet run` in the repository, and a published build had no way in --
# `start --head windows` ran `dotnet run --project <repo project>`, building into the project's bin/ and obj/; project A
# had to publish elsewhere, start the exe by hand and write boot.json in the cdp shape. Now the head is built with
# --artifacts-path, `--published <exe|folder>` (or Verify:Published) starts that build instead, and `adopt --cdp <url>`
# records a hand-started desktop head as mode=cdp, which `stop` leaves running. Control: with no settings the boot is
# the one it was, apart from the build folder (no launch arguments, BOOTED mode=cdp).
bd_067w() {
  local d p out line
  d="$(_n30_win_fx bd067w)"; p="$(_free_port)"
  out="$(_n30_wboot "$d" "$p")"; _n30_logged "$d/cmd.log"; _n30_stop "$d" "$p"
  line="$(grep -m1 'dotnet run' "$d/cmd.log" 2>/dev/null)"
  grep -q '^BOOTED head=windows mode=cdp' <<<"$out" && [[ "$line" == *"dotnet run --project src/Fx/Fx.csproj -f net10.0-windows10.0.19041.0 --artifacts-path $d/tests/.artifacts/build"* ]] \
    && ok bd_067wa "the Windows head is built into tests/.artifacts/build and started from there" \
    || bad bd_067wa "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-160) // cmd.exe ran: ${line:-nothing}"
  [[ "$line" != *" -- "* && "$line" == *"set WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS=--remote-debugging-port="* ]] \
    && ok bd_067wb "control: with no launch settings the Windows head starts as before, with its DevTools port and no arguments" \
    || bad bd_067wb "cmd.exe ran: ${line:-nothing}"
  d="$(_n30_win_fx bd067wp)"; p="$(_free_port)"
  out="$(_n30_wboot "$d" "$p" --published "$d/pub")"; _n30_logged "$d/cmd.log"; _n30_stop "$d" "$p"
  line="$(tail -1 "$d/cmd.log" 2>/dev/null)"
  grep -q '^BOOTED head=windows mode=cdp .*published=' <<<"$out" && [[ "$line" == *"cd /d $d/pub&& $d/pub/Fx.exe"* && "$line" != *"dotnet"* ]] \
    && ok bd_067wc "--published <folder> starts that build's Fx.exe from its folder, and builds nothing" \
    || bad bd_067wc "$(grep -E '^(BOOTED|NONE)|unknown' <<<"$out" | cut -c1-160) // cmd.exe ran: ${line:-nothing}"
  d="$(_n30_win_fx bd067ws)"; p="$(_free_port)"
  printf '{"Verify": {"Published": "%s/pub/Fx.exe"}}\n' "$d" > "$d/tests/verify/testsettings.json"
  out="$(_n30_wboot "$d" "$p")"; _n30_logged "$d/cmd.log"; _n30_stop "$d" "$p"
  line="$(tail -1 "$d/cmd.log" 2>/dev/null)"
  [[ "$line" == *"$d/pub/Fx.exe"* && "$line" != *"dotnet run"* ]] \
    && ok bd_067wd "the test-settings key Verify:Published does the same" \
    || bad bd_067wd "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-160) // cmd.exe ran: ${line:-nothing}"
  # adopt --cdp: a hand-started embedded-browser head
  d="$SCRATCH/bd067wa"; rm -rf "$d"; mkdir -p "$d"; _n30_cdp "$d/fx-cdp"
  p="$(_free_port)"; python3 "$d/fx-cdp" "$p" >/dev/null 2>&1 & local srv=$!; _n30_wait_port "$p"
  out="$(cd "$d" && bash "$UTILS/tf-verify-boot.sh" adopt --cdp "http://127.0.0.1:$p" 2>&1)"
  local rec; rec="$(_n30_rec "$d/tests/.artifacts/verify/boot.json" 's.get("head"), s.get("mode"), s.get("url"), s.get("attach")')"
  ( cd "$d" && bash "$UTILS/tf-verify-boot.sh" stop --port "$p" ) >/dev/null 2>&1
  local alive=0; kill -0 "$srv" 2>/dev/null && alive=1; kill "$srv" 2>/dev/null
  grep -q '^BOOTED head=windows mode=cdp ' <<<"$out" && [[ "$rec" == "('windows', 'cdp', 'http://127.0.0.1:$p', True)" && $alive -eq 1 ]] \
    && ok bd_067we "adopt --cdp records a hand-started desktop head as mode=cdp, and stop leaves it running" \
    || bad bd_067we "$(tail -1 <<<"$out" | cut -c1-140) // record: $rec // still running after stop: $alive"
}

# --- TrStudio TF-013/TF-014, Sevak TF-013 (rule e) on Windows: an app that needs launch arguments was started without ----
# The boot had no launch-arguments setting: an app that must open on a test library started on the owner's own. Now
# Verify:Launch:Arguments goes with every launch, and with Verify:Launch:NeedsArguments true and none set the app is
# never started: a copy already running (its DevTools answering) is attached to, else NONE kind=launch-args.
la_013() {
  local d p out rec srv alive
  d="$(_n30_win_fx la013n)"; p="$(_free_port)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true, "Arguments": ""}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(_n30_wboot "$d" "$p")"; _n30_stop "$d" "$p"
  grep -q '^NONE head=windows kind=launch-args .*Verify:Launch:NeedsArguments.*Verify:Launch:Arguments' <<<"$out" && [[ ! -s "$d/cmd.log" ]] \
    && ok la_013a "an app marked as needing launch arguments, with none set and no copy running, is not started: NONE kind=launch-args names both keys" \
    || bad la_013a "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-180) // cmd.exe ran: $(head -1 "$d/cmd.log" 2>/dev/null | cut -c1-100)"
  # a copy already running, its DevTools answering on the relay port: attached, never started again, never stopped
  echo 4242 > "$d/win.ids"; : > "$d/cmd.log"
  python3 "$d/bin/fx-cdp" "$p" >/dev/null 2>&1 & srv=$!; _n30_wait_port "$p"
  out="$(_n30_wboot "$d" "$p")"
  rec="$(_n30_rec "$d/tests/.artifacts/verify/boot-$p.json" 's.get("mode"), s.get("attach"), s.get("pids"), s.get("win_pids"), s.get("win_image")')"
  _n30_stop "$d" "$p"; alive=0; kill -0 "$srv" 2>/dev/null && alive=1; kill "$srv" 2>/dev/null
  grep -q '^BOOTED head=windows mode=cdp attach=yes' <<<"$out" && [[ ! -s "$d/cmd.log" && ! -s "$d/taskkill.log" && "$rec" == "('cdp', True, [], None, None)" && $alive -eq 1 ]] \
    && ok la_013b "with a copy running, the boot attaches to it (mode=cdp, attach), starts nothing, and stop closes nothing" \
    || bad la_013b "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-160) // record $rec // cmd.exe: $(head -1 "$d/cmd.log" 2>/dev/null | cut -c1-80) // taskkill: $(cat "$d/taskkill.log" 2>/dev/null) // alive $alive"
  # with the arguments set, every launch carries them: dotnet run after --, a published exe after its name
  d="$(_n30_win_fx la013a)"; p="$(_free_port)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true, "Arguments": "--profile Verify"}}}\n' > "$d/tests/verify/testsettings.json"
  # the stand-in cmd.exe is started in the background and the stand-in relay answers without it, so BOOTED can come
  # before cmd.exe has written its line, and stop then ends it unwritten (failed 1 run in 13 on the Mac mini, 1 Dec 2026)
  out="$(_n30_wboot "$d" "$p")"; _n30_logged "$d/cmd.log"; _n30_stop "$d" "$p"
  local l1 l2 o1; l1="$(tail -1 "$d/cmd.log" 2>/dev/null)"; : > "$d/cmd.log"; o1="$(grep -E '^(BOOTED|NONE)' <<<"$out" | head -1 | cut -c1-120)"
  out="$out$(_n30_wboot "$d" "$p" --published "$d/pub")"; _n30_logged "$d/cmd.log"; _n30_stop "$d" "$p"; l2="$(tail -1 "$d/cmd.log" 2>/dev/null)"
  grep -Eq -- 'dotnet run .* -- +--profile Verify$' <<<"$l1" && [[ "$l2" == *"Fx.exe --profile Verify" ]] \
    && ok la_013c "Verify:Launch:Arguments goes with every Windows launch (after -- for dotnet run, after the exe)" \
    || bad la_013c "dotnet run: ${l1:-nothing} (the boot said: ${o1:-nothing}) // published: ${l2:-nothing}"
}

# --- TrStudio TF-013/TF-014, Sevak TF-013 (rule e) on the Mac boot -------------------------------------------------------
# The Mac boot launched the Debug app with `open -n` and no arguments, so it opened on the owner's own library. Now the
# arguments go to `open --args` and to the mac2 session; with NeedsArguments and none set, nothing is built or opened: a
# running copy is attached to, else NONE kind=launch-args. The .app is found in tests/.artifacts/build (rule d).
# Control: a project with no launch settings opens as before.
_n30_mac_fx() {   # <name> -> fixture dir, a stand-in Appium already listening (its port in appium.port)
  local d="$SCRATCH/$1"; rm -rf "$d"; mkdir -p "$d/bin" "$d/home" "$d/src/A/Platforms/MacCatalyst" "$d/.tfcore" "$d/tests/verify" "$d/inst/Fx.app/Contents/MacOS"
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><TargetFrameworks>net10.0-maccatalyst</TargetFrameworks><UseMaui>true</UseMaui><AssemblyName>Fx</AssemblyName></PropertyGroup></Project>\n' > "$d/src/A/A.csproj"
  _n30_dotnet "$d" "$d/bin/dotnet"
  cat > "$d/bin/open" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "__D__/open.log"
nohup sleep 60 >/dev/null 2>&1 < /dev/null &
echo $! > "__D__/app.pid"
SH
  cat > "$d/bin/pgrep" <<'SH'
#!/usr/bin/env bash
[[ "$*" == *Fx.app* && -f "__D__/app.pid" ]] && kill -0 "$(cat "__D__/app.pid")" 2>/dev/null && { cat "__D__/app.pid"; exit 0; }
exit 1
SH
  printf '#!/usr/bin/env bash\n[[ -f "%s/app.running" ]] && cat "%s/app.running"\nexit 0\n' "$d" "$d" > "$d/bin/ps"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s/osascript.log"\n' "$d" > "$d/bin/osascript"
  printf '#!/usr/bin/env bash\necho com.fx.app\n' > "$d/bin/plutil"
  printf '#!/usr/bin/env bash\necho "This device does not require user authentication to enable Automation Mode."\n' > "$d/bin/automationmodetool"
  printf '#!/usr/bin/env bash\necho 15.0\n' > "$d/bin/sw_vers"   # a real Mac's sw_vers would make a missing scene manifest fatal
  # The real appium sits beside node on PATH and lists no driver under the fixture's HOME (a Mac with Appium, 4 Dec)
  printf '#!/usr/bin/env bash\n[[ "$*" == *"driver list"* ]] && echo '"'"'{"mac2":{"version":"99.0.0"}}'"'"'\nexit 0\n' > "$d/bin/appium"
  tf_sed_inplace "s#__D__#$d#g" "$d/bin/open"; tf_sed_inplace "s#__D__#$d#g" "$d/bin/pgrep"; chmod +x "$d/bin/"*
  cat > "$d/fake-appium.mjs" <<'JS'
import { createServer } from 'node:http';
import { appendFileSync, writeFileSync } from 'node:fs';
const [log, portFile] = process.argv.slice(2);
const src = '<?xml version="1.0"?><XCUIElementTypeApplication><XCUIElementTypeWindow x="0" y="0" width="1280" height="800" title="Fx">'
  + '<XCUIElementTypeGroup x="0" y="28" width="1280" height="700"><XCUIElementTypeStaticText value="Home" x="20" y="40" width="300" height="20"/>'
  + '</XCUIElementTypeGroup></XCUIElementTypeWindow></XCUIElementTypeApplication>';
const srv = createServer((req, res) => {
  let b = ''; req.on('data', (c) => { b += c; });
  req.on('end', () => {
    const send = (code, v) => { res.writeHead(code, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ value: v })); };
    if (req.url === '/status') return send(200, { ready: true });
    if (req.method === 'POST' && req.url === '/session') { appendFileSync(log, b + '\n'); return send(200, { sessionId: 's1', capabilities: {} }); }
    if (req.url.endsWith('/source')) return send(200, src);
    if (req.method === 'DELETE') return send(200, null);
    return send(404, { error: 'no such element', message: 'An element could not be located' });
  });
});
srv.listen(0, '127.0.0.1', () => writeFileSync(portFile, String(srv.address().port)));
JS
  node "$d/fake-appium.mjs" "$d/sessions.log" "$d/appium.port" >/dev/null 2>&1 & echo $! > "$d/appium.pid"
  local i=0; while [[ $i -lt 50 && ! -s "$d/appium.port" ]]; do sleep 0.1; i=$((i+1)); done
  printf 'runtimeVerification:\n  appium:\n    maccatalyst:\n      url: http://127.0.0.1:%s\n' "$(cat "$d/appium.port")" > "$d/.tfcore/core-config.yaml"
  printf '%s' "$d"
}
_n30_mboot() {   # <dir> -> the start's output
  local d="$1"
  tf_timeout 120 cat < <(cd "$d" && TF_BOOT_PLATFORM=macos TF_BUILD_PLATFORM=linux TF_TEST_USERS=0 HOME="$d/home" PATH="$d/bin:$(dirname "$(command -v node)"):/usr/bin:/bin" \
    bash "$UTILS/tf-verify-boot.sh" start --head maccatalyst --project src/A/A.csproj 2>&1)
}
_n30_mdone() {   # <dir>: stop the boot, the app stand-in and the stand-in Appium
  local d="$1" p; p="$(cat "$d/appium.port" 2>/dev/null)"
  ( cd "$d" && HOME="$d/home" PATH="$d/bin:/usr/bin:/bin" bash "$UTILS/tf-verify-boot.sh" stop --port "$p" ) >/dev/null 2>&1
  kill "$(cat "$d/appium.pid" 2>/dev/null)" "$(cat "$d/app.pid" 2>/dev/null)" 2>/dev/null
}
la_013m() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: la_013m — needs node\n'; return; }
  local d out caps rec alive
  d="$(_n30_mac_fx la013ma)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(_n30_mboot "$d")"; _n30_mdone "$d"
  grep -q '^NONE head=maccatalyst kind=launch-args .*no running copy' <<<"$out" && [[ ! -e "$d/open.log" && ! -e "$d/dotnet.log" ]] \
    && ok la_013ma "Mac: an app marked as needing launch arguments, with none set and no copy running, is neither built nor opened" \
    || bad la_013ma "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-180) // open: $(head -1 "$d/open.log" 2>/dev/null)"
  d="$(_n30_mac_fx la013mb)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true}}}\n' > "$d/tests/verify/testsettings.json"
  nohup sleep 60 >/dev/null 2>&1 < /dev/null & echo $! > "$d/app.pid"
  printf '%s/inst/Fx.app/Contents/MacOS/Fx --library test-verify\n' "$d" > "$d/app.running"
  out="$(_n30_mboot "$d")"
  rec="$(_n30_rec "$d/tests/.artifacts/verify/boot.json" 's.get("mode"), s.get("attach"), s.get("app_path", "").endswith("/inst/Fx.app"), len(s.get("pids", []))')"
  caps="$(tail -1 "$d/sessions.log" 2>/dev/null)"
  ( cd "$d" && HOME="$d/home" PATH="$d/bin:/usr/bin:/bin" bash "$UTILS/tf-verify-boot.sh" stop --port "$(cat "$d/appium.port")" ) >/dev/null 2>&1
  alive=0; kill -0 "$(cat "$d/app.pid")" 2>/dev/null && alive=1; _n30_mdone "$d"
  grep -q '^BOOTED head=maccatalyst mode=appium attach=yes' <<<"$out" && [[ ! -e "$d/open.log" && "$rec" == "('appium', True, True, 0)" && $alive -eq 1 ]] \
    && [[ "$caps" == *'"appium:bundleId":"com.fx.app"'* && "$caps" == *'"appium:noReset":true'* && "$caps" == *'"appium:appPath":"'*'/inst/Fx.app"'* ]] \
    && ok la_013mb "Mac: with a copy running the boot attaches to it, the mac2 session picks up that .app (bundle id beside it) without relaunching, and stop leaves it running" \
    || bad la_013mb "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-160) // record $rec // alive $alive // session ${caps:0:220}"
  d="$(_n30_mac_fx la013mc)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true, "Arguments": "--library test-verify"}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(_n30_mboot "$d")"
  rec="$(_n30_rec "$d/tests/.artifacts/verify/boot.json" 's.get("app_path", "")')"; caps="$(tail -1 "$d/sessions.log" 2>/dev/null)"; _n30_mdone "$d"
  grep -q '^BOOTED head=maccatalyst' <<<"$out" && [[ "$(tail -1 "$d/open.log" 2>/dev/null)" == *"--args -ApplePersistenceIgnoreState YES --library test-verify" ]] \
    && [[ "$caps" == *'"appium:arguments":["--library","test-verify"]'* ]] \
    && ok la_013mc "Mac: Verify:Launch:Arguments goes to open --args and to the mac2 session" \
    || bad la_013mc "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-160) // open: $(tail -1 "$d/open.log" 2>/dev/null) // session ${caps:0:200}"
  [[ "$rec" == "$d/tests/.artifacts/build/bin/A/debug_net10.0-maccatalyst/Fx.app" && ! -e "$d/src/A/bin" ]] \
    && ok la_013md "Mac: the .app is built under tests/.artifacts/build and opened from there, nothing beside the project" \
    || bad la_013md "app_path: $rec // beside the project: $(ls "$d/src/A" | tr '\n' ' ')"
  d="$(_n30_mac_fx la013me)"
  out="$(_n30_mboot "$d")"; _n30_mdone "$d"
  grep -q '^BOOTED head=maccatalyst mode=appium ' <<<"$out" && [[ "$(tail -1 "$d/open.log" 2>/dev/null)" == *"--args -ApplePersistenceIgnoreState YES" ]] \
    && ok la_013me "control: a project with no launch settings is built and opened as before" \
    || bad la_013me "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-160) // open: $(tail -1 "$d/open.log" 2>/dev/null)"
  # owner, 1 Dec 2026: the installed app is open on the owner's own library when the boot starts
  d="$(_n30_mac_fx la013mf)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true, "Arguments": "--library test-verify"}}}\n' > "$d/tests/verify/testsettings.json"
  printf '  501 %s/inst/Fx.app/Contents/MacOS/Fx\n' "$d" > "$d/app.running"
  out="$(_n30_mboot "$d")"; _n30_mdone "$d"
  grep -q "^NONE head=maccatalyst kind=launch-args reason=not started: $d/inst/Fx.app (pid 501) is running without the project's launch arguments" <<<"$out" \
    && [[ ! -e "$d/open.log" && ! -s "$d/sessions.log" ]] \
    && ok la_013mf "Mac: with the owner's own copy open (no launch arguments), the boot opens nothing beside it and asks for no session" \
    || bad la_013mf "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-200) // open: $(tail -1 "$d/open.log" 2>/dev/null) // sessions: $(grep -c . "$d/sessions.log" 2>/dev/null)"
  d="$(_n30_mac_fx la013mg)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true, "Arguments": "--library test-verify"}}}\n' > "$d/tests/verify/testsettings.json"
  printf '  777 /Applications/Other.app/Contents/MacOS/Other\n' > "$d/app.running"
  printf '#!/usr/bin/env bash\n[[ "$*" == *Other.app* ]] && echo com.other.app || echo com.fx.app\n' > "$d/bin/plutil"
  out="$(_n30_mboot "$d")"; _n30_mdone "$d"
  grep -q '^BOOTED head=maccatalyst mode=appium ' <<<"$out" && [[ "$(tail -1 "$d/open.log" 2>/dev/null)" == *"--library test-verify" ]] \
    && ok la_013mg "control: another program running without those arguments stops nothing; the test copy is opened with them" \
    || bad la_013mg "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-200) // open: $(tail -1 "$d/open.log" 2>/dev/null)"
  # owner, 9 Dec 2026: no arguments set and the owner's installed copy running: it was attached to; now refused
  d="$(_n30_mac_fx la013mh)"
  printf '{"Verify": {"Launch": {"NeedsArguments": true}}}\n' > "$d/tests/verify/testsettings.json"
  printf '/Applications/Fx.app/Contents/MacOS/Fx\n' > "$d/app.running"
  out="$(_n30_mboot "$d")"; _n30_mdone "$d"
  grep -q '^NONE head=maccatalyst kind=launch-args .*the copy running is /Applications/Fx.app, not a build inside this project' <<<"$out" \
    && [[ ! -e "$d/open.log" && ! -s "$d/sessions.log" && ! -e "$d/dotnet.log" ]] \
    && ok la_013mh "Mac: no launch arguments set and the owner's installed copy running: refused, not attached, nothing built or opened" \
    || bad la_013mh "$(grep -E '^(BOOTED|NONE)' <<<"$out" | cut -c1-220) // sessions: $(grep -c . "$d/sessions.log" 2>/dev/null)"
}

# --- TrStudio TF-014 (rule e) in tf-appium.mjs: a screen check's mac2 session closed the running test copy --------------
# openSession() named the app by its .app path with no noReset, and mac2 then restarts an app that is running, with no
# arguments: the owner's own library. Now a running copy is picked up with noReset (never relaunched; by its .app since
# TF-073 of 5 Dec 2026, as by bundle id alone macOS may name another copy), an
# app not running is launched with the project's arguments, and one that needs them is never launched without.
# Controls: the --env path (Sevak TF-013) and the owner-screen switch still hold.
la_013s() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: la_013s — needs node\n'; return; }
  local d="$SCRATCH/la013s" out; rm -rf "$d"; mkdir -p "$d/bin" "$d/set"
  cat > "$d/bin/pgrep" <<'SH'
#!/usr/bin/env bash
[[ -f "__D__/running" ]] && { echo 4242; exit 0; }
exit 1
SH
  tf_sed_inplace "s#__D__#$d#g" "$d/bin/pgrep"; printf '#!/usr/bin/env bash\necho com.fx.app\n' > "$d/bin/plutil"
  printf '#!/usr/bin/env bash\n[[ -f "%s/ps.out" ]] && cat "%s/ps.out"\nexit 0\n' "$d" "$d" > "$d/bin/ps"; chmod +x "$d/bin/"*   # the programs "running": none unless ps.out says
  cat > "$d/s.mjs" <<'JS'
const calls = [];
globalThis.fetch = async (url, opt = {}) => {
  calls.push({ url, method: opt.method, body: opt.body ? JSON.parse(opt.body) : null });
  return new Response(JSON.stringify({ value: opt.method === 'POST' && url.endsWith('/session') ? { sessionId: 's1' } : null }), { status: 200 });
};
const { openSession } = await import(process.argv[2]);
const opts = JSON.parse(process.argv[3]);
try { await openSession('http://127.0.0.1:1', opts); const c = calls.find((x) => x.url.endsWith('/session')).body.capabilities.alwaysMatch; console.log(JSON.stringify(c)); }
catch (e) { console.log(JSON.stringify({ error: e.message, posted: calls.length })); }
JS
  _s() {   # <boot record JSON or ''> <openSession options JSON> [VAR=value…]
    local rec="$1" o="$2"; shift 2
    [[ -n "$rec" ]] && printf '%s\n' "$rec" > "$d/boot.json" || rm -f "$d/boot.json"
    (cd "$d" && env "$@" TF_BOOT_STATE="$d/boot.json" TF_TESTSETTINGS_DIR="$d/set" PATH="$d/bin:$PATH" node s.mjs "$UTILS/tf-appium.mjs" "$o" 2>&1 | tail -1)
  }
  local A='{"bundleId":"com.fx.app","appPath":"/Apps/Fx.app"}'
  touch "$d/running"; out="$(_s '' "$A")"; rm -f "$d/running"
  [[ "$out" == *'"appium:appPath":"/Apps/Fx.app"'* && "$out" == *'"appium:bundleId":"com.fx.app"'* && "$out" == *'"appium:noReset":true'* && "$out" == *'"appium:skipAppKill":true'* ]] \
    && ok la_013sa "a running copy is picked up by its .app with its bundle id beside it, noReset and skipAppKill: mac2 activates it, never relaunches it (TF-073)" \
    || bad la_013sa "${out:0:240}"
  out="$(_s '{"launch_args":["--library","test-verify"],"needs_args":true}' "$A")"
  [[ "$out" == *'"appium:appPath":"/Apps/Fx.app"'* && "$out" == *'"appium:arguments":["--library","test-verify"]'* ]] \
    && ok la_013sb "an app that is not running is launched with the boot record's launch arguments" \
    || bad la_013sb "${out:0:240}"
  out="$(_s '{"launch_args":[],"needs_args":true}' "$A")"
  [[ "$out" == *'"error":"not launched: the project marks the app as needing launch arguments'* && "$out" == *'"posted":0'* ]] \
    && ok la_013sc "an app that needs launch arguments, with none and no copy running, is never launched: no session is asked for" \
    || bad la_013sc "${out:0:240}"
  printf '{"Verify": {"Launch": {"Arguments": "--library '"'"'test verify'"'"'"}}}\n' > "$d/set/testsettings.json"
  out="$(_s '' "$A")"; rm -f "$d/set/testsettings.json"
  [[ "$out" == *'"appium:arguments":["--library","test verify"]'* ]] \
    && ok la_013sd "with no boot record, the test settings give the arguments" || bad la_013sd "${out:0:240}"
  out="$(_s '{"env":{"SEVAK_VERIFICATION_MODE":"1"}}' "$A")"
  [[ "$out" == *'"appium:appPath":"/Apps/Fx.app"'* && "$out" == *'"appium:environment":{"SEVAK_VERIFICATION_MODE":"1"}'* && "$out" != *'appium:arguments'* ]] \
    && ok la_013se "control: with no launch settings the session is opened as before, the boot's --env included (Sevak TF-013)" \
    || bad la_013se "${out:0:240}"
  out="$(_s '' "$A" TF_OWNER_SCREEN=1)"
  [[ "$out" == *'skipped: the owner is using this screen'* && "$out" == *'"posted":0'* ]] \
    && ok la_013sf "control: the owner's screen switch still opens no session" || bad la_013sf "${out:0:240}"
  # owner, 1 Dec 2026: the installed app open on the owner's own library, with no arguments, while a check runs
  local L='{"launch_args":["--library","test-verify"],"needs_args":true}'
  touch "$d/running"; printf '  501 /Applications/Fx.app/Contents/MacOS/Fx\n' > "$d/ps.out"; out="$(_s "$L" "$A")"
  [[ "$out" == *'"error":"not attached: /Applications/Fx.app (pid 501) is running without the project'* && "$out" == *'"posted":0'* ]] \
    && ok la_013sg "a copy running without the project's launch arguments is the owner's own: no session is asked for, and it is named" \
    || bad la_013sg "${out:0:300}"
  printf '  502 /Apps/Fx.app/Contents/MacOS/Fx --library test-verify\n' > "$d/ps.out"; out="$(_s "$L" "$A")"; rm -f "$d/running" "$d/ps.out"
  [[ "$out" == *'"appium:appPath":"/Apps/Fx.app"'* && "$out" == *'"appium:noReset":true'* ]] \
    && ok la_013sh "control: the test copy, running with the arguments, is picked up by its .app" || bad la_013sh "${out:0:300}"
}

N30_CASES+=(bd_067 bd_067w la_013 la_013m la_013s)
