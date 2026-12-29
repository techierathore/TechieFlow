# tests/faults/d12-cases.sh — sourced by tests/faults/run.sh; Chatur's five entries of 10 Dec 2026 (TF-059 to TF-063).
# Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES and the helpers of ts-cases.sh (_mac2) and d09a-cases.sh
# (_d09_page/_d09_up/_d09_down/_d09_parity). Each case fails on the framework of 9 Dec and passes now; each has a control.

# --- Chatur TF-063: the Mac app screen check never signed in ------------------------------------------------------------
# Chatur keeps its test users where its usage guide's Test users table says (`testUsers.Owner.password` in
# `tests/verify/test-settings.json`), not in TestUsers:<n>, and sets no Verify:Login. The Mac check had no user, never
# tried the form, and 10 of 12 phase 1 screens read UNREACHABLE. Now the guide's owner-role user is signed in with, its
# password read from the file the table names. Control: with no user anywhere, a sign-in form first makes the screen
# behind it NOT-MEASURED ("not signed in"), never UNREACHABLE.
ch_063() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: ch_063 — needs node\n'; return; }
  local d="$SCRATCH/d12_063" out lg
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/docs"
  printf '{"screens":[{"name":"Sign in","route":"/signin","rows":[]},{"name":"Reports","route":"/reports","nav":["Reports"],"rows":["REQ-UI-001"]}]}\n' > "$d/list.json"
  printf '{"Verify":{"Db":{"Engine":"sqlite"}}}\n' > "$d/tests/verify/testsettings.json"
  printf '{"testUsers":{"Owner":{"email":"owner@fx.test","password":"pw12345"},"Second":{"email":"second@fx.test","password":"other99"}}}\n' > "$d/tests/verify/test-settings.json"
  printf '%s\n' '# Fx — Usage Guide' '' '## Test users' '' '| # | User | Password source | Role | Exists |' '|---|---|---|---|---|' \
    '| 1 | owner@fx.test | `testUsers.Owner.password` in `tests/verify/test-settings.json` | User (the owner'"'"'s account) | yes |' \
    '| 2 | second@fx.test | `testUsers.Second.password` in `tests/verify/test-settings.json` | User (a second account) | yes |' '' '## Execution guide' > "$d/docs/Fx-UsageGuide.md"
  python3 -c "
import json, sys
form = [{'type': 'TextField', 'label': 'Email', 'y': 200}, {'type': 'SecureTextField', 'label': 'Password', 'y': 240},
        {'type': 'Button', 'label': 'Sign in', 'y': 280, 'login': {'user': 'owner@fx.test', 'pass': 'pw12345', 'to': 'home'}}]
json.dump({'start': 'login', 'pages': {'login': form, 'home': [{'label': 'Reports', 'to': 'reports', 'y': 200}], 'reports': [{'label': 'Home', 'to': 'home', 'y': 200}]}}, open(sys.argv[1], 'w'))" "$d/model.json"
  out="$(_mac2 "$d")"; lg="$(_d07_login "$d")"
  grep -q '^True||signed in as owner@fx.test' <<<"$lg" && grep -q '^Reports|OK|clicked "Reports"' <<<"$out" && ! grep -q 'pw12345' "$d/run.log" "$d/s.json" \
    && ok ch_063a "the Mac screen check signs in as the usage guide's owner-role test user, its password read from the file the guide names (never printed), and reaches the screen behind Sign in" \
    || bad ch_063a "$lg // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  rm -f "$d/docs/Fx-UsageGuide.md"
  out="$(_mac2 "$d")"; lg="$(_d07_login "$d")"
  grep -q '^False||not signed in: no test user' <<<"$lg" && grep -q '^Reports|NOT-MEASURED|.*not signed in' <<<"$out" && ! grep -q '|UNREACHABLE|' <<<"$out" \
    && ok ch_063b "control: with no test user anywhere, the screen behind a sign-in form is not measured (not signed in), never unreachable" \
    || bad ch_063b "$lg // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(ch_063)

# --- Chatur TF-061: the mockup check said Reset has no icon; the app draws one --------------------------------------------
# The mockup draws a picker as a button.pick with a chevron; the app draws a real picker (role=combobox). TF-085's rule
# took as many icons from the app's nearest box around the picker as the mockup's trigger had: when Reset sits in that
# box beside the picker, Reset's own icon was taken. (The entry's three screens passed on a copy with fresh data, old
# framework included; this is the fault its words describe, shown on a page built for it.) Now only an icon in a wrapper holding the picker and no other
# control is the picker's adornment. Control: as_085 (a magnifier beside the app's picker input) still passes.
ch_061() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_061 — needs playwright\n'; return; }
  local d="$SCRATCH/d12_061" out
  local I='<svg width="14" height="14" viewBox="0 0 10 10"><circle cx="5" cy="5" r="4"/></svg>' css='body{margin:0;font:14px system-ui;padding:8px}button{font:inherit;padding:4px 10px}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/look.html" "$css" "<div data-testid=\"page\"><h1>Appearance</h1><button class=\"pick\" data-testid=\"reset-look\">$I Reset</button><label>Mode</label><button class=\"pick\" data-testid=\"mode-button\"><span>Dark</span>$I</button></div>"
  _d09_page "$d/site/index.html" "$css" "<div data-testid=\"page\"><h1>Appearance</h1><button data-testid=\"reset-look\">$I Reset</button><label>Mode</label><button role=\"combobox\" data-testid=\"mode-button\"><span>Dark</span></button></div>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen look=/look \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_page "$d/site/index.html" "$css" "<div data-testid=\"page\"><h1>Appearance</h1><button data-testid=\"reset-look\">Reset</button><label>Mode</label><button role=\"combobox\" data-testid=\"mode-button\"><span>Dark</span></button></div>"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen look=/look \
      --widths 1280 --themes light --no-menus --json-out "$d/p2.json" > "$d/p2.log" 2>&1 )
  _d09_down
  out="$(_d09_parity "$d/p.json")"
  ! grep -q '|icon|' <<<"$out" && grep -q '^look|PASS|' <<<"$out" \
    && ok ch_061a "a button's own icon is not taken as the adornment of a picker elsewhere on the page" \
    || bad ch_061a "$(tr '\n' '/' <<<"$out" | cut -c1-400) $(tail -2 "$d/p.log" | cut -c1-200)"
  out="$(_d09_parity "$d/p2.json")"
  grep -q '^look|icon|reset-look|mockup carries an icon here; the app does not' <<<"$out" && grep -q '"app_html": "<button data-testid=\\"reset-look\\">' "$d/p2.json" \
    && ok ch_061b "control: a Reset button the app draws without its icon is still a finding, and the finding shows the button as measured" \
    || bad ch_061b "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(ch_061)

