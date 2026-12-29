# tests/faults/d13d-cases.sh — sourced by tests/faults/run.sh; the owner's late run of 12 Dec 2026. (1) An app that does not
# declare Verify:OpenScreen is not failed for it: the Mac start check grades the screen on view on the Mac, the others on
# the web head, and says so in one plain line naming the lines to add. An app that declares it keeps the evening's rule.
# (2) The request file reaches the app through its test settings file (Verify:OpenScreenFile), never its environment.
# (3) Checker faults that failed correct Chatur screens. Uses _open_fx (d13c-cases.sh), _mac2 (ts-cases.sh).
# TF_FAULTS_SCRIPTS=<folder> runs the release-check cases against another copy of scripts/ (the evening's, to see them fail).

mac_undeclared_13() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_undeclared_13 — needs node\n'; return; }
  local d="$SCRATCH/d13d_undeclared" out
  # an app nobody touched: its settings declare no Verify:OpenScreen, so the boot record names no request file
  _open_fx "$d"; printf '{"head": "maccatalyst"}\n' > "$d/tests/.artifacts/verify/boot.json"
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  [[ "$(grep -c '|OK|graded on the web head; Mac start check passed' <<<"$out")" == 3 ]] && grep -q '^Workbench|OK|the screen the app opens on (Workbench), signed in' <<<"$out" \
    && ! grep -q 'not opened on the Mac' <<<"$out" && ! grep -q '^open ' "$d/model.json.log" 2>/dev/null \
    && grep -qx 'this app cannot yet open a screen by its address on the Mac: 3 screens graded on the web head; add the lines in .tfcore/standards/open-screen.cs.txt to compare them inside the Mac app' "$d/run.log" \
    && python3 -c 'import json,sys; s=json.load(open(sys.argv[1]))["start_check"]; sys.exit(0 if s["open_screen"] is False and s["web_graded"] == 3 and s["info"].startswith("this app cannot yet") else 1)' "$d/s.json" \
    && [[ -f "$UTILS/../standards/open-screen.cs.txt" ]] \
    && ok mac_undeclared_13a "an app that does not declare Verify:OpenScreen: the screen it opens on is graded on the Mac, the other three on the web head, none failed as not opened, and one plain line says so and names the lines to add (that file is shipped)" \
    || bad mac_undeclared_13a "$(tr '\n' '/' <<<"$out" | cut -c1-400) // $(tail -2 "$d/run.log" | tr '\n' '/' | cut -c1-300)"
  # control: the start screen differs from the web head's: every other screen says the start check failed (the afternoon's rule)
  _open_fx "$d" 'pages["work"] = [c for c in pages["work"] if c["label"] != "Build"]'; printf '{"head": "maccatalyst"}\n' > "$d/tests/.artifacts/verify/boot.json"
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  [[ "$(grep -c '|ERROR|graded on the web head; Mac start check failed: .*missing on the Mac "build"' <<<"$out")" == 3 ]] && grep -q '^FAIL Mac start check' "$d/run.log" \
    && ok mac_undeclared_13b "control: an undeclared app whose first screen lacks a control the web head has still fails its rows, with the reason" \
    || bad mac_undeclared_13b "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
  # an app that declares it and does not take the address: the evening's rule, every screen "not opened on the Mac"
  _open_fx "$d"; python3 - "$d" <<'PY'
import json, sys; d = sys.argv[1]; m = json.load(open(f"{d}/model.json")); m.pop("open"); json.dump(m, open(f"{d}/model.json", "w"))
json.dump({"head": "maccatalyst", "open_screen": f"{d}/tests/.artifacts/verify/open-screen.txt"}, open(f"{d}/tests/.artifacts/verify/boot.json", "w"))
PY
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  [[ "$(grep -c '|ERROR|not opened on the Mac: the app did not take the address' <<<"$out")" == 4 ]] && ! grep -q 'graded on the web head' <<<"$out" \
    && ok mac_undeclared_13c "an app that declares Verify:OpenScreen (the boot record's open_screen) and does not take the address fails every screen as not opened, none graded on the web head" \
    || bad mac_undeclared_13c "$(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(mac_undeclared_13)

