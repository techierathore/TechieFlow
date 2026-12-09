# tests/faults/d05-cases.sh — sourced by tests/faults/run.sh; the cases of 5 Dec 2026 (the owner's job of that morning:
# the stop check acts on the stop, TrStudio TF-021 and TF-022). Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES.

# --- owner, 5 Dec 2026: a stopped run names what stopped it, whatever the entry's Blocks mark ----------------------------
# TF-072 was marked "Blocks: no" while it stopped a verify; the gate of 4 Dec acted on "Blocks: yes" only. Now an open
# entry the closing message ties to a stop must be in its first line, in a file of any age; a message that tells of a
# stop while a feedback file written this turn holds open entries it does not name is asked which one. Controls: the
# first line naming it; an entry filed with "Blocks: no" in a message that tells of no stop; the TechieFlow repository.
stopped_first_05() {
  local d="$SCRATCH/d05_sf" g="$UTILS/tf-feedback-gate.py" r=() err1 err4
  rm -rf "$d"; mkdir -p "$d/docs" "$d/.tfcore/.session"
  printf '{}' > "$d/.tfcore/.session/claude-code.json"; touch -t 202601010000 "$d/.tfcore/.session/claude-code.json"
  printf '# Ax\n\n## Entries\n\n### TF-072 — the list refuses a kept database\n\n- **Status:** open\n- **Blocks:** no\n' > "$d/docs/Ax-TechieFlow-Feedback.md"
  touch -t 202512010000 "$d/docs/Ax-TechieFlow-Feedback.md"      # filed days before, not written this turn
  _sf() { TF_HOOK_INPUT="$(python3 -c 'import json,sys; print(json.dumps({"last_assistant_message": sys.argv[1]}))' "$1")" python3 "$g" --root "$d" 2>"$SCRATCH/sf.err"; }
  _sf $'Build done: 84 of 87 rows built.\nThe verify graded no row: TF-072 (Blocks: no) stopped it at the database check.'; r+=($?); err1="$(cat "$SCRATCH/sf.err")"
  _sf $'Stopped by TF-072 (Ax-TechieFlow-Feedback.md): the verify graded no row.\nDetails follow.'; r+=($?)
  _sf $'Build done: all 87 rows verified.\nFiled TF-072 (Blocks: no) about the list wording.'; r+=($?)
  printf '\n### TF-073 — a wording slip\n\n- **Status:** open\n- **Blocks:** no\n' >> "$d/docs/Ax-TechieFlow-Feedback.md"   # written this turn
  _sf $'Build done.\nThe verify stopped at row 12.'; r+=($?); err4="$(cat "$SCRATCH/sf.err")"
  _sf $'Build done.\nThe verify stopped at row 12 on a test of ours.\nTF-073 is a wording slip, filed on the way.'; r+=($?)
  mkdir -p "$d/scripts"; : > "$d/scripts/tf-upstream-feedback.py"
  _sf $'Build done: 84 of 87 rows built.\nThe verify graded no row: TF-072 (Blocks: no) stopped it at the database check.'; r+=($?)
  [[ "${r[*]}" == "2 0 0 2 0 0" ]] && grep -q 'Stopped by TF-072 (Ax-TechieFlow-Feedback.md)' <<<"$err1" && grep -q 'whatever the entry' <<<"$err1" \
    && grep -q 'TF-073 (Ax-TechieFlow-Feedback.md)' <<<"$err4" \
    && ok stopped_first_05 "an entry the message ties to a stop must lead the first line though marked Blocks: no and filed days before; a stop with an unnamed entry filed this turn is asked about; a filing that stopped nothing, and the TechieFlow repository, pass" \
    || bad stopped_first_05 "exits ${r[*]} (want 2 0 0 2 0 0): ${err1:0:160} // ${err4:0:160}"
}
N30_CASES+=(stopped_first_05)