# --- Chatur TF-062: a sample row was graded on its icon when the app's row holds other data -------------------------------
# The mockup's sample step reads "check" with the check icon; the app's step 3 of another project reads "step · check" and
# has none, which is right for that data. Inside a data-tf-sample box a row whose text is not the app row's is another
# row of data: its icon is not graded. Control: a sample row with the SAME text and no icon still fails.
ch_062() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_062 — needs playwright\n'; return; }
  local d="$SCRATCH/d12_062" out
  local I='<svg width="14" height="14" viewBox="0 0 10 10"><circle cx="5" cy="5" r="4"/></svg>' css='body{margin:0;font:14px system-ui}td{padding:6px}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/steps.html" "$css" "<div data-testid=\"window\"><h1 data-testid=\"title\">Steps</h1><table><tbody><tr data-tf-state=\"sample-data\" data-tf-sample data-testid=\"step-3\"><td data-testid=\"kind-3\">$I check</td></tr><tr data-tf-sample data-testid=\"step-5\"><td data-testid=\"kind-5\">$I check</td></tr></tbody></table></div>"
  _d09_page "$d/site/index.html" "$css" "<div data-testid=\"window\"><h1 data-testid=\"title\">Steps</h1><table><tbody><tr data-testid=\"step-3\"><td data-testid=\"kind-3\">step · check</td></tr><tr data-testid=\"step-5\"><td data-testid=\"kind-5\">check</td></tr></tbody></table></div>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen steps=/steps \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down
  out="$(_d09_parity "$d/p.json")"
  ! grep -q '|icon|kind-3|' <<<"$out" \
    && ok ch_062a "a sample row whose text differs from the app's row is not graded on its icon" \
    || bad ch_062a "$(tr '\n' '/' <<<"$out" | cut -c1-400) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '|icon|kind-5|mockup carries an icon here; the app does not' <<<"$out" \
    && ok ch_062b "control: a sample row with the same text and no icon is still a finding" \
    || bad ch_062b "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(ch_062)

