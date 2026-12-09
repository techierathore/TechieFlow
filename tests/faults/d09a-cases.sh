# tests/faults/d09a-cases.sh — sourced by tests/faults/run.sh; the cases for project A TF-076 to TF-080 (filed 7 Dec 2026).
# Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES and the helpers of d07-cases.sh and ts-cases.sh.
# Each case fails on the scripts as they were before these fixes and passes now; each carries a control that reads the same.

# _d09_up <dir>: Playwright and the checks' modules beside the fixture, and a server answering every address with
# <dir>/site/index.html (the page draws itself from the address); sets D09_PORT and D09_SRV. _d09_down stops it.
_d09_up() {
  printf 'import http.server,sys\nclass H(http.server.SimpleHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def translate_path(self,p): return sys.argv[2]\nhttp.server.ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()\n' > "$1/serve.py"
  ln -sfn "$(_pw_dir)/node_modules" "$1/node_modules"; cp "$UTILS"/tf-*.mjs "$1/"
  D09_PORT="$(_free_port)"; python3 "$1/serve.py" "$D09_PORT" "$1/site/index.html" >/dev/null 2>&1 & D09_SRV=$!
  _n30_wait_port "$D09_PORT"
}
_d09_down() { kill "$D09_SRV" 2>/dev/null; wait "$D09_SRV" 2>/dev/null; }
# one line per screen of a screens.json: name|render|signed in as|findings
_d09_screens() { python3 -c "
import json, sys
for r in json.load(open(sys.argv[1]))['screens']:
    print(r['name'] + '|' + r['render'] + '|' + (r.get('signed_in_as') or '') + '|' + ' ; '.join(f['detail'] for w in r['widths'] for f in w.get('findings', [])))" "$1" 2>&1; }
# one line per screen of a parity.json (screen|verdict|reached by) and one per finding (screen|class|key|detail)
_d09_parity() { python3 -c "
import json, sys
for s in json.load(open(sys.argv[1]))['screens']:
    print(s['screen'] + '|' + s['verdict'] + '|' + (s.get('reached_by') or s.get('note') or ''))
    for f in s.get('findings', []): print(s['screen'] + '|' + f['class'] + '|' + f['key'] + '|' + f['detail'])" "$1" 2>&1; }
_d09_page() { printf '<!doctype html><html><head><meta charset="utf-8"><style>%s</style></head><body>%s</body></html>\n' "$2" "$3" > "$1"; }

# --- project A TF-076: the controls of a mockup's closed tab panel were held against the app's first view ---------------
# A mockup draws every tab's panel and shows one (.tabpanel{display:none} .tabpanel.on{display:block}); the app draws
# only the open tab's content. Every control of a closed panel was "not on the page". Now a control inside a tab panel
# the mockup draws closed (role="tabpanel", or class tabpanel, tab-panel or tab-pane, not displayed) is another state:
# owed once its tab is opened, graded when the view draws it. Controls: a control of the OPEN panel the app lacks is
# still a finding, and so is a hidden control that is in no tab panel (a closed dialog).
as_076() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_076 — needs playwright\n'; return; }
  local d="$SCRATCH/as076" out css='body{font:14px system-ui;padding:8px}.tabpanel{display:none}.tabpanel.on{display:block}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  local tabs='<div role="tablist" data-testid="plot-tabs"><button data-testid="tab-soil">Soil</button><button data-testid="tab-yield">Yield</button><button data-testid="tab-notes">Notes</button></div>'
  _d09_page "$d/docs/mockups/plots.html" "$css" "<h1 data-testid=\"title\">Plots</h1>$tabs<div class=\"tabpanel on\" data-testid=\"soil-panel\"><p data-testid=\"soil-ph\">pH 6.4</p></div><div class=\"tabpanel\" data-testid=\"yield-panel\"><p data-testid=\"yield-total\">412 kg</p></div><div role=\"tabpanel\" hidden data-testid=\"notes-panel\"><p data-testid=\"notes-text\">Pruned in March</p></div>"
  _d09_page "$d/docs/mockups/sheds.html" "$css" "<h1 data-testid=\"title\">Sheds</h1>$tabs<div class=\"tabpanel on\" data-testid=\"soil-panel\"><p data-testid=\"soil-ph\">pH 6.4</p><p data-testid=\"shed-list\">Three sheds</p></div><div class=\"tabpanel\" data-testid=\"yield-panel\"><p data-testid=\"yield-total\">412 kg</p></div><div style=\"display:none\" data-testid=\"confirm-dialog\"><p>Sure?</p></div>"
  _d09_page "$d/site/index.html" "$css" "<h1 data-testid=\"title\">Plots</h1>$tabs<div class=\"tabpanel on\" data-testid=\"soil-panel\"><p data-testid=\"soil-ph\">pH 6.1</p></div>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen plots=/plots --screen sheds=/sheds \
      --widths 1280 --themes light --no-menus --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  _d09_down; out="$(_d09_screens "$d/s.json")"
  grep -q '^plots|OK||$' <<<"$out" \
    && ok as_076a "a control inside a tab panel the mockup draws closed is not held against the app's first view" \
    || bad as_076a "$(grep '^plots' <<<"$out" | cut -c1-400) $(tail -2 "$d/s.log" | cut -c1-200)"
  grep -q '^sheds|EMPTY||.*anchored control "shed-list" is not on the page' <<<"$out" && grep -q '^sheds|.*anchored control "confirm-dialog" is not on the page' <<<"$out" \
    && ok as_076b "control: a control of the open panel the app lacks, and a hidden control that is in no tab panel, are still findings" \
    || bad as_076b "$(grep '^sheds' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(as_076)

# --- project A TF-077: the verify list kept one screen per route, so a screen drawn once per role became one ------------
# The UIDesign has Home (/start), Home (Grower) (/start) and Home (Buyer) (/start), each with its own mockup. Read by
# name alone the three were one, the last, and the run's own user was graded against the Buyer's mockup. Now each is
# kept, with its role; a row belongs to the variant whose mockup it names; the screen check grades a variant signed in
# as the test user of that role, and one with no such test user is not measured. Controls: a screen with one drawing
# is listed and graded as before; no password is written to the list or the result.
_d09_roles() {   # <dir>: the documents and mockups of an app whose Home is drawn once per role
  local d="$1" s; mkdir -p "$d/docs/mockups" "$d/site" "$d/tests/verify"
  printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-UI-001 | The totals of the orchard | Done | 90% | | |' '| REQ-UI-002 | The plots of a grower | Done | 90% | | |' '| REQ-UI-003 | The list of reports | Done | 90% | | |' '' \
    '## UI / Pages' '' '### Page: Home' '' '<a id="d-req-ui-001"></a>' '- **REQ-UI-001** — The totals of the orchard. *Mockup:* mockups/home.html' \
    '  - *Acceptance:* When the owner opens Home, then the totals show.' '' '<a id="d-req-ui-002"></a>' '- **REQ-UI-002** — The plots of a grower. *Mockup:* mockups/home-grower.html' \
    '  - *Acceptance:* When a grower opens Home, then the plots show.' '' '### Page: Reports' '' '<a id="d-req-ui-003"></a>' '- **REQ-UI-003** — The list of reports. *Mockup:* mockups/reports.html' \
    '  - *Acceptance:* When the owner opens Reports, then the reports show.' > "$d/docs/Fx-Checklist.md"
  printf '%s\n' '# Fx — UI Design' '' '### Screen: Home (`/start`)' '' 'Mockup: mockups/home.html' '' '### Screen: Home (Grower) (`/start`)' '' 'Mockup: mockups/home-grower.html' '' \
    '### Screen: Home (Buyer) (`/start`)' '' 'Mockup: mockups/home-buyer.html' '' '### Screen: Reports (`/reports`)' '' 'Mockup: mockups/reports.html' > "$d/docs/Fx-UIDesign.md"
  printf '%s\n' '# Fx — Usage Guide' '' '## Test users' '' '| # | User | Password source | Role | Exists |' '|---|---|---|---|---|' \
    '| 1 | owner@fx.app — the owner walkthrough | `TestUsers:1:Password` in the test settings | Owner (every screen) | yes |' \
    '| 2 | grower@fx.app — a second user | `TestUsers:3:Password` in the test settings | Grower | yes |' '' '## Execution guide' > "$d/docs/Fx-UsageGuide.md"
  printf '{"Verify":{"Login":{"Path":"/login","TestUser":"1"}},"TestUsers":{"1":{"Email":"owner@fx.app","Password":"pw-owner-71"},"3":{"Email":"grower@fx.app","Password":"pw-grower-42"}}}\n' > "$d/tests/verify/testsettings.json"
  for s in 'home|page-home|Home|owner-totals|Totals of the orchard' 'home-grower|page-home-grower|Grower home|grower-plots|Four plots' \
           'home-buyer|page-home-buyer|Buyer home|buyer-offers|Two offers' 'reports|page-reports|Reports|report-list|Twelve reports'; do
    _d09_page "$d/docs/mockups/${s%%|*}.html" 'body{font:14px system-ui;padding:8px}' "$(awk -F'|' '{printf "<h1 data-testid=\"%s\">%s</h1><p data-testid=\"%s\">%s</p>", $2, $3, $4, $5}' <<<"$s")"
  done
  ( cd "$d" && python3 "$UTILS/tf-verify-list.py" Fx ui --phase 1 --json-out list.json > list.out 2>&1 )
}
_d09_listed() { python3 -c "
import json, sys
for s in json.load(open(sys.argv[1]))['screens']:
    print('|'.join([s['name'], s['route'], s['mockup'], ','.join(s['rows']), s.get('role', ''), (s.get('sign_in') or {}).get('user', ''), (s.get('sign_in') or {}).get('test_user', ''), s.get('not_measured', '')]))" "$1" 2>&1; }
as_077_list() {
  local d="$SCRATCH/as077l" out
  rm -rf "$d"; _d09_roles "$d"; out="$(_d09_listed "$d/list.json")"
  grep -q '^Home|/start|docs/mockups/home.html|REQ-UI-001|||' <<<"$out" && grep -q '^Home (Grower)|/start|docs/mockups/home-grower.html|REQ-UI-002|Grower|' <<<"$out" \
    && grep -q '^Home (Buyer)|/start|docs/mockups/home-buyer.html||Buyer|' <<<"$out" \
    && ok as_077a "a screen drawn once per role is listed once per role, each with its own mockup and the rows that name it" \
    || bad as_077a "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  grep -q '^Home (Grower)|.*|Grower|grower@fx.app|3|$' <<<"$out" && grep -q '^Home (Buyer)|.*|Buyer|||the UsageGuide names no test user with the role Buyer' <<<"$out" \
    && grep -q "Home (Grower) (/start).*the Grower role's variant of Home: graded signed in as grower@fx.app" "$d/list.out" \
    && grep -q "Home (Buyer) (/start).*the Buyer role's variant of Home: NOT MEASURED" "$d/list.out" \
    && grep -q -- '--screen home=/start --screen reports=/reports --list' "$d/list.out" \
    && ok as_077b "each variant is given the test user of its role, one whose role has no test user is marked not measured, and the mockup check is handed neither" \
    || bad as_077b "$(tr '\n' '/' <<<"$out" | cut -c1-400) // $(grep -c 'variant of' "$d/list.out") line(s) say variant"
  grep -q '^Reports|/reports|docs/mockups/reports.html|REQ-UI-003||||$' <<<"$out" && ! grep -qE 'pw-(owner|grower)' "$d/list.json" "$d/list.out" \
    && ok as_077c "control: a screen with one drawing is listed as before, and no password is written" \
    || bad as_077c "$(grep '^Reports' <<<"$out") // $(grep 'Mockup parity' "$d/list.out" | cut -c1-200)"
}
N30_CASES+=(as_077_list)

as_077_screens() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_077_screens — needs playwright\n'; return; }
  local d="$SCRATCH/as077s" out par
  rm -rf "$d"; _d09_roles "$d"
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:8px}</style></head><body><div id="app"></div>
<script>var users={'owner@fx.app':['pw-owner-71','owner'],'grower@fx.app':['pw-grower-42','grower']};
var who=(document.cookie.match(/(?:^|; )u=([^;]+)/)||[])[1]||'',p=location.pathname.replace(/\/$/,'')||'/start',a=document.getElementById('app');
function go(){var u=users[document.getElementById('email').value];if(u&&u[0]===document.getElementById('pw').value){document.cookie='u='+u[1]+'; path=/';location.href='/start'}else{document.getElementById('msg').textContent='Wrong user or password'}return false}
if(p==='/login')a.innerHTML='<form onsubmit="return go()"><input type="email" id="email" data-testid="login-email"><input type="password" id="pw" data-testid="login-pass"><button type="submit" data-testid="login-submit">Sign in</button><p id="msg"></p></form>';
else if(!who)location.replace('/login');
else if(p==='/reports')a.innerHTML='<h1 data-testid="page-reports">Reports</h1><p data-testid="report-list">Twelve reports</p>';
else a.innerHTML=who==='grower'?'<h1 data-testid="page-home-grower">Grower home</h1><p data-testid="grower-plots">Four plots</p>':'<h1 data-testid="page-home">Home</h1><p data-testid="owner-totals">Totals of the orchard</p>';
</script></body></html>
HTML
  _d09_up "$d"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$D09_PORT" --list list.json --widths 1280 --themes light --no-menus \
      --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --list list.json --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_screens "$d/s.json")"; par="$(_d09_parity "$d/p.json")"
  grep -q '^Home|OK||$' <<<"$out" && grep -q '^Home (Grower)|OK|grower@fx.app|$' <<<"$out" \
    && ok as_077d "each role's variant is graded against its own mockup, signed in as the test user of that role" \
    || bad as_077d "$(tr '\n' '/' <<<"$out" | cut -c1-500) $(tail -2 "$d/s.log" | cut -c1-200)"
  grep -q "^Home (Buyer)|NOT-MEASURED||not measured: Home (Buyer) is the Buyer role's variant of Home, and the UsageGuide names no test user with the role Buyer" <<<"$out" \
    && ! grep -q 'page-home-buyer' <<<"$out" \
    && ok as_077e "a variant whose role has no test user is not measured, never graded as another role's user" \
    || bad as_077e "$(grep 'Buyer' <<<"$out" | cut -c1-400)"
  grep -q '^Reports|OK||$' <<<"$out" && ! grep -qE 'pw-(owner|grower)' "$d/s.json" "$d/s.log" \
    && ok as_077f "control: a screen with one drawing is graded as before, and no password is in the result" || bad as_077f "$(grep '^Reports' <<<"$out" | cut -c1-300)"
  grep -q "^home-grower|NOT-MEASURED|not measured: Home (Grower) is the Grower role's variant of Home, and the mockup check signs in as one user" <<<"$par" \
    && grep -q '^home-buyer|NOT-MEASURED|' <<<"$par" \
    && ok as_077i "the mockup check, which signs in as one user, does not compare a role's variant with that user's screen" \
    || bad as_077i "$(grep -E '^home-(grower|buyer)[|][A-Z-]*[|]' <<<"$par" | tr '\n' '/' | cut -c1-400)"
  grep -q '^reports|PASS|' <<<"$par" \
    && ok as_077j "control: the mockup check still compares a screen with one drawing, as the run's own user" \
    || bad as_077j "$(grep '^reports' <<<"$par" | tr '\n' '/' | cut -c1-300)"
}
N30_CASES+=(as_077_screens)

