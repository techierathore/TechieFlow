# tests/faults/n28-cases.sh — sourced by tests/faults/run.sh; the cases of 28 Nov 2026. Each fails on the scripts of
# 27 Nov and passes now, with a control half. Uses run.sh's ok/bad/note/$SCRATCH/$UTILS/_pw_dir/_free_port.

# --- Sevak TF-046: text that runs out of its box or prints over other text passed the screen check --------------------
# Sevak's Tasks and goals, 360 px beside the assistant pane: the five bold labels of "Your structure" printed over each
# other, and Weekly review's "Planned" ran 35 px out of its stat card; the screen check compared controls only, and only
# at 1280 and 390 at ratio 1. Now tf-text-fit.mjs reports text out of its box and text over text, and the windows the
# project names in tests/verify/testsettings.json (Verify:Screens:Sizes, "950x546@1.5") are measured as well.
# Controls: a dialog over the page, a sticky bar over a list, an ellipsis, a scroller and wrapped text are no finding.
_sv046_site() {   # <dir>
  local d="$1" css='body{margin:0;font:16px/20px system-ui;padding:16px;color:#111;background:#fff}'
  mkdir -p "$d/site/crowded" "$d/site/stat" "$d/site/clean" "$d/docs/mockups" "$d/tests/verify"
  cat > "$d/site/crowded/index.html" <<HTML
<!doctype html><html><head><meta charset="utf-8"><style>$css .card{width:360px;border:1px solid #ccc;padding:8px}
.cols{display:grid;grid-template-columns:repeat(5,minmax(0,1fr))}.cols b{white-space:nowrap;font-size:18px}</style></head><body>
<h1 data-testid="title">Tasks and goals</h1><div class="card" data-testid="structure"><div class="cols"><b>Inbox items</b><b>Projects</b><b>Areas of life</b><b>Resources</b><b>Archive</b></div></div></body></html>
HTML
  cat > "$d/site/stat/index.html" <<HTML
<!doctype html><html><head><meta charset="utf-8"><style>$css .stat{width:60px;border:1px solid #ccc;padding:4px;margin:8px 0 8px 40px}
.stat span{white-space:nowrap;font-weight:700}</style></head><body>
<h1 data-testid="title">Weekly review</h1><div class="stat" data-testid="planned"><span>Planned tasks</span></div></body></html>
HTML
  cat > "$d/site/clean/index.html" <<HTML
<!doctype html><html><head><meta charset="utf-8"><style>$css header{position:sticky;top:0;background:#fff;height:40px}
.ell{width:120px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.scr{width:150px;overflow-x:auto;white-space:nowrap}
dialog{position:fixed;top:60px;left:20px;width:300px;background:#fff;border:1px solid #333;margin:0}</style></head><body>
<header data-testid="title">Settings and storage</header>
<p class="ell">A very long name that is cut with an ellipsis on purpose</p><div class="scr">A long line inside a scroller that the reader scrolls sideways</div>
<p style="width:200px">A paragraph of plain words that wraps onto <a href="#">a link that breaks across two lines</a> and goes on.</p>
<p>Behind the dialog: some page text that the dialog covers</p><dialog open><b>Delete this item?</b> It cannot be undone.</dialog>
<script>scrollTo(0,0)</script></body></html>
HTML
  for s in crowded stat clean; do printf '<!doctype html><html><body><h1 data-testid="title">x</h1></body></html>\n' > "$d/docs/mockups/$s.html"; done
  printf '{"Verify": {"Screens": {"Sizes": "950x546@1.5"}}}\n' > "$d/tests/verify/testsettings.json"
}
sv_046() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: sv_046 — needs playwright\n'; return; }
  local d="$SCRATCH/sv046" port srv got
  rm -rf "$d"; mkdir -p "$d"; _sv046_site "$d"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$d/site" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen crowded=/crowded/ --screen stat=/stat/ --screen clean=/clean/ \
      --widths 1280 --themes light --no-menus --render-wait 800 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$srv" 2>/dev/null
  got="$(python3 - "$d" <<'PY' 2>&1
import json, struct, sys
d = sys.argv[1]; j = json.load(open(f"{d}/s.json"))
by = {s["name"]: s for s in j["screens"]}
f = lambda n: [x["detail"] for w in by[n]["widths"] for x in w.get("findings", [])]
png = lambda p: struct.unpack(">I", open(p, "rb").read()[16:20])[0]
crowd = f("crowded")
print("crowded", by["crowded"]["visual"], any("prints over text" in x for x in crowd), any("out of its box" in x for x in crowd))
print("stat", by["stat"]["visual"], any('"Planned tasks" runs' in x for x in f("stat")))
print("clean", by["clean"]["visual"], [x for x in f("clean") if "text" in x][:2])
print("widths", j["widths"], png(f"{d}/shots/crowded-950.png"))
PY
)"
  grep -q '^crowded FAIL True' <<<"$got" && grep -q '^stat FAIL True' <<<"$got" \
    && ok sv_046a "five bold labels crowded into a 360 px card fail as text over text; a stat label past its bordered card fails" \
    || bad sv_046a "$(tr '\n' '|' <<<"$got") $(grep -i 'text' "$d/s.log" | head -3 | tr '\n' '|')"
  grep -q '^clean OK \[\]' <<<"$got" \
    && ok sv_046b "a dialog over page text, a sticky bar, an ellipsis, a sideways scroller and wrapped text are no finding" \
    || bad sv_046b "$(grep '^clean' <<<"$got")"
  grep -q '^widths \[1280, 950\] 1425' <<<"$got" \
    && ok sv_046c "the size the project names in its test settings (950x546@1.5) is measured as well, at ratio 1.5" \
    || bad sv_046c "$(grep '^widths' <<<"$got")"
}

# --- Chatur TF-052 and TF-053 (1): the menu walk read a slow menu as "opens nothing" and clicked a hidden trigger -----
# Late in a long verify the Workbench's menus drew 1 to 2 s after the click; the walk read for 1.45 s, then clicked the
# trigger's inner button, which shut the menu that was opening. At 390 px the run target's trigger is display: none and
# was clicked anyway. Now the first click waits up to the render wait, no click goes to a trigger that reads
# aria-expanded="true", and a trigger not shown at the width is "not shown". Control: a menu that never opens is still
# "opens nothing".
_ch052_site() {   # <dir>
  local d="$1"; mkdir -p "$d/site" "$d/docs/mockups"
  local menu='<div data-testid="%s" class="%s"><button>%s</button><div data-tf-state="popup-open" data-testid="%s-pop" role="menu"><button role="menuitem">One</button><button role="menuitem">Two</button></div></div>'
  { printf '<!doctype html><html><head><meta charset="utf-8"><style>@media (max-width:600px){.wide{display:none}}</style></head><body><h1 data-testid="title">Workbench</h1>'
    printf "$menu" history '' History history; printf "$menu" target wide Target target; printf "$menu" dead '' Dead dead; printf '</body></html>\n'; } > "$d/docs/mockups/main.html"
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:16px}[data-testid=history],[data-testid=target],[data-testid=dead]{display:inline-block;vertical-align:top}[role=menu]{display:none;border:1px solid #ccc}[role=menu].o{display:block}
@media (max-width:600px){.wide{display:none}}</style></head><body><h1 data-testid="title">Workbench</h1>
<div data-testid="history"><button aria-expanded="false" aria-controls="history-pop" onclick="slow(this,'history-pop',2000)">History</button><div role="menu" id="history-pop" data-testid="history-pop"><button role="menuitem" onclick="location.hash='one'">One</button><button role="menuitem" onclick="location.hash='two'">Two</button></div></div>
<div data-testid="target" class="wide"><button aria-expanded="false" aria-controls="target-pop" onclick="slow(this,'target-pop',0)">Target</button><div role="menu" id="target-pop" data-testid="target-pop"><button role="menuitem" onclick="location.hash='t1'">One</button><button role="menuitem" onclick="location.hash='t2'">Two</button></div></div>
<div data-testid="dead"><button aria-expanded="false" aria-controls="dead-pop">Dead</button><div role="menu" id="dead-pop" data-testid="dead-pop"></div></div>
<script>function slow(b,id,ms){var m=document.getElementById(id),open=b.getAttribute('aria-expanded')!=='true';b.setAttribute('aria-expanded',open);clearTimeout(b._t);
if(!open){m.classList.remove('o');return}b._t=setTimeout(function(){if(b.getAttribute('aria-expanded')==='true')m.classList.add('o')},ms)}
document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('[role=menu].o').forEach(function(m){m.classList.remove('o');document.querySelector('[aria-controls='+m.id+']').setAttribute('aria-expanded','false')})})</script></body></html>
HTML
}
ch_052() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_052 — needs playwright\n'; return; }
  local d="$SCRATCH/ch052" port srv out
  rm -rf "$d"; mkdir -p "$d"; _ch052_site "$d"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$d/site" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen main=/ --widths 390 --themes light \
      --render-wait 4000 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$srv" 2>/dev/null
  out="$(python3 -c "
import json; j = json.load(open('$d/s.json'))['menus']
print(' '.join(f\"{m['trigger']}={m.get('result') or 'opened'}\" for m in j['menus']))" 2>&1)"
  grep -q 'history=opened' <<<"$out" && grep -q 'dead=did not open' <<<"$out" \
    && ok ch_052a "a menu that draws 2 s after its click is read once drawn, not clicked shut; a menu that never opens is still 'opens nothing'" \
    || bad ch_052a "$out"
  grep -q 'target=trigger not shown at this width' <<<"$out" && ! grep -q '"Target" opens nothing' "$d/s.log" \
    && ok ch_053a "a trigger hidden at 390 px is 'not shown at this width', never 'opens nothing'" \
    || bad ch_053a "$out"
}

# --- Chatur TF-053 (2): an icon finding on a box with no anchor named no element ------------------------------------
# Chatur's finding read `icon on window > div[1] @390: mockup carries an icon here; the app does not`, naming nothing a
# reader can find. It was not re-created here: the icons of sample rows the app does not draw already come off every box
# around them (half b, which held before too). Now an icon finding on a box with no anchor names the box by its text
# (half c), and the one-icon-one-finding rule compares the findings without that name, so the boxes above are not
# reported again. A sample row the app draws without the mockup's icon still fails (regression case ch_005).
ch_053() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_053 — needs playwright\n'; return; }
  local d="$SCRATCH/ch053" port srv got
  local I='<svg width="14" height="14" viewBox="0 0 10 10"><circle cx="5" cy="5" r="4"/></svg>' css='<style>body{margin:0;font:14px system-ui}.card{border:1px solid #ccc;padding:8px;margin:8px}</style>'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site/all"
  cat > "$d/docs/mockups/all.html" <<HTML
<!doctype html><html><head><meta charset="utf-8">$css</head><body><div data-testid="window"><h1 data-testid="title">Across</h1>
<div class="card"><p>$I Measurements across projects</p><table><tbody><tr data-tf-sample><td><a href="#">$I TfLens</a></td><td>24</td></tr>
<tr data-tf-sample><td><a href="#">$I AstroLyfe</a></td><td>17</td></tr></tbody></table></div>
<div class="card"><p>Keys</p><div data-testid="key-row-1" data-tf-sample>$I My key</div><div data-testid="key-row-2" data-tf-sample>$I Other key</div></div></div></body></html>
HTML
  cat > "$d/site/all/index.html" <<HTML
<!doctype html><html><head><meta charset="utf-8">$css</head><body><div data-testid="window"><h1 data-testid="title">Across</h1>
<div class="card"><p>Measurements across projects</p><table><tbody></tbody></table></div>
<div class="card"><p>Keys</p></div></div></body></html>
HTML
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$d/site" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-mockup-parity.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen all=/all/ --widths 390 --themes light \
      --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  kill "$srv" 2>/dev/null
  got="$(python3 -c "
import json; s = json.load(open('$d/p.json'))['screens'][0]
for f in s['findings']: print(f['key'], '|', f['detail'])" 2>&1)"
  ! grep -qE 'tbody|tr\[|key-row|^window \||div\[0\] \|' <<<"$got" \
    && ok ch_053b "the icons of sample rows the app does not draw come off every box around them; one missing icon is one finding" \
    || bad ch_053b "$(tr '\n' '/' <<<"$got" | cut -c1-400)"
  grep -q 'p\[0\] | mockup carries an icon here; the app does not (the box holding "Measurements across projects")' <<<"$got" \
    && ok ch_053c "a heading's own icon the app lacks is still reported, and the box is named by its text" \
    || bad ch_053c "$(tr '\n' '/' <<<"$got" | cut -c1-400)"
}

