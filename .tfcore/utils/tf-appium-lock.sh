#!/usr/bin/env bash
# tf-appium-lock.sh — one run at a time on the Mac screen (owner, 12 Dec 2026). Sourced by tf-verify-boot.sh; run by hand
# or by the self-tests:
#   bash .tfcore/utils/tf-appium-lock.sh take <label>     waits its turn, then holds the screen for this project
#   bash .tfcore/utils/tf-appium-lock.sh hold <app> <pid>...  what keeps the hold alive (the .app's processes, its Appium)
#   bash .tfcore/utils/tf-appium-lock.sh free             gives it back (this project's hold only)
#   bash .tfcore/utils/tf-appium-lock.sh who              who holds it, and since when
# Two verify or release-check runs on one Mac each started the app and Appium, and the second ended the first one's
# session. Now a Mac start takes the screen first. A second one waits its turn and says once who holds the screen and
# since when; after its own limit (timeLimits.appiumWait in .tfcore/core-config.yaml, minutes; TF_LIMIT_APPIUMWAIT
# seconds) it gives up with one plain line and exit 2. It never stops, quits or ends anything of the other run's.
# A hold whose processes have all gone is taken over. The lock is one file for the whole Mac, in the user's own
# temporary folder whatever TMPDIR says (TF_APPIUM_LOCK overrides it), because two projects share one screen. Bash 3.2.
HERE_AL="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE_AL/tf-limit.sh"
# Chatur TF-069 (29 Dec 2026): a run's TMPDIR is its own project's (tf-run-env.sh), so two projects held two locks and
# drove the screen at once. On a Mac the lock is in the user's own temporary folder, the same for every project.
_al_tmp() { local t=""; [[ "$(uname -s)" == Darwin ]] && t="$(getconf DARWIN_USER_TEMP_DIR 2>/dev/null)"; t="${t:-${TMPDIR:-/tmp}}"; printf '%s' "${t%/}"; }
TF_APPIUM_LOCK="${TF_APPIUM_LOCK:-$(_al_tmp)/techieflow-mac-screen.lock}"
_al_read() { AL_PIDS=""; AL_PROJ=""; AL_LABEL=""; AL_SINCE=""; AL_MARK=""
  [[ -f "$TF_APPIUM_LOCK" ]] && IFS='|' read -r AL_PIDS AL_PROJ AL_LABEL AL_SINCE AL_MARK < "$TF_APPIUM_LOCK" 2>/dev/null; return 0; }
# alive while one of its processes runs, or anything runs from its app (a mac2 session starts the app again, new pid)
_al_alive() { local p; for p in $AL_PIDS; do [[ "$p" =~ ^[0-9]+$ ]] && kill -0 "$p" 2>/dev/null && return 0; done
  [[ -n "$AL_MARK" ]] && pgrep -f "$AL_MARK" >/dev/null 2>&1; }
_al_write() { printf '%s|%s|%s|%s|%s\n' "$1" "$PWD" "$2" "$3" "${4:-}" > "$TF_APPIUM_LOCK"; }
tf_appium_who() { _al_read
  if [[ -z "$AL_PROJ" ]] || ! _al_alive; then echo "free"; return 1; fi
  echo "held by $AL_PROJ ($AL_LABEL) since $AL_SINCE, processes $AL_PIDS"; }
_al_clear() { rm -f "$TF_APPIUM_LOCK" 2>/dev/null && [[ ! -e "$TF_APPIUM_LOCK" ]] && return 0
  echo "NOT-RUN the Mac screen lock at $TF_APPIUM_LOCK was left by a run that has ended and cannot be cleared; this run did not start"; return 1; }
_al_odd() { [[ -L "$TF_APPIUM_LOCK" ]] || { [[ -e "$TF_APPIUM_LOCK" ]] && [[ ! -f "$TF_APPIUM_LOCK" ]]; } || return 1
  echo "NOT-RUN the Mac screen lock at $TF_APPIUM_LOCK is not a plain file; this run did not start"; return 0; }
tf_appium_take() {   # <label> [<pid that holds it while starting>]
  local label="${1:-verify}" me="${2:-$$}" max waited=0 said=0 now
  max="$(tf_limit_secs appiumWait)"; [[ "$max" =~ ^[0-9]+$ ]] || max=1800
  while :; do
    now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    _al_odd && return 2   # checked before every write: bash's set -C opens a pipe, a folder or a link's target as it is
    if ( set -C; _al_write "$me" "$label" "$now" ) 2>/dev/null; then return 0; fi
    if [[ ! -e "$TF_APPIUM_LOCK" && ! -L "$TF_APPIUM_LOCK" ]]; then   # freed just now, or it cannot be written: once more
      sleep 1; _al_odd && return 2; ( set -C; _al_write "$me" "$label" "$now" ) 2>/dev/null && return 0
      [[ -e "$TF_APPIUM_LOCK" || -L "$TF_APPIUM_LOCK" ]] && continue
      echo "NOT-RUN the Mac screen lock cannot be written at $TF_APPIUM_LOCK; this run did not start"; return 2
    fi
    _al_odd && return 2
    _al_read
    if [[ -n "$AL_PIDS" ]] && ! _al_alive; then        # its runs have all ended: taken over, read once more first
      local was="$AL_PIDS"; _al_read; [[ "$AL_PIDS" == "$was" ]] && { _al_clear || return 2; }; continue
    fi
    if [[ -z "$AL_PIDS" ]]; then sleep 1; waited=$((waited + 1)); [[ $waited -lt 30 ]] && continue; _al_clear || return 2; continue; fi
    [[ $said -eq 0 ]] && { echo "wait  the Mac screen is held by $AL_PROJ ($AL_LABEL) since $AL_SINCE; this run waits its turn, at most $((max / 60)) min" >&2; said=1; }
    if [[ $waited -ge $max ]]; then
      echo "NOT-RUN the Mac screen was held by $AL_PROJ ($AL_LABEL) since $AL_SINCE for all of this run's wait ($((max / 60)) min, timeLimits.appiumWait); this run gave up and left that run as it was"
      return 2
    fi
    sleep 3; waited=$((waited + 3))
  done
}
tf_appium_hold() {   # <app folder or ""> <pid>...
  local mark="$1"; shift; _al_read; [[ "$AL_PROJ" == "$PWD" ]] && _al_write "$*" "$AL_LABEL" "$AL_SINCE" "$mark"; return 0; }
tf_appium_turn() {   # <pid>: tf-verify-boot.sh's Mac start takes the screen once, or says NONE kind=busy and exits
  [[ -n "${TF_APPIUM_HELD:-}" ]] && return 0
  local why; why="$(tf_appium_take "verify $(basename "$PWD")" "$1")" || { echo "NONE head=maccatalyst kind=busy reason=${why#NOT-RUN }"; exit 2; }
  export TF_APPIUM_HELD=1; }
tf_appium_free() { _al_read; [[ "$AL_PROJ" == "$PWD" ]] && rm -f "$TF_APPIUM_LOCK"; return 0; }
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  case "${1:-}" in
    take) tf_appium_take "${2:-by hand}" "${3:-$PPID}" ;;
    hold) shift; tf_appium_hold "$@" ;;
    free) tf_appium_free ;;
    who)  tf_appium_who ;;
    *) sed -n '3,6p' "$0"; exit 3 ;;
  esac
fi
