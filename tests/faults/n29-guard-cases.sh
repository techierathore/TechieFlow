# tests/faults/n29-guard-cases.sh — sourced by tests/faults/run.sh; the run guards of 29 Nov 2026 and the closing check.
# In two days four agent runs broke rules the owner had written only as sentences: git run "only to read" (in YOLO, and
# in a test fixture), files written outside the project (115 MB in the system temp folder, a build cache under the
# user's Library, npm writing above its test folder) and the owner's screen taken (a test app opened about 130 times).
# Each rule is now a hook that refuses (block-git.sh, guard-run.sh, both reading .tfcore/hooks/tf_guard.py) plus a
# runtime layer (tf-run-env.sh, tf-screen.sh). Every case here fails on the hooks of 28 Nov. Run against older hooks
# with TF_REGRESSION_HOOKS=<folder>.

_n29_hooks() { printf '%s' "${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"; }

# --- the three guards, over every shape in guard-shapes.txt -----------------------------------------------------------
# git: refused in YOLO and in bypass mode, reads included, in a fixture folder too; a word "git" in data is not git.
# run: a write, folder or temporary file outside the project is refused; reading outside and writing inside are not.
# screen: with the owner's switch on, a window, the desktop driver and a screenshot of the screen are refused.
guards_29() {
  local d="$SCRATCH/guards29" H; H="$(_n29_hooks)"
  rm -rf "$d"; mkdir -p "$d/proj/.tfcore/.session" "$d/proj/tests/.artifacts" "$d/proj/docs"
  local out
  out="$(python3 - "$d/proj" "$H" "$(dirname "${BASH_SOURCE[0]}")/guard-shapes.txt" <<'PY' 2>&1
import json, os, re, subprocess, sys
root, hooks, table = sys.argv[1:4]
memory = os.path.join(os.path.expanduser("~"), ".claude", "projects", re.sub(r"[^A-Za-z0-9]", "-", root), "memory")
bad, n = [], {}
for line in open(table, encoding="utf-8"):
    if not line.strip() or line.startswith("#"):
        continue
    mode, want, cmd = [x.strip() for x in line.split(" | ", 2)]
    cmd = cmd.replace("\\n", "\n").replace("@MEMORY@", memory)
    env = {k: v for k, v in os.environ.items() if k not in ("TF_OWNER_SCREEN", "TF_YOLO", "CLAUDE_PROJECT_DIR", "TF_PROJECT_DIR")}
    env["CLAUDE_PROJECT_DIR"] = root
    if mode == "write":
        payload = {"tool_name": "Write", "cwd": root, "tool_input": {"file_path": os.path.expanduser(cmd), "content": "x"}}
        hook = "guard-run.sh"
    else:
        payload = {"tool_name": "Bash", "cwd": root, "tool_input": {"command": cmd}}
        hook = "block-git.sh" if mode == "git" else "guard-run.sh"
    if mode == "git":
        env["TF_YOLO"] = "1"
        payload["permission_mode"] = "bypassPermissions"
    if mode == "screen":
        env["TF_OWNER_SCREEN"] = "1"
    path = os.path.join(hooks, hook)
    rc = subprocess.run(["bash", path], input=json.dumps(payload), env=env, capture_output=True, text=True).returncode if os.path.isfile(path) else -1
    got = "BLOCK" if rc == 2 else "ALLOW" if rc == 0 else f"no hook ({hook})"
    n[mode] = n.get(mode, 0) + 1
    if got != want:
        bad.append(f"{mode}: want {want}, got {got}: {cmd[:70]}")
print("counts", " ".join(f"{k}={v}" for k, v in n.items()))
for b in bad:
    print("BAD", b)
PY
)"
  local g s w
  g="$(grep '^BAD git' <<<"$out" | head -3 | tr '\n' '/')"; s="$(grep -E '^BAD (screen|free)' <<<"$out" | head -3 | tr '\n' '/')"
  w="$(grep -E '^BAD (run|write)' <<<"$out" | head -3 | tr '\n' '/')"
  grep -q '^counts' <<<"$out" || { bad guards_29 "$out"; return; }
  [[ -z "$g" ]] && ok guards_29a "git is refused in YOLO and bypass mode, reads included, in fixtures too, inside \$( ), if, !, python and node; a word git in data is not ($(grep -o 'git=[0-9]*' <<<"$out") shapes)" \
    || bad guards_29a "$g"
  [[ -z "$w" ]] && ok guards_29b "a write, folder or temporary file outside the project is refused, by command or by the Write tool; reading outside and the agent's memory folder are not ($(grep -o 'run=[0-9]*' <<<"$out"), $(grep -o 'write=[0-9]*' <<<"$out") shapes)" \
    || bad guards_29b "$w"
  [[ -z "$s" ]] && ok guards_29c "with the owner's screen switch on, an app window, a browser window, the desktop driver and a screenshot are refused; headless runs are not ($(grep -o 'screen=[0-9]*' <<<"$out") shapes)" \
    || bad guards_29c "$s"
}