# --- Sevak TF-061: a suite longer than ten minutes could not run unattended ------------------------------------------
# In YOLO the build guard refused run_in_background and `nohup … &` for `tf-build.sh test`, the foreground call was cut
# at ten minutes, and the test process went on unseen. tf-long.sh starts the command in a session of its own and a
# foreground `wait` reads it: RUNNING (exit 3) while it goes, then DONE with the verdict line and the command's own exit
# code. Controls: the guard still refuses `tf-build.sh test` backgrounded; a failing suite's exit code comes through.
sv_061() {
  local d="$SCRATCH/sv061" out me run w1 r1 w2 r2 a b c
  rm -rf "$d"; mkdir -p "$d"
  out="$(cd "$d" && bash "$UTILS/tf-long.sh" start unit -- bash -c 'echo building; sleep 4; echo "PASS  tested on wsl — 2,778 passed"; exit 0' 2>&1)"
  # the session id through python: `ps -o sid=` is procps only, and macOS's ps prints its keyword list instead (2026-11-29)
  sid() { python3 -c 'import os,sys; print(os.getsid(int(sys.argv[1])))' "$1" 2>/dev/null; }
  me="$(sid $$)"; run="$(sid "$(cat "$d/tests/.artifacts/long/unit/pid" 2>/dev/null)")"
  w1="$(cd "$d" && bash "$UTILS/tf-long.sh" wait unit --max 1 2>&1)"; r1=$?
  w2="$(cd "$d" && bash "$UTILS/tf-long.sh" wait unit 2>&1)"; r2=$?
  [[ "$out" == STARTED* && -n "$run" && "$run" != "$me" && $r1 -eq 3 && "$w1" == RUNNING* && $r2 -eq 0 ]] && grep -q '^DONE unit exit 0' <<<"$w2" && grep -q '^PASS  tested on wsl' <<<"$w2" \
    && ok sv_061a "a long suite runs in a session of its own; wait says RUNNING (exit 3), then DONE with the verdict line and exit 0" \
    || bad sv_061a "start: $out // session $run vs $me // wait1 $r1: $w1 // wait2 $r2: $(tr '\n' '|' <<<"$w2")"
  ( cd "$d" && bash "$UTILS/tf-long.sh" start bad -- bash -c 'echo "FAIL  2 tests failed"; exit 1' >/dev/null 2>&1 )
  w2="$(cd "$d" && bash "$UTILS/tf-long.sh" wait bad 2>&1)"; r2=$?
  [[ $r2 -eq 1 ]] && grep -q '^FAIL  2 tests failed' <<<"$w2" \
    && ok sv_061b "a failing suite's exit code and FAIL line come through wait" || bad sv_061b "exit $r2: $w2"
  _g061() { python3 -c 'import json,sys; print(json.dumps({"tool_input":{"command":sys.argv[1],"run_in_background":sys.argv[2]=="1"}}))' "$1" "$2" | TF_YOLO=1 bash "$HOOKS/guard-build.sh" >/dev/null 2>&1; }
  _g061 'bash .tfcore/utils/tf-long.sh start unit -- bash .tfcore/utils/tf-build.sh test' 0; a=$?
  _g061 "bash .tfcore/utils/tf-build.sh test $(printf '\x26')" 0; b=$?
  _g061 'bash .tfcore/utils/tf-build.sh test' 1; c=$?
  [[ $a -eq 0 && $b -eq 2 && $c -eq 2 ]] \
    && ok sv_061c "the guard lets tf-long.sh start through in YOLO and still refuses a backgrounded tf-build.sh test" \
    || bad sv_061c "tf-long start $a (want 0), trailing ampersand $b (want 2), run_in_background $c (want 2)"
}

