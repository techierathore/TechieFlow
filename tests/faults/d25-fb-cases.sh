# The 13 project entries answered on 25 Dec 2026 (MISS-TechieFlow-20261225-02 to -14). One case each; each fails
# against the scripts as they were before the fix.

# project A TF-AL-2026-12-22-a: a context already gone ended the screen check before it wrote screens.json.
al_122() {
  local out
  out="$(cd "$UTILS" && node --input-type=module -e "
    import { closeQuietly } from './tf-close.mjs';
    const gone = { close: async () => { throw new Error('browserContext.close: Protocol error (Target.disposeBrowserContext): Failed to find context with id 7'); } };
    const ok = { close: async () => {} };
    const a = await closeQuietly(gone), b = await closeQuietly(ok);
    console.log(a && a.includes('Failed to find context') && b === null ? 'held' : 'wrong');
  " 2>/dev/null)"
  local bare; bare="$(grep -nE '(ctx|browser|context)\.close\(\)' "$UTILS/tf-verify-screens.mjs" | grep -v 'catch' | grep -v closeQuietly)"
  [[ "$out" == held && -z "$bare" ]] \
    && ok al_122 "closing a browser context that is already gone is said and survived; the screen check has no close that can end it" \
    || bad al_122 "a close can still end the screen check: helper '$out'; unguarded: $bare"
}
N30_CASES+=(al_122)

# project A TF-100: the walk starts on /profile; "User profile" opens the page already open, so it was "does nothing
# when clicked" and /profile unreachable. Now it is clicked again from another listed screen. Control: an item that
# does nothing anywhere is still reported.
al_100() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: al_100 — needs playwright\n'; return; }
  local d="$SCRATCH/al100" port srv out s
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  local bar='<div data-testid="menu-account"><button>Account</button><div data-tf-state="popup-open" data-testid="account-pop" role="menu"><a role="menuitem" href="profile.html">User profile</a><button role="menuitem">Nothing</button></div></div>'
  for s in profile home; do
    printf '<!doctype html><html><head><meta charset="utf-8"></head><body>%s<h1 data-testid="title">%s</h1><p data-testid="body">Body</p></body></html>\n' "$bar" "$s" > "$d/docs/mockups/$s.html"
  done
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:8px}[role=menu]{display:none}[role=menu].o{display:block}[role=menu] a,[role=menu] button{display:block;padding:4px}</style></head><body>
<div data-testid="menu-account"><button onclick="tog()">Account</button><div role="menu" id="account-pop" data-testid="account-pop"><a role="menuitem" href="/profile">User profile</a><button role="menuitem" onclick="tog()">Nothing</button></div></div>
<h1 data-testid="title"></h1><p data-testid="body">Body</p>
<script>var n=location.pathname.replace(/^\/|\/$/g,'')||'home';document.querySelector('h1').textContent=n;
function tog(){document.getElementById('account-pop').classList.toggle('o')}
document.addEventListener('keydown',function(e){if(e.key==='Escape')document.getElementById('account-pop').classList.remove('o')})</script></body></html>
HTML
  printf 'import http.server,sys\nclass H(http.server.SimpleHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def translate_path(self,p): return sys.argv[2]\nhttp.server.ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()\n' > "$d/serve.py"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"; python3 "$d/serve.py" "$port" "$d/site/index.html" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen profile=/profile --screen home=/home \
      --widths 1280 --themes light --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
  out="$(python3 -c "
import json
for r in json.load(open('$d/s.json'))['screens']:
    print(r['name'] + '|' + r['render'] + '|' + ' ; '.join(f['detail'] for w in r['widths'] for f in w.get('findings', [])))" 2>&1)"
  ! grep -q 'User profile" does nothing' <<<"$out" && ! grep -q '^profile|UNREACHABLE' <<<"$out" \
    && ok al_100a "a menu item whose page is the one already open is clicked again from another listed screen, not called 'does nothing'" \
    || bad al_100a "$(tr '\n' '/' <<<"$out" | cut -c1-500) $(tail -2 "$d/s.log" | tr '\n' '/' | cut -c1-200)"
  grep -q 'Account › Nothing" does nothing when clicked' <<<"$out" \
    && ok al_100b "control: an item that does nothing anywhere is still reported" || bad al_100b "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
}
N30_CASES+=(al_100)

