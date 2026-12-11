# tests/faults/d04b-cases.sh — sourced by tests/faults/run.sh; TrStudio TF-020 of 4 Dec 2026 (its stand-in app is
# started in the background, so it lives in a file of its own). Uses run.sh's ok/bad/note/$SCRATCH/$UTILS/_pw_dir.

# --- TrStudio TF-020: the screen checks had no sign-in on a new machine, and the environment check said READY -----------
# The app's own sign-in settings were not on the new Mac; the browser tests signed in through a dev-session page and
# passed, the screen tools could not, and 76 rows went unmeasured. Now Verify:Login:Script names a module of the
# project's that signs a page in, used by every check that signs in through tf-login.mjs; and tf-verify-env.sh is
# NOT-READY when the sign-in path is set and its user or password is empty. Controls: a module that fails reports why;
# with the user and password filled the environment check says nothing about sign-in.
ts_020() {
  local d="$SCRATCH/d04_020" out out2 out3 port n=0 apid i
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/u"
  printf '{"Verify":{"Login":{"Path":"/login","User":"owner@fx.app","Password":""}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(cd "$d" && bash "$UTILS/tf-verify-env.sh" --check 2>&1)"
  grep -q 'sign-in: Verify:Login:Path is set but Verify:Login:Password is empty' <<<"$out" && grep -q '^NOT-READY' <<<"$out" \
    || { n=$((n+1)); note "env empty password: $(grep -iE 'sign-in|READY' <<<"$out" | tr '\n' '/' | cut -c1-200)"; }
  printf '{"Verify":{"Login":{"Path":"/login","User":"owner@fx.app","Password":"x"}}}\n' > "$d/tests/verify/testsettings.json"
  out="$(cd "$d" && bash "$UTILS/tf-verify-env.sh" --check 2>&1)"
  grep -q 'sign-in' <<<"$out" && { n=$((n+1)); note "env filled: $(grep sign-in <<<"$out")"; }
  if [[ -n "$(_pw_dir)" ]]; then
    cp "$UTILS"/tf-*.mjs "$d/u/"; ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"
    cat > "$d/app.mjs" <<'JS'
import { createServer } from 'node:http'; import { writeFileSync } from 'node:fs';
const page = (b) => '<!DOCTYPE html><html><body>' + b + '</body></html>';
const srv = createServer((q, r) => { r.writeHead(200, { 'Content-Type': 'text/html' });
  if (q.url.startsWith('/dev/session')) return r.end(page('<input id="devtoken"><button data-testid="dev-establish" onclick="sessionStorage.setItem(\'s\', document.getElementById(\'devtoken\').value); location=\'/home\'">Go</button>'));
  r.end(page('<h1 id="who"></h1><script>document.getElementById("who").textContent = sessionStorage.getItem("s") ? "Signed in" : "Sign-in is not set up in this copy"</script>')); });
srv.listen(0, '127.0.0.1', () => writeFileSync(process.argv[2], String(srv.address().port)));
setTimeout(() => process.exit(0), 60000);
JS
    node "$d/app.mjs" "$d/port" & apid=$!
    i=0; while [[ $i -lt 50 && ! -s "$d/port" ]]; do sleep 0.1; i=$((i+1)); done; port="$(cat "$d/port")"
    cat > "$d/tests/verify/sign-in.mjs" <<'JS'
export async function signIn(page, base) {
  await page.goto(base + '/dev/session'); await page.fill('#devtoken', 'tok'); await page.click('[data-testid=dev-establish]');
  await page.waitForURL((u) => !u.pathname.startsWith('/dev/session')); return true;
}
JS
    printf 'export async function signIn() { throw new Error("no token route on this host"); }\n' > "$d/tests/verify/bad-sign-in.mjs"
    cat > "$d/probe.mjs" <<'JS'
import { chromium } from 'playwright'; import { signIn } from './u/tf-login.mjs';
const [base, script] = process.argv.slice(2); const b = await chromium.launch(); const p = await b.newPage();
const r = await signIn(p, { base, script }); await p.goto(base + '/home');
console.log(JSON.stringify({ ok: r.ok, error: r.error || '', who: await p.textContent('#who') })); await b.close();
JS
    out2="$(cd "$d" && node probe.mjs "http://127.0.0.1:$port" tests/verify/sign-in.mjs 2>&1)"
    out3="$(cd "$d" && node probe.mjs "http://127.0.0.1:$port" tests/verify/bad-sign-in.mjs 2>&1)"
    { kill "$apid"; wait "$apid"; } 2>/dev/null
    grep -q '"ok":true.*"who":"Signed in"' <<<"$out2" || { n=$((n+1)); note "script: ${out2:0:200}"; }
    grep -q '"ok":false,"error":"tests/verify/bad-sign-in.mjs: no token route on this host"' <<<"$out3" || { n=$((n+1)); note "bad script: ${out3:0:200}"; }
  else printf 'skipped: ts_020 browser half — needs playwright\n'; fi
  [[ $n -eq 0 ]] && ok ts_020 "the environment check is NOT-READY when the sign-in has no password, and quiet when it has; a project's sign-in module (Verify:Login:Script) signs the checks in, and one that fails says why" \
    || bad ts_020 "$n half or halves wrong"
}
N30_CASES+=(ts_020)

