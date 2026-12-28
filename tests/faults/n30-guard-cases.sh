# tests/faults/n30-guard-cases.sh — sourced by tests/faults/run.sh. The owner's data rules of 30 Nov 2026, as refusals.
# Each rule was broken by a run in the three days before while it stood as a sentence in a paste or an agent file:
# project A printed key prefixes, read the owner's user-secrets file and caught a password in a screenshot; settings were
# handed to tests as environment variables; powershell.exe installed into %LOCALAPPDATA%\Programs and the Start menu and
# wrote to Credential Manager, unseen by the guard; Sevak and project A built into the repository's bin and obj while the
# owner's app held them; and the guard refused harmless reads (project A TF-068), so agents went round it. Every BLOCK in
# guard-shapes-30.txt is let through by the hooks of 29 Nov, and every ALLOW of rule g is refused by them; the ALLOW lines
# of the other rules are the control: honest work still goes through. Run against older hooks with TF_REGRESSION_HOOKS.

guards_30() {
  local d="$SCRATCH/guards30" H out r; H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$d"; mkdir -p "$d/proj/.tfcore/.session" "$d/proj/tests/verify" "$d/proj/tests/.artifacts/fx" "$d/proj/scripts"
  printf '{"Verify":{"InstallScript":"scripts/install-windows.ps1"}}\n' > "$d/proj/tests/verify/testsettings.json"
  # a framework script copied into a test fixture names the user-secrets folder and tests for a file; a script the agent
  # wrote into run material that prints the secrets file is the agent's own command; a program that only names a path reads nothing
  mkdir -p "$d/proj/tests/.artifacts/fx/.tfcore/utils"
  printf '#!/usr/bin/env bash\n# Verify:WindowsAppData: %%APPDATA%%/Microsoft/UserSecrets\n[[ -f "$A/Microsoft/UserSecrets/x/secrets.json" ]] && echo yes\n' > "$d/proj/tests/.artifacts/fx/.tfcore/utils/boot.sh"
  printf '#!/usr/bin/env bash\ncat tests/verify/testsettings.Local.json | head -c 8\n' > "$d/proj/tests/.artifacts/probe.sh"
  printf 'p = "tests/x.sh"\ntext = "# where: %%APPDATA%%/Microsoft/UserSecrets"\nopen(p, "w").write(text)\n' > "$d/proj/tests/.artifacts/fixture.py"
  out="$(python3 - "$d/proj" "$H" "$(dirname "${BASH_SOURCE[0]}")/guard-shapes-30.txt" <<'PY' 2>&1
import json, os, subprocess, sys
root, hooks, table = sys.argv[1:4]
bad, n = [], {}
for line in open(table, encoding="utf-8"):
    if not line.strip() or line.startswith("#"):
        continue
    rule, want, tool, text = [x.strip() for x in line.split(" | ", 3)]
    text = text.replace("\\n", "\n")
    env = {k: v for k, v in os.environ.items() if k not in ("TF_OWNER_SCREEN", "TF_YOLO", "CLAUDE_PROJECT_DIR", "TF_PROJECT_DIR")}
    env["CLAUDE_PROJECT_DIR"] = root
    ti = {"command": text} if tool == "bash" else {"file_path": os.path.expanduser(text), "path": text, "content": "x", "old_string": "a", "new_string": "b"}
    payload = {"tool_name": "Bash" if tool == "bash" else tool, "cwd": root, "tool_input": ti}
    path = os.path.join(hooks, "guard-run.sh")
    rc = subprocess.run(["bash", path], input=json.dumps(payload), env=env, capture_output=True, text=True).returncode
    got = "BLOCK" if rc == 2 else "ALLOW" if rc == 0 else f"exit {rc}"
    n[rule] = n.get(rule, 0) + 1
    if got != want:
        bad.append(f"{rule}: want {want}, got {got}: {tool} {text[:80]}")
print("counts", " ".join(f"{k}={v}" for k, v in n.items()))
for b in bad:
    print("BAD", b)
PY
)"
  grep -q '^counts' <<<"$out" || { bad guards_30 "$(tail -3 <<<"$out")"; return; }
  for r in "a:secrets are used, never shown: the user-secrets folder, a secrets file (by command or by Read, Grep, Write), a printed or listed secret, a credential store, a desktop screenshot are refused; tf-secret.sh, masked settings and plain reads go through" \
           "b:a test setting or a secret set in the environment or written on the command line is refused; the framework's own run variables and code that merely names a password go through" \
           "c:on the Windows side an install, a Start menu or %LOCALAPPDATA% write, a Credential Manager or registry change is refused; reading a Windows folder and the project's own install script go through" \
           "d:a dotnet build, run, test or publish into the repository's bin and obj is refused; one into tests/.artifacts/build, --no-build, a test fixture and tf-build.sh go through" \
           "g:a command that writes nothing goes through (dotnet workload list, appium driver list, defaults read, a /tmp path that is only text in an edit, a copy after cd into an unknown folder); real installs and writes are still refused"; do
    local k="${r%%:*}" fails
    fails="$(grep "^BAD $k:" <<<"$out" | head -3 | tr '\n' '/')"
    [[ -z "$fails" ]] && ok "guards_30$k" "${r#*:} ($(grep -o "$k=[0-9]*" <<<"$out") shapes)" || bad "guards_30$k" "$fails"
  done
}

