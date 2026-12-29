# tests/faults/d11-cases.sh — sourced by tests/faults/run.sh; the cases of 9 Dec 2026 (owner: project A's run was stopped
# by seven entries of ours; nothing may wait on the framework). Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES.
# Each case fails on the framework of 8 Dec and passes now; each carries a control that must read as before.

# --- the verdict: a row held only by a framework check with an open entry is Verified, disputed (owner, 9 Dec) --------
# 38 rows of project A passed their own tests and failed only on a mockup comparison or a screen check that the
# project had filed against the framework; they waited on the framework. Now such a row is "Verified, framework check
# disputed (TF-n)", counted done, and listed for a re-grade when the entry closes.
# Controls: a row whose own test failed is never disputed; an entry that names another row, or another check, disputes
# nothing; a closed entry disputes nothing; a disputed pass is not an earlier PASS that keeps Verified later.
# TF-084 (same fixture): a tab of another screen with no comparison of its own is "mockup not compared", never a failure.
_d11_fx() {   # <dir> <state of TF-087: open|closed>
  local d="$1" v="$1/tests/.artifacts/verify"
  rm -rf "$d"; mkdir -p "$d/docs" "$v"
  printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-UI-013 | List shows groups | Implemented | 75% | | |' '| REQ-UI-014 | List sorts | Implemented | 75% | | |' \
    '| REQ-UI-015 | List pages | Implemented | 75% | | |' '| REQ-UI-016 | Form saves | Implemented | 75% | | |' \
    '| REQ-UI-029 | Rules tab lists | Implemented | 75% | | |' '| REQ-UI-030 | Rules tab filters | Implemented | 75% | | |' \
    '| REQ-UI-031 | Rules tab on a Mac | Implemented | 75% | | |' > "$d/docs/Fx-Checklist.md"
  { printf '# TechieFlow feedback — Fx\n\n## Entries\n\n'
    printf '### TF-087 — Mockup parity reports "app none" for a border the app computes as solid 1px\n\n'
    [ "$2" = closed ] && printf '> ✅ **Closed 2026-12-09** — re-checked here: no stroke finding.\n\n'
    printf -- '- **Blocks:** yes — the Group pill rows (REQ-UI-013 to REQ-UI-015).\n- **Status:** %s\n\n' "$2"
    printf '### TF-088 — The Mac screen check cannot reach a screen that is a tab of another screen\n\n'
    printf -- '- **Blocks:** yes — REQ-UI-031.\n- **Status:** open\n'; } > "$d/docs/Fx-TechieFlow-Feedback.md"
  python3 - "$v" <<'PY'
import json, sys
v = sys.argv[1]
S = {"REQ-UI-013": "Chart list", "REQ-UI-014": "Chart list", "REQ-UI-015": "Chart list", "REQ-UI-016": "Natal",
     "REQ-UI-029": "Rules on a chart", "REQ-UI-030": "Rules on a chart", "REQ-UI-031": "Sky"}
R = {"Chart list": "/charts", "Natal": "/natal", "Rules on a chart": "/charts/{id}", "Sky": "/sky"}
rows = [{"id": i, "class": "UI", "title": i, "status_raw": "Implemented", "pct": 75, "remarks": "", "screen": s, "route": R[s],
         "mockup": "docs/mockups/chart-view.html" if s == "Rules on a chart" else f"docs/mockups/{s.lower().replace(' ', '-')}.html",
         "perf_budget": ""} for i, s in S.items()]
scr = [{"name": "Chart list", "route": "/charts", "mockup": "docs/mockups/chart-list.html"}, {"name": "Natal", "route": "/natal", "mockup": "docs/mockups/natal.html"},
       {"name": "Rules on a chart", "route": "/charts/{id}", "tab": "Rules on this chart", "tab_of": "Chart view", "mockup": "", "seed_mockup": "docs/mockups/rules.html"},
       {"name": "Chart view", "route": "/charts/{id}", "mockup": "docs/mockups/chart-view.html"}, {"name": "Sky", "route": "/sky", "mockup": "docs/mockups/sky.html"}]
json.dump({"app": "Fx", "scope": "all", "checklist": "docs/Fx-Checklist.md", "rows": rows, "screens": scr}, open(f"{v}/list.json", "w"))
ok = {"result": "PASS", "tests": ["t"], "skipped": [], "passed": 1, "failed": 0}
reqs = {i: dict(ok, tests=[f"{i} works"]) for i in S}
reqs["REQ-UI-015"] = {"result": "FAIL", "tests": ["REQ-UI-015 pages"], "skipped": [], "passed": 0, "failed": 1, "reason": "expected page 2"}
json.dump({"reqs": reqs}, open(f"{v}/tests.json", "w"))
json.dump({"head": "web", "mode": "base", "url": "http://localhost:1", "rung": "dotnet", "reason": "", "reason_kind": ""}, open(f"{v}/boot.json", "w"))
good = lambda n: {"name": n, "render": "OK", "visual": "OK", "widths": [{"width": 1280, "render": "OK", "screenshot": "", "findings": []}]}
sky = {"name": "Sky", "render": "UNREACHABLE", "visual": "n/a", "widths": [{"width": 1280, "render": "UNREACHABLE", "findings": [{"check": "render", "class": "other", "detail": "no menu click reaches /sky"}]}]}
json.dump({"screens": [good("Chart list"), good("Natal"), good("Rules on a chart"), sky], "login": {"attempted": True, "ok": True}}, open(f"{v}/screens.json", "w"))
fail = lambda n, rt: {"screen": n, "route": rt, "verdict": "FAIL", "findings": [{"class": "stroke", "key": "chart-row > td[6] > span[0]", "width": 1280, "detail": "border style differs — mockup solid, app none"}]}
json.dump({"screens": [fail("chart-list", "/charts"), fail("natal", "/natal"), {"screen": "chart-view", "route": "/charts/4", "verdict": "FAIL",
           "findings": [{"class": "icon", "key": "x", "width": 1280, "detail": "the chart view's own drift"}]}]}, open(f"{v}/parity.json", "w"))
PY
}
dispute_11() {
  local d="$SCRATCH/dispute11" out led
  _d11_fx "$d" open
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-UI-013 | PASS, disputed (TF-087) | - | Verified | ' <<<"$out" && grep -q '^| REQ-UI-014 | PASS, disputed (TF-087) | - | Verified | ' <<<"$out" \
    && grep -q '^| REQ-UI-013 | List shows groups | Verified | 100% | [0-9-]* verify: Verified, framework check disputed (TF-087) — stroke on chart-row' "$d/docs/Fx-Checklist.md" \
    && grep -q '^disputed: TF-087 holds 2 row(s) .*re-grade them when it closes: REQ-UI-013, REQ-UI-014$' <<<"$out" \
    && led="$(python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); print(d["rows"]["REQ-UI-013"], d["disputed"])' "$d/docs/.last-verify.json")" \
    && [ "$led" = "PASS {'REQ-UI-013': 'TF-087', 'REQ-UI-014': 'TF-087', 'REQ-UI-031': 'TF-088'}" ] \
    && ok dispute_11a "a row whose own test passes and only the mockup check an open entry names fails: Verified, framework check disputed (TF-087), done, listed for a re-grade" \
    || bad dispute_11a "$(grep '^| REQ-UI-01[34] ' <<<"$out" | cut -c1-140 | tr '\n' ' ') // ${led:-no ledger} // $(grep '^disputed' <<<"$out")"
  grep -q '^| REQ-UI-015 | FAIL | acceptance | FAIL | ' <<<"$out" && grep -q '^| REQ-UI-016 | MOCKUP-FAIL | mockup-parity | Needs re-verify | ' <<<"$out" \
    && ok dispute_11b "control: a row whose own test failed is FAIL, and a row the entry does not name keeps MOCKUP-FAIL" \
    || bad dispute_11b "$(grep '^| REQ-UI-01[56] ' <<<"$out" | cut -c1-140 | tr '\n' ' ')"
  grep -q '^| REQ-UI-031 | PASS, disputed (TF-088) | - | Verified | ' <<<"$out" \
    && ok dispute_11c "an open entry about the screen check that names the row disputes its unreachable screen: TF-088" \
    || bad dispute_11c "$(grep '^| REQ-UI-031 ' <<<"$out" | cut -c1-160)"
  grep -q '^| REQ-UI-029 | PASS | - | Verified | ' <<<"$out" && grep -q '^| REQ-UI-029 | .*mockup not compared: Rules on a chart is the tab .Rules on this chart. of Chart view' "$d/docs/Fx-Checklist.md" \
    && ok as_084a "TF-084: a tab of another screen with no comparison of its own passes with \"mockup not compared\" said, never MOCKUP-FAIL, and is not graded on the parent's first tab" \
    || bad as_084a "$(grep '^| REQ-UI-029 ' <<<"$out" | cut -c1-200)"
  _d11_fx "$d" closed
  printf '{"date": "2026-12-08", "app": "Fx", "rows": {"REQ-UI-013": "PASS"}, "row_dates": {"REQ-UI-013": "2026-12-08"}, "disputed": {"REQ-UI-013": "TF-087"}}\n' > "$d/docs/.last-verify.json"
  tf_sed_inplace 's/| REQ-UI-013 | List shows groups | Implemented | 75% |/| REQ-UI-013 | List shows groups | Verified | 100% |/' "$d/docs/Fx-Checklist.md"
  python3 - "$d/tests/.artifacts/verify/list.json" <<'PY'