# --- Chatur TF-054: the gate list had no value for a person's own right or wrong on a run ------------------------------
# Chatur writes gate "owner-mark" on a wrong mark and gates_run ["owner-mark"] on a right one. Now the value is in
# SCHEMA.md §3.2 as "not a gate", and tf-metrics.sh counts the marks on a line of their own, out of the first-pass
# rate and the catch distribution. Control: the real acceptance failure beside them is still counted.
ch_054() {
  local d="$SCRATCH/d04_054" T="${TF_REGRESSION_TELEMETRY:-$(dirname "$UTILS")/telemetry}" out
  rm -rf "$d"; mkdir -p "$d/docs/metrics" "$d/.tfcore"
  for s in runs sessions commits misses; do : > "$d/docs/metrics/$s.jsonl"; done
  cat > "$d/docs/metrics/gates.jsonl" <<'JS'
{"kind":"gate","app":"Fx","req_id":"REQ-UI-1","attempt":1,"verdict":"FAIL","gate":"acceptance","gates_run":["acceptance"],"project_type":"live","ts":"2026-11-27T10:00:00Z"}
{"kind":"gate","app":"Fx","req_id":"REQ-UI-2","attempt":1,"verdict":"FAIL","gate":"owner-mark","gates_run":["owner-mark"],"project_type":"live","run_id":"2026-11-27T09:00:00Z","ts":"2026-11-27T10:01:00Z"}
{"kind":"gate","app":"Fx","req_id":"REQ-UI-3","attempt":1,"verdict":"Verified","gate":null,"gates_run":["owner-mark"],"project_type":"live","run_id":"2026-11-27T09:00:00Z","ts":"2026-11-27T10:02:00Z"}
JS
  out="$(bash "$T/tf-metrics.sh" --report "$d" --json 2>/dev/null | python3 -c '
import json, sys
def walk(o):
    if isinstance(o, dict):
        if "owner_marks" in o: yield o
        for v in o.values(): yield from walk(v)
    elif isinstance(o, list):
        for v in o: yield from walk(v)
try: d = json.load(sys.stdin)
except Exception: print("unparsable"); raise SystemExit
for m in walk(d):
    print("%s|%s|%s|%s" % (m["owner_marks"]["n"], m["owner_marks"]["wrong"], ",".join(m["gate_distribution"]), m["reqs_scored"]))' 2>&1)"
  grep -q '^2|1|acceptance|1$' <<<"$out" \
    && ok ch_054 "an owner's own marks are counted on their own line (2, 1 wrong) and kept out of the catch distribution and the REQs scored; the real acceptance failure stays" \
    || bad ch_054 "marks|wrong|gates|scored: ${out:0:200} (want 2|1|acceptance|1)"
}
N30_CASES+=(ch_054)