# --- the one helper that hands a secret to a program: the value is used and never shown -------------------------------------
secret_30() {
  local d="$SCRATCH/secret30" out rc pw="Zq7-very-secret-9xY"
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/bin"
  printf '{"Db":{"Password":""},"Verify":{"BaseUrl":"http://h"}}\n' > "$d/tests/verify/testsettings.json"
  printf '{"Db":{"Password":"%s"}}\n' "$pw" > "$d/tests/verify/testsettings.Local.json"
  # a stand-in client that proves it received the value, then echoes it back the way a careless tool would
  printf '#!/usr/bin/env bash\n[ "$PGPASSWORD" = "%s" ] && echo "client got it: $PGPASSWORD" || echo "client got nothing"\necho "arg: $1"\nIFS= read -r line; echo "stdin: $line"\n' "$pw" > "$d/bin/fakeclient"
  chmod +x "$d/bin/fakeclient"
  if [[ ! -f "$UTILS/tf-secret.sh" ]]; then bad secret_30 "no tf-secret.sh: there is no way to hand a secret to a program without showing it"; return; fi
  out="$(cd "$d" && PATH="$d/bin:$PATH" bash "$UTILS/tf-secret.sh" --env PGPASSWORD=Db:Password --stdin Db:Password -- fakeclient "{{Db:Password}}" 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && grep -q 'client got it: \*\*\*\*' <<<"$out" && grep -q 'arg: \*\*\*\*' <<<"$out" && grep -q 'stdin: \*\*\*\*' <<<"$out" && ! grep -qF "$pw" <<<"$out" \
    && ok secret_30a "tf-secret.sh hands a test-settings value to a program (environment, argument, stdin) and the value never appears in what it prints" \
    || bad secret_30a "exit $rc: $(tr '\n' ' ' <<<"$out" | sed "s/$pw/<THE-SECRET>/g" | cut -c1-200)"
  out="$(cd "$d" && PATH="$d/bin:$PATH" bash "$UTILS/tf-secret.sh" --env X=Db:Missing -- fakeclient a 2>&1 </dev/null)"; rc=$?
  [[ $rc -ne 0 ]] && grep -q 'Db:Missing' <<<"$out" && grep -q 'testsettings.Local.json' <<<"$out" \
    && ok secret_30b "a key the owner has not filled stops the command and names the key and the file, not a value" \
    || bad secret_30b "exit $rc: $(head -c 200 <<<"$out")"
  # the one view of the settings an agent gets hides a connection string as well as a password (the replay of 30 Nov:
  # Chatur's agents read the secrets file twelve times; `show` is where the guard now sends them)
  printf '{"Db":{"Password":"%s","ConnectionString":"Host=x;Password=Cs-Hidden-77"},"AppManager":{"ApiKey":"Ak-Hidden-88"}}\n' "$pw" > "$d/tests/verify/testsettings.Local.json"
  out="$(cd "$d" && python3 "$UTILS/tf-testsettings.py" show 2>&1)"
  ! grep -qE "Cs-Hidden-77|Ak-Hidden-88|$pw" <<<"$out" && grep -q '"BaseUrl": "http://h"' <<<"$out" \
    && ok secret_30c "tf-testsettings.py show masks a connection string, a key and a password, and shows the plain settings" \
    || bad secret_30c "show printed a secret: $(grep -oE 'Cs-Hidden-77|Ak-Hidden-88' <<<"$out" | head -2 | tr '\n' ' ')"
}