import json, sys
p = sys.argv[1]; d = json.load(open(p)); d["rows"][0]["status_raw"] = "Verified"; json.dump(d, open(p, "w"))
PY
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx --apply 2>&1)"
  grep -q '^| REQ-UI-013 | MOCKUP-FAIL | mockup-parity | Needs re-verify | ' <<<"$out" && grep -q '^| REQ-UI-014 | MOCKUP-FAIL | mockup-parity | Needs re-verify | ' <<<"$out" \
    && ! grep -q '^disputed: TF-087' <<<"$out" \
    && ok dispute_11d "control: once the entry is closed the rows are graded as before, and the disputed pass is no earlier PASS that keeps Verified" \
    || bad dispute_11d "$(grep '^| REQ-UI-01[34] ' <<<"$out" | cut -c1-160 | tr '\n' ' ')"
}
N30_CASES+=(dispute_11)

# --- project A TF-089: the Mac zoom level was read from the window picture (226% for a 130% zoom: the page reflows) ---
# Now the level is the median growth of the text runs (by width while a run stays on one line: heights are whole points). Control: fewer than five runs leave the picture's level.
zoom_089() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: zoom_089 — needs node\n'; return; }
  local out
  out="$(cd "$UTILS" && node --input-type=module -e "
import { textLevel } from './tf-verify-zoom.mjs';
const run = (k, h, w) => ({ text: 'label ' + k, h, w });
const before = [0, 1, 2, 3, 4, 5].map((k) => run(k, 16, 80 + k));
const after = [0, 1, 2, 3, 4, 5].map((k) => run(k, k === 5 ? 40 : 20.8, 300));   // widths reflow; one run is an outlier
const one = [0, 1, 2, 3, 4].map((k) => run(k, 16, 100)), oneAfter = one.map((r) => run(r.text.slice(6), 20, 130));   // 16 -> 20 pt, 100 -> 130 wide
console.log(textLevel(before, after).toFixed(2), textLevel(before.slice(0, 4), after.slice(0, 4)), textLevel(one, oneAfter).toFixed(2));
" 2>&1)"
  [ "$out" = "1.30 null 1.30" ] \
    && ok zoom_089a "Mac zoom: the level is the text runs' median growth (130%), whatever the boxes and one outlier do; fewer than five runs leave the picture's" \
    || bad zoom_089a "$out"
}
N30_CASES+=(zoom_089)

