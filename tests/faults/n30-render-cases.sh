# tests/faults/n30-render-cases.sh — sourced by tests/faults/run.sh. Two screen-check faults of 29 and 30 Nov 2026,
# both on a desktop head reached over its DevTools address (--cdp), both proved here on a headless Chromium that
# stands in for the app's web view. Each case fails on the scripts of 30 Nov morning and passes now.

# A headless Chromium with a DevTools port, on a page served by a fixture server that answers every path with
# one page (an app's router draws the screen). Prints "<server pid> <browser pid> <cdp url>"; empty on failure.
_n30_head() {   # <dir> <page file>
  local d="$1" port cport exe i=0
  # an address under /slow answers after a second, as an app's sign-in redirect does
  printf 'import http.server,sys,time\nclass H(http.server.SimpleHTTPRequestHandler):\n    def log_message(self,*a): pass\n    def translate_path(self,p):\n        if p.startswith("/slow"): time.sleep(1)\n        return sys.argv[2]\nhttp.server.ThreadingHTTPServer(("127.0.0.1",int(sys.argv[1])),H).serve_forever()\n' > "$d/serve.py"
  port="$(_free_port)"; cport="$(_free_port)"
  python3 "$d/serve.py" "$port" "$2" >/dev/null 2>&1 & local srv=$!
  exe="$(cd "$d" && node -e "import('playwright').then(p=>console.log(p.chromium.executablePath()))" 2>/dev/null)"
  [[ -x "$exe" ]] || { kill "$srv" 2>/dev/null; return; }
  "$exe" --headless=new --no-sandbox --remote-debugging-port="$cport" --user-data-dir="$d/profile" "http://127.0.0.1:$port/" >/dev/null 2>&1 & local br=$!
  while [[ $i -lt 30 ]] && ! curl -s -m 2 "http://127.0.0.1:$cport/json/version" | grep -q webSocketDebuggerUrl; do sleep 1; i=$((i+1)); done
  sleep 1
  printf '%s %s http://127.0.0.1:%s' "$srv" "$br" "$cport"
}

# --- AstroLyfe TF-066: on a desktop head the screen check's own seed run made its next screen "unreachable" ----------
# AstroLyfe's seed for Reading desk signs in through the app's one page, over the same DevTools address the check is
# attached to. The check ran the seed with spawnSync, so its own connection read nothing while the seed moved the page;
# the navigation's events were read after the seed ended, and the next call on the page used a context that was gone:
# "could not open /Reading/15: page.evaluate: Execution context was destroyed", graded UNREACHABLE. Now the seed runs
# while the check keeps reading the page, the page is let settle afterwards, and an opening that still meets a destroyed
# context is tried once more. Control: a screen with no seed, and one whose seed does not move the page, read as before.
as_066() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_066 — needs playwright\n'; return; }
  local d="$SCRATCH/as066" head srv br cdp out s
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/seed"
  for s in plain calm seeded; do printf '<!doctype html><html><body><h1 data-testid="%s-title">%s</h1><p data-testid="%s-body">Body</p></body></html>\n' "$s" "$s" "$s" > "$d/docs/mockups/$s.html"; done
  cat > "$d/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:16px}</style></head><body><div id="root"></div><script>
var hop=/^\/slow-(\d)$/.exec(location.pathname);if(hop)location.replace(+hop[1]<5?'/slow-'+(+hop[1]+1):'/home');
function draw(){var n=location.pathname.replace(/\W/g,'')||'home';document.getElementById('root').innerHTML='<h1 data-testid="'+n+'-title">'+n+'</h1><p data-testid="'+n+'-body">Signed in: '+(localStorage.getItem('who')||'nobody')+'</p>';}
addEventListener('popstate',draw);draw();
</script></body></html>
HTML
  # the seed signs in through the page, as AstroLyfe's does: opens the sign-in page and signs in; the app then goes
  # through its sign-in redirects (five slow hops, about 5 s) to Home, after the seed has ended
  cat > "$d/seed/drive.mjs" <<'JS'