# --- Chatur TF-060: the standards scan refused NUGET_PACKAGES -------------------------------------------------------------
# A test that builds a fixture .NET project must find the package folder dotnet itself uses; NUGET_PACKAGES and
# DOTNET_ROOT are the toolchain's settings, as PATH is. Control: a test setting read from the environment still fails.
ch_060() {
  local d="$SCRATCH/d12_060" out rc
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/tests/unit"
  printf '%s\n' 'const pkgs = process.env.NUGET_PACKAGES ?? path.join(os.homedir(), ".nuget", "packages");' > "$d/tests/verify/step-work.ts"
  printf '%s\n' 'var root = Environment.GetEnvironmentVariable("DOTNET_ROOT");' 'var p = Environment.GetEnvironmentVariable("NUGET_PACKAGES");' > "$d/tests/unit/Fixture.cs"
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && ok ch_060a "a test reading NUGET_PACKAGES or DOTNET_ROOT, the toolchain's own folders, passes the standards scan" \
    || bad ch_060a "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
  printf '%s\n' 'const pw = process.env.TEST_PASSWORD;' >> "$d/tests/verify/step-work.ts"
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  [[ $rc -eq 1 ]] && grep -q 'step-work.ts:2 reads TEST_PASSWORD' <<<"$out" && ! grep -qE 'NUGET_PACKAGES|DOTNET_ROOT' <<<"$out" \
    && ok ch_060b "control: a test setting read from the environment still fails, with file and line" \
    || bad ch_060b "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(ch_060)

# --- Chatur TF-059: the secrets guard let an agent print a project's own secrets file --------------------------------------
# `head -60 tests/verify/test-settings.json` printed three passwords and a model key: only the framework's own file
# names were refused. Now a data file under tests/ holding a real password, key, token or secret value is refused by
# any command and by the Read and Grep tools, whatever its name. Controls: the same file with empty or <placeholder>
# values (the committed shape), a fixture of token COUNTS, and a library option's short "key" are read freely.
ch_059() {
  local d="$SCRATCH/d12_059" H out; H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$d"; mkdir -p "$d/proj/.tfcore/.session" "$d/proj/tests/verify" "$d/proj/tests/unit/Fixtures"
  printf '{"testUsers":{"Owner":{"email":"o@fx.test","password":"Real-Pass-123"}},"testProvider":{"key":"sk-test-0123456789abcdef"}}\n' > "$d/proj/tests/verify/test-settings.json"
  printf '{"testUsers":{"Owner":{"email":"o@fx.test","password":""}},"testProvider":{"key":"<the provider key>"}}\n' > "$d/proj/tests/verify/test-settings.example.json"
  printf '{"phases":[{"actual":{"tokens_out":"1200"}}],"codec":[{"key":"h264"}],"token":""}\n' > "$d/proj/tests/unit/Fixtures/reference.json"
  printf '{"Db":{"ConnectionString":"Data Source=app.db"}}\n' > "$d/proj/tests/unit/Fixtures/appsettings.json"
  mkdir -p "$d/proj/tests/.artifacts/verify"   # run material: a screen list's route key, a parity result's measured token
  printf '{"screens":[{"name":"Settings","key":"settings/measurements"}],"sig":{"token":{"token":"verify-phase-1234567890"}}}\n' > "$d/proj/tests/.artifacts/verify/list.json"
  printf '{"screens":[{"name":"Settings","key":"settings/measurements"}]}\n' > "$d/proj/tests/unit/Fixtures/list.json"
  out="$(python3 - "$d/proj" "$H" <<'PY' 2>&1
import json, os, subprocess, sys
root, hooks = sys.argv[1:3]
env = {k: v for k, v in os.environ.items() if k not in ("TF_OWNER_SCREEN", "TF_YOLO", "CLAUDE_PROJECT_DIR", "TF_PROJECT_DIR")}
env["CLAUDE_PROJECT_DIR"] = root
def run(tool, text):
    ti = {"command": text} if tool == "Bash" else {"file_path": os.path.join(root, text), "path": os.path.join(root, text)}
    rc = subprocess.run(["bash", os.path.join(hooks, "guard-run.sh")], input=json.dumps({"tool_name": tool, "cwd": root, "tool_input": ti}),
                        env=env, capture_output=True, text=True).returncode
    return "BLOCK" if rc == 2 else "ALLOW" if rc == 0 else f"exit {rc}"
for want, tool, text in [
    ("BLOCK", "Bash", "head -60 tests/verify/test-settings.json"),
    ("BLOCK", "Bash", "python3 -c \"print(open('tests/verify/test-settings.json').read())\""),
    ("BLOCK", "Read", "tests/verify/test-settings.json"),
    ("ALLOW", "Bash", "head -60 tests/verify/test-settings.example.json"),
    ("ALLOW", "Read", "tests/unit/Fixtures/reference.json"),
    ("ALLOW", "Bash", "cat tests/unit/Fixtures/appsettings.json"),
    ("ALLOW", "Bash", "ls -l tests/verify/test-settings.json"),
    ("ALLOW", "Bash", "python3 -c \"import json; print(len(json.load(open('tests/.artifacts/verify/list.json'))))\""),
    ("ALLOW", "Read", "tests/unit/Fixtures/list.json")]:
    got = run(tool, text)
    print(("ok" if got == want else "BAD"), want, got, tool, text)
PY
)"
  grep -qE '^BAD|Traceback' <<<"$out" && bad ch_059 "$(grep -E '^BAD|Error' <<<"$out" | tr '\n' '/' | cut -c1-400)" && return
  [[ $(grep -c '^ok BLOCK' <<<"$out") -eq 3 ]] && ok ch_059a "a test data file holding a real password or key is refused by name-free content, to a command, a program and the Read tool" \
    || bad ch_059a "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
  [[ $(grep -c '^ok ALLOW' <<<"$out") -eq 6 ]] && ok ch_059b "control: the committed shape (empty or <placeholder> values), token counts, a short option key, a route key, run material, a connection string without a password, and ls go through" \
    || bad ch_059b "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(ch_059)

# --- Chatur TF-063 (2): the Mac head was built unsigned, so the app could not keep its sign-in -------------------------
# Signed in through the form, Chatur's Mac app was refused by the Keychain (MissingEntitlement) and said "Could not reach
# App Manager": the boot builds Debug unsigned, and only the project's signed entitlements file carries the Keychain
# group. tf-mac-buildargs.sh now gives the signing arguments: Verify:Mac:BuildArgs, else that entitlements file with
# this Mac's free team profile for the app and its Apple Development certificate. Controls: no profile here, no
# arguments (a warning says why); no Keychain group in the project, nothing at all.
ch_063_sign() {
  local d="$SCRATCH/d12_063s" out
  rm -rf "$d"; mkdir -p "$d/p/src/App/Platforms/MacCatalyst" "$d/home/Library/Developer/Xcode/UserData/Provisioning Profiles" "$d/bin" "$d/p/tests/verify"
  printf '<Project><PropertyGroup><ApplicationId>com.fx.app</ApplicationId></PropertyGroup></Project>\n' > "$d/p/src/App/App.csproj"
  printf '<plist><dict></dict></plist>\n' > "$d/p/src/App/Platforms/MacCatalyst/Entitlements.plist"
  printf '<plist><dict><key>keychain-access-groups</key><array><string>$(AppIdentifierPrefix)com.fx.app</string></array></dict></plist>\n' > "$d/p/src/App/Platforms/MacCatalyst/Entitlements.Signed.plist"
  printf 'binary<string>Mac Catalyst Team Provisioning Profile: com.fx.app</string>binary\n' > "$d/home/Library/Developer/Xcode/UserData/Provisioning Profiles/x.provisionprofile"
  printf '#!/bin/sh\necho '"'"'  1) ABC "Apple Development: Fx Owner (TEAM1)"'"'"'\n' > "$d/bin/security"; chmod +x "$d/bin/security"
  out="$(cd "$d/p" && HOME="$d/home" PATH="$d/bin:$PATH" bash "$UTILS/tf-mac-buildargs.sh" src/App/App.csproj 2>/dev/null | tr '\n' '|')"
  [[ "$out" == '-p:EnableCodeSigning=true|-p:CodesignKey=Apple Development: Fx Owner (TEAM1)|-p:CodesignProvision=Mac Catalyst Team Provisioning Profile: com.fx.app|-p:CodesignEntitlements=Platforms/MacCatalyst/Entitlements.Signed.plist|' ]] \
    && ok ch_063c "an app that keeps its sign-in in the Keychain is built signed with its own entitlements file, this Mac's team profile for it and its certificate" \
    || bad ch_063c "$out"
  printf '{"Verify":{"Mac":{"BuildArgs":["-p:CodesignKey={codesign-identity}","-p:Other=1"]}}}\n' > "$d/p/tests/verify/testsettings.json"
  out="$(cd "$d/p" && HOME="$d/home" PATH="$d/bin:$PATH" bash "$UTILS/tf-mac-buildargs.sh" src/App/App.csproj 2>/dev/null | tr '\n' '|')"
  [[ "$out" == '-p:CodesignKey=Apple Development: Fx Owner (TEAM1)|-p:Other=1|' ]] \
    && ok ch_063d "Verify:Mac:BuildArgs is used as given, the certificate filled in" || bad ch_063d "$out"
  rm -f "$d/p/tests/verify/testsettings.json" "$d/home/Library/Developer/Xcode/UserData/Provisioning Profiles/x.provisionprofile"
  out="$(cd "$d/p" && HOME="$d/home" PATH="$d/bin:$PATH" bash "$UTILS/tf-mac-buildargs.sh" src/App/App.csproj 2>&1)"
  rm -f "$d/p/src/App/Platforms/MacCatalyst/Entitlements.Signed.plist"
  [[ "$out" == WARN*"no team profile"* ]] && [[ -z "$(cd "$d/p" && HOME="$d/home" PATH="$d/bin:$PATH" bash "$UTILS/tf-mac-buildargs.sh" src/App/App.csproj 2>&1)" ]] \
    && ok ch_063e "control: with no team profile here the build stays unsigned and a warning says why; with no Keychain group, nothing is added" \
    || bad ch_063e "$out"
}
N30_CASES+=(ch_063_sign)

# --- Chatur TF-063 (3): signed in, the Mac check still reached none of the screens behind Sign in -----------------------
# Chatur opens Settings from its account menu (a pop-up button in the web view) and Prerequisites and Routing from the
# Settings window's side bar; every one is a click handler (`OnClick="@(() => SecondaryWindow.Open("/settings/providers"))"`),
# not an href, so the code gave no link, and a menu was looked into only for a control named for the screen. Register is
# linked only from the sign-in page, and the window was signed in. Now: click handlers that only open a route are links;
# a link's control is looked for inside pop-up menus too; when the code's link is not on view, every other link to the
# screen, then the same after each control that opens another screen; a window that opens signed in is signed out
# (inside its account menu) to grade Sign in and Register, and signed in again. Controls: a screen no control reaches is
# still unreachable; Register's own submit button, a handler that does more than open a route, is no link.
ch_063_nav() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: ch_063_nav — needs node\n'; return; }
  local d="$SCRATCH/d12_063n" out
  rm -rf "$d"; mkdir -p "$d/src/App/Pages" "$d/tests/verify"
  printf '<Project></Project>\n' > "$d/src/App/App.csproj"
  printf '@page "/sign-in"\n<input type="password" />\n<a href="/register">Create one</a>\n' > "$d/src/App/Pages/SignIn.razor"
  printf 'public partial class SignIn { private async Task GoAsync() { if (ok) Nav.NavigateTo("/start"); } }\n' > "$d/src/App/Pages/SignIn.razor.cs"
  printf '@page "/register"\n<input type="password" />\n<a href="/sign-in">Sign in</a>\n<Button OnClick="SubmitAsync">Create account</Button>\n' > "$d/src/App/Pages/Register.razor"
  printf 'public partial class Register {\n    private async Task SubmitAsync()\n    {\n        await Save();\n        Nav.NavigateTo("/start");\n    }\n}\n' > "$d/src/App/Pages/Register.razor.cs"
  printf '<DropdownMenuItem OnClick="@(() => Win.Open("/settings/providers"))">Settings</DropdownMenuItem>\n<DropdownMenuItem OnClick="SignOutAsync">Sign out</DropdownMenuItem>\n<MenuItem OnClick="ShowPrereq">Prerequisites</MenuItem>\n' > "$d/src/App/Pages/Account.razor"
  printf 'public partial class Account {\n    private void ShowPrereq() => Nav.NavigateTo("/prerequisites");\n}\n' > "$d/src/App/Pages/Account.razor.cs"
  printf 'class N { static Item[] All = { new Item("/settings/routing", "Routing", "r"), new Item("/prerequisites", "Prerequisites", "p") }; }\n' > "$d/src/App/Nav.cs"
  printf '<Button OnClick="@(() => Win.Open("/settings/routing"))">Which model does which work</Button>\n' > "$d/src/App/Pages/Panel.razor"
  for r in start settings/providers settings/routing prerequisites places; do printf '@page "/%s"\n' "$r" > "$d/src/App/Pages/P${r//\//_}.razor"; done
  (cd "$d" && python3 -c "
import json, sys; sys.path.insert(0, sys.argv[1]); import tf_nav
screens = [{'name': n, 'route': r} for n, r in [('Sign in', '/sign-in'), ('Register', '/register'), ('Start', '/start'), ('Prerequisites', '/prerequisites'), ('Settings / providers', '/settings/providers'), ('Settings / routing', '/settings/routing'), ('Places', '/places')]]
g = tf_nav.navigation(screens)
for s in screens: s['rows'] = []
json.dump({'screens': screens, 'links': g, 'after_sign_in': getattr(tf_nav, 'after_sign_in', lambda: '')()}, open('list.json', 'w'))" "$UTILS")
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
acct = [{"type": "PopUpButton", "label": "FO Fx Owner", "sw": "acct", "y": 40},
        {"type": "Button", "label": "Settings", "to": "providers", "surface": "acct", "y": 60},
        {"type": "Button", "label": "Sign out", "to": "login", "surface": "acct", "y": 80}]
side = [{"type": "Button", "label": "Routing", "to": "routing", "y": 120}, {"type": "Button", "label": "Prerequisites", "to": "prereq", "y": 150}]
form = [{"type": "TextField", "label": "Email", "y": 200}, {"type": "SecureTextField", "label": "Password", "y": 240},
        {"type": "Button", "label": "Sign in", "y": 280, "login": {"user": "tester1", "pass": "pw12345", "to": "start"}},
        {"type": "Link", "label": "Create one", "to": "register", "y": 320}]
pages = {"login": form, "register": [{"type": "Link", "label": "Sign in", "to": "login", "y": 200}, {"type": "Button", "label": "Create account", "to": "start", "y": 240}],
         "start": acct + [{"type": "StaticText", "label": "Nothing is open yet", "y": 300}], "providers": acct + side, "routing": acct + side, "prereq": acct + side}
json.dump({"start": "start", "pages": pages}, open(f"{d}/model.json", "w"))
PY
  printf '{"Verify":{"Login":{"TestUser":"1"}},"TestUsers":{"1":{"Email":"tester1","Password":"pw12345"}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(_mac2 "$d")"
  grep -q '^Register|OK|signed out' <<<"$out" && grep -q '^Start|OK|' <<<"$out" && grep -qE '^Settings / providers\|OK\|clicked ("FO Fx Owner" > )?"Settings"' <<<"$out" \
    && grep -q '^Settings / routing|OK|' <<<"$out" && grep -q '^Prerequisites|OK|' <<<"$out" && grep -q '^Sign in|OK|' <<<"$out" \
    && ok ch_063f "signed in, the Mac check reaches Sign in and Register by signing out from the account menu, Settings inside that menu, and the side bar's Routing and Prerequisites, each from a click handler in the code" \
    || bad ch_063f "$(tr '\n' '/' <<<"$out" | cut -c1-700)"
  grep -q '^Places|UNREACHABLE|' <<<"$out" && python3 -c "import json,sys; sys.exit(any(l['label'] == 'Create account' for l in json.load(open(sys.argv[1]))['links']))" "$d/list.json" \
    && ! grep -q 'click Create account' "$d/model.json.log" 2>/dev/null \
    && ok ch_063g "control: a screen no control reaches is still unreachable, and Register's submit button, which saves before it opens a route, is no link and never clicked" \
    || bad ch_063g "$(grep '^Places' <<<"$out" | cut -c1-200) $(grep -c 'Create account' "$d/list.json")"
}
N30_CASES+=(ch_063_nav)

# --- Chatur TF-063 (4): the release check went out with no Mac app graded behind its sign-in page -----------------------
# The owner: add a Mac app with a sign-in page to the release check, so a version cannot go out with this ungraded.
# compare --mac-login records whether the new run's Mac window signed in (every phase, at least one through the form);
# stamp-ok refuses a version no app's check graded that way, and on the Mac head an unreachable screen is ungraded.
# Controls: signed in through the form in phase 1 and kept in phase 2 passes; never through the form is refused.
realapp_12() {
  local d="$SCRATCH/d12_ra" py="$ROOT/scripts/tf-real-app.py" out rc
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
v = {"phase": 1, "rows": [{"id": "REQ-UI-001", "verdict": "PASS", "gate": None, "prior_verdict": "Implemented", "remark": "x"}]}
for n in ("old", "new"): json.dump(v, open(f"{d}/{n}-mac-p1.json", "w")); json.dump(dict(v, phase=2), open(f"{d}/{n}-mac-p2.json", "w"))
screens = [{"name": "Home", "render": "OK"}]
json.dump({"login": {"driven": True, "reason": "signed in as u"}, "screens": screens}, open(f"{d}/new-p1-screens.json", "w"))
json.dump({"login": {"driven": True, "already": True}, "screens": screens}, open(f"{d}/new-p2-screens.json", "w"))
json.dump({"screens": [{"name": "Home", "route": "/", "mockup": ""}]}, open(f"{d}/list.json", "w"))
json.dump({"screens": [{"name": "Home", "render": "UNREACHABLE"}]}, open(f"{d}/mac.json", "w"))
PY
  out="$(python3 "$py" coverage "$d/list.json" "$d/mac.json" --head mac --out "$d/cov.json" 2>&1)"
  grep -q 'UNGRADED mac' <<<"$out" && ok realapp_12a "on the Mac head a screen the check could not reach is ungraded, so the release stops" || bad realapp_12a "$out"
  realapp_test_proof "$py"; realapp_parts "$d" "$d/old-mac-p1.json" "$d/old-mac-p2.json" -- "$d/new-mac-p1.json" "$d/new-mac-p2.json"
  TF_REAL_APP_STAMP="$d/s1.json" python3 "$py" compare Fx --old "$d/old-mac-p1.json" "$d/old-mac-p2.json" --new "$d/new-mac-p1.json" "$d/new-mac-p2.json" --mac-login "$d/new-p1-screens.json" "$d/new-p2-screens.json" --write "${TEST_PARTS[@]}" --set "$d/parts/set.json" "${TEST_PROOF[@]}" >/dev/null 2>&1
  out="$(TF_REAL_APP_STAMP="$d/s1.json" python3 "$py" stamp-ok 2>&1)"; rc=$?
  realapp_parts "$d" "$d/old-mac-p2.json" -- "$d/new-mac-p2.json"
  TF_REAL_APP_STAMP="$d/s2.json" python3 "$py" compare Fx --old "$d/old-mac-p2.json" --new "$d/new-mac-p2.json" --mac-login "$d/new-p2-screens.json" --write "${TEST_PARTS[@]}" --set "$d/parts/set.json" "${TEST_PROOF[@]}" >/dev/null 2>&1
  local out2 rc2; out2="$(TF_REAL_APP_STAMP="$d/s2.json" python3 "$py" stamp-ok 2>&1)"; rc2=$?
  [ $rc = 0 ] && [ $rc2 = 1 ] && grep -q 'graded no Mac app behind its sign-in page' <<<"$out2" \
    && ok realapp_12b "stamp-ok passes a check whose Mac window signed in through the form (phase 1) and stayed signed in (phase 2); one never signed in through the form is refused" \
    || bad realapp_12b "rc=$rc $out // rc2=$rc2 $out2"
}
N30_CASES+=(realapp_12)

# --- Chatur TF-063 (5): the code's links that open a tab, an icon-only button and the menu bar's own headers ---------------
# Chatur's Project menu opens Board, Processes and Run record as tabs (`OnClick="Workbench.OpenRunReport"`, the route
# tested in ToolTabLink: `if (vPath == "/auto/report") WorkbenchTabs.OpenRunReport();`), the Start screen's way back to the
# Workbench is an icon with `AriaLabel="Close the project list"`, and the menu bar's headers are `MenubarTrigger`s.
# Now each is read: a handler calling a method the code calls for a route, a handler naming no route whose label is a
# page's route word, a label from AriaLabel/aria-label/title, and the menu triggers listed for the Mac check to open.
# Control: a handler that saves and then opens a route is no link, and a label no page's route matches stays none.
ch_063_links() {
  local d="$SCRATCH/d12_063l" out
  rm -rf "$d"; mkdir -p "$d/src/App/Pages" "$d/src/App/Shell"
  printf '<Project></Project>\n' > "$d/src/App/App.csproj"
  printf '@page "/auto/report"\n@page "/board"\n' > "$d/src/App/Pages/ToolTabLink.razor"
  printf 'class T { void Go(string vPath) { if (vPath == "/auto/report") { Tabs.OpenRunReport(); } } }\n' > "$d/src/App/Pages/ToolTabLink.razor.cs"
  printf '@page "/"\n@page "/start"\n@page "/notes"\n' > "$d/src/App/Pages/Main.razor"
  printf '<MenubarTrigger>Project</MenubarTrigger>\n<MenubarItem OnClick="Workbench.OpenRunReport">Run record</MenubarItem>\n<MenubarItem OnClick="Workbench.OpenBoard">Board</MenubarItem>\n<MenubarItem OnClick="Workbench.OpenThing">Things</MenubarItem>\n<Button OnClick="SaveAsync">Notes</Button>\n<Button OnClick="GoBack" AriaLabel="Close the project list"><Icon /></Button>\n' > "$d/src/App/Shell/MenuBar.razor"
  printf 'class M {\n    private void GoBack() => Nav.NavigateTo("/");\n    private async Task SaveAsync()\n    {\n        await Save();\n        Nav.NavigateTo("/notes");\n    }\n}\n' > "$d/src/App/Shell/MenuBar.razor.cs"
  out="$(cd "$d" && python3 -c "
import sys; sys.path.insert(0, sys.argv[1]); import tf_nav
_, _, L = tf_nav.code_map()
print(';'.join(sorted('/'.join(to) + '=' + lab for f, own, pr, to, lab in L)) + '|' + ','.join(tf_nav.menu_triggers()))" "$UTILS" 2>&1)"
  [[ "$out" == '=Close the project list;auto/report=Run record;board=Board|Project' ]] \
    && ok ch_063h "a tab opened by a method the code calls for a route, a label that is a page's route word, and an icon button's AriaLabel are links; the menu bar's triggers are listed" \
    || bad ch_063h "$out"
  grep -qvE 'notes|Things' <<<"$out" && ok ch_063i "control: a handler that saves before it opens a route, and a label no page's route matches, are no links" || bad ch_063i "$out"
}
N30_CASES+=(ch_063_links)

# --- Chatur TF-063 (6): a link one submenu down (File > Recent projects > Project list) --------------------------------
# Start was reached only by File > Recent projects > Project list; the check opened File and found no "Project list"
# there. Now a menu's own sub-triggers (MenubarSubTrigger, listed by tf_nav.menu_triggers) are opened one level down.
# Control: a label in no menu is still not reached, and the look ends.
ch_063_sub() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: ch_063_sub — needs node\n'; return; }
  local d="$SCRATCH/d12_063u" out
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
bar = [{"type": "Button", "label": "File", "sw": "file", "y": 40},
       {"type": "Button", "label": "Recent projects", "sw": "recent", "surface": "file", "y": 60},
       {"type": "Button", "label": "Project list", "to": "start", "surface": "recent", "y": 80},
       {"type": "StaticText", "label": "Work", "y": 300}]
json.dump({"start": "home", "pages": {"home": bar, "start": [{"type": "StaticText", "label": "Projects", "y": 200}]}}, open(f"{d}/model.json", "w"))
json.dump({"screens": [{"name": "Home", "route": "/", "rows": []}, {"name": "Start", "route": "/start", "rows": []}, {"name": "Places", "route": "/places", "rows": []}],
           "links": [{"from": "", "to": "start", "label": "Project list", "project": ""}, {"from": "", "to": "places", "label": "Places list", "project": ""}],
           "menu_triggers": ["File", "Recent projects"]}, open(f"{d}/list.json", "w"))
PY
  out="$(_mac2 "$d")"
  grep -qE '^Start\|OK\|clicked ("File" > )?"Recent projects" > "Project list"$' <<<"$out" \
    && ok ch_063j "a link one submenu down is reached: the menu, its sub-trigger, then the item" || bad ch_063j "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
  grep -q '^Places|UNREACHABLE|' <<<"$out" && ok ch_063k "control: a label in no menu is still unreachable" || bad ch_063k "$(grep '^Places' <<<"$out" | cut -c1-200)"
}
N30_CASES+=(ch_063_sub)

