# tests/faults/d07-cases.sh — sourced by tests/faults/run.sh; the cases of 7 Dec 2026 (project A TF-075 and TF-074, and
# the owner's decision of 5 Dec that a test build keeps the app's own id). Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES.
# Each case fails on the scripts of 5 Dec and passes now; each carries a control that must read as before.

# --- project A TF-075: a mockup-only menu item failed every screen, and a route with a value was "unreachable" -----------
# The mockups' Help menu holds a link between mockup files (data-testid="mi-mockup-index"); the render check held it
# against the app on every screen that draws the menu bar. And Charts > Orchard values opens /tv, where the screen
# takes its chart; the list names the screen /tv/{id}, so "no menu click reaches /tv/4". Now an item whose test id starts
# mi-mockup-, or that carries data-tf-state or data-tf-sample, is not owed, and a route with a value is reached at the
# same route without it. Controls: an item the app truly lacks is still a finding; a route with a value whose shorter
# route is another listed screen (/charts/{cid} beside /charts) is still unreachable.
as_075() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_075 — needs playwright\n'; return; }
  local d="$SCRATCH/as075" port srv out s
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  local bar='<div data-testid="menu-charts"><button>Charts</button><div data-tf-state="popup-open" data-testid="charts-pop" role="menu"><a role="menuitem" href="tv.html">Orchard values</a><a role="menuitem" href="chart-view.html">Open chart</a></div></div><div data-testid="menu-help"><button>Help</button><div data-tf-state="popup-open" data-testid="help-pop" role="menu"><a role="menuitem" href="about.html">About</a><a href="index.html" data-testid="mi-mockup-index">Every screen (mockups only)</a><a href="states.html" data-tf-state="mockup-nav">Other states</a></div></div>'
  local extra='<div data-testid="menu-extra"><button>Extra</button><div data-tf-state="popup-open" data-testid="extra-pop" role="menu"><a role="menuitem" href="#">Licences</a><a role="menuitem" href="#">Credits</a></div></div>'
  for s in home tv charts chart-view about; do
    printf '<!doctype html><html><head><meta charset="utf-8"></head><body>%s%s<h1 data-testid="title">%s</h1><p data-testid="body">Body</p></body></html>\n' \
      "$bar" "$([[ $s == about ]] && printf '%s' "$extra")" "$s" > "$d/docs/mockups/$s.html"
  done
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:8px}[role=menu]{display:none}[role=menu].o{display:block}[data-testid^=menu-]{display:inline-block;vertical-align:top;margin-right:12px}[role=menu] a{display:block;padding:4px}</style></head><body>
<div data-testid="menu-charts"><button onclick="tog('charts-pop')">Charts</button><div role="menu" id="charts-pop" data-testid="charts-pop"><a role="menuitem" href="/tv">Orchard values</a><a role="menuitem" href="/charts">Open chart</a></div></div>
<div data-testid="menu-help"><button onclick="tog('help-pop')">Help</button><div role="menu" id="help-pop" data-testid="help-pop"><a role="menuitem" href="/about">About</a></div></div>
<div data-testid="menu-extra" id="extra" hidden><button onclick="tog('extra-pop')">Extra</button><div role="menu" id="extra-pop" data-testid="extra-pop"><a role="menuitem" href="/about?c=1">Credits</a></div></div>
<h1 data-testid="title"></h1><p data-testid="body">Body</p>
<script>var n=location.pathname.replace(/^\/|\/$/g,'')||'home';document.querySelector('h1').textContent=n;if(n==='about')document.getElementById('extra').hidden=false;
function tog(id){var m=document.getElementById(id),o=m.classList.contains('o');document.querySelectorAll('[role=menu].o').forEach(function(x){x.classList.remove('o')});if(!o)m.classList.add('o')}
document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('[role=menu].o').forEach(function(m){m.classList.remove('o')})})</script></body></html>
HTML
  printf 'import http.server,sys\nclass H(http.server.SimpleHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def translate_path(self,p): return sys.argv[2]\nhttp.server.ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()\n' > "$d/serve.py"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"; python3 "$d/serve.py" "$port" "$d/site/index.html" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen home=/home --screen 'tv=/tv/{id}' \
      --screen charts=/charts --screen 'chart-view=/charts/{cid}' --screen about=/about --route-value id=4 --route-value cid=7 \
      --widths 1280 --themes light --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
  out="$(python3 -c "