import { chromium } from 'playwright';
const b = await chromium.connectOverCDP(process.env.TF_BASE);
const p = b.contexts()[0].pages()[0];
if (process.argv[2] === 'signin') {
  await p.goto(new URL('/signin', p.url()).href);
  await p.evaluate(() => localStorage.setItem('who', 'test user 1'));
  await p.evaluate(() => { location.href = '/slow-1'; });
} else await p.evaluate(() => localStorage.setItem('seen', '1'));
process.exit(0);
JS
  printf '#!/usr/bin/env bash\ncd "$(dirname "$0")/.." && node seed/drive.mjs signin\n' > "$d/seed/seeded.sh"
  printf '#!/usr/bin/env bash\ncd "$(dirname "$0")/.." && node seed/drive.mjs calm\n' > "$d/seed/calm.sh"
  printf '{"screens":[{"name":"plain","route":"/plain","mockup":"docs/mockups/plain.html"},{"name":"calm","route":"/calm","mockup":"docs/mockups/calm.html","seed":"seed/calm.sh"},{"name":"seeded","route":"/seeded","mockup":"docs/mockups/seeded.html","seed":"seed/seeded.sh"}]}\n' > "$d/list.json"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$UTILS/tf-test-guard.sh" "$d/"
  head="$(_n30_head "$d" "$d/index.html")"
  [[ -n "$head" ]] || { bad as_066 "no headless Chromium with a DevTools port could be started"; return; }
  read -r srv br cdp <<<"$head"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --cdp "$cdp" --list list.json --widths 1280 --themes light --no-menus --render-wait 1500 \
      --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  kill "$br" "$srv" 2>/dev/null; wait "$br" 2>/dev/null
  out="$(python3 -c "
import json
for s in json.load(open('$d/s.json'))['screens']:
    print(s['name'], s['render'], (s.get('seed') or {}).get('ok'), '|'.join(f['detail'][:90] for w in s['widths'] for f in w.get('findings', [])))" 2>&1)"
  grep -q '^seeded OK True' <<<"$out" \
    && ok as_066a "a seed that signs in through the attached page, moving it six times, leaves its screen graded, not unreachable" \
    || bad as_066a "the seeded screen: $(grep '^seeded' <<<"$out" | cut -c1-240) $(grep -m1 -i 'error' "$d/s.log" | cut -c1-120)"
  grep -q '^plain OK None $' <<<"$out" && grep -q '^calm OK True $' <<<"$out" \
    && ok as_066b "a screen with no seed, and one whose seed does not move the page, are graded as before" \
    || bad as_066b "the control screens: $(grep -E '^(plain|calm)' <<<"$out" | tr '\n' '|' | cut -c1-240)"
}


# --- Sevak TF-062: window sizes with a pixel ratio were recorded as applied on a desktop head, and were not ----------
# On Sevak's Windows head (29 Nov) "950x546@1.5,1695x894@1.5" were written "applied": "size and ratio" in screens.json,
# while the page still showed the 390 px layout the run had measured just before; the 390 layout was then graded as 950
# and 1695 ("anchored control nav-today is not on the page" on every shell screen). applySize sent the size and ratio
# on a new DevTools session of its own and took the call's success for the page's answer. Now the size is set through
# Playwright first and the ratio after it, the page's own innerWidth, innerHeight and devicePixelRatio are read back, and
# a size the page did not take is written "not applied" and measured at no screen. Control: a ratio-1 size is "size".
sv_062() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: sv_062 — needs playwright\n'; return; }
  local d="$SCRATCH/sv062" head srv br cdp out
  rm -rf "$d"; mkdir -p "$d/docs/mockups"
  # the app draws its wide navigation only in a window wider than 600 px, as Sevak's shell draws nav-today
  local css='<style>body{margin:0;font:14px system-ui}nav{display:flex;gap:8px;padding:8px}@media (max-width:600px){.wide{display:none}}</style>'
  printf '<!doctype html><html><head><meta charset="utf-8">%s</head><body><nav><a data-testid="nav-today" class="wide" href="#">Today</a><a data-testid="nav-menu" href="#">Menu</a></nav><h1 data-testid="today-title">Today</h1></body></html>\n' "$css" > "$d/docs/mockups/today.html"
  printf '<!doctype html><html><head><meta charset="utf-8">%s</head><body><div id="root"></div><script>function draw(){var wide=innerWidth>600?'"'"'<a data-testid="nav-today" href="#">Today</a>'"'"':"";document.getElementById("root").innerHTML=location.pathname==="/today"?"<nav>"+wide+'"'"'<a data-testid="nav-menu" href="#">Menu</a></nav><h1 data-testid="today-title">Today</h1>'"'"':"<p>Home</p>";}addEventListener("popstate",draw);addEventListener("resize",draw);draw();</script></body></html>\n' "$css" > "$d/index.html"
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  head="$(_n30_head "$d" "$d/index.html")"
  [[ -n "$head" ]] || { bad sv_062 "no headless Chromium with a DevTools port could be started"; return; }
  read -r srv br cdp <<<"$head"
  # (1) through tests/faults/cdp-proxy.py, which keeps the window size Playwright's own session set, as the web view did;
  # (2) on the Chromium directly, which takes a size from any session
  local pport; pport="$(_free_port)"
  python3 "$ROOT/tests/faults/cdp-proxy.py" "$pport" "${cdp##*:}" >/dev/null 2>&1 & local px=$!
  local i=0; while [[ $i -lt 20 ]] && ! curl -s -m 2 "http://127.0.0.1:$pport/json/version" | grep -q webSocketDebuggerUrl; do sleep 0.5; i=$((i+1)); done
  local run
  for run in view direct; do
    local at="$cdp"; [[ "$run" == view ]] && at="http://127.0.0.1:$pport"
    ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --cdp "$at" --mockups docs/mockups --screen today=/today --widths 1280,390 --sizes "950x546@1.5,1100x700" \
        --themes light --no-menus --render-wait 1000 --json-out "$d/$run.json" --shots-dir "$d/shots-$run" > "$d/$run.log" 2>&1 )
  done
  kill "$px" "$br" "$srv" 2>/dev/null; wait "$br" 2>/dev/null
  out="$(python3 - "$d" <<'PY' 2>&1