# --- Chatur TF-063 (7): a page with no way back, and a label two screens share --------------------------------------
# The release check of 10 Dec: after Settings / routing the window held the settings page, which has no menu bar, so
# Start (File > Recent projects > Project list) was unreachable; and "Measurements" names both /measurements (Project >
# Measurements) and the settings side bar's /settings/measurements, so the menu's was graded as the settings screen.
# Now the app is started again once, and a sibling screen's page (settings/routing) is opened first to find the link.
# Control: a screen no control names stays unreachable after the restart.
_ch063b_fx() {   # <dir>: the app of ch_063_back and ch_063_close (two cases, so they can run side by side)
  local d="$1"
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
home = [{"type": "Button", "label": "File", "sw": "file", "y": 40},
        {"type": "Button", "label": "Recent projects", "sw": "recent", "surface": "file", "y": 60},
        {"type": "Button", "label": "Project list", "to": "start", "surface": "recent", "y": 80},
        {"type": "Button", "label": "Project", "sw": "project", "y": 40},
        {"type": "Button", "label": "Measurements", "to": "measurements", "surface": "project", "y": 60},
        {"type": "Button", "label": "Tools", "sw": "tools", "y": 40},
        {"type": "Button", "label": "Routing", "to": "routing", "surface": "tools", "y": 60},
        {"type": "StaticText", "label": "Work", "y": 300}]
side = [{"type": "Button", "label": "Routing", "to": "routing", "y": 100}, {"type": "Button", "label": "Measurements", "to": "smeas", "y": 140}]
json.dump({"start": "home", "pages": {"home": home, "routing": side + [{"type": "StaticText", "label": "Tiers", "y": 300}],
           "smeas": side + [{"type": "StaticText", "label": "Records", "y": 300}], "measurements": [{"type": "StaticText", "label": "Runs", "y": 300}],
           "start": [{"type": "StaticText", "label": "Projects", "y": 200}]}}, open(f"{d}/model.json", "w"))
json.dump({"screens": [{"name": "Home", "route": "/", "rows": []}, {"name": "Settings / routing", "route": "/routing", "rows": []},
                       {"name": "Start", "route": "/start", "rows": []}, {"name": "Settings / measurements", "route": "/smeas", "rows": []},
                       {"name": "Places", "route": "/places", "rows": []}],
           "links": [{"from": "", "to": "start", "label": "Project list", "project": ""}, {"from": "", "to": "routing", "label": "Routing", "project": ""},
                     {"from": "", "to": "measurements", "label": "Measurements", "project": ""}, {"from": "", "to": "smeas", "label": "Measurements", "project": ""},
                     {"from": "", "to": "places", "label": "Places list", "project": ""}],
           "menu_triggers": ["File", "Recent projects", "Project", "Tools"]}, open(f"{d}/list.json", "w"))
PY
}
ch_063_back() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: ch_063_back — needs node\n'; return; }
  local d="$SCRATCH/d12_063b" out; _ch063b_fx "$d"
  out="$(_mac2 "$d")"
  grep -q '^Start|OK|started the app again, then clicked .*"Project list"$' <<<"$out" \
    && ok ch_063l "a page with no way to the screen: the app is started again once and the screen reached from the page it opens on" || bad ch_063l "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  grep -q '^Settings / measurements|OK|.*"Routing" > "Measurements"$' <<<"$out" \
    && ok ch_063m "a label two screens share is clicked on the sibling screen's page, never picked out of the other screen's menu" || bad ch_063m "$(grep '^Settings / measurements' <<<"$out" | cut -c1-300)"
  grep -q '^Places|UNREACHABLE|' <<<"$out" && ok ch_063n "control: a screen no control names is still unreachable after the app is started again" || bad ch_063n "$(grep '^Places' <<<"$out" | cut -c1-200)"
}
ch_063_close() {   # the settings pages carry their own Close (Chatur): the page is left by it, and the search never ends on a page it opened
  command -v node >/dev/null 2>&1 || { printf 'skipped: ch_063_close — needs node\n'; return; }
  local d="$SCRATCH/d12_063c" out; _ch063b_fx "$d"
  python3 - "$d/model.json" <<'PY'
import json, sys
m = json.load(open(sys.argv[1]))
for k in ("routing", "smeas"): m["pages"][k].insert(0, {"type": "Button", "label": "Close", "to": "home", "y": 20})
json.dump(m, open(sys.argv[1], "w"))
PY
  out="$(_mac2 "$d")"
  grep -q '^Start|OK|left the page by its Close, then clicked .*"Project list"$' <<<"$out" \
    && ok ch_063o "a page with its own Close is left by it, with no restart, and the screen reached from the page behind" || bad ch_063o "$(grep '^Start' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(ch_063_back ch_063_close)

# --- project A TF-093: the test-users check spun for 40 minutes on a changed test file ------------------------------
# QUOTED let a backslash match either branch of (?:\\.|(?!q).), so an unclosed string with a long run of escaped
# backslashes backtracked without end (each two more multiplied the time by about 7). The branches no longer overlap.
# Control: the addresses it found before are found the same.
as_093() {
  local d="$SCRATCH/as093" out t0
  rm -rf "$d"; mkdir -p "$d"
  out="$(cd "$d" && tf_timeout 20 python3 - "$UTILS" <<'PY' 2>&1
import importlib.util, sys
spec = importlib.util.spec_from_file_location("tuc", sys.argv[1] + "/tf-test-users-check.py"); m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
line = '"a@b' + '\\\\' * 60 + 'x'
m.addresses(line)
print("ENDED")
for s in ['"o@x.com"', '`${a}@b.io`', r'"a\"b@c.de"', r'"x\\" + "y@z.io"']:
    print("FOUND", [x[0] for x in m.addresses(s)])
PY
)"
  grep -q '^ENDED' <<<"$out" && ok as_093a "a test file line with an unclosed string and 60 escaped backslashes is read at once" || bad as_093a "the check did not end in 20 s: $(head -2 <<<"$out" | tr '\n' ' ' | cut -c1-200)"
  [ "$(grep -c '^FOUND \[.\+\]' <<<"$out")" = 4 ] && ok as_093b "control: quoted addresses, escaped quotes and interpolated ones are still found" || bad as_093b "$(grep '^FOUND' <<<"$out" | tr '\n' ' ')"
}
N30_CASES+=(as_093)