import json
for r in json.load(open('$d/s.json'))['screens']:
    print(r['name'] + '|' + r['render'] + '|' + (r.get('reached_by') or '') + '|' + ' ; '.join(f['detail'] for w in r['widths'] for f in w.get('findings', [])))" 2>&1)"
  ! grep -qE 'mockups only|Other states' <<<"$out" && grep -q '^home|OK|' <<<"$out" && grep -q '^charts|OK|' <<<"$out" \
    && ok as_075a "a menu item that only moves between mockup files (mi-mockup-*, or marked data-tf-state) is not held against the app" \
    || bad as_075a "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  grep -q '^tv|OK|Charts › Orchard values|' <<<"$out" \
    && ok as_075b "a screen whose route takes a value is reached when its menu item opens the same route without the value" \
    || bad as_075b "$(grep '^tv' <<<"$out" | cut -c1-400)"
  grep -q '^about|EMPTY|.*the menu "Extra" has no "Licences" item, which the mockup draws' <<<"$out" \
    && ok as_075c "control: an item the app lacks is still a render finding" || bad as_075c "$(grep '^about' <<<"$out" | cut -c1-400)"
  grep -q '^chart-view|UNREACHABLE|.*no menu click reaches /charts/7' <<<"$out" \
    && ok as_075d "control: a route with a value is not reached at a shorter route that is another listed screen" \
    || bad as_075d "$(grep '^chart-view' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(as_075)