# the request file in the test settings the framework already writes (testsettings.Local.json), put back afterwards
open_settings_13() {
  local d="$SCRATCH/d13d_settings" out1 out2 g
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '{"Verify": {"BaseUrl": "http://x"}, "Other": {"A": 1}}\n' > "$d/tests/verify/testsettings.Local.json"
  out1="$(cd "$d" && python3 "$UTILS/tf-verify-settings.py" open-put "$d/req.txt")"
  g="$(python3 -c 'import json,sys; v=json.load(open(sys.argv[1]))["Verify"]; print(v.get("OpenScreenFile",""), v.get("BaseUrl",""))' "$d/tests/verify/testsettings.Local.json")"
  out2="$(cd "$d" && python3 "$UTILS/tf-verify-settings.py" open-back)"
  [[ "$g" == "$d/req.txt http://x" ]] && python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); sys.exit(0 if d == {"Verify": {"BaseUrl": "http://x"}, "Other": {"A": 1}} else 1)' "$d/tests/verify/testsettings.Local.json" \
    && rm -f "$d/tests/verify/testsettings.Local.json" && ( cd "$d" && python3 "$UTILS/tf-verify-settings.py" open-put "$d/req.txt" >/dev/null && python3 "$UTILS/tf-verify-settings.py" open-back >/dev/null ) && [[ ! -e "$d/tests/verify/testsettings.Local.json" ]] \
    && ok open_settings_13a "Verify:OpenScreenFile is written into the test settings file beside what it holds and put back as it was; a file it created is removed again" \
    || bad open_settings_13a "got '$g' // $out1 // $out2"
  grep -q 'tf-verify-settings.py" open-put "$OPENF"' "$UTILS/tf-verify-boot.sh" && grep -q 'set_state open_screen' "$UTILS/tf-verify-boot.sh" && grep -q 'tf-verify-settings.py" open-back' "$UTILS/tf-verify-boot.sh" \
    && ! grep -q 'TF_OPEN_SCREEN=' "$UTILS/tf-verify-boot.sh" && ! grep -q 'TF_OPEN_SCREEN' "$UTILS/tf-mac-open.mjs" \
    && ok open_settings_13b "a desktop head of an app declaring Verify:OpenScreen gets the request file through its settings file and the boot record, no longer through TF_OPEN_SCREEN" \
    || bad open_settings_13b "tf-verify-boot.sh or tf-mac-open.mjs still hands the request file over the environment"
}
N30_CASES+=(open_settings_13)

# the Mac side's readers: a picker whose own text is its value, a link's pieces, the time each head's seed ran
mac_read_13() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_read_13 — needs node\n'; return; }
  local d="$SCRATCH/d13d_read" out
  rm -rf "$d"; mkdir -p "$d"
  cat > "$d/x.xml" <<'XML'
<XCUIElementTypeApplication label="Fx"><XCUIElementTypeWindow x="0" y="0" width="1280" height="800"><XCUIElementTypeGroup x="0" y="0" width="1280" height="800">
<XCUIElementTypeOther value="Verified" label="Status of REQ-UI-001"><XCUIElementTypeStaticText value="Verified" label=""/></XCUIElementTypeOther>
<XCUIElementTypeOther value="3" label="Sessions still open"><XCUIElementTypeStaticText value="Sessions still open" label=""/></XCUIElementTypeOther>
<XCUIElementTypeLink value="" label="New conversation Opened 12 Dec, 19:10 · 0 messages active"><XCUIElementTypeLink value="New conversation" label="New conversation"/><XCUIElementTypeLink value="" label="Opened 12 Dec, 19:10 · 0 messages"><XCUIElementTypeLink value="Opened 12 Dec, 19:10 · 0 messages" label="Opened 12 Dec, 19:10 · 0 messages"/></XCUIElementTypeLink><XCUIElementTypeLink value="active" label="active"/></XCUIElementTypeLink>
</XCUIElementTypeGroup></XCUIElementTypeWindow></XCUIElementTypeApplication>
XML
  cat > "$d/r.mjs" <<'JS'
import { readFileSync } from 'node:fs';
const [, , u, f] = process.argv, MS = await import(`${u}/tf-mac-start.mjs`), A = await import(`${u}/tf-appium.mjs`);
const nodes = A.parseSource(readFileSync(f, 'utf8')), windowOf = (n) => n.find((x) => x.type === 'Window');
const inChrome = (n, x) => x.parent >= 0 && n[x.parent].type === 'Window';
const mac = MS.macControls(nodes, { windowOf, inChrome, descendants: A.descendants });
console.log(mac.map((x) => `${x.kind}:${x.label}`).join('|'));
const web = [{ kind: 'select', label: 'Status of REQ-UI-001' }, { kind: 'link', label: 'New conversation Opened 12 Dec, 19:00 · 0 messages active' }];
console.log(MS.sameControls(mac, web, 'owner@fx.test', { strict: true }).equal ? 'same' : 'differ');
const other = [{ kind: 'select', label: 'Status of REQ-UI-001' }, { kind: 'link', label: 'New conversation Opened 12 Dec, 19:00 · 3 messages active' }];
console.log(MS.sameControls(mac, other, 'owner@fx.test', { strict: true }).equal ? 'same' : 'differ');
JS
  out="$(node "$d/r.mjs" "$UTILS" "$d/x.xml" 2>&1)"
  [[ "$out" == $'select:Status of REQ-UI-001|link:New conversation Opened 12 Dec, 19:10 · 0 messages active\nsame\ndiffer' ]] \
    && ok mac_read_13a "on the Mac: a status picker showing its value (not starting with its label) is a select; a link's pieces are one link, as the web head counts it; a heading is no control; the minute each head's seed ran is set aside, other data still differs (Chatur's Requirements board and Agent workspace)" \
    || bad mac_read_13a "got: $(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(mac_read_13)

