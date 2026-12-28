# tests/faults/d13c-cases.sh — sourced by tests/faults/run.sh; the owner's evening run of 12 Dec 2026: every listed
# screen is opened inside the Mac app by its address (Verify:OpenScreen) and its controls compared there with the web
# head's list for the same screen; a screen not opened fails its rows. Uses _mac2 (ts-cases.sh) and fake-mac2.mjs.

# a list of four screens, the web head's lists for them, and a Mac app that opens each by its address. $2: python lines
# that change the Mac model (the planted mistakes), $3: the web screens.json lines
_open_fx() {   # <dir> [mac changes]
  local d="$1"
  rm -rf "$d"; mkdir -p "$d/tests/.artifacts/verify"
  printf '{"after_sign_in": "/", "screens": [{"name": "Sign in", "route": "/sign-in", "rows": ["REQ-UI-001"]}, {"name": "Workbench", "route": "/", "rows": ["REQ-UI-002"]}, {"name": "Settings", "route": "/settings", "rows": ["REQ-UI-003"]}, {"name": "Run", "route": "/runs/{id}", "rows": ["REQ-UI-004"]}]}\n' > "$d/list.json"
  printf '{"head": "maccatalyst", "open_screen": "%s/tests/.artifacts/verify/open-screen.txt"}\n' "$d" > "$d/tests/.artifacts/verify/boot.json"   # declared (12 Dec, late: the boot record, not the environment)
  python3 - "$d" "${2:-}" <<'PY'
import json, sys
d, change = sys.argv[1], sys.argv[2]
b = lambda *xs: [{"kind": "button", "label": x} for x in xs]
col = lambda *xs: [{"kind": "column", "label": x} for x in xs]
web = {"Sign in": [{"kind": "field", "label": "Email"}, {"kind": "field", "label": "Password"}] + b("Sign in"),
       "Workbench": b("CO Fx Owner", "Run", "Build"), "Settings": b("Save", "Reset") + col("Name", "Model", "Tier"), "Run": b("Stop", "Restart")}
json.dump({"screens": [{"name": n, "render": "OK", "visual": "OK", "controls": c, "widths": [{"width": 1280, "render": "OK", "visual": "OK", "findings": []}]} for n, c in web.items()]}, open(f"{d}/screens-web.json", "w"))
form = [{"type": "TextField", "label": "Email", "y": 200}, {"type": "SecureTextField", "label": "Password", "y": 240},
        {"type": "Button", "label": "Sign in", "y": 280, "login": {"user": "owner@fx.test", "pass": "pw12345", "to": "work"}}]
btn = lambda *xs: [{"type": "Button", "label": x, "y": 100 + 40 * i} for i, x in enumerate(xs)]
hdr = lambda *xs: [{"type": "Grid", "cols": list(xs), "y": 400}]
pages = {"login": form, "work": btn("CO Fx Owner", "Run", "Build"), "settings": btn("Save", "Reset") + hdr("Name", "Model", "Tier"), "run": btn("Stop", "Restart"), "notfound": []}
exec(change)
m = {"start": "login", "pages": pages, "open_file": f"{d}/tests/.artifacts/verify/open-screen.txt",
     "open": {"/sign-in": "login", "/": "work", "/settings": "settings", "/runs/9087": "run"}}
json.dump(m, open(f"{d}/model.json", "w"))
PY
}

mac_open_12() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: mac_open_12 — needs node\n'; return; }
  local d="$SCRATCH/d13c_open" out
  [[ -f "$UTILS/tf-mac-open.mjs" ]] || { bad mac_open_12a "no tf-mac-open.mjs: only the first screen is compared inside the Mac app, the rest take the web head's grade"; return; }
  _open_fx "$d"
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  [[ "$(grep -c '|OK|opened on the Mac by its address' <<<"$out")" == 4 ]] && grep -q 'opened inside the Mac app by its address: 4 of 4 screens; the same controls as the web head: 4' "$d/run.log" \
    && grep -q '^open /runs/9087$' "$d/model.json.log" && grep -q '^open /settings$' "$d/model.json.log" && ! grep -q 'graded on the web head' <<<"$out" \
    && ok mac_open_12a "every listed screen, Sign in and a screen whose address takes a value included, is opened inside the Mac app by its address and its controls (a table's columns too) equal the web head's apart from the user's name; none takes the web head's grade" \
    || bad mac_open_12a "$(tr '\n' '/' <<<"$out" | cut -c1-500) // $(tail -3 "$d/run.log" | tr '\n' '/')"
  # the three mistakes planted on the Mac only: a label changed, a control removed, a column removed
  _open_fx "$d" 'pages["run"][0]["label"] = "Halt"; pages["work"] = [c for c in pages["work"] if c["label"] != "Build"]; pages["settings"][-1]["cols"] = ["Name", "Tier"]'
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  grep -q '^FAIL Run (/runs/9087) — opened on the Mac — .*missing on the Mac "stop"; only on the Mac "halt"' "$d/run.log" && grep -q '^FAIL Workbench (/) — opened on the Mac — .*missing on the Mac "build"$' "$d/run.log" \
    && grep -q '^FAIL Settings (/settings) — opened on the Mac — .*missing on the Mac "column model"$' "$d/run.log" && grep -q '^Sign in|OK|' <<<"$out" && grep -q '^Run|ERROR|' <<<"$out" \
    && ok mac_open_12b "three mistakes planted in the Mac app only are each caught on their own screen: a label changed (Stop to Halt), a control removed (Build), a table column removed (Model); the untouched screen passes" \
    || bad mac_open_12b "$(tr '\n' '/' <<<"$out" | cut -c1-300) // $(grep FAIL "$d/run.log" | tr '\n' '/' | cut -c1-400)"
  # an app with no way to open a screen by its address: every screen is "not opened on the Mac", never the web head's grade
  _open_fx "$d"; python3 - "$d/model.json" <<'PY'
