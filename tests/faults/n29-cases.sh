# tests/faults/n29-cases.sh — sourced by tests/faults/run.sh; the cases of 29 Nov 2026. Each fails on the scripts of
# 28 Nov and passes now, with a control half. Uses run.sh's ok/bad/$SCRATCH/$UTILS/_pw_dir/_free_port.

_n29_serve() {   # <dir> -> starts a server on a free port for <dir>/site; prints "port pid"
  local port; port="$(_free_port)"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$1/site" >/dev/null 2>&1 &
  printf '%s %s' "$port" "$!"; _n30_wait_port "$port"   # until it answers, not a fixed second
}

# --- Chatur TF-055: a shortcut written for the other system, and a part drawn for one system only, failed render ------
# On Windows the app's menu item reads "Stop Ctrl+Shift+R" where the mockup draws "Stop ⇧⌘R" (the shortcut in a .sub
# span), and the label rule allowed two short extra words, so "stop ctrl shift r" was "no Stop item". The mockup's
# Prerequisites note for the Mac only (Finder, Homebrew) failed render on Windows. Now a trailing shortcut for either
# system is not part of a label, and a part marked data-tf-platform="mac" is another state on any other system.
# Controls: an item the app really lacks is still reported; the Mac-only part is still owed when the app runs on a Mac.
_ch055_site() {   # <dir>
  local d="$1"; mkdir -p "$d/site" "$d/docs/mockups"
  cat > "$d/docs/mockups/main.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"></head><body><h1 data-testid="title">Workbench</h1>
<div data-testid="menu-project"><button>Project</button><div data-tf-state="popup-open" data-testid="project-pop" role="menu">
<button role="menuitem">Build<span class="sub">⌘B</span></button><button role="menuitem">Stop<span class="sub">⇧⌘R</span></button><button role="menuitem">Publish</button></div></div>
<p data-testid="path-note" data-tf-platform="mac">Started from Finder, a tool installed with Homebrew is found here too.</p></body></html>
HTML
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>[role=menu]{display:none}[role=menu].o{display:block}</style></head><body><h1 data-testid="title">Workbench</h1>
<div data-testid="menu-project"><button aria-controls="project-pop" onclick="document.getElementById('project-pop').classList.toggle('o')">Project</button>
<div role="menu" id="project-pop" data-testid="project-pop"><button role="menuitem" onclick="location.hash='b'">Build Ctrl+B</button><button role="menuitem" onclick="location.hash='s'">Stop Ctrl+Shift+R</button></div></div>
<script>document.addEventListener('keydown',function(e){if(e.key==='Escape')document.getElementById('project-pop').classList.remove('o')})</script></body></html>
HTML
  # the same menu in the markup Chatur's own menu bar is made of (TrBlazeUI's MenubarItem and MenubarShortcut, read on
  # 1 Dec 2026): a div with role=menuitem, the shortcut in a child span pushed to the right, Stop greyed while nothing
  # runs. "Run" is drawn without the flex row, so its text reads "RunCtrl+R" with no space before the shortcut.
  mkdir -p "$d/site/real"
  sed -e 's#<button role="menuitem">Stop#<button role="menuitem">Run<span class="sub">⌘R</span></button><button role="menuitem">Stop#' -e 's#<button role="menuitem">Publish</button>##' \
    "$d/docs/mockups/main.html" > "$d/docs/mockups/real.html"
  cat > "$d/site/real/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>[role=menu]{display:none;width:240px}[role=menu].o{display:block}.it{display:flex;align-items:center;padding:4px 8px}
.sc{margin-left:auto;font-size:12px;letter-spacing:.1em;opacity:.6}[data-disabled]{pointer-events:none;opacity:.5}</style></head><body><h1 data-testid="title">Workbench</h1>
<div data-testid="menu-project"><button aria-controls="project-pop" onclick="document.getElementById('project-pop').classList.toggle('o')">Project</button>
<div role="menu" id="project-pop" data-testid="project-pop"><div role="menuitem" class="it" tabindex="-1" data-testid="menu-project-build" onclick="location.hash='b'">Build<span class="sc" data-testid="menu-project-build-shortcut">Ctrl+B</span></div>
<div role="menuitem" tabindex="-1" data-testid="menu-project-run" onclick="location.hash='r'">Run<span data-testid="menu-project-run-shortcut">Ctrl+R</span></div>
<div role="menuitem" class="it" tabindex="-1" aria-disabled="true" data-disabled="" data-testid="menu-project-stop">Stop<span class="sc" data-testid="menu-project-stop-shortcut">Ctrl+Shift+R</span></div></div></div>
<script>document.addEventListener('keydown',function(e){if(e.key==='Escape')document.getElementById('project-pop').classList.remove('o')})</script></body></html>
HTML
}
ch_055() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_055 — needs playwright\n'; return; }
  local d="$SCRATCH/ch055" port srv out os
  rm -rf "$d"; mkdir -p "$d"; _ch055_site "$d"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  read -r port srv <<<"$(_n29_serve "$d")"
  for os in windows mac; do
    ( cd "$d" && TF_APP_PLATFORM=$os tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen main=/ --widths 1280 --themes light \
        --render-wait 1500 --wait 300 --json-out "$d/s-$os.json" --shots-dir "$d/shots" > "$d/s-$os.log" 2>&1 )
  done
  ( cd "$d" && TF_APP_PLATFORM=windows tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen real=/real/ --widths 1280 --themes light \
      --render-wait 1500 --wait 300 --json-out "$d/s-real.json" --shots-dir "$d/shots" > "$d/s-real.log" 2>&1 )
  kill "$srv" 2>/dev/null
  local real; real="$(python3 -c 'import json,re,sys; t=open(sys.argv[1]).read(); print(len(json.loads(t)["screens"]), sorted(set(re.findall(r"has no \\\"(\w+)\\\" item", t))))' "$d/s-real.json" 2>&1)"
  out="$(python3 - "$d" <<'PY' 2>&1
