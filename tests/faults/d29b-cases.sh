# tests/faults/d29b-cases.sh — sourced by tests/faults/run.sh; Chatur's four entries of 29 Dec 2026, TF-066 to TF-069.
# Uses run.sh's ok/bad/$SCRATCH/$UTILS/N30_CASES. Each case fails on the framework of the morning of 29 Dec (TF_OLD_TREE=<folder>
# runs it there) and passes now; each carries a control that reads as before.

_d29b_u() { local u="${TF_OLD_TREE:+$TF_OLD_TREE/.tfcore/utils}"; printf '%s' "${u:-$UTILS}"; }

# --- Chatur TF-069: every job's Mac session used the driver's one default port -------------------------------------------
# openSession() sent no appium:systemPort, so every Mac2 runner on the Mac listened on 10100 and two jobs ended each
# other's sessions; the installed-copy check crashed four times in a row while another job drove the screen. Now the port
# is the project's setting (core-config systemPort, else Verify:Mac:SystemPort), for every session, the boot's first screen included. A click waits while another app's window lies over
# the control, and clicks nothing under it. Controls: a project with no setting sends no port, as before; a
# control nothing covers is clicked at once.
_d29b_appium() {   # <dir>: a stand-in Appium; sessions to sessions.log, clicks to clicks.log, its port in appium.port
  local d="$1"
  cat > "$d/fake.mjs" <<'JS'
import { createServer } from 'node:http';
import { appendFileSync, writeFileSync } from 'node:fs';
const [dir] = process.argv.slice(2);
const srv = createServer((req, res) => {
  let b = ''; req.on('data', (c) => { b += c; });
  req.on('end', () => {
    const send = (v) => { res.writeHead(200, { 'Content-Type': 'application/json' }); res.end(JSON.stringify({ value: v })); };
    if (req.method === 'POST' && req.url === '/session') { appendFileSync(`${dir}/sessions.log`, b + '\n'); return send({ sessionId: 's1', capabilities: {} }); }
    if (req.url.endsWith('/rect')) return send({ x: 100, y: 200, width: 40, height: 20 });
    if (req.url.endsWith('/click')) { appendFileSync(`${dir}/clicks.log`, `${Date.now()}\n`); return send(null); }
    return send(null);
  });
});
srv.listen(0, '127.0.0.1', () => writeFileSync(`${dir}/appium.port`, String(srv.address().port)));
JS
  node "$d/fake.mjs" "$d" >/dev/null 2>&1 & echo $! > "$d/appium.pid"
  local i=0; while [[ $i -lt 50 && ! -s "$d/appium.port" ]]; do sleep 0.1; i=$((i+1)); done
}
_d29b_session() {   # <dir> <url> [click]: opens one session from <dir>, clicks once when asked; prints what happened
  ( cd "$1" && U="$(_d29b_u)/tf-appium.mjs" URL="$2" CLICK="${3:-}" TF_OWNER_SCREEN=0 node --input-type=module -e '
const { openSession } = await import(process.env.U);
const t0 = Date.now();
try {
  const s = await openSession(process.env.URL, { bundleId: "com.fx.tf069" });
  if (process.env.CLICK) await s.click("e1");
  console.log(`done ${Date.now() - t0}`);
} catch (e) { console.log(`threw ${e.message}`); }' 2>&1 | grep -v '^wait ' | tail -1 )
}
ch_069() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: ch_069 — needs node\n'; return; }
  local d="$SCRATCH/ch069" p out said="" caps
  rm -rf "$d"; mkdir -p "$d/a/.tfcore" "$d/b/tests/verify" "$d/c" "$d/e/.tfcore"
  _d29b_appium "$d"; p="$(cat "$d/appium.port")"
  printf 'runtimeVerification:\n  appium:\n    maccatalyst:\n      url: http://127.0.0.1:%s\n      systemPort: 10171\n' "$p" > "$d/a/.tfcore/core-config.yaml"
  printf '{"Verify": {"Mac": {"SystemPort": "10181"}}}\n' > "$d/b/tests/verify/testsettings.json"
  # a: core-config; b: the test settings; c and e: no setting, the project's Appium on 4791 and 4723
  _d29b_session "$d/a" "http://127.0.0.1:$p" >/dev/null; _d29b_session "$d/b" "http://127.0.0.1:$p" >/dev/null
  ( cd "$d/c" && printf 'runtimeVerification:\n  appium:\n    maccatalyst:\n      url: http://localhost:4791\n' > core.yaml )
  mkdir -p "$d/c/.tfcore"; mv "$d/c/core.yaml" "$d/c/.tfcore/core-config.yaml"
  _d29b_session "$d/c" "http://127.0.0.1:$p" >/dev/null
  printf 'runtimeVerification:\n  appium:\n    maccatalyst:\n      url: http://localhost:4723\n' > "$d/e/.tfcore/core-config.yaml"
  _d29b_session "$d/e" "http://127.0.0.1:$p" >/dev/null
  caps="$(python3 -c '
import json, sys
for l in open(sys.argv[1]):
    print(json.loads(l)["capabilities"]["alwaysMatch"].get("appium:systemPort", "none"))' "$d/sessions.log" 2>/dev/null | tr '\n' ' ')"
  [[ "$caps" == "10171 10181 none none " ]] \
    && ok ch_069a "each project's Mac sessions use its own driver port: core-config 10171, else the test settings 10181" \
    || bad ch_069a "the ports sent were: ${caps:-nothing read}"
  [[ "$caps" == *" none " ]] && ok ch_069b "control: a project with no setting sends no port, as before, on Appium port 4791 or 4723" || bad ch_069b "sent: $caps"
  grep -q "systemPort" "$(_d29b_u)/tf-appium.mjs" && ! grep -n "/session'" "$(_d29b_u)"/*.mjs | grep -v "tf-appium.mjs" | grep -q . \
    && ok ch_069c "every Mac session, the boot's first screen included, is opened by openSession(), which sends the port" \
    || bad ch_069c "a session is opened outside openSession(), or openSession() sends no port"
  # the click: covered twice, then free -> clicked after the wait; always covered -> not clicked; never covered -> at once
  printf '#!/bin/bash\nn=$(cat "%s/n" 2>/dev/null || echo 0); echo $((n+1)) > "%s/n"; [ "$n" -lt 2 ] && echo OtherJob; exit 0\n' "$d" "$d" > "$d/cover-twice"
  printf '#!/bin/bash\necho "Terminal"\n' > "$d/cover-always"; printf '#!/bin/bash\nexit 0\n' > "$d/cover-never"; chmod +x "$d"/cover-*
  rm -f "$d/clicks.log"; out="$(TF_MAC_COVER_CMD="$d/cover-twice" TF_LIMIT_MACFRONT=20 _d29b_session "$d/c" "http://127.0.0.1:$p" click)"
  [[ "$out" =~ ^done\ ([0-9]+)$ && ${BASH_REMATCH[1]} -ge 1500 && -s "$d/clicks.log" ]] || said="$said covered twice: '$out';"
  rm -f "$d/clicks.log"; out="$(TF_MAC_COVER_CMD="$d/cover-always" TF_LIMIT_MACFRONT=2 _d29b_session "$d/c" "http://127.0.0.1:$p" click)"
  [[ "$out" == "threw not clicked: Terminal"*"nothing was clicked under it"* && ! -e "$d/clicks.log" ]] || said="$said always covered: '${out:0:160}' clicks: $(wc -l < "$d/clicks.log" 2>/dev/null);"
  [[ -z "$said" ]] && ok ch_069d "a click waits while another window lies over the control, and when it stays there nothing is clicked under it" || bad ch_069d "$said"
  rm -f "$d/clicks.log"; out="$(TF_MAC_COVER_CMD="$d/cover-never" _d29b_session "$d/c" "http://127.0.0.1:$p" click)"
  [[ "$out" =~ ^done\ ([0-9]+)$ && ${BASH_REMATCH[1]} -lt 1500 && -s "$d/clicks.log" ]] \
    && ok ch_069e "control: a control nothing covers is clicked at once" || bad ch_069e "$out"
  kill "$(cat "$d/appium.pid")" 2>/dev/null
  # the screen lock: each run's TMPDIR is its own project's, so two projects held two locks and drove the screen at once
  if [[ "$(uname -s)" == Darwin ]]; then
    local l1 l2 lu; lu="$(_d29b_u)/tf-appium-lock.sh"
    l1="$(env -u TF_APPIUM_LOCK TMPDIR="$d/p1/tmp" bash -c 'source "$1"; printf %s "$TF_APPIUM_LOCK"' _ "$lu")"
    l2="$(env -u TF_APPIUM_LOCK TMPDIR="$d/p2/tmp" bash -c 'source "$1"; printf %s "$TF_APPIUM_LOCK"' _ "$lu")"
    [[ -n "$l1" && "$l1" == "$l2" && "$l1" != "$d"* ]] && ok ch_069f "two projects with their own temporary folders wait for one same Mac screen lock" \
      || bad ch_069f "the two projects' locks: $l1 and $l2"
    # 30 Dec: the shared path once carried a stray backslash, no lock could be written and every Mac start waited forever
    local rc; out="$(cd "$d" && TF_APPIUM_LOCK="$d/no-such-folder/s.lock" tf_timeout 20 bash "$lu" take probe $$ 2>&1)"; rc=$?
    [[ "$l1" != *\\* && -d "$(dirname "$l1")" && $rc -eq 2 && "$out" == *"cannot be written"* ]] \
      && ok ch_069g "the shared lock lies in a folder that exists, and a lock that cannot be written stops the start at once with its reason" \
      || bad ch_069g "lock $l1; unwritable: exit $rc ${out:0:120}"
    mkdir -p "$d/dirlock.lock"; out="$(cd "$d" && TF_APPIUM_LOCK="$d/dirlock.lock" tf_timeout 20 bash "$lu" take probe $$ 2>&1)"; rc=$?
    [[ $rc -eq 2 && "$out" == *"not a plain file"* ]] && ok ch_069h "a folder standing where the screen lock goes stops the start at once with its reason, never a wait without end" \
      || bad ch_069h "a folder at the lock: exit $rc ${out:0:120}"
    mkfifo "$d/pipe.lock"; ln -s /dev/null "$d/null.lock"; local r2 o2
    out="$(cd "$d" && TF_APPIUM_LOCK="$d/pipe.lock" tf_timeout 20 bash "$lu" take probe $$ 2>&1)"; rc=$?
    o2="$(cd "$d" && TF_APPIUM_LOCK="$d/null.lock" tf_timeout 20 bash "$lu" take probe $$ 2>&1)"; r2=$?
    [[ $rc -eq 2 && "$out" == *"not a plain file"* && $r2 -eq 2 && "$o2" == *"not a plain file"* ]] \
      && ok ch_069i "a named pipe or a link standing where the screen lock goes is refused before it is opened, never a hang or a lock that holds nothing" \
      || bad ch_069i "a pipe: exit $rc ${out:0:80}; a link: exit $r2 ${o2:0:80}"
  fi
}

# --- Chatur TF-068: a throw-away test app's settings file could be neither removed nor forgotten -------------------------
# Chatur's debugger test built a small Mac app of its own (com.chatur.tests.macdebugtarget); macOS kept its settings in
# ~/Library/Preferences. Clean-up said "shared preferences: never cleared", the run guard refuses `defaults delete`, and
# the closing check kept the run from ending. Now a test records the id (record prefs <id>) and clean-up removes that
# file when the id carries the project's name, no copy with that id is installed and none runs. Controls: an installed
# app's settings, a running app's and an id that is not the project's are never removed; an unrecorded file stays.
ch_068() {
  local d="$SCRATCH/ch068" out rc u; u="$(_d29b_u)"
  rm -rf "$d"; mkdir -p "$d/fxproj/docs" "$d/fxproj/tests/.artifacts" "$d/prefs" "$d/apps/Fx.app/Contents"
  printf '{"CFBundleIdentifier": "com.fxproj.installed"}' > "$d/inst.json"; plutil -convert xml1 -o "$d/apps/Fx.app/Contents/Info.plist" "$d/inst.json" 2>/dev/null \
    || printf '<?xml version="1.0"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>com.fxproj.installed</string></dict></plist>' > "$d/apps/Fx.app/Contents/Info.plist"
  printf 'x' > "$d/prefs/com.fxproj.tests.before.plist"   # there before its test recorded the id: no proof the test made it
  printf '[{"path": "%s/prefs/com.fxproj.tests.target.plist", "files": 1, "new_folder": false, "found": "2026-12-29T10:05:01Z", "run": "r1"}]' "$d" > "$d/fxproj/tests/.artifacts/outside-writes.json"
  local env=(TF_PREFS_DIR="$d/prefs" TF_INSTALLED_APPS="$d/apps" TF_RUNNING_IDS="com.fxproj.tests.running" TF_RUN_ID="r068")
  for n in com.fxproj.tests.target com.fxproj.installed com.fxproj.tests.running com.fxproj.tests.before; do (cd "$d/fxproj" && env "${env[@]}" python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx record prefs "$n" >/dev/null 2>&1); done
  for n in com.fxproj.tests.target com.fxproj.installed com.fxproj.tests.running com.fxproj.tests.unrecorded; do printf 'x' > "$d/prefs/$n.plist"; done   # the apps ran
  (cd "$d/fxproj" && env "${env[@]}" python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx record prefs com.other.app >/dev/null 2>&1); rc=$?
  out="$(cd "$d/fxproj" && env "${env[@]}" python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx cleanup 2>&1)"
  local plain=0; [[ -e "$d/prefs/com.fxproj.tests.target.plist" ]] && plain=1   # an automatic cleanup removes no settings file
  out="$(cd "$d/fxproj" && env "${env[@]}" python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx cleanup --prefs 2>&1)"
  [[ $plain -eq 1 && ! -e "$d/prefs/com.fxproj.tests.target.plist" ]] && ! grep -q "com.fxproj.tests.target" "$d/fxproj/tests/.artifacts/outside-writes.json" \
    && grep -q "^removed prefs com.fxproj.tests.target" <<<"$out" \
    && ok ch_068a "a recorded throw-away test app's settings file is removed by cleanup --prefs, never by a plain cleanup, and the closing check no longer lists it" \
    || bad ch_068a "$(tr '\n' '/' <<<"$out" | cut -c1-300)"
  [[ -e "$d/prefs/com.fxproj.installed.plist" && -e "$d/prefs/com.fxproj.tests.running.plist" && -e "$d/prefs/com.fxproj.tests.unrecorded.plist" && -e "$d/prefs/com.fxproj.tests.before.plist" && $rc -ne 0 ]] \
    && grep -q "com.fxproj.installed .*installed" <<<"$out" && grep -q "com.fxproj.tests.running .*runs" <<<"$out" && grep -q "com.fxproj.tests.before .*there before" <<<"$out" \
    && out="$(cd "$d/fxproj" && env "${env[@]}" python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx cleanup --quiet --prefs 2>&1; cd "$d/fxproj" && env "${env[@]}" TF_RUNNING_IDS="" python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx left 2>&1; true)" \
    && [[ -e "$d/prefs/com.fxproj.tests.running.plist" ]] && grep -q "LEFT prefs com.fxproj.tests.running .*cleanup --prefs removes it" <<<"$out" \
    && ok ch_068b "control: an installed app's settings, a running app's, a file there before its record, an unrecorded file and an id that is not the project's are never removed; a start or the closing check removes nothing" \
    || bad ch_068b "record other: exit $rc; left: $(ls "$d/prefs" | tr '\n' ' '); $(tr '\n' '/' <<<"$out" | cut -c1-300)"
  # no run marked: two unrelated runs would share the empty id, so nothing is removed
  (cd "$d/fxproj" && env "${env[@]}" TF_RUN_ID= python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx record prefs com.fxproj.tests.norun >/dev/null 2>&1)
  printf 'x' > "$d/prefs/com.fxproj.tests.norun.plist"
  out="$(cd "$d/fxproj" && env "${env[@]}" TF_RUN_ID= python3 "$u/tf-resources.py" --root "$d/fxproj" --app Fx cleanup --prefs 2>&1)"
  [[ -e "$d/prefs/com.fxproj.tests.norun.plist" ]] && grep -q "com.fxproj.tests.norun .*no run is marked" <<<"$out" \
    && ok ch_068c "control: with no run marked nothing is removed, for two unrelated runs would share the empty id" || bad ch_068c "$(tr '\n' '/' <<<"$out" | cut -c1-240)"
}

# --- Chatur TF-067: a put-back left pending stopped the next Mac start, with the wrong reason ----------------------------
# A stopped Mac head whose app did not quit at once left its settings put-back pending (kept.json); the next start raised
# "previous settings restoration unresolved" into /dev/null and exited 2, which was read as "no rung could build". Now the
# start puts the settings back first when no copy of that app runs, and goes on; when one runs it stops with
# NONE kind=settings-pending naming the app. Control: with a copy running nothing is written.
ch_067() {
  local d="$SCRATCH/ch067" out rc u k said67=""; u="$(_d29b_u)"
  rm -rf "$d"; mkdir -p "$d/p/tests/.artifacts/verify/profile-settings" "$d/prefs" "$d/empty"
  k="$d/p/tests/.artifacts/verify/profile-settings"
  _d29b_kept() {
    mkdir -p "$k"; python3 - "$d/prefs/com.fx.app.plist" "$k" <<'PY'
import json, plistlib, sys
f, k = sys.argv[1:]
plistlib.dump({"Theme": "light"}, open(k + "/0.plist", "wb")); plistlib.dump({"Theme": "dark", "Added": 1}, open(f, "wb"))
json.dump([{"file": f, "copy": k + "/0.plist"}], open(k + "/kept.json", "w"))
PY
  }
  _d29b_kept
  out="$(cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="com.fx.app" python3 "$u/tf-profile-watch.py" snapshot 2>&1)"; rc=$?
  local ctl; ctl="$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb")))' "$d/prefs/com.fx.app.plist")"
  [[ $rc -ne 0 && "$out" == *"com.fx.app"*"running"* && "$ctl" == *"dark"* ]] \
    && ok ch_067b "control: while a copy of the app runs the start writes nothing and says which app holds its settings" \
    || bad ch_067b "exit $rc, '${out:0:200}', file $ctl"
  out="$(cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="" python3 "$u/tf-profile-watch.py" snapshot 2>&1)"; rc=$?
  local now; now="$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb")))' "$d/prefs/com.fx.app.plist")"
  [[ $rc -eq 0 && "$now" == "{'Theme': 'light'}" && -f "$d/p/tests/.artifacts/verify/profile-watch.json" ]] \
    && ok ch_067a "a settings put-back left pending is done first when no copy of the app runs, and the start goes on" \
    || bad ch_067a "exit $rc, settings now $now, '${out:0:200}'"
  _d29b_kept
  out="$(cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="com.fx.app" python3 "$u/tf-profile-watch.py" settings-back 2>&1)"
  grep -q "settings put-back pending" "$d/p/tests/.artifacts/outside-writes.json" 2>/dev/null || said67="the waiting put-back is not listed for the closing check;"
  python3 -c 'import plistlib,sys; p=sys.argv[1]; d=plistlib.load(open(p,"rb")); d["Font"]="big"; plistlib.dump(d,open(p,"wb"))' "$d/prefs/com.fx.app.plist"   # the owner, later
  out="$(cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="" python3 "$u/tf-profile-watch.py" snapshot 2>&1)"; rc=$?
  now="$(python3 -c 'import plistlib,sys; print(sorted(plistlib.load(open(sys.argv[1],"rb")).items()))' "$d/prefs/com.fx.app.plist")"
  [[ $rc -eq 0 && "$now" == "[('Font', 'big'), ('Theme', 'light')]" && -z "${said67:-}" ]] && ! grep -q "put-back pending" "$d/p/tests/.artifacts/outside-writes.json" \
    && ok ch_067d "a put-back that had to wait is listed for the closing check, then puts back what the run changed and keeps a setting changed after the run ended" \
    || bad ch_067d "exit $rc, settings $now; ${said67:-} $(cat "$d/p/tests/.artifacts/outside-writes.json" 2>/dev/null | cut -c1-160)"
  # two files: A unchanged, B's backup unreadable, so the put-back fails and both stay; the owner then edits A: the retry keeps it
  python3 - "$d/prefs" "$k" <<'PY'
import json, os, plistlib, sys
p, k = sys.argv[1:]
os.makedirs(k, exist_ok=True)
plistlib.dump({"Theme": "light"}, open(f"{p}/com.fx.a.plist", "wb")); plistlib.dump({"Theme": "light"}, open(f"{k}/0.plist", "wb"))
plistlib.dump({"Size": 2, "Mode": "b"}, open(f"{p}/com.fx.b.plist", "wb"))   # the run changed both
json.dump([{"file": f"{p}/com.fx.a.plist", "copy": f"{k}/0.plist"}, {"file": f"{p}/com.fx.b.plist", "copy": f"{k}/missing.plist"}], open(f"{k}/kept.json", "w"))
PY
  (cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="" python3 "$u/tf-profile-watch.py" settings-back >/dev/null 2>&1)
  python3 -c 'import plistlib,sys; p=sys.argv[1]; plistlib.dump({"Theme": "dark"}, open(p,"wb"))' "$d/prefs/com.fx.a.plist"   # the owner, later
  python3 -c 'import plistlib,sys; plistlib.dump({"Size": 3, "Mode": "b"}, open(sys.argv[1],"wb"))' "$d/prefs/com.fx.b.plist"   # the owner, on B too
  python3 -c 'import plistlib,sys; plistlib.dump({"Size": 1, "Mode": "a"}, open(sys.argv[1],"wb"))' "$k/missing.plist"   # B can be read now
  (cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="" python3 "$u/tf-profile-watch.py" settings-back >/dev/null 2>&1)
  now="$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb")), plistlib.load(open(sys.argv[2],"rb")))' "$d/prefs/com.fx.a.plist" "$d/prefs/com.fx.b.plist")"
  [[ "$now" == "{'Theme': 'dark'} {'Mode': 'a', 'Size': 3}" ]] && ok ch_067e "two settings files put back late: the owner's later edits survive the retry, on the unchanged file and beside a setting of the run's that is put back" \
    || bad ch_067e "after the retry: $now"
  # macOS's settings tool hangs on B at the first look: B is unknown, never read later in its place; A's edit and B's survive
  if [[ "$(uname -s)" == Darwin ]]; then
    rm -rf "$k"; mkdir -p "$k" "$d/slowbin"
    printf '#!/bin/bash\ncase "$*" in *com.fx.b*) sleep 5 ;; esac\nexec /usr/bin/defaults "$@"\n' > "$d/slowbin/defaults"; chmod +x "$d/slowbin/defaults"
    python3 - "$d/prefs" "$k" <<'PY'
import json, plistlib, sys
p, k = sys.argv[1:]
plistlib.dump({"Theme": "light"}, open(f"{p}/com.fx.a.plist", "wb")); plistlib.dump({"Theme": "light"}, open(f"{k}/0.plist", "wb"))
plistlib.dump({"Size": 2}, open(f"{p}/com.fx.b.plist", "wb")); plistlib.dump({"Size": 1}, open(f"{k}/1.plist", "wb"))
json.dump([{"file": f"{p}/com.fx.a.plist", "copy": f"{k}/0.plist"}, {"file": f"{p}/com.fx.b.plist", "copy": f"{k}/1.plist"}], open(f"{k}/kept.json", "w"))
PY
    (cd "$d/p" && PATH="$d/slowbin:$PATH" TF_DEFAULTS_TIMEOUT=1 TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="" python3 "$u/tf-profile-watch.py" settings-back >/dev/null 2>&1)
    python3 -c 'import plistlib,sys; plistlib.dump({"Theme": "dark"}, open(sys.argv[1],"wb")); plistlib.dump({"Size": 3}, open(sys.argv[2],"wb"))' "$d/prefs/com.fx.a.plist" "$d/prefs/com.fx.b.plist"
    out="$(cd "$d/p" && TF_PROFILE_ROOTS="$d/empty" TF_RUNNING_IDS="" python3 "$u/tf-profile-watch.py" settings-back 2>&1)"
    now="$(python3 -c 'import plistlib,sys; print(plistlib.load(open(sys.argv[1],"rb")), plistlib.load(open(sys.argv[2],"rb")))' "$d/prefs/com.fx.a.plist" "$d/prefs/com.fx.b.plist")"
    [[ "$now" == "{'Theme': 'dark'} {'Size': 3}" && -f "$k/kept.json" ]] \
      && ok ch_067f "a settings tool that hangs on one file leaves that file unknown, not read again later: the owner's later edits survive and it is left for a person" \
      || bad ch_067f "after the retry: $now; ${out:0:160}"
  fi
  if command -v node >/dev/null 2>&1 && declare -F _n30_mac_fx >/dev/null; then
    local m; m="$(_n30_mac_fx ch067c)"; mkdir -p "$m/tests/.artifacts/verify/profile-settings"; k="$m/tests/.artifacts/verify/profile-settings"; d="$m"; mkdir -p "$d/prefs"
    _d29b_kept
    out="$(TF_RUNNING_IDS="com.fx.app" TF_PROFILE_ROOTS="$m/empty" _n30_mboot "$m")"; _n30_mdone "$m"
    grep -q '^NONE head=maccatalyst kind=settings-pending reason=.*com.fx.app' <<<"$out" && [[ ! -e "$m/dotnet.log" ]] \
      && ok ch_067c "the Mac start names the real cause, NONE kind=settings-pending with the app, and builds nothing" \
      || bad ch_067c "$(grep -E '^(BOOTED|NONE|NOT-RUN)' <<<"$out" | head -2 | cut -c1-200)"
  fi
}

# --- Chatur TF-066: a verified row never named the machine it was checked on ---------------------------------------------
# Chatur's REQ-NFR-004 asks each verdict to read "[REQ-xxx] Mac: <verdict>; Windows: <verdict>"; the remark said
# "verify: PASS — …" and no setting could change it. Now a project may set verifyRemark.form: machine. The remark names
# the row, this machine and its head, and carries the other machine's part from the row's earlier remark. A pass on one
# machine keeps a row Verified on that machine only. Control: with no setting the remark reads as before.
_d29b_fx66() {   # <dir> [machine]
  local d="$1" v="$1/tests/.artifacts/verify"
  rm -rf "$d"; mkdir -p "$d/docs" "$v" "$d/.tfcore"
  printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-FN-001 | Saves | Implemented | 75% | Windows: REQ-NFR-023 | |' \
    '| REQ-FN-002 | Loads | Verified | 100% | 2026-12-01 verify: [REQ-FN-002] Mac: PASS (web head); Windows: not checked here — loads | |' \
    '| REQ-FN-003 | Sends | Verified | 100% | 2026-12-01 verify: [REQ-FN-003] Windows: PASS (Windows head); Mac: not checked here — sends | |' > "$d/docs/Fx-Checklist.md"
  [[ "${2:-}" == machine ]] && printf 'verifyRemark:\n  form: machine\n' > "$d/.tfcore/core-config.yaml"
  python3 - "$v" "$d/docs/Fx-Checklist.md" <<'PY2'
import json, sys
v, cl = sys.argv[1:]
rows = []
for line in open(cl, encoding="utf-8"):
    c = [x.strip() for x in line.split("|")[1:-1]]
    if c and c[0].startswith("REQ-"):
        rows.append({"id": c[0], "class": "FN", "title": c[1], "status_raw": c[2], "pct": int(c[3].rstrip("%")), "remarks": c[4],
                     "screen": "", "route": "", "mockup": "", "perf_budget": ""})
json.dump({"app": "Fx", "scope": "all", "checklist": "docs/Fx-Checklist.md", "rows": rows, "screens": []}, open(f"{v}/list.json", "w"))
json.dump({"reqs": {"REQ-FN-001": {"result": "PASS", "tests": ["REQ-FN-001 saves"], "skipped": [], "passed": 1, "failed": 0}}}, open(f"{v}/tests.json", "w"))
json.dump({"head": "web", "mode": "base", "url": "http://localhost:1", "rung": "dotnet", "reason": "", "reason_kind": "", "platform": "macos"}, open(f"{v}/boot.json", "w"))
PY2
}
ch_066() {
  local d="$SCRATCH/ch066" u c; u="$(_d29b_u)"
  _d29b_fx66 "$d" machine
  (cd "$d" && bash "$u/tf-verify-verdict.sh" Fx --apply >/dev/null 2>&1); c="$d/docs/Fx-Checklist.md"
  grep -q '^| REQ-FN-001 | Saves | Verified | 100% | [0-9-]* verify: \[REQ-FN-001\] Mac: PASS (web head); Windows: REQ-NFR-023 — ' "$c" \
    && grep -q '^| REQ-FN-002 | Loads | Verified |' "$c" && grep -q '^| REQ-FN-003 | Sends | Needs re-verify |' "$c" \
    && ok ch_066a "with verifyRemark.form machine the remark names the row, the machine and its head, keeps the other machine's part, and a pass on one machine keeps a row Verified there only" \
    || bad ch_066a "$(grep '^| REQ-FN' "$c" | cut -c1-170 | tr '\n' '/')"
  # the same checklist, now verified on Windows with no Windows test for REQ-FN-001: the Mac pass is kept as Mac's and proves nothing here
  python3 -c 'import json,sys; v=sys.argv[1]; b=json.load(open(v+"/boot.json")); b["platform"]="wsl"; json.dump(b,open(v+"/boot.json","w")); json.dump({"reqs": {}}, open(v+"/tests.json","w"))
import re; rows=[]
for line in open(sys.argv[2], encoding="utf-8"):
    c=[x.strip() for x in line.split("|")[1:-1]]
    if c and c[0].startswith("REQ-"): rows.append({"id": c[0], "class": "FN", "title": c[1], "status_raw": c[2], "pct": int(c[3].rstrip("%")), "remarks": c[4], "screen": "", "route": "", "mockup": "", "perf_budget": ""})
l=json.load(open(v+"/list.json")); l["rows"]=rows; json.dump(l, open(v+"/list.json","w"))' "$d/tests/.artifacts/verify" "$c"
  (cd "$d" && bash "$u/tf-verify-verdict.sh" Fx --apply >/dev/null 2>&1)
  grep -q '^| REQ-FN-001 | Saves | Needs re-verify | [0-9]*% | [0-9-]* verify: \[REQ-FN-001\] Mac: PASS (web head); Windows: not measured (web head) — ' "$c" \
    && ok ch_066d "a Windows run after a Mac run keeps the Mac pass as Mac's, and that pass does not keep the row Verified on Windows" \
    || bad ch_066d "$(grep '^| REQ-FN-001' "$c" | cut -c1-200)"
  _d29b_fx66 "$d" machine; python3 -c 'import json,sys; p=sys.argv[1]; b=json.load(open(p)); b["platform"]="wsl"; json.dump(b,open(p,"w"))' "$d/tests/.artifacts/verify/boot.json"
  (cd "$d" && bash "$u/tf-verify-verdict.sh" Fx --apply >/dev/null 2>&1)
  grep -q '^| REQ-FN-001 | Saves | Verified | 100% | [0-9-]* verify: \[REQ-FN-001\] Mac: not checked here; Windows: PASS (web head) — ' "$c" \
    && grep -q '^| REQ-FN-002 | Loads | Needs re-verify |' "$c" \
    && ok ch_066c "a run on Windows keeps Mac first, as the convention reads, and a Mac pass does not keep a row Verified there" \
    || bad ch_066c "$(grep '^| REQ-FN-00[12]' "$c" | cut -c1-170 | tr '\n' '/')"
  _d29b_fx66 "$d"
  (cd "$d" && bash "$u/tf-verify-verdict.sh" Fx --apply >/dev/null 2>&1)
  grep -q '^| REQ-FN-001 | Saves | Verified | 100% | [0-9-]* verify: PASS — ' "$d/docs/Fx-Checklist.md" \
    && ok ch_066b "control: with no setting the remark reads as before" || bad ch_066b "$(grep '^| REQ-FN-001' "$d/docs/Fx-Checklist.md" | cut -c1-200)"
}

N30_CASES+=(ch_066 ch_067 ch_068 ch_069)