import json, sys; m = json.load(open(sys.argv[1])); m.pop("open"); json.dump(m, open(sys.argv[1], "w"))
PY
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  [[ "$(grep -c '|ERROR|not opened on the Mac: the app did not take the address' <<<"$out")" == 4 ]] \
    && ok mac_open_12c "an app that does not take the address: every screen reads \"not opened on the Mac\" with its reason and fails, none graded on the web head's word" \
    || bad mac_open_12c "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  # a web view's labelled select reaches mac2 as an Other whose value starts with its label; a section (value "2") is not one
  _open_fx "$d" 'pages["run"] += [{"type": "Other", "label": "Period", "value": "Period All history", "y": 300}, {"type": "Other", "label": "Machines", "value": "2", "y": 340}]'
  python3 -c 'import json, sys; w = json.load(open(sys.argv[1])); [s["controls"].append({"kind": "select", "label": "Period"}) for s in w["screens"] if s["name"] == "Run"]; json.dump(w, open(sys.argv[1], "w"))' "$d/screens-web.json"
  out="$(_mac2 "$d" --user owner@fx.test --password pw12345 --start-check "$d/screens-web.json" --route-value id=9087)"
  grep -q '^OK   Run (/runs/9087) — opened on the Mac, its 3 controls the same' "$d/run.log" \
    && ok mac_open_12e "a labelled select the web head reads (Period) is read on the Mac from the web view's Other holding \"Period All history\"; a section's Other (value 2) is no control" \
    || bad mac_open_12e "$(grep 'Run (' "$d/run.log" | cut -c1-300)"
  # the verdict: "not opened on the Mac" on three or more screens is not set aside as one shared cause (status kept)
  out="$(python3 - "$UTILS" <<'PY'
import sys; sys.path.insert(0, sys.argv[1]); import tf_cause
mk = lambda i, n, why: {"id": f"REQ-UI-00{i}", "screen": n, "gate": "render", "status": "Implemented", "remark": f"2026-12-12 verify: FAIL render — {why}"}
for why in ("not opened on the Mac: the app did not take the address from x within 10 s", "an empty table on every screen"):
    rows = [mk(i, n, why) for i, n in enumerate(("A", "B", "C"), 1)]; table = [(r["id"],) for r in rows]
    tf_cause.regrade(rows, [], {}, table, "2026-12-12"); print(rows[0].get("verdict") or "FAIL")
PY
)"
  [[ "$out" == $'FAIL\nNOT-MEASURED' ]] && ok mac_open_12d "three screens not opened on the Mac stay failed in the verdict; control: another same finding on three screens is still set aside as one cause" \
    || bad mac_open_12d "got: $(tr '\n' '/' <<<"$out")"
}
N30_CASES+=(mac_open_12)

# Chatur TF-064: both heads start from one seeded data folder. The release check saves the web head's data as its screen
# check starts ({dest} in web_fresh_save) and the Mac starts on that copy; a settings file with no {dest} works as before.
data_one_12() {
  local f="$ROOT/scripts/tf-real-app-check.sh"
  grep -q 'data-save" bash -c "${f//\\{dest\\}/tests/.artifacts/app-data/web-screens}"' "$f" && grep -q '{RV\[@\]+"\${RV\[@\]}"}$' <(grep 'mac-p$P-screens" bash' "$f") \
    && ok data_one_12a "the release check saves the web head's data as its screen check starts, for the Mac to start on, and gives the Mac head the same route values" \
    || bad data_one_12a "tf-real-app-check.sh neither saves the web head's screen-check data for the Mac nor passes it the route values"
  grep -q 'Verify:OpenScreen)" = file \] && OPENF=' "$UTILS/tf-verify-boot.sh" \
    && ok data_one_12b "a desktop head of an app declaring Verify:OpenScreen file is given the request file (through its settings file since 12 Dec, late: open_settings_13)" \
    || bad data_one_12b "tf-verify-boot.sh does not give a desktop head the request file"
}
N30_CASES+=(data_one_12)

