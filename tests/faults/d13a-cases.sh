# tests/faults/d13a-cases.sh — sourced by tests/faults/run.sh; the framework's one clean-up tool (owner, 11 Dec 2026).
# Uses run.sh's ok/bad/note/$SCRATCH/$ROOT/$HOOKS/$UTILS/N30_CASES. "No run waits on an approval for the framework's own
# clean-up": agents deleted scratch folders with rm on a path worked out at run time and Claude Code asked every time.
# Now tf-clean.sh removes only what is inside the project's tests/.artifacts, it is on the installer's allowed list, and
# the guard refuses any other rm by an agent naming it. Each case fails on the framework of 10 Dec; each has a control.

_d13a_proj() {   # <folder>: a project holding this framework's clean-up tool
  rm -rf "$1"; mkdir -p "$1/.tfcore/utils" "$1/.tfcore/.session" "$1/tests/.artifacts/tmp"
  cp "$UTILS/tf-portable.sh" "$1/.tfcore/utils/" && cp "$UTILS/tf-clean.sh" "$1/.tfcore/utils/" 2>/dev/null
}
_d13a_hook() {   # <hook> <project> <command> [yolo] -> "<exit>|<stdout>|<stderr>" of one hook, outside YOLO unless asked
  local p y="${4:-}"
  p="$(python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","permission_mode":"bypassPermissions" if sys.argv[3] else "default","cwd":sys.argv[1],"tool_input":{"command":sys.argv[2]}}))' "$2" "$3" "$y")"
  printf '%s' "$p" | env -u TF_YOLO -u TF_PROJECT_DIR CLAUDE_PROJECT_DIR="$2" ${y:+TF_YOLO=1} bash "$HOOKS/$1" >"$2/.h.out" 2>"$2/.h.err"
  printf '%s|%s|%s' "$?" "$(tr '\n' ' ' <"$2/.h.out")" "$(tr '\n' ' ' <"$2/.h.err")"
}

# --- (a) tf-clean.sh removes a folder inside tests/.artifacts and refuses everything else -------------------------------
# Refused, exit 2, nothing removed: tests/.artifacts itself, a folder outside, a path with .., a symlink leading out and a
# path through it, and a call naming one good and one bad path. Control: a path that is not there is fine (exit 0).
clean_13a() {
  local d="$SCRATCH/d13a_clean" p sh=bash bad_="" out rc a
  [[ -x /bin/bash ]] && sh=/bin/bash   # the stock Mac's bash 3.2 where there is one
  p="$d/proj"; _d13a_proj "$p" || { bad clean_13a "there is no .tfcore/utils/tf-clean.sh"; return; }
  mkdir -p "$p/tests/.artifacts/tmp/x/y" "$p/tests/.artifacts/tmp/keep" "$d/outside/keep"; : > "$p/tests/.artifacts/tmp/x/y/f"
  ln -s "$d/outside" "$p/tests/.artifacts/tmp/out"
  out="$(cd "$p" && $sh .tfcore/utils/tf-clean.sh tests/.artifacts/tmp/x 2>&1)"; rc=$?
  [[ $rc -eq 0 && ! -e "$p/tests/.artifacts/tmp/x" && "$out" == "removed tests/.artifacts/tmp/x" ]] || bad_+="x: rc=$rc $out / "
  for a in tests/.artifacts tests/.artifacts/. "$d/outside" tests/.artifacts/tmp/../tmp/keep tests/.artifacts/tmp/out tests/.artifacts/tmp/out/keep; do
    out="$(cd "$p" && $sh .tfcore/utils/tf-clean.sh "$a" 2>&1)"; rc=$?
    [[ $rc -eq 2 && "$out" == "tf-clean: refused "* ]] || bad_+="$a: rc=$rc $out / "
  done
  out="$(cd "$p" && $sh .tfcore/utils/tf-clean.sh tests/.artifacts/tmp/keep "$d/outside/keep" 2>&1)"; rc=$?
  [[ $rc -eq 2 && -d "$p/tests/.artifacts/tmp/keep" && -d "$d/outside/keep" && -d "$p/tests/.artifacts" && -L "$p/tests/.artifacts/tmp/out" ]] || bad_+="mixed or kept: rc=$rc $out / "
  [[ -z "$bad_" ]] && ok clean_13a "tf-clean.sh removes a folder inside tests/.artifacts (one line) and refuses that folder itself, a folder outside, .., a symlink leading out and a path through it, removing nothing (exit 2)" \
    || bad clean_13a "${bad_:0:400}"
  out="$(cd "$d" && $sh "$p/.tfcore/utils/tf-clean.sh" tests/.artifacts/tmp/never-there 2>&1)"; rc=$?
  [[ $rc -eq 0 && -d "$p/tests/.artifacts/tmp/keep" ]] && ok clean_13a_ctl "control: a path that is not there is fine (exit 0), relative to the project, not the folder it was run from" \
    || bad clean_13a_ctl "rc=$rc $out"
}
N30_CASES+=(clean_13a)