# project A TF-096: every NOT-MEASURED row was reported as "the sign-in failed", whatever its cause. Each row is now
# printed under its own cause, read from its Remark.
al_096() {
  local d="$SCRATCH/al096" out
  rm -rf "$d"; mkdir -p "$d/.tfcore" "$d/docs/metrics" "$d/tests/.artifacts/verify"; mkdir -p "$d/.tfcore/utils"; cp -r "$UTILS"/. "$d/.tfcore/utils/"
  for s in runs gates sessions commits misses; do : > "$d/docs/metrics/$s.jsonl"; done
  printf 'appPhase: 1\nappKind: app\n' > "$d/.tfcore/core-config.yaml"
  python3 -c "import json,sys; json.dump({'app':'Fx','scope':'all','build_result':'pass','rows':[
    {'id':'REQ-UI-001','class':'UI','verdict':'NOT-MEASURED','gate':None,'gates_run':['build'],'failure_class':None,'prior_verdict':'Implemented','status':'Implemented','emit_gate':False,'remark':'2026-12-14 verify: not measured: one same mockup finding on 4 screens (TF-095)'},
    {'id':'REQ-UI-002','class':'UI','verdict':'NOT-MEASURED','gate':None,'gates_run':['build'],'failure_class':None,'prior_verdict':'Implemented','status':'Implemented','emit_gate':False,'remark':'2026-12-14 verify: sign-in failed (no user field), so not measured'}]}, open(sys.argv[1],'w'))" "$d/tests/.artifacts/verify/verdicts.json"
  out="$( cd "$d" && CLAUDE_PROJECT_DIR= TF_METRICS_ROOT="$d" TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-emit.sh Fx --started "$(tf_date_from -u '-5 min' +%Y-%m-%dT%H:%M:%SZ)" 2>&1)"
  ! grep -q 'not measured, the sign-in failed' <<<"$out" && grep -q 'one same mockup finding on 4 screens (TF-095): REQ-UI-001' <<<"$out" \
    && grep -q 'sign-in failed (no user field), so not measured: REQ-UI-002' <<<"$out" \
    && ok al_096 "each not-measured row is reported under its own cause, a failed sign-in only where the sign-in failed" \
    || bad al_096 "$(grep -i -A3 'not measured' <<<"$out" | tr '\n' '/' | cut -c1-300)"
}
N30_CASES+=(al_096)

