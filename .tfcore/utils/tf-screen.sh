#!/usr/bin/env bash
# tf-screen.sh — the owner's screen switch (owner, 29 Nov 2026: a run opened its test app about 130 times on the Mac).
#
#   bash .tfcore/utils/tf-screen.sh on        the owner is using this screen
#   bash .tfcore/utils/tf-screen.sh off       the screen is free again
#   bash .tfcore/utils/tf-screen.sh status    prints ON or OFF; exit 0 when on, 1 when off
#
# One switch for a run, set when the session starts: this command, or TF_OWNER_SCREEN=1 in the environment the
# harness starts with (tf-goal.sh --owner-screen sets it; the session-start hook then writes the same file). While
# it is on, guard-run.sh refuses a browser that is not headless, an app window opened in front or behind, the
# desktop driver and a screenshot of the screen; tf-verify-boot.sh will not start a desktop head and tf-appium.mjs
# opens no session, so the checks that need them are skipped and listed ("skipped: the owner is using this
# screen"), never passed. The file is .tfcore/.session/owner-screen.json; it stays until `off`.
# `off` wins over TF_OWNER_SCREEN=1 (owner, 5 Dec 2026): it writes owner-screen.off, which every reader takes as off
# whatever the variable says, so a session started with the variable can be freed without a restart. `on` removes it.
set -u
ROOT="${TF_PROJECT_DIR:-${CLAUDE_PROJECT_DIR:-$PWD}}"
F="$ROOT/.tfcore/.session/owner-screen.json"; OFF="$ROOT/.tfcore/.session/owner-screen.off"
case "${1:-status}" in
  on)  mkdir -p "$(dirname "$F")"; rm -f "$OFF"; printf '{"on":true,"since":"%s"}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$F"
       echo "owner's screen: ON — no browser window, app window, desktop driver or screenshot of the screen until: bash .tfcore/utils/tf-screen.sh off" ;;
  off) rm -f "$F"; mkdir -p "$(dirname "$OFF")"; printf '{"off":true,"since":"%s"}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$OFF"
       echo "owner's screen: OFF${TF_OWNER_SCREEN:+ (TF_OWNER_SCREEN=$TF_OWNER_SCREEN is overruled until: bash .tfcore/utils/tf-screen.sh on)}" ;;
  status)
    if [[ ! -f "$OFF" ]] && [[ "${TF_OWNER_SCREEN:-0}" == "1" || -f "$F" ]]; then echo "ON"; exit 0; fi
    echo "OFF"; exit 1 ;;
  *) echo "usage: tf-screen.sh on|off|status" >&2; exit 2 ;;
esac