# the web side's reader, in a browser: a picture of controls (inert) is not read; a <label for> names a role=checkbox button
web_read_13() {
  local pw; pw="$(_pw_dir)"
  [[ -n "$pw" ]] || { printf 'skipped: web_read_13 — needs playwright (set TF_PLAYWRIGHT_DIR=<a repo that has it>)\n'; return; }
  local d="$SCRATCH/d13d_web" out
  rm -rf "$d"; mkdir -p "$d"; ln -sfn "$pw/node_modules" "$d/node_modules"; cp "$UTILS/tf-mac-start.mjs" "$d/"
  cat > "$d/w.mjs" <<'JS'
import { chromium } from 'playwright';
import { webControls } from './tf-mac-start.mjs';
const b = await chromium.launch(), p = await b.newPage();
await p.setContent('<div inert><button>Run</button></div><div aria-hidden="true"><a href="#">Hidden link</a></div><button role="checkbox" aria-checked="false" id="att"></button><label for="att">Attach machine details</label><button>Save</button>');
console.log((await webControls(p)).map((x) => `${x.kind}:${x.label}`).join('|')); await b.close();
JS
  out="$(cd "$d" && tf_timeout 60 node w.mjs 2>&1)"
  [[ "$out" == 'check:Attach machine details|button:Save' ]] \
    && ok web_read_13a "on the web head: a sample button inside an inert picture and an aria-hidden link are not read (the Mac never sees them); a checkbox named by its <label for> carries that name (Chatur's Appearance, Feedback, Compare models)" \
    || bad web_read_13a "got: $(tr '\n' '/' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(web_read_13)

# the release check: the seeds' files go with the data folder to the Mac; the report's plain line for an undeclared app
realapp_open_13() {
  local s="${TF_FAULTS_SCRIPTS:-$ROOT/scripts}" d="$SCRATCH/d13d_realapp" out rc
  if out="$(python3 -B "$ROOT/tests/faults/real_app_cases.py" board "$SCRATCH/board" 2>&1)"; then
    ok realapp_open_13a "$out"
  else
    bad realapp_open_13a "$out"
  fi
  rm -rf "$d"; mkdir -p "$d"
  python3 - "$d" <<'PY'
import json, sys
d = sys.argv[1]; row = {"id": "REQ-UI-001", "class": "UI", "verdict": "PASS", "gate": None, "prior_verdict": "PASS", "status": "x", "remark": "x"}
for n in ("old", "new"): json.dump({"app": "Fx", "phase": 2, "rows": [row]}, open(f"{d}/{n}-mac-p2-verdicts.json", "w"))
json.dump({"login": {"driven": True, "reason": "signed in"}, "screens": [{"name": "Home", "start_check": True, "render": "OK"}],
           "start_check": {"open_screen": False, "passed": True, "screen": "Home", "web_graded": 5,
           "info": "this app cannot yet open a screen by its address on the Mac: 5 screens graded on the web head; add the lines in .tfcore/standards/open-screen.cs.txt to compare them inside the Mac app"}}, open(f"{d}/new-mac-p2-screens.json", "w"))
PY
  realapp_test_proof "$s/tf-real-app.py"; realapp_parts "$d" "$d/old-mac-p2-verdicts.json" -- "$d/new-mac-p2-verdicts.json"
  out="$(TF_REAL_APP_STAMP="$d/stamp.json" python3 "$s/tf-real-app.py" compare Fx --old "$d/old-mac-p2-verdicts.json" --new "$d/new-mac-p2-verdicts.json" --mac-login "$d/new-mac-p2-screens.json" --write "${TEST_PARTS[@]}" --set "$d/parts/set.json" "${TEST_PROOF[@]}" 2>&1)"; rc=$?
  [ $rc = 0 ] && grep -q '^## Mac head: information, stops nothing' <<<"$out" && grep -qx -- '- Phase 2: this app cannot yet open a screen by its address on the Mac: 5 screens graded on the web head; add the lines in .tfcore/standards/open-screen.cs.txt to compare them inside the Mac app.' <<<"$out" \
    && ok realapp_open_13b "the release report says for each phase, as information that stops nothing, that the app cannot yet open a screen by its address and how many screens took the web head's grade" \
    || bad realapp_open_13b "rc=$rc // $(tr '\n' '/' <<<"$out" | cut -c1-400)"
}
N30_CASES+=(realapp_open_13)