import json, sys
d = sys.argv[1]
for run in ("view", "direct"):
    try: j = json.load(open(f"{d}/{run}.json"))
    except Exception as e: print(run, "no-json", e); continue
    for z in j["sizes"]:
        p = z.get("page") or {}
        print(run, "size", z["w"], "taken" if p and (p.get("w"), p.get("h"), p.get("dpr")) == (z["w"], z["h"], z["dpr"]) else "page=%s" % (p or "unread"),
              "|", z.get("applied"))
    for s in j["screens"]:
        for w in s["widths"]: print(run, "width", w["width"], w.get("render"))
PY
)"
  # (a) the web view: the ratio size is either really shown (read back) and graded, or "not applied" and graded at no screen
  if grep -q '^view size 950 taken | size and ratio$' <<<"$out"; then
    grep -q '^view width 950 OK$' <<<"$out" && ok sv_062a "a 950x546@1.5 size the page really shows is graded at 950" \
      || bad sv_062a "the size was shown yet graded wrong: $(grep '^view' <<<"$out" | tr '\n' '|' | cut -c1-260)"
  elif grep -q '^view size 950 page=.*| not applied: the page shows 950x546 at ratio 1, not 950x546 at ratio 1.5' <<<"$out" && ! grep -q '^view width 950 ' <<<"$out"; then
    ok sv_062a "where the web view keeps Playwright's size, 950x546@1.5 is written \"not applied\" with what the page shows, and no screen is graded at it"
  else
    bad sv_062a "a size the page did not show was recorded or graded as that size: $(grep '^view' <<<"$out" | tr '\n' '|' | cut -c1-300)"
  fi
  # (b) control: ratio-1 sizes are "size" as before and graded; (c) a Chromium that takes the ratio is graded at it
  grep -q '^view size 1100 .* | size$' <<<"$out" && grep -q '^view size 1280 .* | size$' <<<"$out" && grep -q '^view width 1100 OK$' <<<"$out" && grep -q '^direct width 1100 OK$' <<<"$out" \
    && ok sv_062b "ratio-1 sizes (1280, 390, 1100x700) are written \"size\" as before and graded" \
    || bad sv_062b "a ratio-1 size changed: $(grep -E ' (1100|1280)' <<<"$out" | tr '\n' '|' | cut -c1-300)"
  grep -q '^direct size 950 taken | size and ratio$' <<<"$out" && grep -q '^direct width 950 OK$' <<<"$out" \
    && ok sv_062c "on a browser that takes it, 950x546@1.5 is read back as shown, written \"size and ratio\" and graded" \
    || bad sv_062c "the ratio size on a browser that takes it: $(grep ' 950' <<<"$out" | grep '^direct' | tr '\n' '|' | cut -c1-300)"
}

N30_CASES+=(as_066 sv_062)