# --- part 2: the words at each named control, the drawing against the app, in a browser (a report, stops nothing) ------
# The box-and-colour check never compared words (on Chatur it passed 21 real deviations). Planted on the app: a label
# changed, a link built as a button, an icon left out, a table column missing and one extra, a control the drawing names
# missing (the app carries the same words under another name: never paired by a guessed name). Control: a control inside
# the drawing's data-tf-sample box, whose words differ, and a control that matches, give no difference.
words_12() {
  local pw; pw="$(_pw_dir)"
  [[ -n "$pw" ]] || { printf 'skipped: words_12 — needs playwright (set TF_PLAYWRIGHT_DIR=<a repo that has it>)\n'; return; }
  local d="$SCRATCH/d13c_words" port srv out
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site/x"
  [[ -f "$UTILS/tf-mockup-words.mjs" ]] || { bad words_12a "no tf-mockup-words.mjs: no check compares the words at a named control"; return; }
  local ic='<svg width="12" height="12"><rect width="12" height="12"/></svg>' p='<!doctype html><html><head><meta charset="utf-8"></head><body>%s</body></html>\n'
  printf "$p" "<div data-testid=\"bar\"><button data-testid=\"save\">${ic}Save</button><button data-testid=\"reset\">Reset</button><a href=\"#\" data-testid=\"help\">Help</a><button data-testid=\"export\">${ic}Export</button><table data-testid=\"grid\"><thead><tr><th>Name</th><th>Model</th><th>Tier</th></tr></thead></table><span data-testid=\"note\">Two runs left</span><div data-tf-sample><button data-testid=\"sample-btn\">Open DefaultApp</button></div><button data-testid=\"only-drawn\">Archive</button></div>" > "$d/docs/mockups/x.html"
  printf "$p" "<div data-testid=\"bar\"><button data-testid=\"save\">${ic}Save all</button><button data-testid=\"reset\">Reset</button><button data-testid=\"help\">Help</button><button data-testid=\"export\">Export</button><table data-testid=\"grid\"><thead><tr><th>Name</th><th>Tier</th><th>Cost</th></tr></thead></table><span data-testid=\"note\">Two runs left</span><button data-testid=\"sample-btn\">Open MyProject</button><button data-testid=\"archive-x\">Archive</button></div>" > "$d/site/x/index.html"
  printf '{"screens": [{"name": "X", "route": "/x/", "mockup": "docs/mockups/x.html", "rows": ["REQ-UI-001"]}]}\n' > "$d/list.json"
  ln -sfn "$pw/node_modules" "$d/node_modules"
  cp "$UTILS/tf-login.mjs" $(ls "$UTILS/tf-close.mjs" "$UTILS/tf-chooser.mjs" "$UTILS/tf-popup.mjs" 2>/dev/null) "$UTILS/tf-theme.mjs" "$UTILS/tf-mockup-seed.mjs" "$UTILS/tf-mockup-words.mjs" "$d/"
  port="$(python3 -c 'import socket;s=socket.socket();s.bind(("127.0.0.1",0));print(s.getsockname()[1]);s.close()')"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$d/site" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 120 node tf-mockup-words.mjs --base "http://127.0.0.1:$port" --list list.json --json-out words.json > run.log 2>&1 ); local rc=$?
  kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null
  out="$(python3 -c "
import json, sys
for x in json.load(open(sys.argv[1]))['differences']: print(x['control'], x['what'], '|', x['drawing'], '|', x['app'])" "$d/words.json" 2>&1)"
  grep -q '^save label | Save | Save all$' <<<"$out" && grep -q '^help kind | link | button$' <<<"$out" && grep -q '^export icon ' <<<"$out" \
    && grep -q '^grid columns | Name | Model | Tier | Name | Tier | Cost$' <<<"$out" && grep -q '^only-drawn missing | button "Archive" | no element of that name$' <<<"$out" \
    && [[ "$(wc -l <<<"$out" | tr -d ' ')" == 5 ]] && [[ $rc -eq 0 ]] && grep -q 'missing "Model"; extra "Cost"' "$d/run.log" \
    && ok words_12a "every planted word difference at a named control is reported with the screen, the control, what the drawing says and what the app says: a label, a kind, an icon, a table's columns, a control missing (never paired with another name carrying the same words); a report, exit 0" \
    || bad words_12a "rc=$rc // $(tr '\n' '/' <<<"$out" | cut -c1-500) // $(tail -3 "$d/run.log" | tr '\n' '/')"
  ! grep -qE '^(sample-btn|reset|note|bar) ' <<<"$out" \
    && ok words_12b "control: a control in the drawing's sample-data box, a matching control and a box give no difference" \
    || bad words_12b "$(tr '\n' '/' <<<"$out")"
}
N30_CASES+=(words_12)
