# tests/faults/d04-cases.sh — sourced by tests/faults/run.sh; the cases of 4 Dec 2026 (project A TF-063 to TF-072,
# TrStudio TF-015 to TF-020). Uses run.sh's ok/bad/$SCRATCH/$ROOT/$UTILS. Each fails on the scripts of 4 Dec morning
# (TF_REGRESSION_UTILS) and has a control half.

# --- project A TF-072 a: the owner kept one fixed test database, and the verify refused it before any row --------------
# The owner chose to keep project AVerify for later runs; check 3 of tf-db-reach.py (the verify's first step) called it
# "a fixed database, not one built from the test prefix", and the chained verify of 4 Dec graded no row. Now a database
# listed by name in Verify:Db:KeptTestDatabases passes check 3 and check 5. Controls: an unlisted fixed name still
# fails, and listing an owner database keeps it an owner database.
as_072a() {
  local d="$SCRATCH/d04_072a" out1 rc1 out2 rc2 out3 rc3
  rm -rf "$d"; mkdir -p "$d/tests/unit"
  _n30_settings "$d" Orchardly "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"Orchardly\"],\"KeptTestDatabases\":[\"OrchardlyVerify\"]},\"AppEnv\":{\"DatabaseName\":\"OrchardlyVerify\"}},\"Desktop\":{\"VerifyDatabase\":\"OrchardlyVerify\"},\"Db\":{\"StoredChartsDatabase\":\"OrchardlyVerify\"}}"
  printf 'public static class TestDb { public static readonly string[] TestPrefixes = { "OrchardlyTest", "OrchardlyVerify" }; }\n' > "$d/tests/unit/TestDb.cs"
  out1="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Orchardly 2>&1)"; rc1=$?
  python3 - "$d/tests/verify/testsettings.json" <<'PY'
import json, sys; p = sys.argv[1]; s = json.load(open(p)); s["Desktop"]["VerifyDatabase"] = "OrchardlyScratch"; json.dump(s, open(p, "w"))
PY
  out2="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Orchardly 2>&1)"; rc2=$?
  python3 - "$d/tests/verify/testsettings.json" <<'PY'
import json, sys; p = sys.argv[1]; s = json.load(open(p)); s["Desktop"]["VerifyDatabase"] = "Orchardly"; s["Verify"]["Db"]["KeptTestDatabases"] += ["Orchardly"]; json.dump(s, open(p, "w"))
PY
  out3="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Orchardly 2>&1)"; rc3=$?
  [[ $rc1 -eq 0 ]] && grep -q 'OrchardlyVerify (kept by the owner)' <<<"$out1" \
    && [[ $rc2 -eq 1 ]] && grep -q 'Desktop:VerifyDatabase = OrchardlyScratch is a fixed database' <<<"$out2" && grep -q 'KeptTestDatabases' <<<"$out2" \
    && [[ $rc3 -eq 1 ]] && grep -q 'Desktop:VerifyDatabase is the owner database Orchardly' <<<"$out3" \
    && ok as_072a "a fixed test database the owner kept (Verify:Db:KeptTestDatabases) passes the reach check; an unlisted one still fails, and listing an owner database does not make it a test one" \
    || bad as_072a "kept (exit $rc1): $(grep -E '^(FAIL|PASS)|^        ' <<<"$out1" | head -4 | cut -c1-120 | tr '\n' '/') // unlisted (exit $rc2) // owner (exit $rc3): $(grep -E '^        ' <<<"$out3" | head -2 | tr '\n' '/')"
}