# --- Chatur TF-056: a sample row was graded on the icon of the app's own, different row --------------------------------
# Chatur's mockup draws step 2 of verify-phase as "step · check" with no icon, marked data-tf-sample; the app opens on
# another process whose step 2 is "owner stops" with an icon, and 15 rows read "app carries an icon the mockup does
# not". Inside a sample box an icon the app adds is now its data's, not a finding. Controls: a sample row drawn (with the same
# text: a row of other text is other data, Chatur TF-062, 10 Dec)
# without the mockup's icon still fails (as ch_005), and an extra icon outside any sample box still fails.
ch_056() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_056 — needs playwright\n'; return; }
  local d="$SCRATCH/d04_056" port srv got n=0
  local I='<svg width="14" height="14" viewBox="0 0 10 10"><circle cx="5" cy="5" r="4"/></svg>' css='<style>body{margin:0;font:14px system-ui}td,p{padding:6px}</style>'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site/p"
  cat > "$d/docs/mockups/p.html" <<HTML
<!doctype html><html><head><meta charset="utf-8">$css</head><body><div data-testid="window"><h1 data-testid="title">Steps</h1>
<table><tbody><tr data-testid="step-1" data-tf-sample><td data-testid="kind-1">$I step · build</td></tr>
<tr data-testid="step-2" data-tf-sample><td data-testid="kind-2">step · check</td></tr></tbody></table>
<p data-testid="legend">Legend</p></div></body></html>
HTML
  cat > "$d/site/p/index.html" <<HTML
<!doctype html><html><head><meta charset="utf-8">$css</head><body><div data-testid="window"><h1 data-testid="title">Steps</h1>
<table><tbody><tr data-testid="step-1"><td data-testid="kind-1">step · build</td></tr>
<tr data-testid="step-2"><td data-testid="kind-2">$I owner stops</td></tr></tbody></table>
<p data-testid="legend">$I Legend</p></div></body></html>
HTML
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$d/"
  port="$(_free_port)"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$d/site" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-mockup-parity.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --screen p=/p/ --widths 1280 --themes light \
      --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  kill "$srv" 2>/dev/null
  got="$(python3 -c "
import json; s = json.load(open('$d/p.json'))['screens'][0]
for f in s['findings']: print(f['key'], '|', f['detail'])" 2>&1)"
  grep -q '^kind-2 .*app carries an icon' <<<"$got" && { n=$((n+1)); note "sample row: app's icon still graded"; }
  grep -q '^kind-1 .*mockup carries an icon here; the app does not' <<<"$got" || { n=$((n+1)); note "control: missing icon in a sample row not reported"; }
  grep -q '^legend .*app carries an icon the mockup does not' <<<"$got" || { n=$((n+1)); note "control: extra icon outside a sample not reported"; }
  [[ $n -eq 0 ]] && ok ch_056 "an icon the app adds inside a sample row is its data, not a finding; a sample row missing the mockup's icon, and an extra icon outside any sample, still fail" \
    || bad ch_056 "$n wrong: $(tr '\n' '/' <<<"$got" | cut -c1-300)"
}
N30_CASES+=(ch_056)