# --- Plan usage (owner's feature of 28 Nov): output tokens since the weekly reset, shares, pace, four weeks ---------
# Made-up records: Claude Code files (one message streamed twice and copied into a resumed session's file, a
# synthetic message) and an OpenCode database (a model outside the plan). The week resets Friday 10:30 India time;
# the week of Fri 20 Nov ran out on Mon 23 Nov 10:28 at 1,000,000. Two records sit one second either side of the
# 27 Nov reset. Run with TZ=UTC and TZ=Asia/Kolkata: the figures must be the same and as worked out by hand.
_pu_fx() {   # <dir>
  python3 - "$1" <<'PY'
import json, os, sqlite3, sys
d = sys.argv[1]
def cc(name, cwd, rows):
    p = os.path.join(d, "records", "proj-" + name, f"{name}.jsonl"); os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, "w") as f:
        f.write(json.dumps({"type": "user", "cwd": cwd, "timestamp": rows[0][0]}) + "\n")
        for t, out, model, mid in rows:
            f.write(json.dumps({"type": "assistant", "cwd": cwd, "timestamp": t, "requestId": "r" + mid,
                                "message": {"id": mid, "model": model, "usage": {"input_tokens": 5, "output_tokens": out}}}) + "\n")
O, S = "claude-opus-5-5", "claude-sonnet-5-5"
cc("a", "/home/x/TechieFlow", [("2026-11-13T06:00:00.000Z", 10, O, "m1"), ("2026-11-13T06:00:01.000Z", 300, O, "m1"),
                               ("2026-11-20T06:00:00.000Z", 600000, O, "m2"), ("2026-11-27T06:00:00.000Z", 200000, O, "m5")])