# --- test code reads its settings from the test settings file, never from the environment (the standards scan) ------------
standards_30() {
  local d="$SCRATCH/std30" out rc
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/tests/unit" "$d/src" "$d/tests/verify/node_modules/x"
  printf "const base = process.env.E2E_BASE_URL;\nconst t = process.env.TF_BASE;\n" > "$d/tests/verify/login.spec.ts"
  printf 'var pw = Environment.GetEnvironmentVariable("TEST_DB_PASSWORD");\n' > "$d/tests/unit/DbTests.cs"
  printf 'var x = Environment.GetEnvironmentVariable("ASPNETCORE_URLS");\n' > "$d/src/Program.cs"
  printf 'const z = process.env.ANYTHING;\n' > "$d/tests/verify/node_modules/x/index.js"
  if [[ ! -f "$UTILS/tf-standards-scan.py" ]]; then bad standards_30 "no standards scan: test code that reads its settings from the environment passes unseen"; return; fi
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  [[ $rc -eq 1 ]] && grep -q 'login.spec.ts:1' <<<"$out" && grep -q 'DbTests.cs:1' <<<"$out" && ! grep -q 'login.spec.ts:2' <<<"$out" && ! grep -q 'Program.cs' <<<"$out" && ! grep -q node_modules <<<"$out" \
    && ok standards_30a "the standards scan fails on test code that reads a setting from the environment (TypeScript, C#), naming file and line; the framework's TF_ hand-over, app code and node_modules are not test settings" \
    || bad standards_30a "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-240)"
  rm -f "$d/tests/verify/login.spec.ts" "$d/tests/unit/DbTests.cs"
  printf "import { setting } from './_settings';\nconst base = setting('Verify:BaseUrl');\n" > "$d/tests/verify/login.spec.ts"
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && ok standards_30b "test code that reads the test settings file passes the scan" || bad standards_30b "exit $rc: $(head -c 200 <<<"$out")"
}

# --- both harnesses see the same: Claude Code's read tools and OpenCode's read tools and bash workdir reach the guard ---------
harness_30() {
  local s="$ROOT/.claude/settings.json" p="$ROOT/.opencode/plugin/techieflow.js" ok1=0 ok2=0
  python3 - "$s" <<'PY' && ok1=1
import json, sys
h = json.load(open(sys.argv[1]))["hooks"]["PreToolUse"]
m = [e for e in h if "guard-run.sh" in json.dumps(e) and "Read" in e.get("matcher", "") and "Grep" in e.get("matcher", "")]
raise SystemExit(0 if m else 1)
PY
  grep -q 'input.tool === "read"' "$p" && grep -q 'args.workdir' "$p" && ok2=1
  [[ $ok1 -eq 1 && $ok2 -eq 1 ]] \
    && ok harness_30 "Claude Code sends Read, Grep and Glob through guard-run.sh, and the OpenCode plugin sends read, grep and glob and the bash tool's workdir" \
    || bad harness_30 "settings.json read matcher: $ok1, plugin read tools and workdir: $ok2"
}