# --- project A TF-088: the Mac screen check could not reach a screen that is a tab of another, even given the clicks ---
# The checker took no tab from the list (the screen was skipped: "its route takes a value"), and its control finder left
# out the element type a Mac gives a web view's tab (80). Now the parent is opened by the clicks the code, --nav or
# Verify:Nav:<parent> gives, the tab is clicked once drawn, and an unreached screen keeps a shot of where it stopped.
# Control: a parent that draws no such tab is UNREACHABLE, said so.
mac_088() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_088 — needs node\n'; return; }
  local d="$SCRATCH/mac088" out
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
tab = {"type": "Tab", "label": "Rules on this chart", "to": "charts/4/rules", "y": 120}
json.dump({"start": "home", "pages": {"home": [{"label": "Chart list", "to": "charts", "y": 100}],
           "charts": [{"label": "View", "to": "charts/4", "y": 140}], "charts/4": [tab], "charts/4/rules": [dict(tab, to="charts/4/rules")]}},
          open(f"{d}/model.json", "w"))
json.dump({"screens": [{"name": "Rules on a chart", "route": "/charts/{id}", "tab": "Rules on this chart", "tab_of": "Chart view", "mockup": "", "rows": []}],
           "links": []}, open(f"{d}/list.json", "w"))
PY
  out="$(_mac2 "$d" --nav 'Rules on a chart=Chart list>View')"
  grep -q '^Rules on a chart|OK|clicked "Chart list" > "View" > tab "Rules on this chart"$' <<<"$out" \
    && ok mac_088a "Mac: a tab screen is reached on its parent by the clicks given, then its tab (a Tab element) is clicked" \
    || bad mac_088a "$(tr '\n' '/' <<<"$out" | cut -c1-300) // $(tail -2 "$d/run.log" | tr '\n' ' ' | cut -c1-200)"
  printf '{"Verify": {"Nav": {"Chart view": "Chart list > View"}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(_mac2 "$d")"
  grep -q '^Rules on a chart|OK|clicked "Chart list" > "View" > tab "Rules on this chart"$' <<<"$out" \
    && ok mac_088b "Mac: the parent's clicks come from Verify:Nav:<parent> in the test settings" \
    || bad mac_088b "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
  python3 -c "import json,sys; p=sys.argv[1]; m=json.load(open(p)); m['pages']['charts/4']=[]; json.dump(m, open(p,'w'))" "$d/model.json"
  out="$(_mac2 "$d")"
  grep -q '^Rules on a chart|UNREACHABLE|Rules on a chart was not reached: Chart view was opened (clicked "Chart list" > "View"), and no "Rules on this chart" tab was drawn in time$' <<<"$out" \
    && [ -s "$d/shots/rules-on-a-chart-unreached-mac.png" ] \
    && ok mac_088c "control: a parent that draws no such tab is UNREACHABLE, said so, with a shot of where it stopped" \
    || bad mac_088c "$(tr '\n' '/' <<<"$out" | cut -c1-300) // shot: $(ls "$d/shots" 2>/dev/null | tr '\n' ' ')"
}
N30_CASES+=(mac_088)