# --- Chatur TF-057: the mockup check measured a screen after other screens' seeds had changed its data ---------------
# Chatur's All projects seed dates six projects as opened; every other screen's seed clears them, and the mockup check
# measured All projects last, reading "not opened". Now tf-mockup-parity runs each listed screen's seed just before it
# measures that screen, and drives a listed route that takes a value when the list gives one. Fixture: screen "all"
# draws opened-1 green (as its mockup) only when its seed ran last, grey otherwise; screen "run" at /run/{Id}/ (Id from the list) has a seed that clears it.
# Control: a seed that fails is reported on the screen.
ch_057() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: ch_057 — needs playwright\n'; return; }
  local d="$SCRATCH/d04_057" port srv got
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site/all" "$d/site/run/r9" "$d/tests/verify/seed" "$d/t"
  local css='<style>body{margin:0;font:14px system-ui}</style>'
  printf '<!doctype html><html><head><meta charset="utf-8">%s</head><body><div data-testid="window"><h1 data-testid="title">All projects</h1><p data-testid="opened-1" style="color:#16a34a">Opened today</p></div></body></html>\n' "$css" > "$d/docs/mockups/all.html"
  printf '<!doctype html><html><head><meta charset="utf-8">%s</head><body><div data-testid="window"><h1 data-testid="title">Run</h1></div></body></html>\n' "$css" > "$d/docs/mockups/run.html"
  printf '<!doctype html><html><head><meta charset="utf-8">%s</head><body><div data-testid="window"><h1 data-testid="title">All projects</h1><p data-testid="opened-1" id="x" style="color:#6b7280">Opened today</p></div><script>fetch("/state.txt",{cache:"no-store"}).then(r=>r.text()).then(t=>{if(t.trim()==="opened")document.getElementById("x").style.color="#16a34a"})</script></body></html>\n' "$css" > "$d/site/all/index.html"
  cp "$d/docs/mockups/run.html" "$d/site/run/r9/index.html"
  printf 'cleared\n' > "$d/site/state.txt"
  printf 'printf "opened\\n" > site/state.txt\n' > "$d/tests/verify/seed/all.sh"
  printf 'printf "cleared\\n" > site/state.txt\n' > "$d/tests/verify/seed/run.sh"
  cat > "$d/t/list.json" <<'JS'
{"route_values":{"Id":"r9"},"screens":[
 {"name":"Run","route":"/run/{Id}/","mockup":"docs/mockups/run.html","seed":"tests/verify/seed/run.sh"},
 {"name":"All projects","route":"/all/","mockup":"docs/mockups/all.html","seed":"tests/verify/seed/all.sh"}]}
JS
  ln -sfn "$(_pw_dir)/node_modules" "$d/node_modules"; cp "$UTILS"/tf-*.mjs "$UTILS/tf-test-guard.sh" "$d/"
  port="$(_free_port)"
  python3 -m http.server "$port" --bind 127.0.0.1 --directory "$d/site" >/dev/null 2>&1 & srv=$!
  _n30_wait_port "$port"
  ( cd "$d" && tf_timeout 300 node tf-mockup-parity.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --list t/list.json --widths 1280 --themes light \
      --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  printf 'exit 4\n' > "$d/tests/verify/seed/all.sh"
  ( cd "$d" && tf_timeout 300 node tf-mockup-parity.mjs --base "http://127.0.0.1:$port" --mockups docs/mockups --list t/list.json --widths 1280 --themes light \
      --json-out "$d/p2.json" > "$d/p2.log" 2>&1 )
  kill "$srv" 2>/dev/null
  got="$(python3 -c "
import json
for f in ('$d/p.json', '$d/p2.json'):
    for s in json.load(open(f))['screens']:
        print(s['screen'], s['route'], s['verdict'], (s.get('seed') or {}).get('ok'), ';'.join(x['key'] for x in s.get('findings', [])))" 2>&1)"
  grep -q '^run /run/r9/ PASS True' <<<"$got" && grep -q '^all /all/ PASS True ' <<<"$got" && grep -q '^all /all/ [A-Z]* False .*opened-1' <<<"$got" \
    && ok ch_057 "each screen's seed runs just before the mockup check measures it (All projects reads opened after the Run screen's seed cleared it), a route's value comes from the list, and a failing seed is reported" \
    || bad ch_057 "$(tr '\n' '/' <<<"$got" | cut -c1-400) — $(tail -2 "$d/p.log" | tr '\n' ' ' | cut -c1-200)"
}
N30_CASES+=(ch_057)