# --- project A TF-072 b: a Mac head had no mockup comparison ------------------------------------------------------------
# tf-mockup-parity.sh took only --base or --cdp. Now --appium compares the screen the window shows (read from the
# accessibility tree through mac2) with its mockup drawn at the window's width. A stand-in Appium answers with a sign-in
# window. Fails: the window lacks the Password label and draws the button at half the mockup's height. Control: the
# same window with both, at a zoom of 1.2 (every control 1.2 times taller), passes; a second --screen is NOT-MEASURED.
_d04_appium() {   # <dir> <source xml file> -> starts a stand-in Appium; its port in <dir>/appium.port
  local d="$1"
  cat > "$d/fake-appium.mjs" <<'JS'
import { createServer } from 'node:http';
import { readFileSync, writeFileSync } from 'node:fs';
const [srcFile, portFile] = process.argv.slice(2);
const srv = createServer((req, res) => {
  let b = ''; req.on('data', (c) => { b += c; });
  req.on('end', () => {
    const send = (v) => { res.writeHead(200, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ value: v })); };
    if (req.method === 'POST' && req.url === '/session') return send({ sessionId: 's1', capabilities: {} });
    if (req.url.endsWith('/source')) return send(readFileSync(srcFile, 'utf8'));
    return send(null);
  });
});
srv.listen(0, '127.0.0.1', () => writeFileSync(portFile, String(srv.address().port)));
JS
  node "$d/fake-appium.mjs" "$2" "$d/appium.port" >/dev/null 2>&1 & echo $! > "$d/appium.pid"
  local i=0; while [[ $i -lt 50 && ! -s "$d/appium.port" ]]; do sleep 0.1; i=$((i+1)); done
}
_d04_window() {   # <password label?> <button height> <field height>
  local pw=""; [[ "$1" == yes ]] && pw='<XCUIElementTypeStaticText value="Password" x="400" y="300" width="80" height="18"/>'
  printf '<?xml version="1.0"?><XCUIElementTypeApplication><XCUIElementTypeWindow x="0" y="0" width="1024" height="768" title="Orchardly"><XCUIElementTypeMenuBar x="0" y="0" width="1024" height="24"><XCUIElementTypeMenuBarItem title="File" x="0" y="0" width="30" height="20"/></XCUIElementTypeMenuBar><XCUIElementTypeGroup x="0" y="28" width="1024" height="700"><XCUIElementTypeWebView x="0" y="28" width="1024" height="700">'
  printf '<XCUIElementTypeStaticText value="Welcome to Orchardly" x="400" y="120" width="260" height="30"/><XCUIElementTypeStaticText value="Email Address" x="400" y="200" width="110" height="18"/>'
  printf '<XCUIElementTypeTextField label="" value="" x="400" y="222" width="300" height="%s"/>%s<XCUIElementTypeSecureTextField label="" value="" x="400" y="322" width="300" height="%s"/>' "$3" "$pw" "$3"
  printf '<XCUIElementTypeButton title="Sign in" x="400" y="400" width="300" height="%s"/></XCUIElementTypeWebView></XCUIElementTypeGroup></XCUIElementTypeWindow></XCUIElementTypeApplication>' "$2"
}
as_072b() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_072b — needs playwright\n'; return; }
  local d="$SCRATCH/d04_072b" out1 rc1 out2 rc2
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/u"
  cp "$UTILS"/tf-*.mjs "$UTILS"/tf-mockup-parity.sh "$UTILS"/tf-lock.sh "$d/u/"; ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"
  cat > "$d/docs/mockups/sign-in.html" <<'HTML'
<!DOCTYPE html><html><head><style>input,button{display:block;height:40px;width:300px;margin:8px 0}</style></head><body>
<main><h1>Welcome to Orchardly</h1><form><label>Email Address<input type="email" aria-label="Email Address"></label>
<label>Password<input type="password" aria-label="Password"></label><button type="submit">Sign in</button></form>
<p data-tf-sample>Ines Varga signed in on 3 Dec</p></main></body></html>
HTML
  _d04_window no 20 48 > "$d/src.xml"; _d04_appium "$d" "$d/src.xml"
  local url="http://127.0.0.1:$(cat "$d/appium.port")"
  out1="$(cd "$d" && bash u/tf-mockup-parity.sh --appium "$url" --screen sign-in=/ --json-out "$d/p1.json" 2>&1)"; rc1=$?
  _d04_window yes 48 48 > "$d/src.xml"
  out2="$(cd "$d" && bash u/tf-mockup-parity.sh --appium "$url" --screen sign-in=/ --screen sign-in=/again --json-out "$d/p2.json" 2>&1)"; rc2=$?
  kill "$(cat "$d/appium.pid")" 2>/dev/null
  [[ $rc1 -eq 5 ]] && grep -q '"password" is in the mockup and not on the window' <<<"$out1" && grep -q 'size: "sign in" is 20 pt tall' <<<"$out1" \
    && ! grep -q 'ines varga' <<<"$out1" && grep -q '"verdict": "FAIL"' "$d/p1.json" \
    && [[ $rc2 -eq 6 ]] && grep -q '^PASS .* sign-in' <<<"$out2" && grep -q '^NOT-MEASURED .*one screen at a time' <<<"$out2" \
    && ok as_072b "a Mac head's sign-in window is compared with its mockup through mac2: a missing label and a half-height button fail; the full window at 1.2 zoom passes, and a second screen is not measured" \
    || bad as_072b "first (exit $rc1): $(head -5 <<<"$out1" | cut -c1-120 | tr '\n' '/') // second (exit $rc2): $(head -4 <<<"$out2" | cut -c1-120 | tr '\n' '/')"
}
N30_CASES+=(as_072a as_072b)