# --- project A TF-090: the Mac mockup comparison called glyphs drawn in a picture, and a button on view, missing ---------
# Text inside the mockup's svg is no text a window lists; a web view gives a button its tooltip as title and its words as
# label, and only the title was read; a button opening a menu is a PopUpButton there. Now svg text is left out, a button
# matches by any name on either side, and a pop-up button counts as a button.
# Control: a button the window really lacks is still reported.
_w090() {   # <extra window xml>
  printf '<?xml version="1.0"?><XCUIElementTypeApplication><XCUIElementTypeWindow x="0" y="0" width="1024" height="768" title="Orchardly"><XCUIElementTypeWebView x="0" y="28" width="1024" height="700">'
  printf '<XCUIElementTypeStaticText value="Welcome to Orchardly" x="400" y="120" width="260" height="30"/><XCUIElementTypeStaticText value="Your harvest, kept" x="400" y="160" width="200" height="18"/>'
  printf '<XCUIElementTypeButton title="Light, dark or the system setting" label="System" x="400" y="200" width="200" height="40"/><XCUIElementTypePopUpButton label="Theme" x="400" y="250" width="200" height="40"/>%s</XCUIElementTypeWebView></XCUIElementTypeWindow></XCUIElementTypeApplication>' "$1"
}
mac_090() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: mac_090 — needs playwright\n'; return; }
  local d="$SCRATCH/d11_090" out rc
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/u"
  cp "$UTILS"/tf-*.mjs "$UTILS"/tf-mockup-parity.sh "$UTILS"/tf-lock.sh "$d/u/"; ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"
  cat > "$d/docs/mockups/sign-in.html" <<'HTML'
<!DOCTYPE html><html><head><style>button{display:block;height:40px;width:200px}</style></head><body><main><h1>Welcome to Orchardly</h1>
<svg width="200" height="200" viewBox="0 0 200 200"><text x="20" y="40">Aries</text><text x="20" y="80">Taurus</text></svg>
<p>Your harvest, kept</p><button type="button" title="Light, dark or the system setting">System</button><button type="button" aria-haspopup="menu">Theme</button><button type="submit">Sign in</button></main></body></html>
HTML
  _w090 '<XCUIElementTypeButton title="Sign in" x="400" y="300" width="200" height="40"/>' > "$d/src.xml"; _d04_appium "$d" "$d/src.xml"
  out="$(cd "$d" && bash u/tf-mockup-parity.sh --appium "http://127.0.0.1:$(cat "$d/appium.port")" --screen sign-in=/ --json-out "$d/p.json" 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && grep -q '^PASS *sign-in' <<<"$out" \
    && ok mac_090a "Mac comparison: text drawn in the mockup's picture is not looked for, a button matches by its words when its title is a tooltip, and a menu button by a pop-up button" \
    || bad mac_090a "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
  printf '<!DOCTYPE html><html><body><main><h1>Orchard rows</h1><p>Pick a row to prune</p><p>Last pruned in March</p></main></body></html>\n' > "$d/docs/mockups/home.html"
  out="$(cd "$d" && bash u/tf-mockup-parity.sh --appium "http://127.0.0.1:$(cat "$d/appium.port")" --screen home=/ --screen sign-in=/login --json-out "$d/p.json" 2>&1)"; rc=$?
  [[ $rc -eq 6 ]] && grep -q '^PASS *sign-in' <<<"$out" && grep -q '^NOT-MEASURED home: a Mac head shows one screen at a time' <<<"$out" \
    && ok mac_090c "Mac comparison: of several screens the one on view is graded (a profile that remembers its sign-in opens past it), the others are not measured" \
    || bad mac_090c "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
  _w090 '' > "$d/src.xml"
  out="$(cd "$d" && bash u/tf-mockup-parity.sh --appium "http://127.0.0.1:$(cat "$d/appium.port")" --screen sign-in=/ --json-out "$d/p.json" 2>&1)"; rc=$?
  kill "$(cat "$d/appium.pid")" 2>/dev/null
  [[ $rc -eq 5 ]] && grep -q 'the button "sign in" is in the mockup and not on the window' <<<"$out" \
    && ok mac_090b "control: a button the window lacks is still reported" \
    || bad mac_090b "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(mac_090)