# --- TrStudio TF-021: the session-start sweep took part of a Mac build's unpacked files, and every build failed MT7091 ----
# tests/.artifacts/build/obj/…/onnxruntime.xcframework.zip/ holds files unpacked with the archive's own old dates; the
# sweep deleted them one by one while the build's stamp beside them was new, so the build never unpacked them again.
# Now a bin/ or obj/ under the sweep roots goes whole or stays whole. Controls: an obj/ whose every file is old goes,
# whole; an old loose log still goes.
ts_021() {
  local d="$SCRATCH/d05_021" o="tests/.artifacts/build/obj"
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/$o/App/debug/onnx.xcframework.zip/onnx.framework" "$d/tests/.artifacts/old-build/obj/Old/debug" "$d/tests/.artifacts/logs"
  printf 'bin\n' > "$d/$o/App/debug/onnx.xcframework.zip/onnx.framework/onnx"; printf 'x\n' > "$d/$o/App/debug/unpack.stamp"
  printf 'old\n' > "$d/tests/.artifacts/old-build/obj/Old/debug/a.dll"; printf 'log\n' > "$d/tests/.artifacts/logs/old.log"
  touch -t 202401010000 "$d/$o/App/debug/onnx.xcframework.zip/onnx.framework/onnx" "$d/tests/.artifacts/logs/old.log"
  find "$d/tests/.artifacts/old-build/obj" -exec touch -t 202401010000 {} +      # a stale build: its folders are as old as its files
  printf 'appSize: S\n' > "$d/.tfcore/core-config.yaml"
  printf '{}' | CLAUDE_PROJECT_DIR="$d" TF_SWEEP_FORCE=1 bash "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/sweep-artifacts.sh" >/dev/null 2>&1
  [[ -f "$d/$o/App/debug/onnx.xcframework.zip/onnx.framework/onnx" && -f "$d/$o/App/debug/unpack.stamp" && ! -e "$d/tests/.artifacts/old-build/obj" && ! -f "$d/tests/.artifacts/logs/old.log" ]] \
    && ok ts_021 "an old unpacked file inside a build's obj/ with a new stamp beside it survives the sweep; an obj/ all old goes whole; an old loose log still goes" \
    || bad ts_021 "unpacked: $([[ -f "$d/$o/App/debug/onnx.xcframework.zip/onnx.framework/onnx" ]] && echo kept || echo DELETED); all-old obj: $([[ -e "$d/tests/.artifacts/old-build/obj" ]] && echo KEPT || echo gone); loose log: $([[ -f "$d/tests/.artifacts/logs/old.log" ]] && echo KEPT || echo gone)"
}
N30_CASES+=(ts_021)

# --- TrStudio TF-022: a run installed the built app into /Applications once, and was refused the second time -----------
# The answer of TF-016 stands (a run writes nothing outside the project; the owner installs with the line the refusal
# gives). The fault was the first install getting through: `ls -d …; ditto <app> /Applications/X.app 2>&1 | tail -2`.
# The guard read the 2 and the 1 of 2>&1 as arguments, so ditto's last argument was "1". Controls: the same command
# into tests/.artifacts, and the redirects a run uses every day (>&2, 2>/dev/null, >& a file inside), go through.
ts_022() {
  local g="${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/guard-run.sh" d="$SCRATCH/d05_022" r=() c
  rm -rf "$d"; mkdir -p "$d/.tfcore" "$d/bin/Fx.app"
  for c in "ls -d /Applications/Fx.app 2>&1; ditto $d/bin/Fx.app /Applications/Fx.app 2>&1 | tail -2" 'ditto bin/Fx.app /Applications/Fx.app 2>&1' \
           'cp a b >& /Applications/x.log' 'ditto bin/Fx.app tests/.artifacts/Fx.app 2>&1 | tail -2' 'echo hi >&2' 'ls 2>/dev/null' 'cp a b >& tests/.artifacts/x.log'; do
    python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","tool_input":{"command":sys.argv[1]},"cwd":sys.argv[2]}))' "$c" "$d" \
      | (cd "$d" && CLAUDE_PROJECT_DIR="$d" bash "$g" >/dev/null 2>&1); r+=($?)
  done
  [[ "${r[*]}" == "2 2 2 0 0 0 0" ]] \
    && ok ts_022 "an install into /Applications behind 2>&1 | tail, or >&, is refused; the same into tests/.artifacts and everyday redirects go through" \
    || bad ts_022 "exits ${r[*]} (want 2 2 2 0 0 0 0)"
}
N30_CASES+=(ts_022)

