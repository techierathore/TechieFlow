#!/usr/bin/env bash
# scripts/tf-real-app-check.sh — a real app is the checker's test (owner, 7 Dec 2026).
#
# Before a framework version goes into any app: copy one app into this repository's run folder and run the whole
# verify there TWICE on the same copy: first with the framework the app has today (old), then with THIS framework put
# into the copy (new). Unit tests, boot, browser tests, screen check, asset check, mockup check, verdict (never --apply).
# A row that passes on the old and fails on the new stops the release. A row that fails on both is the app's or the
# copy's: it is listed for the app and stops nothing (scripts/tf-real-app.py says which and why).
#
#   bash scripts/tf-real-app-check.sh [<App>] [--from <app folder>] [--phase N]... [--no-unit] [--keep] [--only-new]
#
# <App> defaults to TrStudio; its settings are scripts/real-app/<App>.json, or scripts/real-app/private/<App>.json
# (git-ignored) for a project that is not public: how its test host is booted, the one call that prepares it, route
# values, the phases, run material the host needs, git-ignored files its tests read (copy_files), and its label. The app's own folder is only
# READ: nothing is written to it; the copy is tests/.artifacts/real-app/<App>. The result is recorded against the
# framework's fingerprint in scripts/real-app/last-check.json, which update-framework.sh reads before it puts the
# framework into a project. --only-new runs the new framework alone, after a fix to the checker, and compares it with the
# old run already kept in tests/.artifacts/real-app/<App>-run (same app, same copy). --only-old runs the old half alone
# and keeps it for a later --only-new (while the checker is being fixed). On a Mac, settings with mac_boot grade the
# Mac head too. A listed screen a check did not grade, on either head, stops the release (owner, 9 Dec 2026).
# Exit 0 nothing stopped, 1 a row only the new framework fails, 2 the check could not run (said why).
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="TrStudio"; FROM=""; PHASES=(); UNIT=1; KEEP=0; ONLY_NEW=0; ONLY_OLD=0
while [ $# -gt 0 ]; do
  case "$1" in
    --from) FROM="${2:-}"; shift 2 ;; --phase) PHASES+=("${2:-}"); shift 2 ;;
    --no-unit) UNIT=0; shift ;; --keep) KEEP=1; shift ;; --only-new) ONLY_NEW=1; shift ;; --only-old) ONLY_OLD=1; shift ;;
    -h|--help) sed -n '2,21p' "$0"; exit 0 ;;
    *) APP="$1"; shift ;;
  esac
done
CFG="$ROOT/scripts/real-app/$APP.json"; [ -f "$CFG" ] || CFG="$ROOT/scripts/real-app/private/$APP.json"   # private/ is git-ignored
[ -f "$CFG" ] || { echo "real-app check: no settings for $APP ($CFG)"; exit 2; }
FROM="${FROM:-$(dirname "$ROOT")/$APP}"
[ -d "$FROM/docs" ] || { echo "real-app check: $APP is not on this machine ($FROM)"; exit 2; }
cfg() { python3 - "$CFG" "$1" <<'PY'
import json, sys
v = json.load(open(sys.argv[1])).get(sys.argv[2])
print("\n".join(map(str, v)) if isinstance(v, list) else (v or ""))
PY
}
LABEL="$(cfg label)"; LABEL="${LABEL:-$APP}"
COPY="$ROOT/tests/.artifacts/real-app/$APP"; OUT="$ROOT/tests/.artifacts/real-app/$APP-run"
T0=$(date +%s); STARTED="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
if [ $ONLY_NEW -eq 1 ]; then rm -f "$OUT"/new-* "$OUT"/update.log; else rm -rf "$OUT"; fi; mkdir -p "$COPY" "$OUT"
step() { local n="$1" a rc; shift; a=$(date +%s); "$@" > "$OUT/$n.log" 2>&1; rc=$?
         printf '%s exit=%s secs=%s\n' "$n" "$rc" "$(( $(date +%s) - a ))" | tee -a "$OUT/steps.txt"; return $rc; }

# the copy: what the app's repository tracks, its framework folders and its test settings; never its build output
EXC=(); while IFS= read -r x; do [ -n "$x" ] && EXC+=(--exclude="$x"); done < <(cfg leave_out)
rsync -a --delete --exclude='.git/' --exclude='tests/.artifacts/' --include='tests/verify/testsettings*.json' \
  --include='.tfcore/***' --include='.claude/***' --include='package*.json' --include='opencode.jsonc' \
  --filter=':- .gitignore' ${EXC[@]+"${EXC[@]}"} "$FROM/" "$COPY/" || { echo "real-app check: the copy failed"; exit 2; }