# --- project A TF-064: the selfcheck said "no counts line" for a phase holding Owner-UAT rows ---------------------------
# tf-build-list.py prints "…, 0 roadmap, 2 Owner-UAT, 25 total" when such rows exist; the selfcheck's pattern did not
# allow that term, so project A's phase 4 read as a broken framework. Control: a phase without Owner-UAT rows still
# checks, and the arithmetic still counts the Owner-UAT rows (no "in no category").
as_064() {
  local d="$SCRATCH/d04_064" out
  _bl_fx "$d" 1 Fx-Checklist.md
  out="$(bash "$UTILS/tf-selfcheck.sh" "$d" 2>&1)"
  grep -q 'tf-build-list.*Fx p1: 3 rows, all accounted for' <<<"$out" && ! grep -q 'no counts line' <<<"$out" \
    && ok as_064 "a phase with an Owner-UAT row is counted by the selfcheck (3 rows, all accounted for), not reported as having no counts line" \
    || bad as_064 "$(grep 'tf-build-list' <<<"$out" | head -2 | cut -c1-160 | tr '\n' '/')"
}
N30_CASES+=(as_064)

# --- project A TF-063: an id used twice was counted once and said nothing ------------------------------------------------
# project A's TrBlazeUI feedback file held TR-016 to TR-018 twice each; tf-feedback.sh printed "3 open" and listed each once.
# Now every entry is counted, each repeated id is named, the command exits 1, and the document check refuses the file.
# Control: a reply heading under "## Replies from …" that repeats an entry's id (AppManager's shape) is not a duplicate.
as_063() {
  local d="$SCRATCH/d04_063" out rc out2 rc2
  rm -rf "$d"; mkdir -p "$d/docs"
  { printf '# Fx feedback\n\n## Summary\n6 entries: 6 open. Nothing is blocked.\n\n## Entries\n\n'
    for i in 16 17 18 16 17 18; do printf '### TR-0%s — a fault\n\n- **Status:** open\n- **Blocks:** no\n\n' "$i"; done; } > "$d/docs/Fx-TrBlazeUI-Feedback.md"
  out="$(cd "$d" && python3 "$UTILS/tf_feedback.py" Fx 2>&1)"; rc=$?
  { printf '# Fx feedback\n\n## Summary\n2 entries: 1 open. Nothing is blocked.\n\n## Entries\n\n### TR-001 — one\n\n- **Status:** open\n\n'
    printf '### TR-002 — two\n\n- **Status:** open\n\n## Replies from TrBlazeUI\n\n### TR-002 — fixed 2026-12-01\n\nFixed upstream.\n'; } > "$d/docs/Fx-TrBlazeUI-Feedback.md"
  out2="$(cd "$d" && python3 "$UTILS/tf_feedback.py" Fx 2>&1)"; rc2=$?
  [[ $rc -eq 1 ]] && grep -q 'TrBlazeUI: 6 open' <<<"$out" && grep -q 'WARN duplicate id: TR-016 heads 2 entries' <<<"$out" \
    && grep -q 'TR-018 heads 2' <<<"$out" && [[ $rc2 -eq 0 ]] && ! grep -q duplicate <<<"$out2" \
    && ok as_063 "an id heading two entries counts both (6 open, not 3) and is named, exit 1; a reply heading repeating an id is not a duplicate" \
    || bad as_063 "dup (exit $rc): $(head -3 <<<"$out" | tr '\n' '/' | cut -c1-200) // reply (exit $rc2): $(head -2 <<<"$out2" | tr '\n' '/')"
}
N30_CASES+=(as_063)