# --- TF-073 (owner, 5 Dec 2026): a second copy of the app in /Applications took the Mac session -------------------------
# With the same bundle id installed in /Applications, mac2 resolved a session named by bundle id to that copy, found no
# process ("Application does not have a process ID") and timed out after 240 s, while the built copy the boot opened ran.
# Now (a) the session names the built .app, with the bundle id beside it and noReset (mac2 activates, never relaunches),
# and asks for the runner's lines (showServerLogs); (b) the boot's stop quits the built copy by its pid, never by bundle
# id; (c) Accessibility is named only when the runner says access was refused; (d) tf-screen.sh off wins over
# TF_OWNER_SCREEN=1. Controls: no .app given still goes by bundle id; a refusal still names Accessibility; on, again.
ts_073() {
  command -v node >/dev/null 2>&1 || { printf 'skipped: ts_073 — needs node\n'; return; }
  local d="$SCRATCH/d05_073" out o2 o3 o4 o5 hc="$UTILS/tf-mac-host-check.sh"; rm -rf "$d"; mkdir -p "$d/bin" "$d/set" "$d/p/.tfcore/.session" "$d/p/tests/.artifacts/verify"
  printf '#!/usr/bin/env bash\necho 4242\n' > "$d/bin/pgrep"; printf '#!/usr/bin/env bash\necho com.fx.app\n' > "$d/bin/plutil"
  printf '#!/usr/bin/env bash\nprintf "  501 /Applications/Fx.app/Contents/MacOS/Fx --library test-verify\\n  4242 /Apps/Fx.app/Contents/MacOS/Fx --library test-verify\\n"\n' > "$d/bin/ps"
  printf '#!/usr/bin/env bash\nprintf "%%s\\n" "$*" >> "%s/osa.log"\n' "$d" > "$d/bin/osascript"; chmod +x "$d/bin/"*
  cat > "$d/s.mjs" <<'JS'
const calls = [];
globalThis.fetch = async (url, opt = {}) => { calls.push({ url, body: opt.body ? JSON.parse(opt.body) : null });
  return new Response(JSON.stringify({ value: url.endsWith('/session') ? { sessionId: 's1' } : null }), { status: 200 }); };
const { openSession } = await import(process.argv[2]);
try { await openSession('http://127.0.0.1:1', JSON.parse(process.argv[3])); console.log(JSON.stringify(calls.find((x) => x.url.endsWith('/session')).body.capabilities.alwaysMatch)); }
catch (e) { console.log(JSON.stringify({ error: e.message, posted: calls.length })); }
JS
  local L='{"launch_args":["--library","test-verify"],"needs_args":true}'; printf '%s\n' "$L" > "$d/boot.json"
  _o() { (cd "$d" && env "$@" TF_BOOT_STATE="$d/boot.json" TF_TESTSETTINGS_DIR="$d/set" TF_PROJECT_DIR="$d/p" PATH="$d/bin:$PATH" node s.mjs "$UTILS/tf-appium.mjs" "$O" 2>&1 | tail -1); }
  local O='{"bundleId":"com.fx.app","appPath":"/Apps/Fx.app"}'; out="$(_o)"
  O='{"bundleId":"com.fx.app"}'; o2="$(_o)"
  [[ "$out" == *'"appium:appPath":"/Apps/Fx.app"'* && "$out" == *'"appium:bundleId":"com.fx.app"'* && "$out" == *'"appium:noReset":true'* && "$out" == *'"appium:showServerLogs":true'* \
     && "$o2" == *'"appium:bundleId":"com.fx.app"'* && "$o2" != *appPath* ]] \
    && ok ts_073a "two copies with one bundle id running: the session names the built .app (bundle id beside it, noReset) and asks for the runner's lines; with no .app given it still goes by bundle id" \
    || bad ts_073a "${out:0:220} // ${o2:0:160}"
  # (b) the boot's stop: Cmd-Q to the built copy's pid, never "tell application id"
  rm -f "$d/osa.log"   # (a)'s bundle-id control asked "is running", which reads and quits nothing
  printf '{"head":"maccatalyst","bundle_id":"com.fx.app","app_path":"/Apps/Fx.app","pids":[]}\n' > "$d/p/tests/.artifacts/verify/boot-4799.json"
  (cd "$d/p" && PATH="$d/bin:$PATH" tf_timeout 60 bash "$UTILS/tf-verify-boot.sh" stop --port 4799 >/dev/null 2>&1)
  o3="$(cat "$d/osa.log" 2>/dev/null)"
  [[ "$o3" == *'runningApplicationWithProcessIdentifier(4242)'* && "$o3" != *'(501)'* && "$o3" != *'application id'* ]] \
    && ok ts_073b "the boot's stop quits the built copy by its pid; the copy in /Applications with the same bundle id is never asked to quit" \
    || bad ts_073b "osascript got: $(tr '\n' '|' <<<"${o3:-nothing}" | cut -c1-240)"
  # (c) Accessibility only on the runner's refusal
  printf 'xcodebuild: Application does not have a process ID\n' > "$d/a.log"; o4="$(bash "$hc" --session "timed out after 240000 ms" session "$d/a.log")"
  printf 'Testing failed: WebDriverAgentRunner-Runner is not trusted for accessibility\n' > "$d/b.log"; o5="$(bash "$hc" --session "timed out after 240000 ms" session "$d/b.log")"
  [[ "$o4" != *Accessibility* && "$o4" == *"another copy with the same bundle id"* && "$o4" == *"$d/a.log"* && "$o5" == *"Privacy & Security > Accessibility"* ]] \
    && ok ts_073c "a session that did not open names Accessibility only when the runner says access was refused; 'no process ID' names the second copy and the log" \
    || bad ts_073c "[${o4:0:200}] [${o5:0:160}]"
  # (d) off wins over TF_OWNER_SCREEN=1
  local sw="$UTILS/tf-screen.sh" r=()
  (TF_PROJECT_DIR="$d/p" TF_OWNER_SCREEN=1 bash "$sw" on >/dev/null); (TF_PROJECT_DIR="$d/p" TF_OWNER_SCREEN=1 bash "$sw" off >/dev/null)
  TF_PROJECT_DIR="$d/p" TF_OWNER_SCREEN=1 bash "$sw" status >/dev/null; r+=($?)
  O='{"bundleId":"com.fx.app","appPath":"/Apps/Fx.app"}'; out="$(cd "$d/p" && TF_OWNER_SCREEN=1 TF_BOOT_STATE="$d/boot.json" TF_TESTSETTINGS_DIR="$d/set" TF_PROJECT_DIR="$d/p" PATH="$d/bin:$PATH" node "$d/s.mjs" "$UTILS/tf-appium.mjs" "$O" 2>&1 | tail -1)"
  local g; g="$(TF_OWNER_SCREEN=1 python3 -c 'import sys; sys.path.insert(0, sys.argv[1]); import tf_guard; print(tf_guard.owner_screen(sys.argv[2]))' "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}" "$d/p" 2>&1)"
  # a new session started with the variable alone leaves the owner's off standing; tf-goal.sh --owner-screen turns it on
  mkdir -p "$d/p/.tfcore/utils"; cp "$UTILS/tf-run-env.sh" "$UTILS/tf-screen.sh" "$d/p/.tfcore/utils/"
  _sp() { printf '{"hook_event_name":"SessionStart"}' | env "$@" CLAUDE_ENV_FILE="$d/env.out" CLAUDE_PROJECT_DIR="$d/p" bash "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/session-pointer.sh" >/dev/null 2>&1
         TF_PROJECT_DIR="$d/p" bash "$sw" status >/dev/null; r+=($?); }
  _sp TF_OWNER_SCREEN=1; _sp TF_OWNER_SCREEN=1 TF_OWNER_SCREEN_FORCE=1
  (TF_PROJECT_DIR="$d/p" bash "$sw" on >/dev/null); TF_PROJECT_DIR="$d/p" bash "$sw" status >/dev/null; r+=($?)
  [[ "${r[*]}" == "1 1 0 0" && "$out" == *'"appium:appPath"'* && "$g" == False ]] \
    && ok ts_073d "tf-screen.sh off wins over TF_OWNER_SCREEN=1 for the status, the session opener, the guard and a new session; tf-goal.sh --owner-screen and on turn it on again" \
    || bad ts_073d "status exits ${r[*]} (want 1 1 0 0); session: ${out:0:120}; guard: $g"
}
N30_CASES+=(ts_073)