# --- project A TF-085 and TF-087: mockup parity paired the wrong boxes ------------------------------------------------
# TF-085: the mockup draws its place field as a button holding the words and a magnifier, the app as an input with the
# magnifier beside it; the mockup's trigger icon was dropped before the boxes were compared, so the app's was "extra".
# TF-087: a pill the app gives its own test id was indexed under that id only, so the mockup's pill at the same place
# was paired with nothing and read "border none". Now an icon is counted the same inside a button or beside an input,
# and an anchored child is paired at its place when the two boxes sit together. Control: a pill whose border the app
# really dropped is still a finding. (Not covered: a magnifier missing beside a combobox was never a finding, as a
# picker's trigger icons are left out on both sides. The TF-087 half passes on the old code too; it was proven on the
# project's own copy, where the old check paired the pill with its cell.)
as_085() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_085 — needs playwright\n'; return; }
  local d="$SCRATCH/as085" out
  local css='body{font:14px system-ui;padding:8px}.field{display:block;width:360px;margin:6px 0}.selectwrap,.relative{position:relative}.box{display:flex;width:100%;height:36px;align-items:center;border:1px solid #999;border-radius:6px;background:#fff;font:inherit;padding:0 10px}.list{display:none}input{width:100%;height:36px;border:1px solid #999;border-radius:6px;padding:0 10px 0 34px;font:inherit;box-sizing:border-box}.ico{position:absolute;left:10px;top:10px}.badge{display:inline-block;border:1px solid #888;border-radius:9px;padding:0 6px}td{padding:4px}'
  local i='<svg class="i" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden="true"><circle cx="11" cy="11" r="7"/></svg>'
  local ai='<svg class="ico" width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" aria-hidden="true" data-testid="place-search-icon"><circle cx="11" cy="11" r="7"/></svg>'
  local head='<h1 data-testid="title">New planting</h1>' cells='<td data-name>Row 1</td><td>5 Oct</td><td>7 PM</td><td>-</td><td>Indore</td><td><a class="badge" href="#" data-testid="teacher-differs-1">Differs (1)</a></td>' acells='<td role="cell"><span>Row 1</span></td><td role="cell">5 Oct</td><td role="cell">7 PM</td><td role="cell">-</td><td role="cell">Indore</td><td role="cell"><span class="badge" data-testid="teacher-not-checked">Not checked</span></td>'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/planting.html" "$css" "$head<form data-testid=\"plant-form\"><div><div class=\"field\"><label>Name</label><input placeholder=\"Name\"></div><div class=\"field\"><label>Orchard</label><div class=\"selectwrap\" data-testid=\"field-place\"><button type=\"button\" class=\"box\"><span style=\"display:flex;gap:8px;align-items:center\">$i<span data-value>Indore</span></span></button><div class=\"list\" role=\"listbox\" data-tf-state=\"popup-open\"><button type=\"button\" data-tf-sample>Indore</button></div></div></div></div></form><table><tbody><tr data-tf-sample data-testid=\"plant-row\">$cells<td data-tf-phase=\"3\"><span class=\"badge\">Working</span></td></tr><tr data-tf-sample>$cells<td data-tf-phase=\"3\"><span class=\"badge\">Done</span></td></tr></tbody></table>"
  _d095() { _d09_page "$d/site/index.html" "$css" "$head<form data-testid=\"plant-form\"><div><div class=\"field\"><label>Name</label><input placeholder=\"Name\"></div><div class=\"field\"><label>Orchard</label><div class=\"relative\">$1<input role=\"combobox\" aria-autocomplete=\"list\" placeholder=\"Pick an orchard\" data-testid=\"field-place\"></div></div></div></form><table><tbody>$(for k in 1 2 3 4 5 6; do printf '<tr role=\"row\" data-testid=\"plant-row\">%s<td role=\"cell\"><span class=\"badge\" style=\"%s\" data-testid=\"row-group-%s\">Working</span></td></tr>' "$acells" "$2" "$k"; done)</tbody></table>"; }
  _d095 "$ai" ''
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen planting=/planting --phase 1 \
      --widths 1280 --themes light --no-menus --json-out "$d/p1.json" > "$d/p1.log" 2>&1 )
  _d095 '' 'border:0'
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen planting=/planting --phase 1 \
      --widths 1280 --themes light --no-menus --json-out "$d/p2.json" > "$d/p2.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p1.json")"
  grep -q '^planting|PASS|' <<<"$out" \
    && ok as_085a "a magnifier inside the mockup's button and beside the app's input is one icon on each side, and an anchored pill is paired at its place" \
    || bad as_085a "$(tr '\n' '/' <<<"$out" | cut -c1-500) $(tail -2 "$d/p1.log" | cut -c1-200)"
  out="$(_d09_parity "$d/p2.json")"
  grep -q 'plant-row > td\[6\] > span\[0\]|border style differs — mockup solid, app none' <<<"$out" \
    && ok as_085b "control: a pill border the app really dropped is still a finding" \
    || bad as_085b "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
}
N30_CASES+=(as_085)