# The Mac window is signed in as one user: there a role's variant is not measured (it was reached through the control
# named for the screen and graded as whoever was signed in). Control: the variant with no role is reached as before.
as_077_mac() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: as_077_mac — needs node\n'; return; }
  local d="$SCRATCH/as077m" out
  rm -rf "$d"; mkdir -p "$d"
  printf '{"start":"reports","pages":{"home":[{"type":"Button","label":"Home","to":"home","y":60},{"type":"Button","label":"Reports","to":"reports","y":90}],"reports":[{"type":"Button","label":"Home","to":"home","y":60},{"type":"Button","label":"Reports","to":"reports","y":90}]}}\n' > "$d/model.json"
  printf '{"screens":[{"name":"Home","route":"/Start","rows":[],"variant_of":"Home","role":""},{"name":"Home (Grower)","route":"/Start","rows":[],"variant_of":"Home","role":"Grower","sign_in":{"user":"grower@fx.app","test_user":"3"}}]}\n' > "$d/list.json"
  out="$(_mac2 "$d")"
  grep -q "^Home (Grower)|NOT-MEASURED|not measured: Home (Grower) is the Grower role's variant of Home, and the Mac window is signed in as one user" <<<"$out" \
    && ok as_077g "on a Mac head a role's variant is not measured: the window is signed in as one user" || bad as_077g "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
  grep -q '^Home|OK|clicked the control for "Home"$' <<<"$out" \
    && ok as_077h "control: the variant with no role is reached and graded there as before" || bad as_077h "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(as_077_mac)