cc("b", "C:\\1MyCode\\Sevak", [("2026-11-13T06:00:01.000Z", 300, O, "m1"),   # resumed: m1 copied, counted once
                               ("2026-11-22T10:00:00.000Z", 400000, S, "m3"), ("2026-11-23T05:30:00.000Z", 50000, S, "m4"),
                               ("2026-11-27T04:59:59.000Z", 7, S, "m6"), ("2026-11-24T00:00:00.000Z", 999, "<synthetic>", "m9")])
cc("c", "/mnt/c/1MyCode/Chatur", [("2026-11-27T05:00:00.000Z", 5, S, "m7"), ("2026-11-28T12:00:00.000Z", 100000, S, "m8")])
db = os.path.join(d, "records", "opencode.db"); c = sqlite3.connect(db)
c.execute("create table session (id text, directory text)"); c.execute("create table message (id text, session_id text, time_created int, data text)")
c.execute("insert into session values ('s1', '/home/x/Lekhak')")
c.execute("insert into message values ('o1', 's1', 0, ?)", (json.dumps({"role": "assistant", "modelID": "gpt-5.6-sol", "providerID": "openai",
          "tokens": {"output": 9999}, "time": {"created": 1795848000000}}),))   # 2026-11-28T06:40:00Z
c.commit(); c.close()
json.dump({"reset": {"day": "Friday", "time": "10:30", "zone": "Asia/Kolkata", "utc_offset": "+05:30"},
           "ran_out": [{"at": "2026-11-23 10:28"}], "plan_models": ["claude"], "default_folders": False,
           "record_folders": [os.path.join(d, "records")]}, open(os.path.join(d, "plan-usage.json"), "w"))