# --- owner, 9 Dec 2026: the release check of 8 Dec missed 38 held rows -------------------------------------------------
# It graded no mockup for Home (its filter left out a screen that is a variant of itself), no tab screen against a
# mockup and no Mac head, and it counted a row the new checker failed on both frameworks as the app's. Now a listed
# screen a check did not grade, on any head, stops the release; a row graded "Verified, framework check disputed" is
# listed apart and is never a pass; a row of the Mac head is sorted apart from the same row on the web head.
realapp_11() {
  local d="$SCRATCH/realapp11" py="$ROOT/scripts/tf-real-app.py" out rc
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]
row = lambda i, v, gate=None, **k: dict({"id": i, "verdict": v, "gate": gate, "prior_verdict": "Implemented", "remark": f"2026-12-09 verify: x — {i}"}, **k)
json.dump({"phase": 1, "rows": [row("REQ-UI-001", "PASS"), row("REQ-UI-002", "PASS"), row("REQ-UI-003", "MOCKUP-FAIL", "mockup-parity")]}, open(f"{d}/old-p1-verdicts.json", "w"))
json.dump({"phase": 1, "rows": [row("REQ-UI-001", "PASS"), row("REQ-UI-002", "PASS", disputed="TF-087"), row("REQ-UI-003", "PASS", disputed="TF-087")]}, open(f"{d}/new-p1-verdicts.json", "w"))
json.dump({"phase": 1, "rows": [row("REQ-UI-001", "NOT-DRIVEN", "render")]}, open(f"{d}/old-mac-p1-verdicts.json", "w"))
json.dump({"phase": 1, "rows": [row("REQ-UI-001", "PASS")]}, open(f"{d}/new-mac-p1-verdicts.json", "w"))
json.dump({"login": {"driven": True}, "screens": [{"name": "Home", "render": "OK"}]}, open(f"{d}/new-mac-p1-screens.json", "w"))
json.dump({"screens": [{"name": "Home", "route": "/Index", "mockup": "docs/mockups/home.html", "variant_of": "Home", "role": ""},
                       {"name": "Home", "route": "/Index", "mockup": "docs/mockups/home-admin.html", "variant_of": "Home", "role": "admin"},
                       {"name": "Rules", "route": "/rules", "mockup": "", "tab_of": "Chart"}]}, open(f"{d}/list.json", "w"))
json.dump({"screens": [{"name": "Home", "render": "OK"}, {"name": "Rules", "render": "OK"}]}, open(f"{d}/screens.json", "w"))
json.dump({"screens": [{"screen": "sign-in", "verdict": "PASS"}]}, open(f"{d}/parity.json", "w"))
PY
  out="$(python3 "$py" coverage "$d/list.json" "$d/screens.json" "$d/parity.json" --head web --out "$d/new-p1-web-coverage.json" 2>&1)"
  [ "$out" = "UNGRADED web mockup: Home (no --screen line for its mockup)" ] \
    && ok realapp_11a "coverage: a screen whose mockup no comparison graded is UNGRADED (Home, a variant of itself); a role's variant and a tab with no mockup are not owed one" \
    || bad realapp_11a "$out"
  out="$(TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" compare Fx --old "$d/old-p1-verdicts.json" "$d/old-mac-p1-verdicts.json" \
        --new "$d/new-p1-verdicts.json" "$d/new-mac-p1-verdicts.json" --mac-login "$d/new-mac-p1-screens.json" --coverage "$d/new-p1-web-coverage.json" --write 2>&1)"; rc=$?
  [ $rc = 1 ] && grep -q 'Only this framework fails (stops the release): 1\.' <<<"$out" && grep -q 'Held by .*: 2\. Screen checks left ungraded (stop the release): 1\.' <<<"$out" \
    && grep -q '^| REQ-UI-002 | web | 1 | PASS | PASS (TF-087) | ' <<<"$out" && grep -q '^| Home | web | 1 | mockup | ' <<<"$out" \
    && grep -q 'Only this framework passes: REQ-UI-001 (mac)$' <<<"$out" \
    && python3 -c "import json,sys; a=json.load(open(sys.argv[1]))['apps']['Fx']; sys.exit(0 if a['held']==2 and a['ungraded']==1 and a['passed_new']==2 else 1)" "$d/stamp.json" \
    && ok realapp_11b "a disputed row is held apart and never a pass (one the old run passed stops the release); an ungraded screen stops it; the Mac head is sorted apart" \
    || bad realapp_11b "rc=$rc $(head -3 <<<"$out" | tail -2 | tr '\n' ' ' | cut -c1-300)"
  out="$(TF_REAL_APP_STAMP="$d/stamp.json" python3 "$py" stamp-ok 2>&1)"; rc=$?
  [ $rc = 1 ] && grep -q 'left 1 screen check(s) ungraded' <<<"$out" \
    && ok realapp_11c "update-framework.sh's stamp check refuses a version whose check left a screen ungraded" \
    || bad realapp_11c "rc=$rc $out"
  printf '{"REQ-UI-002 web 1 PASS (TF-087)": "measured: the app draws no border where the mockup draws one", "REQ-UI-009": "x"}\n' > "$d/acc.json"
  realapp_test_proof "$py"; realapp_parts "$d" "$d/old-p1-verdicts.json" -- "$d/new-p1-verdicts.json"
  out="$(TF_REAL_APP_STAMP="$d/stamp2.json" python3 "$py" compare Fx --old "$d/old-p1-verdicts.json" --new "$d/new-p1-verdicts.json" --accept "$d/acc.json" --write "${TEST_PARTS[@]}" --set "$d/parts/set.json" "${TEST_PROOF[@]}" 2>&1)"; rc=$?
  [ $rc = 0 ] && grep -q '^| REQ-UI-002 | web | 1 | PASS | PASS (TF-087) | measured: the app draws no border' <<<"$out" \
    && grep -q 'take them out of the list): REQ-UI-009$' <<<"$out" && grep -q '"accepted": \[' "$d/stamp2.json" \
    && ok realapp_11d "a row only the new framework fails, measured as the app's (--accept), is listed with the measurement, stamped, and stops nothing; a stale entry is said" \
    || bad realapp_11d "rc=$rc $(head -3 <<<"$out" | tail -1 | cut -c1-300)"
}
N30_CASES+=(realapp_11)