# --- project A TF-069: the dependency guard read a variable inside a Python heredoc as a shell assignment --------------
# One call held a Python script that put a connection string in a variable named conn and wrote it to a settings file,
# then ran the reach check; the guard refused it as "conn points the application … at a connection string chosen here".
# Now a heredoc fed to python or node, and `python3 -c` source, are program text, not shell. Controls: an inline and an
# exported connection string in front of a test command, and the same export inside a heredoc fed to bash, are refused.
as_069() {
  local h="${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/guard-verify-deps.sh" n=0 c rc
  _g069() { python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","tool_input":{"command":sys.argv[1]}}))' "$1" | bash "$h" >/dev/null 2>&1; }
  c=$'python3 - <<\'EOF\'\nconn = "Host=127.0.0.1;Port=5432;Database=OrchardlyVerify"\nopen("tests/verify/x.json","w").write(conn)\nEOF\npython3 tests/verify/db-reach-check.py'
  _g069 "$c"; rc=$?; [[ $rc -eq 0 ]] || { n=$((n+1)); note "as_069: the Python heredoc was refused (exit $rc)"; }
  _g069 $'python3 -c \'conn = "Host=x;Port=5432"; print(conn)\' && dotnet test'; rc=$?; [[ $rc -eq 0 ]] || { n=$((n+1)); note "as_069: python -c source was refused"; }
  _g069 'ConnectionStrings__Db="Host=10.0.0.9;Port=5432" dotnet test'; rc=$?; [[ $rc -eq 2 ]] || { n=$((n+1)); note "as_069: an inline connection string passed (exit $rc)"; }
  _g069 $'export DB_CONN="Host=10.0.0.9;Port=5432"\ndotnet test'; rc=$?; [[ $rc -eq 2 ]] || { n=$((n+1)); note "as_069: an exported connection string passed"; }
  _g069 $'bash <<\'EOF\'\nexport DB_CONN="Host=10.0.0.9;Port=5432"\ndotnet test\nEOF'; rc=$?; [[ $rc -eq 2 ]] || { n=$((n+1)); note "as_069: a heredoc fed to bash passed (exit $rc)"; }
  [[ $n -eq 0 ]] && ok as_069 "a connection string inside a Python heredoc or python -c is program text and passes; inline, exported or bash-heredoc ones in front of a test are still refused" \
    || bad as_069 "$n of 5 halves wrong"
}
N30_CASES+=(as_069)

# --- TrStudio TF-015: a stale shared compiler server failed every Razor file on a Mac, reported as real errors --------
# Another project built at the same time; 62 RZ1021 and CS0246 errors in eight untouched files; the same sources built
# with UseSharedCompilation=false passed. Now a rung off WSL that fails with Razor errors runs once more without a
# shared compiler server (for this build only; no server is shut down, so another project's build is not broken).
# Controls: errors that stay are reported as real, saying the build ran again; a C# error alone is not run again;
# the test's own arguments are kept on the run again.
ts_015() {
  local e="$SCRATCH/d04_015"; rm -rf "$e"; mkdir -p "$e/bin" "$e/home"
  printf '<Project Sdk="Microsoft.NET.Sdk.Razor"></Project>\n' > "$e/Fx.csproj"
  cat > "$e/bin/dotnet" <<'SH'
#!/usr/bin/env bash
here="$(cd "$(dirname "$0")/.." && pwd)"
echo "$* | ${UseSharedCompilation:-} ${MSBUILDDISABLENODEREUSE:-}" >> "$here/calls"
[[ "$1" == "build-server" ]] && exit 0
case "$(cat "$here/mode")" in
  stale) [[ " $* " == *" -p:UseSharedCompilation=false "* ]] && { echo "Build succeeded."; exit 0; }
         echo 'src/UI/Pages/Home.razor(3,1): error RZ1021: Markup in a code block must start with a tag.'
         echo 'src/UI/Shared/Nav.razor(9,4): error CS0246: The type or namespace name CascadingParameter could not be found'; exit 1 ;;
  real)  echo 'src/UI/Pages/Home.razor(3,1): error RZ1021: Markup in a code block must start with a tag.'; exit 1 ;;
  cs)    echo 'src/UI/Start.cs(4,9): error CS0103: The name x does not exist in the current context'; exit 1 ;;
esac
SH
  chmod +x "$e/bin/dotnet"
  _ts015() { rm -f "$e/calls"; echo "$1" > "$e/mode"; shift
    ( cd "$e" && PATH="$e/bin:/usr/bin:/bin" HOME="$e/home" TF_BUILD_PLATFORM=macos TF_TEST_USERS=0 bash "$UTILS/tf-build.sh" "$@" 2>&1 | grep -m1 -E '^(PASS|FAIL|NOT-RUN)' ); }
  local n=0 line
  line="$(_ts015 stale build Fx.csproj)"
  grep -q '^PASS .*from a stale compiler server, and it passed once it ran without a shared compiler server' <<<"$line" \
    && [[ "$(grep -c '^build ' "$e/calls")" -eq 2 ]] && ! grep -q '^build-server' "$e/calls" && grep -q 'UseSharedCompilation=false -nodeReuse:false.*| false 1$' "$e/calls" \
    || { n=$((n+1)); note "stale: ${line:0:200} // $(tr '\n' ';' < "$e/calls" | cut -c1-240)"; }
  line="$(_ts015 real build Fx.csproj)"
  grep -q "^FAIL  real errors .*RZ1021.*still there after it ran without a shared compiler server" <<<"$line" || { n=$((n+1)); note "real: ${line:0:200}"; }
  line="$(_ts015 cs build Fx.csproj)"
  grep -q '^FAIL  real errors .*CS0103' <<<"$line" && [[ "$(grep -c '^build ' "$e/calls")" -eq 1 ]] || { n=$((n+1)); note "cs: ${line:0:160}"; }
  line="$(_ts015 real test Fx.csproj -- --filter Category=Live)"
  grep 'UseSharedCompilation=false' "$e/calls" | grep -q -- '--filter Category=Live.*-nodeReuse:false' || { n=$((n+1)); note "test args: $(tail -1 "$e/calls" | cut -c1-200)"; }
  [[ $n -eq 0 ]] && ok ts_015 "on a Mac, Razor errors from a stale shared compiler server: the build runs once more without one and passes, saying so; real Razor errors stay FAIL; a C# error is not run again; the test's filter is kept" \
    || bad ts_015 "$n of 4 halves wrong"
}
N30_CASES+=(ts_015)