# --- project A TF-078: the menu check never matched a one-character item ------------------------------------------------
# A rows-per-page list holds 5, 10, 20 and 50 in the mockup and in the app; "the menu "10" has no "5" item": two labels
# under two characters were never the same item, even when equal. Now equal labels of any length match; the length
# guard is kept for the rule that lets one label be the start of the other. Control: a one-character item the app
# truly lacks is still a finding, and "5" is not matched by "50".
as_078() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_078 — needs playwright\n'; return; }
  local d="$SCRATCH/as078" out css='body{font:14px system-ui;padding:8px}[role=listbox]{display:none}[role=listbox].o{display:block}[data-testid$=-pick]{display:inline-block;vertical-align:top;margin-right:12px}[role=option]{padding:4px}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  local head='<h1 data-testid="title">Harvest log</h1><p data-testid="body">Twelve rows</p>'
  _d09_page "$d/docs/mockups/harvest.html" "$css" "$head<div data-testid=\"rows-pick\"><button>10</button><div data-tf-state=\"popup-open\" data-testid=\"rows-pop\" role=\"listbox\"><div role=\"option\">5</div><div role=\"option\">10</div><div role=\"option\">20</div><div role=\"option\">50</div></div></div><div data-testid=\"tier-pick\"><button>Tier</button><div data-tf-state=\"popup-open\" data-testid=\"tier-pop\" role=\"listbox\"><div role=\"option\">3</div><div role=\"option\">7</div><div role=\"option\">5</div></div></div>"
  _d09_page "$d/site/index.html" "$css" "$head<div data-testid=\"rows-pick\"><button onclick=\"tog('rows-pop')\">10</button><div role=\"listbox\" id=\"rows-pop\" data-testid=\"rows-pop\"><div role=\"option\">5</div><div role=\"option\">10</div><div role=\"option\">20</div><div role=\"option\">50</div></div></div><div data-testid=\"tier-pick\"><button onclick=\"tog('tier-pop')\">Tier</button><div role=\"listbox\" id=\"tier-pop\" data-testid=\"tier-pop\"><div role=\"option\">3</div><div role=\"option\">50</div></div></div><script>function tog(id){var m=document.getElementById(id),o=m.classList.contains('o');document.querySelectorAll('[role=listbox].o').forEach(function(x){x.classList.remove('o')});if(!o)m.classList.add('o')}document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('[role=listbox].o').forEach(function(m){m.classList.remove('o')})})</script>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen harvest=/harvest \
      --widths 1280 --themes light --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  _d09_down; out="$(_d09_screens "$d/s.json")"
  grep -q '^harvest|' <<<"$out" && ! grep -qE 'the menu "10" has no|has no "3" item' <<<"$out" \
    && ok as_078a "a one-character menu item the app draws matches the same item of the mockup" \
    || bad as_078a "$(cut -c1-500 <<<"$out") $(tail -2 "$d/s.log" | cut -c1-200)"
  grep -q 'the menu "Tier" has no "7" item, which the mockup draws' <<<"$out" && grep -q 'the menu "Tier" has no "5" item, which the mockup draws' <<<"$out" \
    && ok as_078b "control: a one-character item the app lacks is still a finding, and \"50\" does not stand for \"5\"" \
    || bad as_078b "$(cut -c1-500 <<<"$out")"
}
N30_CASES+=(as_078)

