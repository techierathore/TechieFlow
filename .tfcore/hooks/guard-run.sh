#!/usr/bin/env bash
# TechieFlow PreToolUse hook for Bash, Write, Edit, MultiEdit and NotebookEdit — the run guards (owner, 29 Nov 2026).
#
#  1. NOTHING OUTSIDE THE PROJECT. A write, a new folder or a temporary file outside the project folder is refused:
#     redirects, mkdir/touch/cp/mv/ln/tee/dd/rm, output flags, mktemp, npm installing where no package.json is,
#     global and machine installs, `dotnet run <file>.cs`, and the Write/Edit tools on an outside path. The
#     temporary folder of every tool a run starts is moved inside by tf-run-env.sh (TMPDIR and its kin, set for
#     the agent's shell at session start; on WSL with a Windows-drive project only the Windows tools'). Exceptions: the agent's own memory folder, /dev/null and its kin.
#  2. NO SCREEN while the owner's screen switch is on (bash .tfcore/utils/tf-screen.sh on, or TF_OWNER_SCREEN=1
#     when the session starts): a browser that is not headless, an app window, the desktop driver and a
#     screenshot of the screen are refused; the checks that need them are skipped and listed by the scripts.
#
# The reading of the command is .tfcore/hooks/tf_guard.py (mode run). Wired in .claude/settings.json →
# hooks.PreToolUse for both matchers; the OpenCode plugin runs it for bash, edit, write and apply_patch.
# Exit 2 + stderr = BLOCK. Require a successful, explicit answer.

INPUT="$(cat)"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
refuse() { echo "this command could not be checked: $1" >&2; exit 2; }
command -v python3 >/dev/null 2>&1 || refuse 'python3 missing'
[[ -f "$HERE/tf_guard.py" ]] || refuse 'checker missing'
OUT="$(TF_HOOK_INPUT="$INPUT" python3 "$HERE/tf_guard.py" run "${CLAUDE_PROJECT_DIR:-${TF_PROJECT_DIR:-}}" 2>/dev/null </dev/null)" || refuse 'checker crashed'
case "$(printf '%s' "$OUT" | head -1)" in
  "BLOCK "*) printf '%s\n' "$OUT" | tail -n +2 >&2; exit 2 ;;
  ALLOW) exit 0 ;;
  *) refuse 'no clear answer' ;;
esac