# --- project A TF-094: a guard file that refuses the owner's databases but opens none itself --------------------------
# Check 4 took its guards from the files that open a database only, so TestDb.cs, which refuses the owner's databases and
# builds connection strings, was no guard, and a test calling TestDb.Guard(...) before it opened one was refused.
# Control: a file that opens a database and calls nothing that refuses still fails.
as_094() {
  local d="$SCRATCH/as094" out
  rm -rf "$d"; mkdir -p "$d/tests/unit"
  _n30_settings "$d" Orchardly "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"Orchardly\"]}}}"
  cat > "$d/tests/unit/TestDb.cs" <<'CS'
public static class TestDb {
  public static readonly string[] OwnerDatabases = { "Orchardly" };
  public static string Guard(string db) { if (OwnerDatabases.Contains(db)) throw new InvalidOperationException("refused: the owner's database"); return $"Host=h;Database={db}"; }
}
CS
  cat > "$d/tests/unit/ScriptFile.cs" <<'CS'
public class ScriptFile { public async Task RunAsync(string db) { var cs = TestDb.Guard(db); await using var c = new NpgsqlConnection(cs); await c.OpenAsync(); } }
CS
  cat > "$d/tests/unit/Loose.cs" <<'CS'
public class Loose { public async Task RunAsync(string cs) { await using var c = new NpgsqlConnection(cs); await c.OpenAsync(); } }
CS
  out="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Orchardly 2>&1)"
  grep -q 'Loose.cs opens a database without' <<<"$out" && ! grep -q 'ScriptFile.cs opens a database without' <<<"$out" \
    && ok as_094a "a test that calls a guard file which refuses the owner's databases but opens none itself passes check 4" \
    || bad as_094a "$(grep -E '^(FAIL|ok) *4|opens a database' <<<"$out" | tr '\n' '/' | cut -c1-400)"
  grep -q 'Loose.cs opens a database without' <<<"$out" && ok as_094b "control: a file that opens a database and calls no guard still fails" || bad as_094b "$(grep -E '4 every' <<<"$out" | cut -c1-200)"
}
N30_CASES+=(as_094)