# --- project A TF-074 (2): the Mac screen check signed in only with --user and --password ------------------------------
# It did not read Verify:Login:TestUser, and an app already signed in "has no user field", so every screen behind
# Sign in was not measured. Now the test settings' user is used, and a first screen with no password field and no
# Sign in button is a window already signed in. Control: a sign-in screen whose password field is missing is still
# "not driven", and the screens behind it not measured.
_d07_login() { python3 -c "import json,sys; l = json.load(open(sys.argv[1])).get('login') or {}; print(str(l.get('driven')) + '|' + str(l.get('already', '')) + '|' + str(l.get('reason')))" "$1/s.json" 2>&1; }
as_074_signin() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: as_074_signin — needs node\n'; return; }
  local d="$SCRATCH/as074s" out lg
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '{"screens":[{"name":"Reports","route":"/reports","nav":["Reports"],"rows":["REQ-UI-001"]}]}\n' > "$d/list.json"
  printf '{"Verify":{"Login":{"TestUser":"1"}},"TestUsers":{"1":{"Email":"tester1","Password":"pw12345"}}}\n' > "$d/tests/verify/testsettings.json"
  _d07_model() { python3 -c "
import json, sys
form = [{'type': 'TextField', 'label': 'Email', 'y': 200}, {'type': 'SecureTextField', 'label': 'Password', 'y': 240},
        {'type': 'Button', 'label': 'Sign in', 'y': 280, 'login': {'user': 'tester1', 'pass': 'pw12345', 'to': 'home'}}]
if sys.argv[2] == 'nopass': form = [form[0], form[2]]
json.dump({'start': 'home' if sys.argv[2] == 'in' else 'login', 'pages': {'login': form, 'home': [{'label': 'Reports', 'to': 'reports', 'y': 200}], 'reports': [{'label': 'Home', 'to': 'home', 'y': 200}]}}, open(sys.argv[1], 'w'))" "$d/model.json" "$1"; }
  _d07_model form; out="$(_mac2 "$d")"; lg="$(_d07_login "$d")"
  grep -q '^True||signed in as tester1' <<<"$lg" && grep -q '^Reports|OK|clicked "Reports"' <<<"$out" \
    && ok as_074a "the Mac screen check signs in as the test settings' Verify:Login:TestUser, with no --user on the command line" \
    || bad as_074a "$lg // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  _d07_model in; out="$(_mac2 "$d" --user tester1 --password pw12345)"; lg="$(_d07_login "$d")"
  grep -q '^True|True|the app was already signed in' <<<"$lg" && grep -q '^Reports|OK|clicked "Reports"' <<<"$out" \
    && ok as_074b "a window already signed in is treated as signed in, and the screens behind Sign in are measured" \
    || bad as_074b "$lg // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  _d07_model nopass; out="$(_mac2 "$d" --user tester1 --password pw12345)"; lg="$(_d07_login "$d")"
  grep -q '^False||the first screen has no password field' <<<"$lg" && grep -q '^Reports|NOT-MEASURED|' <<<"$out" \
    && ok as_074c "control: a sign-in screen the check cannot fill is still not signed in, and the screen behind it not measured" \
    || bad as_074c "$lg // $(tr '\n' '/' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(as_074_signin)

# --- project A TF-074 (3): a screen was looked for only by the link labels read from the code ---------------------------
# Home's label from the code was "Go home" (a link on another page), Settings' "Choose one in Settings"; neither is on
# view, and the toolbar's own Home and Settings buttons were never tried. A screen whose route takes a value was skipped
# without a look. Now, when the code's labels do not reach a screen, the control named for it is clicked: on view (a
# toolbar button; "Home" for "Home (Grower)", "Harvest log" for "Harvest log form"), or inside a menu on view, opened in
# turn. Controls: a screen no control names is still unreachable, and a menu item that ends the session is never clicked.
as_074_reach() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: as_074_reach — needs node\n'; return; }
  local d="$SCRATCH/as074r" out
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
bar = [{"type": "Button", "label": "Home", "to": "home", "y": 60}, {"type": "Button", "label": "Settings", "to": "settings", "y": 90},
       {"type": "Button", "label": "Harvest log", "to": "harvest", "y": 120},
       {"type": "MenuButton", "label": "Records", "sw": "charts", "y": 150}, {"type": "MenuItem", "label": "Orchard values", "to": "tv", "surface": "charts", "y": 180},
       {"type": "MenuButton", "label": "File", "sw": "file", "y": 210}, {"type": "MenuItem", "label": "Sign out", "to": "gone", "surface": "file", "y": 240}]
pages = {p: bar for p in ("home", "settings", "harvest", "tv")}
pages["gone"] = []
json.dump({"start": "home", "pages": pages}, open(f"{d}/model.json", "w"))
json.dump({"screens": [{"name": "Home (Grower)", "route": "/Start", "nav": ["Go home"], "rows": []},
                       {"name": "Settings", "route": "/Admin/Settings", "nav": ["Choose one in Settings"], "rows": []},
                       {"name": "Harvest log form", "route": "/Harvest/New", "rows": []},
                       {"name": "Orchard values", "route": "/Orchard/Values/{id}", "rows": []},
                       {"name": "Places", "route": "/Admin/Places", "rows": []}]}, open(f"{d}/list.json", "w"))
PY
  out="$(_mac2 "$d")"
  grep -qE '^Home \(Grower\)\|OK\|(clicked the control for "Home"|already on view \(its control "Home" keeps it there\))$' <<<"$out" && grep -q '^Settings|OK|clicked the control for "Settings"$' <<<"$out" \
    && grep -q '^Harvest log form|OK|clicked the control for "Harvest log"$' <<<"$out" \
    && ok as_074d "a screen the code's link labels do not reach is reached by the toolbar control named for it" \
    || bad as_074d "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  grep -q "^Orchard values|OK|clicked \"Records\" > \"Orchard values\"$" <<<"$out" \
    && ok as_074e "a screen whose route takes a value is reached through the menu item named for it, the menu opened first" \
    || bad as_074e "$(tr '\n' '/' <<<"$out" | cut -c1-500) $(grep SKIP "$d/run.log" | head -2 | tr '\n' '/')"
  grep -q '^Places|UNREACHABLE|no control reaches Places' <<<"$out" && ! grep -q 'click Sign out' "$d/model.json.log" 2>/dev/null \
    && ok as_074f "control: a screen no control names is still unreachable, and looking for it clicked no item that ends the session" \
    || bad as_074f "$(grep '^Places' <<<"$out" | cut -c1-300) $(grep -c 'click Sign out' "$d/model.json.log" 2>/dev/null) click(s) on Sign out"
}
N30_CASES+=(as_074_reach)