# project A TF-098: with no project named the boot picked src/AstroAPI (a web API, no screens) and never looked
# under tests/, where the test web host that reads the test settings lives. Controls: a lone web project with no
# test host is still picked; Verify:Head:Project wins.
al_098() {
  local d="$SCRATCH/al098" out out2 out3
  rm -rf "$d"; mkdir -p "$d/src/Api" "$d/src/App" "$d/tests/App.TestHost/Pages" "$d/tests/App.Tests" "$d/tests/verify" "$d/.tfcore"
  mkdir -p "$d/.tfcore/utils"; cp -r "$UTILS"/. "$d/.tfcore/utils/"
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"></Project>\n' > "$d/src/Api/Api.csproj"
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><UseMaui>true</UseMaui><TargetFrameworks>net10.0-maccatalyst</TargetFrameworks></PropertyGroup></Project>\n' > "$d/src/App/App.csproj"
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"></Project>\n' > "$d/tests/App.TestHost/App.TestHost.csproj"; printf '@page "/"\n' > "$d/tests/App.TestHost/Pages/Home.razor"
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"><ItemGroup><PackageReference Include="Microsoft.NET.Test.Sdk" /></ItemGroup></Project>\n' > "$d/tests/App.Tests/App.Tests.csproj"
  printf '{}\n' > "$d/tests/verify/testsettings.json"
  out="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --head web --dry-run 2>&1 | grep '^PICK')"
  rm -rf "$d/tests/App.TestHost"
  out2="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --head web --dry-run 2>&1 | grep '^PICK')"
  printf '{"Verify":{"Head":{"Project":"src/Api/Api.csproj"}}}\n' > "$d/tests/verify/testsettings.json"; mkdir -p "$d/tests/T2/Pages"
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"></Project>\n' > "$d/tests/T2/T2.csproj"; printf '@page "/"\n' > "$d/tests/T2/Pages/Home.razor"
  out3="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --head web --dry-run 2>&1 | grep '^PICK')"
  [[ "$out" == "PICK head=web project=tests/App.TestHost/App.TestHost.csproj" ]] \
    && ok al_098a "with no project named, the boot picks the test web host under tests/ that serves screens, not an API under src/" \
    || bad al_098a "picked: $out"
  [[ "$out2" == "PICK head=web project=src/Api/Api.csproj" && "$out3" == "PICK head=web project=src/Api/Api.csproj" ]] \
    && ok al_098b "controls: a lone web project with no test host is still picked; Verify:Head:Project wins over a test host" \
    || bad al_098b "lone: $out2 // named: $out3"
}
N30_CASES+=(al_098)

# project A TF-099: Reading desk opens from Charts › Read on the chosen person's row; no menu click lands on
# /reading/4, so the screen was unreachable. A chooser named in Verify:Screens:Choosers is now followed: the Read of
# the row that shows the route value, never another row's. Control: with no chooser named it stays unreachable.
al_099() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: al_099 — needs playwright\n'; return; }
  local d="$SCRATCH/al099" port srv out s
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site" "$d/tests/verify"
  local bar='<div data-testid="menu-reading"><button>Reading</button><div data-tf-state="popup-open" data-testid="reading-pop" role="menu"><a role="menuitem" href="reading.html">Reading desk</a></div></div>'
  for s in home reading; do
    printf '<!doctype html><html><head><meta charset="utf-8"></head><body>%s<h1 data-testid="title">%s</h1><p data-testid="body-%s">Body</p></body></html>\n' "$bar" "$s" "$s" > "$d/docs/mockups/$s.html"
  done
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:8px}[role=menu]{display:none}[role=menu].o{display:block}[role=menu] a{display:block;padding:4px}</style></head><body>
<div data-testid="menu-reading"><button onclick="document.getElementById('reading-pop').classList.toggle('o')">Reading</button><div role="menu" id="reading-pop" data-testid="reading-pop"><a role="menuitem" href="/charts">Reading desk</a></div></div>
<h1 data-testid="title"></h1><div id="main"></div>
<script>var p=location.pathname,n=p.split('/')[1]||'home';document.querySelector('h1').textContent=n==='reading'?'reading':n;
var m=document.getElementById('main');
if(n==='charts')m.innerHTML='<table><tr><td>Asha (5)</td><td><button onclick="location.href=\'/reading/5\'">Read</button></td></tr><tr data-key="4"><td>Ravi</td><td><button onclick="location.href=\'/reading/4\'">Read</button></td></tr></table>';
else if(n==='reading')m.innerHTML='<p data-testid="body-reading">Body '+p.split('/')[2]+'</p>';else m.innerHTML='<p data-testid="body-home">Body</p>';
document.addEventListener('keydown',function(e){if(e.key==='Escape')document.getElementById('reading-pop').classList.remove('o')})</script></body></html>
HTML
  printf 'import http.server,sys\nclass H(http.server.SimpleHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def translate_path(self,p): return sys.argv[2]\nhttp.server.ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()\n' > "$d/serve.py"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"; python3 "$d/serve.py" "$port" "$d/site/index.html" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  _al099() { ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen home=/home --screen 'reading=/reading/{id}' \
      --route-value id=4 --widths 1280 --themes light --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
    python3 -c "