# copy_replace: "<glob>|<old>|<new>" changes a text in the COPY only (8 Dec: the test database's machine got a new address)
while IFS='|' read -r g a b; do [ -n "$g" ] || continue
  for f in "$COPY"/$g; do [ -f "$f" ] && python3 - "$f" "$a" "$b" <<'PY'
import sys; p, a, b = sys.argv[1:4]; s = open(p, encoding="utf-8-sig").read()
if a in s: open(p, "w", encoding="utf-8").write(s.replace(a, b)); print("real-app check: copy changed:", p.rsplit("/", 1)[-1][:12], "...")
PY
  done; done < <(cfg copy_replace)
# copy_files: git-ignored files the app's tests read, copied as they are (Chatur keeps its test users' passwords in
# tests/verify/test-settings.json, which its usage guide names; never read here, only copied)
while IFS= read -r x; do [ -n "$x" ] && [ -f "$FROM/$x" ] && { mkdir -p "$(dirname "$COPY/$x")"; cp -p "$FROM/$x" "$COPY/$x"; }; done < <(cfg copy_files)
[ -d "$FROM/node_modules" ] && ln -sfn "$FROM/node_modules" "$COPY/node_modules"
[ -f "$FROM/docs/.last-verify.json" ] && cp "$FROM/docs/.last-verify.json" "$OUT/ledger-before.json"
BOOT=(); while IFS= read -r x; do BOOT+=("$x"); done < <(cfg boot)
RV=(); while IFS= read -r x; do [ -n "$x" ] && RV+=(--route-value "$x"); done < <(cfg route_values)
[ ${#PHASES[@]} -gt 0 ] || while IFS= read -r x; do [ -n "$x" ] && PHASES+=("$x"); done < <(cfg phases)
U=.tfcore/utils; V=tests/.artifacts/verify
unset CLAUDE_PROJECT_DIR TF_METRICS_ROOT

# the Mac head (settings key mac_boot, on a Mac only): the app's own window through Appium, after the web run of the
# phase, on its list and its acceptance results; mac_prepare runs before the boot (the settings the app reads beside
# its build), mac_nav the clicks to a screen the code names none for, mac_sign_out the clicks that sign out, mac_parity
# the screens one of which the window shows first
MACBOOT=""; [ "$(uname)" = Darwin ] && MACBOOT="$(cfg mac_boot)"
mac_side() {   # <old|new> <phase>
  local S="$1" P="$2" URL MP NAV=() x
  while IFS= read -r x; do [ -n "$x" ] && NAV+=(--nav "$x"); done < <(cfg mac_nav)
  x="$(cfg mac_sign_out)"; [ -z "$x" ] || NAV+=(--sign-out "$x")   # a test profile that remembers its sign-in is signed out first
  rm -f $V/boot.json $V/screens.json $V/parity.json $V/verdicts.json $V/assets.json
  [ -f "$OUT/ledger-before.json" ] && cp "$OUT/ledger-before.json" docs/.last-verify.json
  MP="$(cfg mac_prepare)"; [ -z "$MP" ] || step "$S-mac-p$P-prepare" bash -c "$MP"
  local B=(); while IFS= read -r x; do B+=("${x//\{copy\}/$COPY}"); done < <(cfg mac_boot)   # {copy}: the copy's folder
  step "$S-mac-p$P-boot" bash $U/tf-verify-boot.sh start --head maccatalyst "${B[@]}"
  URL="$(sed -n 's/.*BOOTED .*url=\([^ ]*\).*/\1/p' "$OUT/$S-mac-p$P-boot.log" | tail -1)"
  if [ -z "$URL" ]; then
    printf '{"head": "mac", "ungraded": [{"screen": "every screen", "check": "screen", "why": "the Mac app did not boot (%s-mac-p%s-boot.log)"}]}\n' "$S" "$P" > "$OUT/$S-mac-p$P-coverage.json"
    return
  fi
  local MPAR=(); while IFS= read -r x; do [ -n "$x" ] && MPAR+=(--screen "$x"); done < <(cfg mac_parity)
  [ ${#MPAR[@]} -eq 0 ] || step "$S-mac-p$P-mockup" bash $U/tf-mockup-parity.sh --appium "$URL" "${MPAR[@]}" --list $V/list.json --json-out $V/parity.json
  step "$S-mac-p$P-screens" bash $U/tf-verify-screens.sh --appium "$URL" --list $V/list.json ${NAV[@]+"${NAV[@]}"}
  step "$S-mac-p$P-verdict" bash $U/tf-verify-verdict.sh "$APP" --started "$STARTED"
  cp $V/verdicts.json "$OUT/$S-mac-p$P-verdicts.json" 2>/dev/null
  for x in screens parity; do cp $V/$x.json "$OUT/$S-mac-p$P-$x.json" 2>/dev/null; done
  python3 "$ROOT/scripts/tf-real-app.py" coverage $V/list.json $V/screens.json --head mac --out "$OUT/$S-mac-p$P-coverage.json" >> "$OUT/$S-mac-p$P-verdict.log"
  step "$S-mac-p$P-stop" bash $U/tf-verify-boot.sh stop --port "${URL##*:}"
}

side() {   # <old|new>: the whole verify of every phase on the copy, with the framework the copy holds now
  local S="$1" P BASE PREP ARGS m f
  cd "$COPY" || exit 2
  bash $U/tf-verify-boot.sh stop > /dev/null 2>&1
  # both sides start from the same state: no run material of the other side, the app's own record, its run material
  for m in verify test-results testhost-data tmp; do rm -rf "tests/.artifacts/$m"; done
  while IFS= read -r m; do [ -n "$m" ] && [ -e "$FROM/$m" ] && { rm -rf "$COPY/$m"; mkdir -p "$COPY/$m"; rsync -a "$FROM/$m/" "$COPY/$m/"; }; done < <(cfg run_material)
  if [ ${#PHASES[@]} -eq 0 ]; then
    read -r -a PHASES <<< "$(bash $U/tf-verify-list.sh "$APP" all --phase all 2>/dev/null | sed -n 's/^PHASES //p')"
    [ ${#PHASES[@]} -gt 0 ] || PHASES=(1)
  fi
  for P in "${PHASES[@]}"; do
    bash $U/tf-verify-boot.sh stop > /dev/null 2>&1
    rm -f $V/*.json; [ -f "$OUT/ledger-before.json" ] && cp "$OUT/ledger-before.json" docs/.last-verify.json   # each phase starts from the app's own record
    step "$S-p$P-list" bash $U/tf-verify-list.sh "$APP" all --phase "$P" || { echo "real-app check: phase $P could not be listed ($OUT/$S-p$P-list.log)"; exit 2; }
    [ $UNIT -eq 1 ] && step "$S-p$P-unit" bash $U/tf-verify-tests.sh --no-browser --json-out $V/tests-unit.json
    step "$S-p$P-boot" bash $U/tf-verify-boot.sh start ${BOOT[@]+"${BOOT[@]}"}
    BASE="$(sed -n 's/.*BOOTED .*url=\([^ ]*\).*/\1/p' "$OUT/$S-p$P-boot.log" | tail -1)"
    [ -n "$BASE" ] || { echo "real-app check: the copy's host did not boot in phase $P ($OUT/$S-p$P-boot.log)"; tail -2 "$OUT/$S-p$P-boot.log" | cut -c1-400; exit 2; }
    # the one call that prepares the host is made again before each check that signs in: the app's own tests may undo it
    PREP="$(cfg prepare)"; PREP="${PREP//\{base\}/$BASE}"
    [ -z "$PREP" ] || step "$S-p$P-prepare-tests" bash -c "$PREP"
    step "$S-p$P-tests" bash $U/tf-verify-tests.sh --base "$BASE" --no-unit
    [ $UNIT -eq 1 ] && [ -f $V/tests-unit.json ] && step "$S-p$P-merge" bash $U/tf-verify-tests.sh --merge $V/tests-unit.json $V/tests.json
    [ -z "$PREP" ] || step "$S-p$P-prepare-screens" bash -c "$PREP"
    step "$S-p$P-screens" bash $U/tf-verify-screens.sh --list $V/list.json --base "$BASE" ${RV[@]+"${RV[@]}"}
    ARGS="$(python3 - $V/list.json "$(cfg route_values | tr '\n' ' ')" <<'PY'
import json, os, re, sys
d = json.load(open(sys.argv[1])); vals = dict(x.split("=", 1) for x in sys.argv[2].split())
routes, screens = [], []
for s in d.get("screens", []):
    r = re.sub(r"\{(\w+)[^}]*\}", lambda m: vals.get(m.group(1), m.group(0)), s.get("route") or "")
    if not r or "{" in r:
        continue
    routes.append(r)
    if s.get("mockup") and not (s.get("variant_of") and s.get("role")):   # a role's variant is the screen check's (Home, a variant of itself, is not: 9 Dec)
        screens.append("--screen %s=%s" % (os.path.splitext(os.path.basename(s["mockup"]))[0], r))
print(",".join(dict.fromkeys(routes))); print(" ".join(dict.fromkeys(screens)))
PY
)"
    step "$S-p$P-assets" bash $U/tf-assets.sh --base "$BASE" --paths "$(printf '%s\n' "$ARGS" | sed -n 1p)" --json-out $V/assets.json
    [ -z "$PREP" ] || step "$S-p$P-prepare-mockup" bash -c "$PREP"
    # shellcheck disable=SC2046
    step "$S-p$P-mockup" bash $U/tf-mockup-parity.sh --base "$BASE" $(printf '%s\n' "$ARGS" | sed -n 2p) --list $V/list.json --json-out $V/parity.json
    step "$S-p$P-verdict" bash $U/tf-verify-verdict.sh "$APP" --started "$STARTED"
    cp $V/verdicts.json "$OUT/$S-p$P-verdicts.json" 2>/dev/null
    for f in screens parity tests list; do cp $V/$f.json "$OUT/$S-p$P-$f.json" 2>/dev/null; done
    python3 "$ROOT/scripts/tf-real-app.py" coverage $V/list.json $V/screens.json $V/parity.json --head web --out "$OUT/$S-p$P-web-coverage.json" >> "$OUT/$S-p$P-verdict.log"
    step "$S-p$P-stop" bash $U/tf-verify-boot.sh stop
    [ -z "$MACBOOT" ] || mac_side "$S" "$P"
  done
  cd "$ROOT" || exit 2
}

# old: the framework the app has today. new: this framework, put into the copy exactly as it would go into the app.
[ $ONLY_NEW -eq 1 ] || side old
[ $ONLY_OLD -eq 0 ] || { echo "real-app check: old half kept in $OUT; run --only-new to compare"; exit 0; }
TF_REAL_APP_CHECK=off bash "$ROOT/update-framework.sh" "$COPY" > "$OUT/update.log" 2>&1 || { echo "real-app check: update-framework.sh failed on the copy ($OUT/update.log)"; exit 2; }
side new
OLD=(); NEW=()
for f in "$OUT"/old-p*-verdicts.json "$OUT"/old-mac-p*-verdicts.json; do [ -f "$f" ] && OLD+=("$f"); done
for f in "$OUT"/new-p*-verdicts.json "$OUT"/new-mac-p*-verdicts.json; do [ -f "$f" ] && NEW+=("$f"); done
[ ${#NEW[@]} -gt 0 ] || { echo "real-app check: no verdict was written"; exit 2; }
[ ${#OLD[@]} -gt 0 ] || { echo "real-app check: no run of the old framework on record to compare with; run without --only-new first"; exit 2; }
PRIV=""; [ "$(cfg private)" = "True" ] && PRIV="--private"
COV=(); for f in "$OUT"/new-*coverage.json; do [ -f "$f" ] && COV+=("$f"); done
MLOG=(); for f in "$OUT"/new-mac-p*-screens.json; do [ -f "$f" ] && MLOG+=("$f"); done   # signed in on the Mac? (stamp-ok asks)
ACC=(); [ -f "$(dirname "$CFG")/$APP-accepted.json" ] && ACC=(--accept "$(dirname "$CFG")/$APP-accepted.json")   # rows only the new checker fails, measured as the app's
python3 scripts/tf-real-app.py compare "$LABEL" --old "${OLD[@]}" --new "${NEW[@]}" ${COV[@]+--coverage "${COV[@]}"} ${MLOG[@]+--mac-login "${MLOG[@]}"} ${ACC[@]+"${ACC[@]}"} --secs "$(( $(date +%s) - T0 ))" --write $PRIV | tee "$OUT/result.md"
RC=${PIPESTATUS[0]}
[ $KEEP -eq 1 ] || rm -rf "$COPY/tests/.artifacts/build" 2>/dev/null
exit "$RC"