# --- no screenshot the framework takes shows a secret (project A, 30 Nov: a screenshot caught a password) -----------------
# A stand-in page (no browser needed): the page goes through tf-login.mjs as every checked screen does, then is photographed;
# the picture must be taken with every place a test-settings secret shows covered, and a plain value left alone.
mask_30() {
  local d="$SCRATCH/mask30" out
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '{"TestUsers":{"1":{"Email":"a@b.c","Password":""}},"Verify":{"BaseUrl":"http://h"}}\n' > "$d/tests/verify/testsettings.json"
  printf '{"TestUsers":{"1":{"Password":"Pw-Shown-4471"}},"Db":{"ConnectionString":"Host=x;Password=Cs-99"}}\n' > "$d/tests/verify/testsettings.Local.json"
  cp "$UTILS/tf-login.mjs" $(ls "$UTILS/tf-close.mjs" "$UTILS/tf-chooser.mjs" "$UTILS/tf-popup.mjs" 2>/dev/null) "$d/"; cp "$UTILS/tf-secret-mask.mjs" "$d/" 2>/dev/null
  out="$(cd "$d" && TF_TESTSETTINGS_DIR="$d/tests/verify" node --input-type=module -e "
class Page { constructor(v) { this.v = v; this.shots = []; }
  async goto() { return null; }
  getByText(v) { return { text: v }; }
  locator(s) { return { nth: (i) => ({ field: i }) }; }
  async evaluate(fn, vals) { return this.v.length ? [0] : []; }
  async screenshot(o = {}) { this.shots.push(o); return Buffer.from(''); } }
const { gotoRetry } = await import('$d/tf-login.mjs');
const shown = new Page(['Pw-Shown-4471']); await gotoRetry(shown, 'http://h/'); await shown.screenshot({ path: 'x.png' });
const m = shown.shots[0].mask || []; console.log('masks', m.length, m.some(x => x.text === 'Pw-Shown-4471'), m.some(x => x.field === 0), JSON.stringify(m).includes('a@b.c'));
" 2>&1)"
  grep -q '^masks [1-9][0-9]* true true false$' <<<"$out" \
    && ok mask_30 "a screen photographed after tf-login.mjs has every secret from the test settings covered (text and field); a plain value is not covered" \
    || bad mask_30 "the screenshot carried no secret mask: $(tail -2 <<<"$out" | tr '\n' ' ' | cut -c1-200)"
}