# --- TrStudio TF-017: the standards scan read a Python virtual environment as test code --------------------------------
# data/local-voice/venv held sympy, mpmath and numpy, whose own tests read the environment: 1,450 test files and a FAIL.
# Now a folder holding pyvenv.cfg, and any site-packages, is not read. Control: the project's own test in the same tree
# that reads the environment still fails.
ts_017() {
  local d="$SCRATCH/d04_017" out rc
  rm -rf "$d"; mkdir -p "$d/data/local-voice/venv/lib/python3.12/site-packages/sympy/testing" "$d/data/local-voice/tests" "$d/tests/unit"
  printf 'home = /usr/bin\n' > "$d/data/local-voice/venv/pyvenv.cfg"
  printf 'import os\nx = os.environ.get("SYMPY_DEBUG")\n' > "$d/data/local-voice/venv/lib/python3.12/site-packages/sympy/testing/test_env.py"
  mkdir -p "$d/tools/lib/python3.12/site-packages/np/tests"; printf 'import os\ny = os.environ["NPY"]\n' > "$d/tools/lib/python3.12/site-packages/np/tests/test_np.py"
  printf 'public class Ok { [Fact] public void A() => Assert.True(true); }\n' > "$d/tests/unit/OkTests.cs"
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  local out2 rc2
  printf 'import os\nv = os.environ.get("VOICE_URL")\n' > "$d/data/local-voice/tests/test_voice.py"
  out2="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc2=$?
  [[ $rc -eq 0 ]] && ! grep -qE 'sympy|test_np' <<<"$out" && [[ $rc2 -eq 1 ]] && grep -q 'test_voice.py:2' <<<"$out2" \
    && ok ts_017 "a virtual environment (pyvenv.cfg) and site-packages are not read as test code; the project's own Python test beside them still is" \
    || bad ts_017 "venv (exit $rc): $(tr '\n' ' ' <<<"$out" | cut -c1-200) // own test (exit $rc2): $(tr '\n' ' ' <<<"$out2" | cut -c1-160)"
}
N30_CASES+=(ts_017)