# --- project A TF-079: mockup parity counted the icons of a group the mockup marks as a later phase ---------------------
# A toolbar group marked data-tf-phase="2" gained a button the phase 1 app does not have yet. The app already draws the
# group with its other buttons, so the group was taken as drawn, whole, and the toolbar read one icon short on every
# screen. Now a control inside such a group that the app does not draw stays another state, with its icon. Controls:
# a group with no phase mark that is one button short is still a finding, and so is the same group once its phase is graded.
as_079() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_079 — needs playwright\n'; return; }
  local d="$SCRATCH/as079" out out2 s mark
  local css='body{font:14px system-ui;padding:8px}.toolbar{display:flex;gap:8px}.tbg{display:flex;gap:4px}.tb{display:inline-flex;padding:4px}'
  local i='<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor"><path d="M3 12h18"/></svg>'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  for s in planting pruning; do
    mark=''; [[ $s == planting ]] && mark=' data-tf-phase="2"'
    _d09_page "$d/docs/mockups/$s.html" "$css" "<div class=\"toolbar\" data-testid=\"toolbar\"><div class=\"tbg\"><a class=\"tb\" href=\"#\" data-testid=\"tb-home\">$i</a></div><div class=\"tbg\" data-testid=\"tbg-store\"$mark><a class=\"tb\" href=\"#\" data-testid=\"tb-bins\">$i</a><a class=\"tb\" href=\"#\" data-testid=\"tb-scales\">$i</a><a class=\"tb\" href=\"#\" data-testid=\"tb-labels\">$i</a></div></div><h1 data-testid=\"title\">Orchard</h1><p data-testid=\"body\">Body</p>"
  done
  _d09_page "$d/site/index.html" "$css" "<div class=\"toolbar\" data-testid=\"toolbar\"><span class=\"tbg\"><a class=\"tb\" href=\"#\" data-testid=\"tb-home\">$i</a></span><div class=\"tbg\" data-testid=\"tbg-store\"><a class=\"tb\" href=\"#\" data-testid=\"tb-bins\">$i</a><a class=\"tb\" href=\"#\" data-testid=\"tb-scales\">$i</a></div></div><h1 data-testid=\"title\">Orchard</h1><p data-testid=\"body\">Body</p>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen planting=/planting --screen pruning=/pruning \
      --phase 1 --widths 1280 --themes light --no-menus --json-out "$d/p1.json" > "$d/p1.log" 2>&1
    tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen planting=/planting \
      --phase 2 --widths 1280 --themes light --no-menus --json-out "$d/p2.json" > "$d/p2.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p1.json")"; out2="$(_d09_parity "$d/p2.json")"
  grep -q '^planting|' <<<"$out" && ! grep -q '^planting|missing|' <<<"$out" \
    && ok as_079a "a later phase's button the app does not draw yet is not counted as an icon the toolbar lacks" \
    || bad as_079a "$(grep '^planting' <<<"$out" | tr '\n' '/' | cut -c1-400) $(tail -2 "$d/p1.log" | cut -c1-200)"
  grep -q '^pruning|missing|toolbar.*the mockup carries an icon here and the app renders no such element' <<<"$out" \
    && grep -q '^planting|missing|toolbar.*the mockup carries an icon here and the app renders no such element' <<<"$out2" \
    && ok as_079b "control: a group with no phase mark one button short is still a finding, and so is the marked group once its phase is graded" \
    || bad as_079b "$(grep '^pruning' <<<"$out" | tr '\n' '/' | cut -c1-300) // $(tr '\n' '/' <<<"$out2" | cut -c1-300)"
}
N30_CASES+=(as_079)