import json
for r in json.load(open('$d/s.json'))['screens']:
    print(r['name'] + '|' + r['render'] + '|' + (r.get('reached_by') or '') + '|' + ' ; '.join(f['detail'] for w in r['widths'] for f in w.get('findings', [])))" 2>&1; }
  printf '{"Verify":{"Screens":{"Choosers":{"reading":{"from":"/charts","action":"Read"}}}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(_al099)"
  printf '{}\n' > "$d/tests/verify/testsettings.json"
  local out2; out2="$(_al099)"
  kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
  grep -q '^reading|OK|/charts › Read|' <<<"$out" \
    && ok al_099a "a screen behind a chooser is reached through the chooser's action on the row of its route value" \
    || bad al_099a "$(grep '^reading' <<<"$out" | cut -c1-400) $(tail -2 "$d/s.log" | tr '\n' '/' | cut -c1-200)"
  grep -q '^reading|UNREACHABLE|' <<<"$out2" \
    && ok al_099b "control: with no chooser named, the screen no menu click reaches is still unreachable" || bad al_099b "$(grep '^reading' <<<"$out2" | cut -c1-300)"
}
N30_CASES+=(al_099)

# Chatur TF-065: a fault a check found during *build-phase was recorded found_by owner (the default whatever ran), and
# --found-by gate still wrote found_gate null. Now --found-by is required while a build, verify or fix runs, and
# --gate names the check. Control: with no command running, the owner stays the default.
ch_065() {
  local d="$SCRATCH/ch065" out1 out2 out3 rec
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/docs/metrics"; mkdir -p "$d/.tfcore/utils"; cp -r "$UTILS"/. "$d/.tfcore/utils/"
  for s in runs gates sessions commits misses; do : > "$d/docs/metrics/$s.jsonl"; done
  printf 'appPhase: 1\nappKind: app\n' > "$d/.tfcore/core-config.yaml"
  printf '# Fx — Checklist\n\n| ID | Title | Status | %% | Remarks | Details |\n|---|---|---|---|---|---|\n| REQ-UI-016 | Board | Implemented | 90%% | | |\n' > "$d/docs/Fx-Checklist.md"
  lm() { ( cd "$d" && CLAUDE_PROJECT_DIR= TF_METRICS_ROOT="$d" TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-log-miss.sh Fx --what "the board header overlaps" --sort weak-check --req REQ-UI-016 --fixed "$@" ) 2>&1; }
  printf '{"cmd":"build-phase","app":"Fx","started":"%s"}\n' "$(tf_date_from -u '-10 min' +%Y-%m-%dT%H:%M:%SZ)" > "$d/.tfcore/.session/phase.json"
  out1="$(lm)"; local n1; n1="$(grep -c '"kind":"miss"' "$d/docs/metrics/misses.jsonl")"
  out2="$(lm --found-by gate --gate visual)"
  rec="$(grep '"kind":"miss"' "$d/docs/metrics/misses.jsonl" | tail -1)"
  rm -f "$d/.tfcore/.session/phase.json"
  out3="$(lm --class regression)"
  [[ "$n1" == 0 ]] && grep -q 'build-phase is running: say who found it' <<<"$out1" && grep -q '"found_by":"gate"' <<<"$rec" && grep -q '"found_gate":"visual"' <<<"$rec" \
    && ok ch_065a "inside a running build a miss must say who found it, and --gate names the check on the record" \
    || bad ch_065a "unasked: $n1 record(s), $(head -c 160 <<<"$out1") // with gate: $(head -c 200 <<<"$rec")"
  grep '"kind":"miss"' "$d/docs/metrics/misses.jsonl" | tail -1 | grep -q '"found_by":"owner"' \
    && ok ch_065b "control: with no command running the owner is still the default" || bad ch_065b "$(head -c 200 <<<"$out3")"
}
N30_CASES+=(ch_065)