# --- project A TF-074 (4): on a Mac app head --apply demoted Verified rows on no test at all ----------------------------
# The browser tests cannot attach to a Mac web view, so every row there is not driven or not tested; 21 Verified rows with
# no earlier PASS on record would have gone to Needs re-verify. On that head such a row is now left as it was: Status, %
# and Remark. Controls: a row with an earlier PASS still names it; a row whose test failed is still graded; and on a web
# head a Verified row with no PASS on record still goes to Needs re-verify (Chatur TF-017).
as_074_verdict() {
  local d="$SCRATCH/as074v" v="$SCRATCH/as074v/tests/.artifacts/verify" cl="$SCRATCH/as074v/docs/Fx-Checklist.md" out
  rm -rf "$d"; mkdir -p "$d/docs" "$v"
  _d07_cl() { printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-FN-201 | Settings opens | Verified | 100% | checked on the Windows head by the owner | |' \
    '| REQ-FN-202 | Board opens | Verified | 100% | 2026-11-20 verify: PASS — test `REQ-FN-202 opens` | |' \
    '| REQ-FN-203 | Run opens | Implemented | 75% | | |' \
    '| REQ-FN-204 | Save works | Verified | 100% | checked by the owner | |' > "$cl"; }
  _d07_cl
  python3 - "$v" <<'PY'
import json, sys
v = sys.argv[1]
rows = [("REQ-FN-201", "Verified", 100, "checked on the Windows head by the owner"), ("REQ-FN-202", "Verified", 100, "2026-11-20 verify: PASS — test `REQ-FN-202 opens`"),
        ("REQ-FN-203", "Implemented", 75, ""), ("REQ-FN-204", "Verified", 100, "checked by the owner")]
json.dump({"app": "Fx", "scope": "all", "checklist": "docs/Fx-Checklist.md",
           "rows": [{"id": i, "class": "FN", "title": i, "status_raw": st, "pct": p, "remarks": rm, "screen": "", "route": "", "mockup": "", "perf_budget": ""}
                    for i, st, p, rm in rows], "screens": []}, open(f"{v}/list.json", "w"))
sk = lambda i: {"result": "NOT-TESTED", "tests": [], "skipped": [f"{i} on the app"], "passed": 0, "failed": 0}
reqs = {i: sk(i) for i, *_ in rows[:3]}
reqs["REQ-FN-204"] = {"result": "FAIL", "tests": ["REQ-FN-204 saves"], "skipped": [], "passed": 0, "failed": 1, "reason": "expected Saved"}
json.dump({"reqs": reqs}, open(f"{v}/tests.json", "w"))
json.dump({"head": "maccatalyst", "mode": "appium", "url": "http://localhost:4723", "rung": "appium", "reason": "", "reason_kind": ""}, open(f"{v}/boot.json", "w"))
PY
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-FN-201 | Settings opens | Verified | 100% | checked on the Windows head by the owner | |$' "$cl" \
    && grep -q '^| REQ-FN-201 | NOT-TESTED | - | Verified | ' <<<"$out" \
    && ok as_074g "on a Mac app head a Verified row no check could run for is left as it was: Status, % and Remark" \
    || bad as_074g "$(grep '^| REQ-FN-201' "$cl" | cut -c1-260)"
  grep -q '^| REQ-FN-202 | Board opens | Verified | 100% | .*Verified on 2026-11-20 stands' "$cl" && grep -q '^| REQ-FN-203 | Run opens | Implemented | 75% | ' "$cl" \
    && grep -q '^| REQ-FN-204 | Save works | FAIL | ' "$cl" \
    && ok as_074h "control: an earlier PASS is still named, an unverified row keeps its status, and a row whose test failed there is still graded" \
    || bad as_074h "$(grep '^| REQ-FN-20[234]' "$cl" | cut -c1-160 | tr '\n' ' ')"
  _d07_cl; python3 -c "import json,sys; json.dump({'head': 'web', 'mode': 'playwright', 'url': 'http://localhost:1', 'rung': 'dotnet', 'reason': '', 'reason_kind': ''}, open(sys.argv[1], 'w'))" "$v/boot.json"
  rm -f "$d/docs/.last-verify.json"; out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-FN-201 | Settings opens | Needs re-verify | 75% | .*no earlier PASS on record' "$cl" \
    && ok as_074i "control: on a web head, where its tests can run, a Verified row with no PASS on record still goes to Needs re-verify" \
    || bad as_074i "$(grep '^| REQ-FN-201' "$cl" | cut -c1-260)"
}
N30_CASES+=(as_074_verdict)

# --- owner, 5 Dec 2026: a test build keeps the app's own id, so it shares the installed copy's settings file and cache ---
# The clean-up check listed both as "what the app under test wrote outside the project … move its profile inside", which
# is an order to move the owner's own settings; and the zoom check left the owner's zoom level changed. Now, when a copy
# with the same id is installed, its settings file and cache are left alone and never listed, and every setting the run
# changed is put back once the app has quit. Controls: the app's data folder is still listed; with no installed copy the
# settings file and the cache are listed as before; the cache is never deleted or rewritten.
owner_copy_07() {
  local d="$SCRATCH/d07_oc" w="$UTILS/tf-profile-watch.py" o1 o2 o3 left
  rm -rf "$d"; mkdir -p "$d/docs" "$d/lib/Preferences" "$d/lib/Caches/com.fx.fxapp" "$d/lib/Application Support/Fxapp" "$d/apps/Fxapp.app/Contents" "$d/none"
  : > "$d/docs/Fxapp-Checklist.md"
  _d07_plist() { python3 -c "
import plistlib, sys
plistlib.dump(eval(sys.argv[2]), open(sys.argv[1], 'wb'), fmt=plistlib.FMT_BINARY)" "$1" "$2"; }
  _d07_read() { python3 -c "
import plistlib, sys
print(sorted(plistlib.load(open(sys.argv[1], 'rb')).items()))" "$1" 2>&1; }
  _d07_plist "$d/apps/Fxapp.app/Contents/Info.plist" "{'CFBundleIdentifier': 'com.fx.fxapp'}"
  _d07_run() {   # <installed apps dir>: the owner's settings and cache, a run that changes them, the stop's two steps
    _d07_plist "$d/lib/Preferences/com.fx.fxapp.plist" "{'tf.zoom.v2': 1.2, 'theme': 'dark'}"
    printf 'cache' > "$d/lib/Caches/com.fx.fxapp/web.cache"; rm -f "$d/lib/Application Support/Fxapp/data.db" "$d/tests/.artifacts/outside-writes.json"
    ( cd "$d" && TF_PROFILE_ROOTS="$d/lib/Preferences:$d/lib/Caches:$d/lib/Application Support" TF_INSTALLED_APPS="$1" TF_RUNNING_IDS="" python3 "$w" snapshot src/Fxapp.Desk/Fxapp.Desk.csproj >/dev/null 2>&1 )
    _d07_plist "$d/lib/Preferences/com.fx.fxapp.plist" "{'tf.zoom.v2': 1.0, 'theme': 'dark', 'tf.lastRun': 'a test run of today'}"
    printf 'cache of the test copy' > "$d/lib/Caches/com.fx.fxapp/web.cache"; printf 'rows' > "$d/lib/Application Support/Fxapp/data.db"
    ( cd "$d" && TF_PROFILE_ROOTS="$d/lib/Preferences:$d/lib/Caches:$d/lib/Application Support" TF_INSTALLED_APPS="$1" TF_RUNNING_IDS="" python3 "$w" check 2>&1
      TF_PROFILE_ROOTS="$d/lib/Preferences:$d/lib/Caches:$d/lib/Application Support" TF_INSTALLED_APPS="$1" TF_RUNNING_IDS="" python3 "$w" settings-back 2>&1 )
  }
  o1="$(_d07_run "$d/apps")"; left="$(cd "$d" && bash "$UTILS/tf-resources.sh" left 2>&1)"
  ! grep -qE 'OUTSIDE.*/(Preferences|Caches)/' <<<"$o1" && ! grep -qE 'Preferences|Caches' <<<"$left" \
    && [[ "$(cat "$d/lib/Caches/com.fx.fxapp/web.cache")" == 'cache of the test copy' ]] \
    && ok owner_copy_07a "with a copy of the app installed, its settings file and cache are left alone and not listed as the test's to move" \
    || bad owner_copy_07a "$(tr '\n' '/' <<<"$o1" | cut -c1-300) // $(tr '\n' '/' <<<"$left" | cut -c1-200)"
  o2="$(_d07_read "$d/lib/Preferences/com.fx.fxapp.plist")"
  [[ "$o2" == "[('tf.zoom.v2', 1.2), ('theme', 'dark')]" || "$o2" == "[('theme', 'dark'), ('tf.zoom.v2', 1.2)]" ]] \
    && grep -q 'SETTINGS put back 2 setting(s) the run changed in .*com.fx.fxapp.plist: tf.lastRun, tf.zoom.v2' <<<"$o1" && ! grep -qE 'a test run of today|1\.2' <<<"$o1" \
    && ok owner_copy_07b "every setting the run changed is put back as it was, the one it added taken out; names are printed, never a value" \
    || bad owner_copy_07b "$o2 // $(grep SETTINGS <<<"$o1" | cut -c1-200)"
  # on a Mac the put-back goes through macOS's own settings tool, which writes the binary form (the fallback writes XML)
  if [[ "$(uname)" == Darwin ]] && command -v defaults >/dev/null 2>&1; then
    [[ "$(head -c 6 "$d/lib/Preferences/com.fx.fxapp.plist")" == bplist ]] \
      && ok owner_copy_07f "on a Mac the settings are written back by macOS's own settings tool" || bad owner_copy_07f "the settings file was written directly, not by the settings tool"
  fi
  grep -q 'OUTSIDE the app under test wrote 1 file(s) in .*Application Support/Fxapp' <<<"$o1" && grep -q 'Application Support/Fxapp' <<<"$left" \
    && ok owner_copy_07c "control: the app's data folder outside the project is still listed" || bad owner_copy_07c "$(tr '\n' '/' <<<"$o1" | cut -c1-300)"
  o3="$(_d07_run "$d/none")"
  grep -q 'OUTSIDE.*/Preferences/com.fx.fxapp.plist' <<<"$o3" && grep -q 'OUTSIDE.*/Caches/com.fx.fxapp' <<<"$o3" \
    && ok owner_copy_07d "control: with no installed copy the settings file and the cache the test copy wrote are listed as before" \
    || bad owner_copy_07d "$(tr '\n' '/' <<<"$o3" | cut -c1-300)"
  grep -q 'tf-profile-watch.py" settings-back' "$UTILS/tf-verify-boot.sh" \
    && ok owner_copy_07e "the boot's stop step puts the settings back after the app has quit" || bad owner_copy_07e "tf-verify-boot.sh stop does not call settings-back"
}
N30_CASES+=(owner_copy_07)