# --- project A TF-080 (1): mockup parity reported a border the eye cannot see -------------------------------------------
# A mockup's primary button is `border:1px solid` in the colour of its own fill; the app's has no border: "border style
# differs — mockup solid, app none", 84 times. A border in the element's own fill, like a transparent one, is no border
# to the eye. Controls: a grey border the app lacks is still a finding, a dashed area drawn solid is still a finding,
# and a tab whose border is transparent reads as it did (no finding).
as_080_border() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_080_border — needs playwright\n'; return; }
  local d="$SCRATCH/as080b" out
  local css='body{font:14px system-ui;padding:8px;background:#fff;color:#111}.btn{height:34px;padding:0 14px;border-radius:6px;background:#fff;color:#111;font:inherit}.btn.primary{background:#2456c9;color:#fff}.tabs button{background:none;padding:8px 14px;font:inherit}.drop{padding:16px;width:300px;margin-top:8px}'
  local body='<h1 data-testid="title">Packing</h1><p><button class="btn primary" data-testid="btn-save">Save</button> <button class="btn" data-testid="btn-cancel">Cancel</button></p><div class="tabs"><button data-testid="tab-day">Day</button></div><div class="drop" data-testid="drop-area">Drop the list here</div>'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/packing.html" "$css.btn{border:1px solid #999}.btn.primary{border-color:#2456c9}.tabs button{border:1px solid transparent}.drop{border:1px dashed #888}" "$body"
  _d09_page "$d/site/index.html" "$css.btn{border:0 solid #e5e7eb}.tabs button{border:0 solid #e5e7eb}.drop{border:1px solid #888}" "$body"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen packing=/packing \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p.json")"
  grep -q '^packing|' <<<"$out" && ! grep -q '^packing|stroke|btn-save|' <<<"$out" \
    && ok as_080a "a border drawn in the element's own fill is no border: a primary button with none in the app is no finding" \
    || bad as_080a "$(grep 'btn-save' <<<"$out" | cut -c1-300) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '^packing|stroke|btn-cancel|border style differs — mockup solid, app none' <<<"$out" \
    && grep -q '^packing|stroke|drop-area|border style differs — mockup dashed, app solid' <<<"$out" && ! grep -q '^packing|stroke|tab-day|' <<<"$out" \
    && ok as_080b "control: a visible border the app lacks and a dashed area drawn solid are still findings; a transparent border is none, as before" \
    || bad as_080b "$(grep '|stroke|' <<<"$out" | tr '\n' '/' | cut -c1-400)"
}
N30_CASES+=(as_080_border)