# --- owner, 9 Dec 2026: the Mac head left Sign in and Home ungraded on project A ---------------------------------------
# A test profile that remembers its sign-in opens past Sign in, so Sign in was UNREACHABLE; Home is the screen the app
# opens on once signed in, and its own Home button, clicked there, changes nothing, so Home was UNREACHABLE too. Now the
# window is signed out first by the clicks --sign-out (Verify:SignOut) gives, the sign-in screen is graded as drawn
# before it took the user, and a screen whose control changes nothing while the window still shows the screen the app
# opened on is on view; clicks given (--nav) come before a code link the window does not draw. Controls: with no sign-out clicks Sign in is still not graded, and Home is not on view once the
# window has left that first screen.
mac_open_11() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_open_11 — needs node\n'; return; }
  local d="$SCRATCH/macopen11" out lg
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '{"Verify":{"Login":{"TestUser":"1","Path":"/Login"}},"TestUsers":{"1":{"Email":"tester1","Password":"pw12345"}}}\n' > "$d/tests/verify/testsettings.json"
  _mo11() { python3 - "$d" "$1" "$2" <<'PY'
import json, sys
d, start, order = sys.argv[1:4]
form = [{'type': 'TextField', 'label': 'Email', 'y': 200}, {'type': 'SecureTextField', 'label': 'Password', 'y': 240},
        {'type': 'Button', 'label': 'Sign in', 'y': 280, 'login': {'user': 'tester1', 'pass': 'pw12345', 'to': 'home'}}]
bar = [{'type': 'Button', 'label': 'Home', 'to': 'home', 'y': 100}, {'type': 'Button', 'label': 'Planets', 'to': 'planets', 'y': 130},
       {'type': 'Button', 'label': 'Tester One', 'to': 'menu', 'y': 160}]
json.dump({'start': start, 'pages': {'login': form, 'home': bar + [{'type': 'StaticText', 'label': 'Welcome back', 'y': 300}],
           'planets': bar + [{'type': 'StaticText', 'label': 'Nine planets', 'y': 300}],
           'menu': [{'type': 'Button', 'label': 'Sign out', 'to': 'login', 'y': 190}, {'type': 'Button', 'label': 'User profile', 'to': 'profile', 'y': 220}],
           'profile': bar + [{'type': 'StaticText', 'label': 'Your details', 'y': 300}]}}, open(f'{d}/model.json', 'w'))
s = {'Sign in': {'name': 'Sign in', 'route': '/Login', 'rows': ['REQ-UI-001']}, 'Home': {'name': 'Home', 'route': '/Index', 'rows': ['REQ-UI-002']},
     'Planets': {'name': 'Planets', 'route': '/planets', 'rows': ['REQ-UI-003']}, 'User profile': {'name': 'User profile', 'route': '/Profile', 'rows': ['REQ-UI-004']}}
json.dump({'screens': [s[n] for n in order.split(',')], 'links': [{'from': '', 'to': 'Index', 'label': 'Go home', 'project': ''},
           {'from': 'Index', 'to': 'Profile', 'label': 'Open my chart', 'project': ''}]}, open(f'{d}/list.json', 'w'))
PY
  }
  _mo11 home 'Sign in,Home,Planets'; out="$(_mac2 "$d" --sign-out 'Tester One>Sign out')"
  grep -q '^Sign in|OK|graded as drawn, before the sign-in it took$' <<<"$out" && grep -q '^Home|OK|already on view (its control "Home" keeps it there)$' <<<"$out" \
    && grep -q '^Planets|OK|' <<<"$out" && grep -q 'signed out (clicked "Tester One" > "Sign out"), then signed in as tester1' "$d/run.log" \
    && ok mac_open_11a "Mac: a window that opened signed in is signed out first; Sign in is graded as drawn, and Home, the screen it opens on, is on view" \
    || bad mac_open_11a "$(tr '\n' '/' <<<"$out" | cut -c1-400) // $(grep LOGIN "$d/run.log" | cut -c1-160)"
  _mo11 home 'Sign in,Planets,Home'; out="$(_mac2 "$d")"
  ! grep -q '^Sign in|OK|' <<<"$out" && grep -q '^Planets|OK|' <<<"$out" && grep -q '^Home|OK|clicked the control for "Home"$' <<<"$out" \
    && ok mac_open_11b "control: with no sign-out clicks Sign in is not graded, and Home reached from another screen is a real click" \
    || bad mac_open_11b "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
  _mo11 home 'Planets,User profile'; out="$(_mac2 "$d" --nav 'User profile=Tester One>User profile')"
  grep -q '^User profile|OK|clicked "Tester One" > "User profile"$' <<<"$out" \
    && ok mac_open_11c "Mac: the clicks given (--nav) come before a link the code gives that the window does not draw" \
    || bad mac_open_11c "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
  out="$(_mac2 "$d")"
  grep -q '^User profile|UNREACHABLE|' <<<"$out" \
    && ok mac_open_11d "control: with no clicks given, a screen behind a menu the code does not name is still UNREACHABLE" \
    || bad mac_open_11d "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(mac_open_11)