# --- TrStudio TF-018: the fake-mode test password could not be set, and the refusal did not say how -------------------
# Answered, not opened: a run cannot tell a fake-mode password from a real one, so setting it stays the owner's (owner,
# 30 Nov: secrets are used, never shown). The refusal now names the owner's one line. Control: a non-secret key is set.
ts_018() {
  local g="${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/guard-run.sh" d="$SCRATCH/d04_018" out rc rc2
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/.tfcore"; printf '{}\n' > "$d/tests/verify/testsettings.json"
  _g018() { python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","tool_input":{"command":sys.argv[1]},"cwd":sys.argv[2]}))' "$1" "$d" \
    | (cd "$d" && CLAUDE_PROJECT_DIR="$d" bash "$g" 2>&1); }
  out="$(_g018 'python3 .tfcore/utils/tf-testsettings.py set-local Verify:Login:Password fake-mode-any-password')"; rc=$?
  _g018 'python3 .tfcore/utils/tf-testsettings.py set-local Verify:Login:Path /login' >/dev/null; rc2=$?
  grep -q 'the owner types, once: ! python3 .tfcore/utils/tf-testsettings.py set-local Verify:Login:Password <value>' <<<"$out" && [[ $rc2 -eq 0 ]] \
    && ok ts_018 "setting a test password is still refused, and the refusal names the owner's one line to type; a non-secret key is set" \
    || bad ts_018 "password (exit $rc): $(tr '\n' ' ' <<<"$out" | cut -c1-220) // path (exit $rc2)"
}
N30_CASES+=(ts_018)

# --- TrStudio TF-019: the 7-day sweep took files from a running head's copy ---------------------------------------------
# The boot copies the library's scripts into verify/run-<port>/ with their package dates (14 Nov); a compaction's sweep
# removed portal.js while the host served it, the Blazor circuit died and a row failed for that alone. Now a
# run-<port> folder is swept whole or not at all, and never while its boot-<port>.json names a live process. Control:
# an old file elsewhere under tests/.artifacts is still removed.
ts_019() {
  local d="$SCRATCH/d04_019" pid
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/tests/.artifacts/verify/run-5099/_content/lib" "$d/tests/.artifacts/verify/run-5100" "$d/tests/.artifacts/old"
  printf 'x\n' > "$d/tests/.artifacts/verify/run-5099/_content/lib/portal.js"; printf 'x\n' > "$d/tests/.artifacts/verify/run-5099/_content/lib/portal.js.br"
  printf 'x\n' > "$d/tests/.artifacts/verify/run-5100/portal.js"; printf 'x\n' > "$d/tests/.artifacts/old/stale.log"
  touch -t 202611140000 "$d/tests/.artifacts/verify/run-5099/_content/lib/portal.js" "$d/tests/.artifacts/verify/run-5100/portal.js" "$d/tests/.artifacts/old/stale.log"
  sleep 60 & pid=$!
  printf '{"head":"web","pids":[%s]}\n' "$pid" > "$d/tests/.artifacts/verify/boot-5099.json"
  printf '{"head":"web","pids":[999999]}\n' > "$d/tests/.artifacts/verify/boot-5100.json"
  printf '{}' | CLAUDE_PROJECT_DIR="$d" TF_SWEEP_FORCE=1 bash "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/sweep-artifacts.sh" >/dev/null 2>&1
  { kill "$pid"; wait "$pid"; } 2>/dev/null
  [[ -f "$d/tests/.artifacts/verify/run-5099/_content/lib/portal.js" && -f "$d/tests/.artifacts/verify/run-5100/portal.js" && ! -f "$d/tests/.artifacts/old/stale.log" ]] \
    && ok ts_019 "a running head's copy keeps its old-dated portal.js through the sweep, a stopped head's copy is not half swept, and an old file elsewhere still goes" \
    || bad ts_019 "live copy: $([[ -f "$d/tests/.artifacts/verify/run-5099/_content/lib/portal.js" ]] && echo kept || echo DELETED); stopped copy: $([[ -f "$d/tests/.artifacts/verify/run-5100/portal.js" ]] && echo kept || echo DELETED); stale log: $([[ -f "$d/tests/.artifacts/old/stale.log" ]] && echo KEPT || echo removed)"
}
N30_CASES+=(ts_019)

# --- TrStudio TF-016: installing the built Mac app into /Applications is refused -------------------------------------------
# Answered, not opened: an install path a project setting allows is one a run can write into that setting and then use,
# so the guard cannot tell the owner's choice from the run's. The install stays the owner's line (typed with !). The case
# holds the answer: the copy into /Applications is refused, also with an allowedInstallPaths line in core-config.yaml;
# control: the same copy inside the project goes through.
ts_016() {
  local g="${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/guard-run.sh" d="$SCRATCH/d04_016" rc1 rc2 rc3
  rm -rf "$d"; mkdir -p "$d/.tfcore" "$d/bin/Fx.app"
  _g016() { python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","tool_input":{"command":sys.argv[1]},"cwd":sys.argv[2]}))' "$1" "$d" \
    | (cd "$d" && CLAUDE_PROJECT_DIR="$d" bash "$g" >/dev/null 2>&1); }
  _g016 'ditto bin/Fx.app /Applications/Fx.app'; rc1=$?
  printf 'allowedInstallPaths:\n  - /Applications/Fx.app\n' > "$d/.tfcore/core-config.yaml"
  _g016 'ditto bin/Fx.app /Applications/Fx.app'; rc2=$?
  _g016 'ditto bin/Fx.app tests/.artifacts/install/Fx.app'; rc3=$?
  [[ $rc1 -eq 2 && $rc2 -eq 2 && $rc3 -eq 0 ]] \
    && ok ts_016 "a copy of the app into /Applications is refused, a core-config allow-list does not open it, and a copy inside the project goes through" \
    || bad ts_016 "exits: plain $rc1, with allow-list $rc2, inside $rc3 (want 2, 2, 0)"
}
N30_CASES+=(ts_016)

# --- owner, 4 Dec 2026: entries reach this repository without the owner carrying them -----------------------------------
# scripts/tf-upstream-feedback.py reads every project's docs/<P>-TechieFlow-Feedback.md under a projects folder and
# lists the open entries this repository has not answered; the Stop hook refuses to end a run here while one is.
# Fixture: two projects. Fx's TF-001 is answered by a Reply line in its own file, TF-002 by a Resolution status row in
# this repository's copy, TF-003 by nothing; Gx's TF-009 is fixed upstream there. Only Fx TF-003 is listed, and the gate
# refuses (exit 2), but lets a wedged turn end (stop_hook_active); with TF-003 answered the list is empty.
upstream_04() {
  local d="$SCRATCH/d04_up" out rc rc2 rc3 rc4
  rm -rf "$d"; mkdir -p "$d/my/Fx/docs" "$d/my/Gx/docs" "$d/my/TechieFlow/docs" "$d/my/TechieFlow/scripts" "$d/my/TechieFlow/.tfcore/utils"
  cp "$ROOT/scripts/tf-upstream-feedback.py" "$d/my/TechieFlow/scripts/"; cp "$UTILS/tf_feedback.py" "$d/my/TechieFlow/.tfcore/utils/"
  { printf '# Fx\n\n## Summary\nNothing is blocked.\n\n## Entries\n\n'
    printf '### TF-001 — one\n\n- **Status:** open\n- **Reply (TechieFlow team, 2026-12-04):** Answered: not opened, because.\n\n'
    printf '### TF-002 — two\n\n- **Status:** open\n\n### TF-003 — three\n\n- **Status:** open\n- **Blocks:** yes\n'; } > "$d/my/Fx/docs/Fx-TechieFlow-Feedback.md"
  printf '# Gx\n\n## Entries\n\n### TF-009 — nine\n\n- **Status:** fixed upstream 2026-12-01\n' > "$d/my/Gx/docs/Gx-TechieFlow-Feedback.md"
  printf '# Fx (copy)\n\n## Entries\n\n## Resolution status (TechieFlow team, 2026-12-04)\n\n| ID | Fix |\n|---|---|\n| TF-002 | Fixed upstream. |\n' > "$d/my/TechieFlow/docs/Fx-TechieFlow-Feedback.md"
  out="$(python3 "$d/my/TechieFlow/scripts/tf-upstream-feedback.py" --projects "$d/my" --repo "$d/my/TechieFlow")"; rc=$?
  TF_HOOK_INPUT='{}' TF_PROJECTS_ROOT="$d/my" python3 "$d/my/TechieFlow/scripts/tf-upstream-feedback.py" --stop-gate 2>/dev/null; rc2=$?
  TF_HOOK_INPUT='{"stop_hook_active":true}' TF_PROJECTS_ROOT="$d/my" python3 "$d/my/TechieFlow/scripts/tf-upstream-feedback.py" --stop-gate 2>/dev/null; rc3=$?
  printf '\n| TF-003 | Answered: not opened. |\n' >> "$d/my/TechieFlow/docs/Fx-TechieFlow-Feedback.md"
  python3 "$d/my/TechieFlow/scripts/tf-upstream-feedback.py" --projects "$d/my" --repo "$d/my/TechieFlow" >/dev/null; rc4=$?
  [[ $rc -eq 1 && $rc2 -eq 2 && $rc3 -eq 0 && $rc4 -eq 0 ]] && grep -q '^  Fx TF-003 (BLOCKS): three' <<<"$out" && ! grep -qE 'TF-001|TF-002|TF-009' <<<"$out" \
    && ok upstream_04 "the projects' open entries this repository has not answered are listed (a Reply line there, a row here, or fixed upstream count as answered); the Stop gate holds while one is" \
    || bad upstream_04 "list exit $rc, gate $rc2, wedged $rc3, after the answer $rc4: $(tr '\n' '/' <<<"$out" | cut -c1-200)"
}

# --- owner, 4 Dec 2026: a project run stopped by an open entry says so in its first line --------------------------------
# project A's build verified no row because of TF-072 and did not lead with it. tf-feedback-gate.py: when a feedback
# file written in this turn holds an open "Blocks: yes" entry, the closing message's first line names its id.
# Controls: a first line naming it passes; an entry with Blocks: no, or a file not written this turn, asks nothing.
blocked_first_04() {
  local d="$SCRATCH/d04_bf" g="$UTILS/tf-feedback-gate.py" rc1 rc2 rc3 rc4 err
  rm -rf "$d"; mkdir -p "$d/docs" "$d/.tfcore/.session"
  printf '{}' > "$d/.tfcore/.session/claude-code.json"; touch -t 202601010000 "$d/.tfcore/.session/claude-code.json"
  printf '# Ax\n\n## Entries\n\n### TF-072 — the list refuses a kept database\n\n- **Status:** open\n- **Blocks:** yes\n' > "$d/docs/Ax-TechieFlow-Feedback.md"
  _bf() { TF_HOOK_INPUT="$(python3 -c 'import json,sys; print(json.dumps({"last_assistant_message": sys.argv[1]}))' "$1")" python3 "$g" --root "$d" 2>"$SCRATCH/bf.err"; }
  _bf $'Build done: 0 rows verified.\nTF-072 stopped the verify.'; rc1=$?; err="$(cat "$SCRATCH/bf.err")"
  _bf $'Stopped by TF-072 (open): the verify graded no row.\nDetails follow.'; rc2=$?
  tf_sed_inplace 's/Blocks:\*\* yes/Blocks:** no/' "$d/docs/Ax-TechieFlow-Feedback.md"
  _bf 'Build done.'; rc3=$?
  tf_sed_inplace 's/Blocks:\*\* no/Blocks:** yes/' "$d/docs/Ax-TechieFlow-Feedback.md"; touch -t 202501010000 "$d/docs/Ax-TechieFlow-Feedback.md"
  _bf 'Build done.'; rc4=$?
  [[ $rc1 -eq 2 && $rc2 -eq 0 && $rc3 -eq 0 && $rc4 -eq 0 ]] && grep -q 'Stopped by TF-072 (Ax-TechieFlow-Feedback.md)' <<<"$err" \
    && ok blocked_first_04 "a run stopped by an open Blocks: yes entry may not end until its first line names the id; Blocks: no, or a file not written this turn, asks nothing" \
    || bad blocked_first_04 "exits $rc1 $rc2 $rc3 $rc4 (want 2 0 0 0): ${err:0:200}"
}
N30_CASES+=(upstream_04 blocked_first_04)

# --- Sevak TF-063: the session-start sweep deleted the tests' cached model --------------------------------------------------
# tests/.artifacts/models/phi-3-mini (2.6 GB, older than 7 days) went in one sweep; every test needing the model skipped.
# Now a folder holding .tf-keep, and every path in core-config.yaml's artifactKeep:, is kept whatever its age. Control:
# an old file beside them still goes.
sv_063() {
  local d="$SCRATCH/d04_sv063"
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/tests/.artifacts/models/phi" "$d/.verify/models/bge" "$d/tests/.artifacts/marked/phi" "$d/tests/.artifacts/cache/onnx" "$d/tests/.artifacts/old" "$d/tests/.artifacts/old/models"
  printf 'w\n' > "$d/tests/.artifacts/marked/phi/model.onnx"; : > "$d/tests/.artifacts/marked/.tf-keep"
  printf 'w\n' > "$d/tests/.artifacts/models/phi/model.onnx"; printf 'w\n' > "$d/.verify/models/bge/model.onnx"; printf 'x\n' > "$d/tests/.artifacts/old/models/stale.log"
  printf 'w\n' > "$d/tests/.artifacts/cache/onnx/weights.bin"; printf 'x\n' > "$d/tests/.artifacts/old/stale.log"
  printf 'appSize: S\nartifactKeep:\n  - tests/.artifacts/cache\n' > "$d/.tfcore/core-config.yaml"
  touch -t 202611010000 "$d/tests/.artifacts/models/phi/model.onnx" "$d/.verify/models/bge/model.onnx" "$d/tests/.artifacts/old/models/stale.log" "$d/tests/.artifacts/marked/phi/model.onnx" "$d/tests/.artifacts/marked/.tf-keep" "$d/tests/.artifacts/cache/onnx/weights.bin" "$d/tests/.artifacts/old/stale.log"
  printf '{}' | CLAUDE_PROJECT_DIR="$d" TF_SWEEP_FORCE=1 bash "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/sweep-artifacts.sh" >/dev/null 2>&1
  local left; left="$(cd "$d" && find tests/.artifacts .verify -type f | sort | tr '\n' ' ')"
  [[ "$left" == *".verify/models/bge/model.onnx"*"tests/.artifacts/cache/onnx/weights.bin"*"tests/.artifacts/marked/phi/model.onnx"*"tests/.artifacts/models/phi/model.onnx"* && "$left" != *stale.log* ]] \
    && ok sv_063 "an old model cache under tests/.artifacts/models or .verify/models survives the sweep with no mark, and so do a folder marked .tf-keep and one listed under artifactKeep:; an old file beside them still goes" \
    || bad sv_063 "left after the sweep: $left"
}
N30_CASES+=(sv_063)