# Sevak TF-064: `tf-testsettings.py show` printed Verify:Db:Server whole, password included: only the key's name was
# looked at. A value carrying a password (password=, pwd=, user:pass@) is masked whatever its key. Control: a plain
# value under a plain key is still shown.
sv_064() {
  local d="$SCRATCH/sv064" out
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '{"Verify":{"Db":{"Server":"Host=db;Username=tf;Password=Hunter2x;Database=postgres","Engine":"postgres"},"Mirror":"postgres://tf:Hunter3y@db:5432/x","Hosts":["Server=a;Pwd=Hunter4z"]}}\n' > "$d/tests/verify/testsettings.json"
  out="$(cd "$d" && python3 "$UTILS/tf-testsettings.py" show 2>&1)"
  ! grep -qE 'Hunter[234]' <<<"$out" && grep -q '"Server": "\*\*\*"' <<<"$out" \
    && ok sv_064a "the settings view masks a value that carries a password, whatever its key is called" \
    || bad sv_064a "a password was shown: $(grep -oE '.{0,20}Hunter[234].{0,4}' <<<"$out" | head -2 | tr '\n' '/')"
  grep -q '"Engine": "postgres"' <<<"$out" && ok sv_064b "control: a plain value is still shown" || bad sv_064b "$(tr '\n' ' ' <<<"$out" | cut -c1-200)"
}
N30_CASES+=(sv_064)

# Sevak TF-065: check 3 asked for the test server's connection to move to Verify:Db:Server; a run could write the new
# key (through tf-secret.sh) but was refused emptying the old one, so the value sat under both. One rule now: both
# halves are the owner's. The guard refuses a run either half and `move`; check 3 prints the one line the owner types;
# `move` does both halves. Control: a plain setting a run may still set.
sv_065() {
  local d="$SCRATCH/sv065" H out a b c e r
  H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$d"; mkdir -p "$d/.tfcore" "$d/tests/verify" "$d/docs" "$d/tests/.artifacts"; cp -R "$UTILS" "$d/.tfcore/utils"; : > "$d/docs/Fx-Checklist.md"
  printf '{"Verify":{"Db":{"Engine":"postgres","OwnerDatabases":["Fx"]}},"TestPostgres":{"AdminConnectionString":"Host=127.0.0.1;Port=9;Username=t;Password=s3cretpw;Database=postgres"}}\n' > "$d/tests/verify/testsettings.json"
  _g() { python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}))' "$1" "$d" \
      | CLAUDE_PROJECT_DIR="$d" bash "$H/guard-run.sh" >/dev/null 2>&1; echo $?; }
  a="$(_g 'bash .tfcore/utils/tf-secret.sh -- python3 .tfcore/utils/tf-testsettings.py set-local Verify:Db:Server "{{TestPostgres:AdminConnectionString}}"')"
  b="$(_g 'python3 .tfcore/utils/tf-testsettings.py move TestPostgres:AdminConnectionString Verify:Db:Server')"
  c="$(_g 'python3 .tfcore/utils/tf-testsettings.py set-local Verify:BootWaitSeconds 200')"
  out="$(cd "$d" && TF_SKIP_SELFCHECK=1 python3 .tfcore/utils/tf-db-reach.py 2>&1)"
  (cd "$d" && python3 .tfcore/utils/tf-testsettings.py move TestPostgres:AdminConnectionString Verify:Db:Server >/dev/null 2>&1)
  e="$(cd "$d" && python3 .tfcore/utils/tf-testsettings.py get TestPostgres:AdminConnectionString)"
  r="$(cd "$d" && python3 -c "import json; print(json.load(open('tests/verify/testsettings.Local.json'))['Verify']['Db']['Server'][:14])" 2>&1)"
  [[ "$a" == 2 && "$b" == 2 && "$c" == 0 ]] \
    && ok sv_065a "a run may do neither half of moving the test server's connection: writing Verify:Db:Server and move are refused alike" \
    || bad sv_065a "set-local Verify:Db:Server through tf-secret $a, move $b, a plain set-local $c (2 = refused)"
  grep -q '! python3 .tfcore/utils/tf-testsettings.py move TestPostgres:AdminConnectionString Verify:Db:Server' <<<"$out" && ! grep -q s3cretpw <<<"$out" \
    && [[ -z "$e" && "$r" == "Host=127.0.0.1" ]] \
    && ok sv_065b "check 3 prints the one line the owner types, and that move does both halves" \
    || bad sv_065b "old now '${e:0:10}', new '$r'; $(grep -m1 'fixed database' <<<"$out" | cut -c1-240)"
}
N30_CASES+=(sv_065)

