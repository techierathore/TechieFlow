#!/usr/bin/env bash
# TechieFlow PreToolUse hook for Bash — the git guard, the rm guard and the sudo prompt.
#
# Wired in .claude/settings.json → hooks.PreToolUse (matcher "Bash"); the OpenCode plugin
# .opencode/plugin/techieflow.js feeds it the same Claude-shaped stdin for its `bash` tool.
#
#  1. GIT. An agent never runs git or gh: not to write, not to read, in every mode including YOLO
#     and bypass, and in every folder including test folders and fixtures (owner, 29 Nov 2026). Until
#     then YOLO let reads through, which is how a run read `git rev-parse` inside a test fixture and
#     another `git ls-files -s`. The framework's own scripts may still read git inside them. The
#     reading of the command is .tfcore/hooks/tf_guard.py (mode git); settings.json's deny rules list
#     the write commands as a second layer.
#  2. DELETES. An agent never runs rm, rmdir, unlink, shred or find -delete, in every mode: scratch
#     folders under tests/.artifacts go through `bash .tfcore/utils/tf-clean.sh <path>`, which is on
#     the installer's allowed list and asks nothing (owner, 11 Dec 2026; until then every rm asked).
#     The refusal names the tool. A delete of the whole disk or home folder has its own refusal.
#     The framework's scripts still delete inside themselves; their insides are not read.
#  3. SUDO. Claude Code honours settings.json `ask` rules even in bypass mode, so `sudo` is not there;
#     this hook asks for it outside YOLO and stays silent in YOLO.
#
# YOLO is ON when any of: env TF_YOLO=1 · .tfcore/.session/yolo.json younger than TF_YOLO_TTL_HOURS
# (24) · the payload's permission_mode is bypassPermissions/auto. YOLO changes only the sudo prompt.
# Exit 2 + stderr = BLOCK (both harnesses); 0 + JSON on stdout = ask (Claude Code only). No python3:
# the word git or gh anywhere in the command refuses it.

INPUT="$(cat)"
ROOT="${CLAUDE_PROJECT_DIR:-${TF_PROJECT_DIR:-}}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

YOLO=0
[[ "${TF_YOLO:-0}" == "1" ]] && YOLO=1
if [[ $YOLO -eq 0 && -n "$ROOT" && -f "$ROOT/.tfcore/.session/yolo.json" ]]; then
  TTL_HOURS="${TF_YOLO_TTL_HOURS:-24}"
  if [[ "$TTL_HOURS" == "0" ]] || [[ -z "$(find "$ROOT/.tfcore/.session/yolo.json" -mmin "+$(( TTL_HOURS * 60 ))" 2>/dev/null)" ]]; then
    YOLO=1
  fi
fi
if [[ $YOLO -eq 0 ]] && printf '%s' "$INPUT" | grep -qE '"permission_mode"[[:space:]]*:[[:space:]]*"(bypassPermissions|auto)"'; then YOLO=1; fi

if ! command -v python3 >/dev/null 2>&1 || [[ ! -f "$HERE/tf_guard.py" ]]; then
  if printf '%s' "$INPUT" | grep -qE '(^|[^[:alnum:]_./@-])(git|gh)([^[:alnum:]_.-]|$)'; then
    echo "BLOCKED by TechieFlow: agents never run git or gh, not even to read it." >&2; exit 2
  fi
  exit 0
fi

OUT="$(TF_HOOK_INPUT="$INPUT" python3 "$HERE/tf_guard.py" git "$ROOT" 2>/dev/null </dev/null)"
case "$(printf '%s' "$OUT" | head -1)" in
  "BLOCK "*) printf '%s\n' "$OUT" | tail -n +2 >&2; exit 2 ;;
  ASK_SUDO)
    [[ $YOLO -eq 1 ]] && exit 0
    printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"TechieFlow: sudo asks unless YOLO is on (*yolo / tf-yolo.sh on)"}}'
    exit 0 ;;
  *) exit 0 ;;
esac