# --- project A, 9 Dec 2026: Home's nine Mac rows were NOT-DRIVEN because the Mac comparison was given Home too --------
# A Mac head compares only the screen on view; given Sign in and Home, it graded Sign in and wrote Home NOT-MEASURED ("a
# Mac head shows one screen at a time"), and the verdict read that as "not driven". Now that is as a screen not given: a
# note, never a failure. Control: a Mac comparison NOT-MEASURED for another reason (no frames drawn) is still not driven.
macnot_11() {
  local d="$SCRATCH/macnot11" v="$SCRATCH/macnot11/tests/.artifacts/verify" out
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$v"
  printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-UI-001 | Home shows | Implemented | 75% | | |' '| REQ-UI-002 | Board shows | Implemented | 75% | | |' > "$d/docs/Fx-Checklist.md"
  printf '<html><body><h1>x</h1></body></html>\n' > "$d/docs/mockups/home.html"; cp "$d/docs/mockups/home.html" "$d/docs/mockups/board.html"
  python3 - "$v" <<'PY'
import json, sys
v = sys.argv[1]
row = lambda i, sc, m: {"id": i, "class": "UI", "title": i, "status_raw": "Implemented", "pct": 75, "remarks": "", "screen": sc, "route": "/" + sc.lower(), "mockup": m, "perf_budget": ""}
json.dump({"app": "Fx", "scope": "all", "checklist": "docs/Fx-Checklist.md", "rows": [row("REQ-UI-001", "Home", "docs/mockups/home.html"), row("REQ-UI-002", "Board", "docs/mockups/board.html")],
           "screens": [{"name": "Home", "route": "/home", "mockup": "docs/mockups/home.html", "rows": ["REQ-UI-001"]}, {"name": "Board", "route": "/board", "mockup": "docs/mockups/board.html", "rows": ["REQ-UI-002"]}]},
          open(f"{v}/list.json", "w"))
json.dump({"reqs": {i: {"result": "PASS", "tests": [f"{i} shows"], "skipped": [], "passed": 1, "failed": 0} for i in ("REQ-UI-001", "REQ-UI-002")}}, open(f"{v}/tests.json", "w"))
json.dump({"head": "maccatalyst", "mode": "appium", "url": "http://localhost:4723", "rung": "appium", "reason": "", "reason_kind": ""}, open(f"{v}/boot.json", "w"))
ok = lambda n: {"name": n, "route": "/" + n.lower(), "render": "OK", "visual": "OK", "widths": [{"width": 1280, "render": "OK", "visual": "OK", "findings": [], "reached": "clicked"}]}
json.dump({"screens": [ok("Home"), ok("Board")], "login": {"attempted": True, "ok": True}}, open(f"{v}/screens.json", "w"))
nm = lambda s, e: {"screen": s, "route": "/" + s, "mockup": f"docs/mockups/{s}.html", "head": "maccatalyst", "verdict": "NOT-MEASURED", "findings": [], "widths": [{"width": 0, "error": e}]}
json.dump({"head": "maccatalyst", "screens": [nm("home", "a Mac head shows one screen at a time; this one was not on view (compare it on the web or Windows head)"),
                                              nm("board", "the desktop window drew no frames")]}, open(f"{v}/parity.json", "w"))
PY
  out="$(cd "$d" && bash "$UTILS/tf-verify-verdict.sh" Fx 2>&1)"
  grep -q '^| REQ-UI-001 | PASS | ' <<<"$out" \
    && ok macnot_11a "Mac: a screen the comparison was given and did not have on view is as one not given: the row passes on its own checks" \
    || bad macnot_11a "$(grep '^| REQ-UI-001' <<<"$out" | cut -c1-200)"
  grep -q '^| REQ-UI-002 | NOT-DRIVEN | ' <<<"$out" \
    && ok macnot_11b "control: a Mac comparison not measured for another reason is still not driven" \
    || bad macnot_11b "$(grep '^| REQ-UI-002' <<<"$out" | cut -c1-200)"
}
N30_CASES+=(macnot_11)