import json, sys
for os_ in ("windows", "mac"):
    t = open(f"{sys.argv[1]}/s-{os_}.json").read()
    print(os_, "stop" if 'has no \\"Stop\\" item' in t else "-", "publish" if 'has no \\"Publish\\" item' in t else "-",
          "note" if '\\"path-note\\" is not on the page' in t else "-")
PY
)"
  grep -q '^windows - publish' <<<"$out" \
    && ok ch_055a "\"Stop Ctrl+Shift+R\" is the mockup's \"Stop ⇧⌘R\"; an item the app lacks (Publish) is still reported" \
    || bad ch_055a "$(tr '\n' '/' <<<"$out")"
  grep -q '^windows .* -$' <<<"$out" && grep -q '^mac .* note$' <<<"$out" \
    && ok ch_055b "a part drawn for the Mac only is not owed on Windows, and is still owed when the app runs on a Mac" \
    || bad ch_055b "$(tr '\n' '/' <<<"$out")"
  [[ "$real" == "1 []" ]] \
    && ok ch_055c "in the markup Chatur's menu bar is made of (shortcut in a child span, Stop greyed, one row with no space before its shortcut) Build, Run and Stop are the mockup's items" \
    || bad ch_055c "screens and items read as missing: $real // $(tail -2 "$d/s-real.log" | tr '\n' '/' | cut -c1-200)"
}

# --- Chatur TF-052, again: three menus read as "opens nothing" after the walk switched the project's branch ----------
# In every Chatur run where the walk's branch clicks really switched branches (phases 3 and 4, 26 and 29 Nov), History,
# Model and Agent then opened nothing; where those clicks only opened a dialog, or there were no branches, they passed.
# Right after a switch the app's menus stopped answering (phase 3: the branch menu itself did not reopen), so the walk
# could not choose the first branch back and graded the next menus in that state. Now a menu that opens nothing is tried
# once more on the screen reopened, a put-back the menu refuses is tried there too, and a menu that still opens nothing
# names the click that came before it. Control: a menu that never opens is still "opens nothing".
_ch052b_site() {   # <dir>
  local d="$1"; mkdir -p "$d/site" "$d/docs/mockups"
  local m='<div data-testid="%s"><button>%s</button><div data-tf-state="popup-open" data-testid="%s-pop" role="menu">%s</div></div>'
  { printf '<!doctype html><html><head><meta charset="utf-8"></head><body><h1 data-testid="title">Workbench</h1>'
    printf "$m" branch Branch branch '<button role="menuitemradio" aria-checked="true">main</button><button role="menuitemradio">feature</button>'
    printf "$m" history History history '<button role="menuitem">One</button>'
    printf "$m" dead Dead dead '<button role="menuitem">One</button>'; printf '</body></html>\n'; } > "$d/docs/mockups/main.html"
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>[role=menu]{display:none}[role=menu].o{display:block}</style></head><body><h1 data-testid="title">Workbench</h1>
<p id="on">on main</p>
<div data-testid="branch"><button onclick="tog('branch-pop')">Branch</button><div role="menu" id="branch-pop" data-testid="branch-pop">
<button role="menuitemradio" id="b-main" onclick="pick('main')">main</button><button role="menuitemradio" id="b-feature" onclick="pick('feature')">feature</button></div></div>
<div data-testid="history"><button onclick="tog('history-pop')">History</button><div role="menu" id="history-pop" data-testid="history-pop"><button role="menuitem" onclick="location.hash='one'">One</button></div></div>
<div data-testid="dead"><button>Dead</button><div role="menu" id="dead-pop" data-testid="dead-pop"></div></div>
<script>var busy=false,b=localStorage.getItem('branch')||'main';
function show(){document.getElementById('on').textContent='on '+b;['main','feature'].forEach(function(x){document.getElementById('b-'+x).setAttribute('aria-checked',x===b)})}
function tog(id){if(busy)return;document.getElementById(id).classList.toggle('o')}
function pick(x){document.getElementById('branch-pop').classList.remove('o');if(x===b)return;b=x;localStorage.setItem('branch',x);busy=true;show()}
document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('[role=menu].o').forEach(function(m){m.classList.remove('o')})});show()</script></body></html>
HTML
}
ch_052b() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_052b — needs playwright\n'; return; }
  local d="$SCRATCH/ch052b" port srv out
  rm -rf "$d"; mkdir -p "$d"; _ch052b_site "$d"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  read -r port srv <<<"$(_n29_serve "$d")"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen main=/ --widths 1280 --themes light \
      --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$srv" 2>/dev/null
  out="$(python3 -c "
import json; j = json.load(open('$d/s.json'))['menus']
print(' '.join(f\"{m['trigger']}={m.get('result') or 'opened'}\" for m in j['menus']))
print(' | '.join(f.get('detail', '') for f in j.get('findings', [])) if isinstance(j.get('findings'), list) else '')
print(next((m.get('note', '') for m in j['menus'] if m['trigger'] == 'history'), ''))" 2>&1)"
  grep -q 'history=opened' <<<"$out" && grep -q 'opened only on the screen reopened, after "Branch › feature"' <<<"$out" \
    && ok ch_052b "a menu that answers nothing right after a branch switch is tried on the reopened screen, and the switch is named" \
    || bad ch_052b "$(tr '\n' '/' <<<"$out")"
  grep -q 'dead=did not open' <<<"$out" \
    && ok ch_052c "a menu that never opens is still 'opens nothing'" || bad ch_052c "$(tr '\n' '/' <<<"$out")"
}