# --- project A TF-080 (2): mockup parity still called a screen with a route value unreachable ---------------------------
# Charts > Orchard values opens /tv, where the screen takes its chart; the list names the screen /tv/{id} and the
# mockup check is handed /tv/4: "no menu click reaches /tv/4", which the screen check stopped saying on 7 Dec. Now the
# mockup check takes the route the list names for a screen and treats /tv as reaching it. Control: /charts/{cid} is
# not reached at /charts, which is another listed screen (and not one this run drives).
as_080_reach() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_080_reach — needs playwright\n'; return; }
  local d="$SCRATCH/as080r" out s
  local css='body{font:14px system-ui;padding:8px}[role=menu]{display:none}[role=menu].o{display:block}[data-testid^=menu-]{display:inline-block;vertical-align:top;margin-right:12px}[role=menu] a{display:block;padding:4px}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  for s in home tv charts chart-view; do
    _d09_page "$d/docs/mockups/$s.html" "$css" "<div data-testid=\"menu-charts\"><button>Charts</button><div data-tf-state=\"popup-open\" data-testid=\"charts-pop\" role=\"menu\"><a role=\"menuitem\" href=\"tv.html\">Orchard values</a><a role=\"menuitem\" href=\"chart-view.html\">Open chart</a></div></div><h1 data-testid=\"title\">$s</h1><p data-testid=\"body\">Body</p>"
  done
  _d09_page "$d/site/index.html" "$css" "<div data-testid=\"menu-charts\"><button onclick=\"tog('charts-pop')\">Charts</button><div role=\"menu\" id=\"charts-pop\" data-testid=\"charts-pop\"><a role=\"menuitem\" href=\"/tv\">Orchard values</a><a role=\"menuitem\" href=\"/charts\">Open chart</a></div></div><h1 data-testid=\"title\"></h1><p data-testid=\"body\">Body</p><script>document.querySelector('h1').textContent=location.pathname.replace(/^\\/|\\/\$/g,'')||'home';function tog(id){var m=document.getElementById(id),o=m.classList.contains('o');document.querySelectorAll('[role=menu].o').forEach(function(x){x.classList.remove('o')});if(!o)m.classList.add('o')}document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('[role=menu].o').forEach(function(m){m.classList.remove('o')})})</script>"
  printf '{"phase":1,"screens":[{"name":"Home","route":"/home","mockup":"docs/mockups/home.html","rows":[]},{"name":"Orchard values","route":"/tv/{id}","mockup":"docs/mockups/tv.html","rows":[]},{"name":"Charts","route":"/charts","mockup":"docs/mockups/charts.html","rows":[]},{"name":"Chart view","route":"/charts/{cid}","mockup":"docs/mockups/chart-view.html","rows":[]}]}\n' > "$d/list.json"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 300 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --list list.json --screen home=/home --screen tv=/tv/4 \
      --screen chart-view=/charts/7 --widths 1280 --themes light --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p.json")"
  grep -q '^tv|[A-Z-]*|Charts › Orchard values$' <<<"$out" && ! grep -q '^tv|unreachable|' <<<"$out" \
    && ok as_080c "the mockup check treats a screen whose route takes a value as reached when its menu item opens the route without it" \
    || bad as_080c "$(grep '^tv' <<<"$out" | tr '\n' '/' | cut -c1-400) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '^chart-view|unreachable|document|no menu click reaches /charts/7: Charts › Open chart (navigated, at /charts)' <<<"$out" \
    && ok as_080d "control: a route with a value is not reached at a shorter route that is another listed screen" \
    || bad as_080d "$(grep '^chart-view' <<<"$out" | tr '\n' '/' | cut -c1-400)"
}
N30_CASES+=(as_080_reach)