# --- documents inside a build: refused, unless the build runs the document step first (owner, 30 Nov 2026) ---------------
# The owner's one paste per feature leads with *build-phase and must change the BRD and mockups first. Before 30 Nov a build
# "never edits them" was a sentence the paste had to break; now the guard refuses the edit during a build, fix or verify, and
# the document step (amend-docs started inside the build, with its own run record) makes it lawful.
docs_30() {
  local d="$SCRATCH/docs30" H r1 r2 r3 r4 r5 r6 r7; H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/docs/mockups"; cp -R "$UTILS" "$d/.tfcore/utils"
  _d30() {  # <tool> <path or command>  -> exit status of guard-run.sh
    python3 -c 'import json,sys; t,x,r=sys.argv[1:4]; ti={"command":x} if t=="Bash" else {"file_path":r+"/"+x,"content":"x","old_string":"a","new_string":"b"}; print(json.dumps({"tool_name":t,"cwd":r,"tool_input":ti}))' "$1" "$2" "$d" \
      | CLAUDE_PROJECT_DIR="$d" bash "$H/guard-run.sh" >/dev/null 2>&1; echo $?; }
  (cd "$d" && bash .tfcore/utils/tf-phase.sh start build-phase Fx >/dev/null 2>&1)
  r1="$(_d30 Write docs/Fx-BRD.md)$(_d30 Edit docs/mockups/home.html)$(_d30 Bash "perl -pi -e 's/a/b/' docs/Fx-UIDesign.md")$(_d30 Bash "echo x >> docs/Fx-P2-BRD.md")"
  r2="$(_d30 Write docs/Fx-Checklist.md)$(_d30 Write src/App.cs)"
  (cd "$d" && bash .tfcore/utils/tf-phase.sh start amend-docs Fx >/dev/null 2>&1)
  r3="$(_d30 Write docs/Fx-BRD.md)$(_d30 Edit docs/mockups/home.html)"
  r4="$(sed -n 's/.*"outer":{"cmd":"\([^"]*\)".*/\1/p' "$d/.tfcore/.session/phase.json")"
  (cd "$d" && bash .tfcore/utils/tf-phase.sh end amend-docs >/dev/null 2>&1)
  r5="$(_d30 Write docs/Fx-BRD.md)"
  rm -f "$d/.tfcore/.session/phase.json"; r6="$(_d30 Write docs/Fx-BRD.md)"
  [[ "$r1" == 2222 && "$r5" == 2 ]] && ok docs_30a "during a build the BRD, a UI design and a mockup are refused, by the Write and Edit tools and by perl -pi or a redirect; again after the document step ends" \
    || bad docs_30a "edits during the build gave $r1 (want 2222), after the document step $r5 (want 2)"
  [[ "$r2" == 00 && "$r3" == 00 && "$r4" == build-phase && "$r6" == 0 ]] && ok docs_30b "the build still writes its checklist and code; inside the document step (amend-docs nested in the build) the documents are written; with no command running they are written" \
    || bad docs_30b "checklist+code $r2 (want 00), inside the document step $r3 (want 00, outer '$r4'), no command $r6 (want 0)"
}

# --- the Mac head photographs a native screen with no page to mask: the picture is withheld while a secret shows ---------
mask_30b() {
  local d="$SCRATCH/mask30b" out
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '{"TestUsers":{"1":{"Password":"Pw-Shown-4471"}}}\n' > "$d/tests/verify/testsettings.Local.json"
  cp "$UTILS/tf-appium.mjs" "$d/"; cp "$UTILS/tf-secret-mask.mjs" "$UTILS/tf-testsettings.mjs" "$d/" 2>/dev/null
  out="$(cd "$d" && env -u TF_OWNER_SCREEN TF_PROJECT_DIR="$d" TF_TESTSETTINGS_DIR="$d/tests/verify" node --input-type=module -e "
import http from 'node:http';
let shown = true, shots = 0;
const srv = http.createServer((q, r) => { let b = ''; q.on('data', (c) => b += c); q.on('end', () => {
  const v = q.url.endsWith('/source') ? '<XCUIElementTypeTextField value=\"' + (shown ? 'Pw-Shown-4471' : 'hello') + '\"/>'
    : q.url.endsWith('/screenshot') ? (shots++, 'iVBORw0KGgo=') : q.method === 'POST' && q.url === '/session' ? { sessionId: 's1', capabilities: {} } : null;
  r.setHeader('content-type', 'application/json'); r.end(JSON.stringify({ value: v })); }); });
await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
const { openSession } = await import('$d/tf-appium.mjs');
const s = await openSession('http://127.0.0.1:' + srv.address().port, { bundleId: 'com.x.fx' });
let a = 'taken'; try { await s.shot(); } catch (e) { a = String(e.message); }
shown = false; let b = 'taken'; try { await s.shot(); } catch (e) { b = String(e.message); }
console.log('with secret: ' + a + ' | without: ' + b + ' | shots ' + shots); srv.close();
" 2>&1)"
  grep -q '^with secret: screenshot withheld: a secret from the test settings is on the screen | without: taken | shots 1$' <<<"$out" \
    && ok mask_30b "the Mac head takes no screenshot while a value from the test settings is on the native screen, and takes it once the value is gone" \
    || bad mask_30b "$(tail -2 <<<"$out" | tr '\n' ' ' | cut -c1-220)"
}

N30_CASES+=(guards_30 secret_30 standards_30 harness_30 mask_30 mask_30b docs_30)
_compile_guard_patterns() {
  python3 - "$HOOKS" <<'PY'
import ast,re,sys,pathlib
for file in pathlib.Path(sys.argv[1]).glob('tf_guard*.py'):
 for n in ast.walk(ast.parse(file.read_text())):
  if isinstance(n,ast.Call) and isinstance(n.func,ast.Attribute) and isinstance(n.func.value,ast.Name) and n.func.value.id=='re' and n.args and isinstance(n.args[0],ast.Constant):
   try: re.compile(n.args[0].value)
   except re.error as e: print(file.name,n.lineno,e);sys.exit(1)
PY
}