# --- (b) the guard: the tool goes through without a prompt; any other rm is refused, naming the tool -----------------------
# Control: the wipe of the disk keeps its own refusal, and sudo still asks outside YOLO.
rmguard_13a() {
  local d="$SCRATCH/d13a_guard" p bad_="" c r
  p="$d/proj"; _d13a_proj "$p"
  for c in 'bash .tfcore/utils/tf-clean.sh tests/.artifacts/tmp/x' 'bash "$CLAUDE_PROJECT_DIR/.tfcore/utils/tf-clean.sh" tests/.artifacts/tmp/x' './.tfcore/utils/tf-clean.sh tests/.artifacts/tmp/x'; do
    r="$(_d13a_hook block-git.sh "$p" "$c")"; [[ "$r" == "0||" ]] || bad_+="[$c] $r / "
  done
  for c in 'rm -rf tests/.artifacts/tmp/x' 'rmdir tests/.artifacts/tmp/x' 'find tests/.artifacts -name x -delete' 'ls | xargs rm' 'bash -c "rm -f a"' 'find . -name x -exec rm {} \;'; do
    r="$(_d13a_hook block-git.sh "$p" "$c")"; [[ "$r" == 2*"bash .tfcore/utils/tf-clean.sh <path>"* ]] || bad_+="[$c] $r / "
  done
  r="$(_d13a_hook block-git.sh "$p" 'rm -rf tests/.artifacts/tmp/x' yolo)"; [[ "$r" == 2*tf-clean.sh* ]] || bad_+="[rm in YOLO] $r / "
  [[ -z "$bad_" ]] && ok rmguard_13a "the guard lets the clean-up tool through with no prompt (three spellings) and refuses rm, rmdir, find -delete, xargs rm, bash -c rm and find -exec rm, in YOLO too, naming tf-clean.sh" \
    || bad rmguard_13a "${bad_:0:500}"
  bad_=""
  r="$(_d13a_hook block-git.sh "$p" 'rm -rf /' yolo)"; [[ "$r" == 2*"whole disk"* && "$r" != *tf-clean* ]] || bad_+="[rm -rf /] $r / "
  r="$(_d13a_hook block-git.sh "$p" 'sudo ls')"; [[ "$r" == 0*'"permissionDecision":"ask"'* ]] || bad_+="[sudo] $r / "
  [[ -z "$bad_" ]] && ok rmguard_13a_ctl "control: rm -rf / keeps the wipe refusal, and sudo still asks outside YOLO" || bad rmguard_13a_ctl "${bad_:0:400}"
}
N30_CASES+=(rmguard_13a)

# --- (c) a run of the faults suite and of a verify asks nothing -----------------------------------------------------------
# Every command a verify tells the agent to type (the bash/python3 .tfcore/utils lines of verify-phase.md and the status
# gate, placeholders filled), the suites, and the clean-up call, fed to block-git.sh and guard-run.sh outside YOLO: no ask
# and no refusal. And the tool is on the allowed list both delivery routes write (install.mjs and the three shell scripts).
asks_13a() {
  local d="$SCRATCH/d13a_asks" p out f n=0 miss=""
  p="$d/proj"; _d13a_proj "$p"
  for f in scripts/install.mjs scaffold-greenfield.sh scaffold-brownfield.sh update-framework.sh; do
    [[ "$(grep -c '"Bash(bash .tfcore/utils/tf-clean.sh:\*)"' "$ROOT/$f")" == 1 ]] || miss+="$f "
  done
  [[ -z "$miss" && -f "$UTILS/tf-clean.sh" ]] && ok asks_13a_list "the clean-up tool exists and is on the allowed list of install.mjs and the three shell scripts, once each" \
    || bad asks_13a_list "not on the allowed list of: ${miss:-(listed; the tool itself is missing)}"
  python3 - "$ROOT/.tfcore/tasks" > "$d/cmds" <<'PY'
import re, sys
cmds = []
for f in ("verify-phase.md", "_status-update-gate.md"):
    for c in re.findall(r"`((?:bash|python3) \.tfcore/utils/[^`]+)`", open(f"{sys.argv[1]}/{f}", encoding="utf-8").read()):
        c = re.sub(r"\[[^\]]*\]|…", "", c.replace("<url>", "http://127.0.0.1:5117"))
        c = re.sub(r"\{App\}", "Fx", re.sub(r"\{[a-z]+\}", "all", c.replace('"{command}"', "verify-phase")))
        c = re.sub(r"<[^<>]*>", "x", c).strip()
        if re.fullmatch(r"[A-Za-z0-9_./=~,:\"' -]+", c) and c not in cmds:
            cmds.append(c)
cmds += ["bash tests/faults/run.sh", "bash tests/regression/run.sh", "bash .tfcore/utils/tf-clean.sh tests/.artifacts/tmp/item1"]
print("\n".join(cmds))
PY
  local c r bad_=""
  while IFS= read -r c; do
    [[ -z "$c" ]] && continue; n=$((n+1))
    r="$(_d13a_hook block-git.sh "$p" "$c")"; [[ "$r" == "0||" ]] || bad_+="[$c] block-git $r / "
    r="$(_d13a_hook guard-run.sh "$p" "$c")"; [[ "$r" == 0* && "$r" != *'"ask"'* ]] || bad_+="[$c] guard-run $r / "
  done < "$d/cmds"
  [[ $n -ge 15 && -z "$bad_" ]] && ok asks_13a "a run of the faults suite and of a verify asks nothing: $n commands an agent types (verify-phase.md, the status gate, both suites, the clean-up call) get no prompt and no refusal outside YOLO" \
    || bad asks_13a "fed $n: ${bad_:0:600}"
}
N30_CASES+=(asks_13a)