# TechieRag TF-011: a library whose rows resolve no screen; the boot still built the Mac Catalyst sample and waited 30 s
# for a window, once per phase. A verify list naming no screen now boots nothing: NONE kind=no-screens. Controls: a list
# with a screen still picks a head; a head named on the command line is still booted.
tr_011() {
  local d="$SCRATCH/tr011" o1 o2 o3
  rm -rf "$d"; mkdir -p "$d/samples/Probe" "$d/src/Lib" "$d/tests/.artifacts/verify" "$d/tests/verify" "$d/.tfcore"; cp -R "$UTILS" "$d/.tfcore/utils"
  printf '<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><UseMaui>true</UseMaui><TargetFrameworks>net10.0-maccatalyst;net10.0-windows10.0.19041.0</TargetFrameworks></PropertyGroup></Project>\n' > "$d/samples/Probe/Probe.csproj"
  printf '<Project Sdk="Microsoft.NET.Sdk.Web"></Project>\n' > "$d/src/Lib/Lib.csproj"; printf '{}\n' > "$d/tests/verify/testsettings.json"
  printf '{"app":"Lib","kind":"library","rows":[{"id":"REQ-FN-001"}],"screens":[]}\n' > "$d/tests/.artifacts/verify/list.json"
  o1="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --dry-run 2>&1 | grep -E '^(PICK|NONE)')"
  o3="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --head web --dry-run 2>&1 | grep -E '^(PICK|NONE)')"
  printf '{"app":"Lib","rows":[{"id":"REQ-UI-001"}],"screens":[{"name":"Home","route":"/"}]}\n' > "$d/tests/.artifacts/verify/list.json"
  o2="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-verify-boot.sh start --dry-run 2>&1 | grep -E '^(PICK|NONE)')"
  [[ "$o1" == "NONE kind=no-screens"* ]] && grep -q '"reason_kind": *"no-screens"' "$d/tests/.artifacts/verify/boot.json" 2>/dev/null \
    && ok tr_011a "a verify list naming no screen boots nothing and says so (NONE kind=no-screens), with no build and no wait" \
    || bad tr_011a "with no screen listed: $o1"
  [[ "$o2" == PICK* && "$o3" == "PICK head=web"* ]] && ok tr_011b "controls: a list with a screen picks a head; a head named is still booted" \
    || bad tr_011b "with a screen: $o2 // named head: $o3"
}
N30_CASES+=(tr_011)

# TechieRag TF-012: the closing check demanded removing the probe app's preferences file (made by the app during the
# run, outside the project); `cleanup` removed nothing and the guard refuses `defaults delete`. An entry that did not
# exist when the boot started is now removed by cleanup. Control: one that existed before is never touched.
tr_012() {
  _res26 tr_012a a
  _res26 tr_012b k
  _res26 tr_012c q
}
N30_CASES+=(tr_012)