# --- the runtime layer: temporary folders inside the project, and the switch set when the session starts ---------------
# A run's tools read TMPDIR, not the hook: tf-run-env.sh points it (and npm's and pip's caches) inside the project, the
# session-start hook hands it to Claude Code through CLAUDE_ENV_FILE, and TF_OWNER_SCREEN=1 at launch turns the switch
# on. While the switch is on tf-appium.mjs opens no desktop session and tf-verify-boot.sh starts no desktop head.
run_env_29() {
  local d="$SCRATCH/runenv29" H out ef t a; H="$(_n29_hooks)"
  rm -rf "$d"; mkdir -p "$d/proj/.tfcore/utils" "$d/proj/.tfcore/hooks"
  cp "$UTILS"/tf-run-env.sh "$UTILS"/tf-screen.sh "$UTILS"/tf-appium.mjs "$d/proj/.tfcore/utils/" 2>/dev/null
  ef="$d/env-file"; : > "$ef"
  printf '{"session_id":"s1","transcript_path":"/nonexistent","hook_event_name":"SessionStart"}' \
    | CLAUDE_ENV_FILE="$ef" CLAUDE_PROJECT_DIR="$d/proj" TF_OWNER_SCREEN=1 bash "$H/session-pointer.sh" > "$d/start.out" 2>&1
  # mktemp "$TMPDIR/…" lands where the env file says (a Mac's bare mktemp -d ignores TMPDIR, so the case names it);
# with no env file, in a fallback inside this scratch folder (never /tmp).
  # On WSL with the project on a Windows drive, Linux tools keep /tmp (that drive holds no socket files) and only TMP and
  # TEMP, which reach the Windows tools, point inside: then the case checks the lines and runs no mktemp.
  mkdir -p "$d/fallback"
  local want="$d/proj/tests/.artifacts/tmp"
  if [[ "$d" == /mnt/[a-z]/* ]] && grep -qi microsoft /proc/version 2>/dev/null; then
    t="$(env -i HOME="$HOME" PATH="$PATH" bash -c ". '$ef' 2>/dev/null; echo \"\$TMPDIR|\$TMP|\$TEMP\"")"
    [[ "$t" == "/tmp|$want|$want" ]] && { grep -q 'WSLENV=.*TMP/p:TEMP/p' "$ef" || [[ ":${WSLENV:-}:" == *:TMP/p:* ]]; } && grep -q 'npm_config_cache=' "$ef" \
      && ok run_env_29a "the session-start hook gives every later command TMP and TEMP inside the project (Windows tools, via WSLENV); Linux tools on a Windows drive keep /tmp" \
      || bad run_env_29a "TMPDIR|TMP|TEMP gave '${t:-nothing}'; env file: $(head -c 200 "$ef" | tr '\n' ' ')"
  else
    t="$(env -i HOME="$HOME" PATH="$PATH" TMPDIR="$d/fallback" bash -c ". '$ef' 2>/dev/null; cd '$d/proj' && mktemp -d \"\$TMPDIR/run.XXXXXX\"" 2>/dev/null)"
    [[ "$t" == "$want/"* ]] && grep -q 'npm_config_cache=' "$ef" \
      && ok run_env_29a "the session-start hook gives every later command TMPDIR inside the project: a folder made in \$TMPDIR lands in tests/.artifacts/tmp" \
      || bad run_env_29a "mktemp -d gave '${t:-nothing}'; env file: $(head -c 200 "$ef" | tr '\n' ' ')"
  fi
  [[ -f "$d/proj/.tfcore/.session/owner-screen.json" ]] && grep -q 'TF_OWNER_SCREEN=1' "$ef" && grep -q 'owner is using this screen' "$d/start.out" \
    && ok run_env_29b "TF_OWNER_SCREEN=1 at session start turns the switch on for the session and says so" \
    || bad run_env_29b "switch file: $(ls "$d/proj/.tfcore/.session" 2>&1 | tr '\n' ' '); start: $(head -c 160 "$d/start.out")"
  a="$(cd "$d/proj" && TF_PROJECT_DIR="$d/proj" node --input-type=module -e "
import { openSession } from '$d/proj/.tfcore/utils/tf-appium.mjs';
try { await openSession('http://127.0.0.1:9', { bundleId: 'x' }); console.log('opened'); } catch (e) { console.log(String(e.message).slice(0, 80)); }" 2>&1)"
  (cd "$d/proj" && TF_PROJECT_DIR="$d/proj" bash .tfcore/utils/tf-screen.sh off >/dev/null)
  local a2; a2="$(cd "$d/proj" && env -u TF_OWNER_SCREEN TF_PROJECT_DIR="$d/proj" node --input-type=module -e "
import { openSession } from '$d/proj/.tfcore/utils/tf-appium.mjs';
try { await openSession('http://127.0.0.1:9', { bundleId: 'x' }); console.log('opened'); } catch (e) { console.log(String(e.message).slice(0, 80)); }" 2>&1)"
  grep -q '^skipped: the owner is using this screen' <<<"$a" && ! grep -q '^skipped' <<<"$a2" \
    && ok run_env_29c "with the switch on no desktop session opens (skipped, named); with it off the session is tried" \
    || bad run_env_29c "on: $a / off: $a2"
}

# --- Item 6 of 29 Nov: the closing check asked for a next command the owner's prompt had said not to give ------------
closing_29() {
  local d="$SCRATCH/closing29" msg out1 out2 out3
  rm -rf "$d"; mkdir -p "$d/.tfcore/standards"
  msg='The fixes are made and every suite passes. Nothing is deployed.'
  printf 'Owner: fix the three entries. Give me no next command; I decide that myself.\n' > "$d/no-next.txt"
  printf 'Owner: fix the three entries and tell me what to run next.\n' > "$d/plain.txt"
  out1="$(cd "$d" && printf '%s' "$msg" | TF_OWNER_PROMPT_FILE="$d/no-next.txt" bash "$UTILS/tf-owner-text.sh" --root "$d" --final --stdin 2>&1)"
  out2="$(cd "$d" && printf '%s' "$msg" | TF_OWNER_PROMPT_FILE="$d/plain.txt" bash "$UTILS/tf-owner-text.sh" --root "$d" --final --stdin 2>&1)"
  printf '%s\n' '{"type":"user","message":{"content":"Run it. Give me no next command."},"timestamp":"2026-11-29T10:00:00Z"}' > "$d/t.jsonl"
  out3="$(cd "$d" && printf '%s' "$msg" | TF_HOOK_INPUT="{\"transcript_path\":\"$d/t.jsonl\"}" bash "$UTILS/tf-owner-text.sh" --root "$d" --final --stdin 2>&1)"
  ! grep -q 'gives no next prompt' <<<"$out1" && ! grep -q 'gives no next prompt' <<<"$out3" && grep -q 'gives no next prompt' <<<"$out2" \
    && ok closing_29 "an owner's 'give me no next command' wins over the closing check (from a prompt file and from the transcript); without it the next prompt is still asked for" \
    || bad closing_29 "no-next: $(tail -2 <<<"$out1" | tr '\n' ' ') / transcript: $(tail -1 <<<"$out3") / plain: $(tail -1 <<<"$out2")"
}