PY
}
plan_usage() {
  local d="$SCRATCH/planusage" a b j t
  rm -rf "$d"; mkdir -p "$d"; _pu_fx "$d"
  a="$(TZ=UTC python3 "$UTILS/tf-plan-usage.py" --settings "$d/plan-usage.json" --now "2026-11-28 22:30" --no-cache 2>&1)"
  b="$(TZ=Asia/Kolkata python3 "$UTILS/tf-plan-usage.py" --settings "$d/plan-usage.json" --now "2026-11-28 22:30" --no-cache 2>&1)"
  j="$(TZ=UTC python3 "$UTILS/tf-plan-usage.py" --settings "$d/plan-usage.json" --now "2026-11-28 22:30" --no-cache --json 2>&1)"
  t="$(python3 -c '
import json, sys; j = json.loads(sys.argv[1]); w = j["weeks"]
print(j["full_week"], [x["used"] for x in w], w[0]["by_project"], w[0]["by_model"], w[1]["used_up"], j["pace"][0], j["not_counted"])' "$j" 2>&1)"
  [[ "$t" == "1000000 [300005, 1050007, 300, 0, 0] [['TechieFlow', 200000], ['Chatur', 100005]] [['claude-opus-5-5', 200000], ['claude-sonnet-5-5', 100005]] 2026-11-22T10:00:00+00:00 on [['gpt-5.6-sol', 9999]]" ]] \
    && ok plan_usage_a "a full week from the marked week; this week 300,005 and the four before; each message once; the reset boundary to the second; the model outside the plan not counted" \
    || bad plan_usage_a "$t"
  grep -q '^  Pace: at this rate the week is used up on Wed 2 Dec, 10:29$' <<<"$a" && grep -q '^  Used: 300,005 output tokens — 30% of a full week$' <<<"$a" \
    && grep -q '^| Fri 20 Nov 2026, 10:30 | 1,050,007 | 105% | Sun 22 Nov, 15:30 | TechieFlow 57%' <<<"$a" \
    && ok plan_usage_b "the pace line reads 'at this rate the week is used up on Wed 2 Dec, 10:29'; the week that ran out is used up on Sun 22 Nov, 15:30" \
    || bad plan_usage_b "$(grep -E 'Pace|Used:|Fri 20 Nov' <<<"$a" | tr '\n' '|')"
  [[ "$a" == "$b" ]] && ok plan_usage_c "the same output with TZ=UTC and TZ=Asia/Kolkata" || bad plan_usage_c "$(diff <(echo "$a") <(echo "$b") | head -4 | tr '\n' '|')"
  printf '{"reset": {"day": "Fryday", "time": "10:30"}}' > "$d/bad.json"
  python3 "$UTILS/tf-plan-usage.py" --settings "$d/bad.json" --no-cache >/dev/null 2>&1; local rc=$?
  [[ $rc -eq 2 ]] && ok plan_usage_d "a settings file with a wrong day is refused (exit 2), never guessed" || bad plan_usage_d "exit $rc"
}