# TechieRag TF-013: "Determine version" reads ${{ github.ref }}, so it is skipped; its output expanded to nothing and the
# build step after it failed on an empty version. A skipped step's outputs, and another job's (needs.*), now read
# --output name=value, else 0.0.0-ci-repro. Control: an output a step really wrote is still its own.
_tr13_judge() {
  local count
  [[ "$1" == 0 ]] || { echo "exit $1"; return 1; }
  count="$(grep -c '^PASS' "$2")"
  [[ $count == 1 ]] || { if [[ $count == 0 ]]; then echo "no PASS"; else echo "$count PASS lines"; fi; return 1; }
  grep -Fq "$4" "$3"
}
tr_013() {
  local d="$SCRATCH/tr013" o1 o2 r1 r2
  rm -rf "$d"; mkdir -p "$d/repo/.github/workflows"
  cat > "$d/repo/.github/workflows/pub.yml" <<'YML'
name: pub
on: push
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - name: Determine version
        id: version
        run: echo "version=${{ github.ref }}" >> "$GITHUB_OUTPUT"
      - name: Find
        id: find
        run: echo "path=src/lib" >> "$GITHUB_OUTPUT"
      - name: Build
        run: |
          test -n "${{ steps.version.outputs.version }}" || { echo "error MSB4044: NuGetVersion was not given a value"; exit 1; }
          echo "built ${{ steps.version.outputs.version }} from ${{ steps.find.outputs.path }} with ${{ needs.build.outputs.version }}"
YML
  _tr13() { local line="$1"; shift; rm -rf "$d/repo/tests"; ( cd "$d/repo" && TF_CI_REPRO_DIR="$d/work" TF_CI_REPRO_NO_PYYAML=1 bash "$UTILS/tf-ci-repro.sh" .github/workflows/pub.yml --job build "$@" >"$d/check" 2>&1
    rc=$?; cat tests/.artifacts/ci-repro/*/* >"$d/build" 2>/dev/null; cat "$d/check" "$d/build"
    _tr13_judge "$rc" "$d/check" "$d/build" "$line" ); }
  o1="$(_tr13 'built 0.0.0-ci-repro from src/lib')"; r1=$?
  o2="$(_tr13 'built 1.2.3 from src/lib with 1.2.3' --output version=1.2.3)"; r2=$?
  [[ $r1 -eq 0 ]] && grep -q 'built 0.0.0-ci-repro from src/lib' <<<"$o1" && grep -q 'skip .*Determine version.*its outputs stand in' <<<"$o1" \
    && ok tr_013a "a skipped step's output gets a stand-in, so the build after it runs as on the runner; a step's own output is kept" \
    || bad tr_013a "exit $r1: $(grep -E '^(skip|FAIL|PASS)|built|MSB4044' <<<"$o1" | tr '\n' '/' | cut -c1-260)"
  [[ $r2 -eq 0 ]] && grep -q 'built 1.2.3 from src/lib with 1.2.3' <<<"$o2" \
    && ok tr_013b "--output names the stand-in, for a skipped step and for another job's output" \
    || bad tr_013b "exit $r2: $(grep -E 'built|FAIL' <<<"$o2" | tr '\n' '/' | cut -c1-200)"
}
N30_CASES+=(tr_013)

# TrBlazeUI TF-010: a time picker's pop-up read as a command menu; AM changes the pop-up (the page changes on OK), so
# "Select time › AM" did nothing. A change inside a pop-up that is not a command menu now counts. Control: an item
# of a role=menu that does nothing is still reported, even when the menu marks it focused.
tb_010() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: tb_010 — needs playwright\n'; return; }
  local d="$SCRATCH/tb010" port srv out
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  printf '<!doctype html><html><head><meta charset="utf-8"></head><body><div data-testid="time"><button>Select time</button><div data-tf-state="popup-open" data-testid="time-pop"><button>AM</button><button>PM</button></div></div><div data-testid="menu-file"><button>File</button><div data-tf-state="popup-open" data-testid="file-pop" role="menu"><button role="menuitem">Idle</button></div></div><h1 data-testid="title">picker</h1></body></html>\n' > "$d/docs/mockups/picker.html"
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:8px}.pop{display:none}.pop.o{display:block}.on{font-weight:bold}</style></head><body>
<div data-testid="time"><button onclick="t('time-pop')">Select time</button><div class="pop" id="time-pop" data-testid="time-pop"><button id="am" onclick="pick(this)">AM</button><button id="pm" class="on" onclick="pick(this)">PM</button><button onclick="t('time-pop')">OK</button></div></div>
<div data-testid="menu-file"><button onclick="t('file-pop')">File</button><div class="pop" id="file-pop" data-testid="file-pop" role="menu"><button role="menuitem" onclick="this.classList.add('on')">Idle</button></div></div>
<h1 data-testid="title">picker</h1>
<script>function t(id){document.getElementById(id).classList.toggle('o')}
function pick(b){document.querySelectorAll('#time-pop .on').forEach(function(x){x.classList.remove('on')});b.classList.add('on')}
document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('.pop.o').forEach(function(m){m.classList.remove('o')})})</script></body></html>
HTML
  printf 'import http.server,sys\nclass H(http.server.SimpleHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def translate_path(self,p): return sys.argv[2]\nhttp.server.ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()\n' > "$d/serve.py"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"; python3 "$d/serve.py" "$port" "$d/site/index.html" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen picker=/picker \
      --widths 1280 --themes light --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
  out="$(python3 -c "
import json
for r in json.load(open('$d/s.json'))['screens']:
    print(' ; '.join(f['detail'] for w in r['widths'] for f in w.get('findings', [])))" 2>&1)"
  ! grep -qE '› (AM|PM)" does nothing' <<<"$out" \
    && ok tb_010a "a button that changes only its own picker pop-up is not 'does nothing when clicked'" \
    || bad tb_010a "$(tr '\n' '/' <<<"$out" | cut -c1-300) $(tail -2 "$d/s.log" | tr '\n' '/' | cut -c1-200)"
  grep -q 'File › Idle" does nothing when clicked' <<<"$out" \
    && ok tb_010b "control: a command menu's item that changes only its own look still does nothing" || bad tb_010b "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(tb_010)

# TrStudio TF-026: the Mac typing helper read a web-view box at once, found it shorter than the 170 letters typed,
# called clear (which did not empty this box) and typed it all again: the text stood once and then most of it twice.
# typeInto now waits for the value to settle, checks the box is empty after clear (select all and delete when not), and
# never types again into a box that still holds text. Control: a box that really dropped letters is typed again once.
ts_026() {
  local out
  out="$(cd "$UTILS" && node --input-type=module -e "
    import { typeInto } from './tf-appium.mjs';
    const box = (o) => { let v = '', shown = 0, typed = 0; return { o, get v() { return v; }, typed: () => typed,
      s: { click: async () => {}, call: async (m, p, b) => {
        if (p === '/actions' && m === 'POST') { typed++; const t = b.actions[0].actions.filter((a) => a.type === 'keyDown').map((a) => a.value).join(''); v += o.drop ? t.replace(/@/g, '') : t; shown = o.late ? v.length - t.length + 60 : v.length; return; }
        if (p.endsWith('/attribute/value')) { shown = Math.min(v.length, shown + (o.late ? 40 : v.length)); return v.slice(0, shown); }
        if (p.endsWith('/clear')) { if (o.clears) v = ''; return; }
        if (p === '/execute/sync') { const k = b.args[0].keys; if (typeof k[0] === 'object') { if (o.selectAll) v = ''; } else { typed++; v += k.join(''); } shown = v.length; return; }
      } } }; };
    const text = 'x'.repeat(150) + 'me@example.org!!';
    const a = box({ late: true }); const ra = await typeInto(a.s, 'e', text, 5);
    const b = box({ drop: true, selectAll: true }); const rb = await typeInto(b.s, 'e', text, 5);
    const c = box({ drop: true }); const rc = await typeInto(c.s, 'e', text, 5);
    console.log([ra && a.v === text && a.typed() === 1, rb && b.v === text && b.typed() === 2, rc === false && c.typed() === 1 && c.v.length < text.length].join(' '));
  " 2>&1)"
  [[ "$out" == "true true true" ]] \
    && ok ts_026 "a long text typed into a web-view box stands once: the value settles first, clear is checked, and a box that kept text is never typed into again" \
    || bad ts_026 "late box / box that dropped letters / box that would not empty: $out"
}
N30_CASES+=(ts_026)
