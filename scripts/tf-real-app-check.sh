#!/usr/bin/env bash
# scripts/tf-real-app-check.sh — a real app is the checker's test (owner, 7 Dec 2026; the proof set and its limits, 12 Dec).
#
# Before a framework version goes into any app: copy one app into this repository's run folder and run its verify there
# TWICE on the same copy: first with the framework the app has today (old), then with THIS framework put into the copy
# (new). Unit tests, boot, browser tests, screen check, asset check, mockup check, verdict (never --apply). A row that
# passes on the old and fails on the new stops the release. A row that fails on both is the app's or the copy's: it is
# listed for the app and stops nothing (scripts/tf-real-app.py says which and why).
#
#   bash scripts/tf-real-app-check.sh [<App>] --affected [--changed <file>]... [--base <folder>]   the proof a stamp may be given from
#   --no-tests: no unit or browser test is run (a quick check of screens and the Mac start check; such rows read NOT-TESTED)
#   bash scripts/tf-real-app-check.sh [<App>] --full                                 the weekly library run
#   bash scripts/tf-real-app-check.sh [<App>] --faults-only                          supplement an unchanged comparison
#   bash scripts/tf-real-app-check.sh [<App>] [--phase N]... [--head web|mac] [--screen <name>]...   a named part
#        [--from <app folder>] [--no-unit] [--keep] [--only-new] [--only-old]
#
# A fix to a checker is proved by the part it touched (owner, 12 Dec 2026). --affected works out from the files changed
# since the framework the last stamp proved (or the --changed files) the phases, head and screens they can affect
# (scripts/tf_real_app_set.py), prints that set, runs the faults suite beside it, and compares the two frameworks on that
# set only: the stamp may be given from that. --full is every phase on both heads, the weekly library run; the tool says
# when the last one was. A named part (--phase, --head, --screen) has its own copy and results under real-app/named/.
# It never writes the stamp or clears the comparison's evidence. Runs omitting tests are diagnostic too.
# A screen in the set this proof covers that a check did not grade stops the release (9 Dec's rule, narrowed 12 Dec).
# Every step has a time limit (timeLimits in .tfcore/core-config.yaml, tf-limit.sh) and the whole check one
# (releaseCheck); a step that reaches it stops with one plain line. On the Mac head the app is started, signed in and
# then every listed screen is opened inside it by its address and compared with the web head's list of controls for
# that screen, both heads on one seeded data folder (tf-mac-start.mjs, tf-mac-open.mjs; Verify:OpenScreen). Settings: scripts/real-app/<App>.json, or scripts/real-app/private/<App>.json (git-ignored). The
# app's own folder is only READ; the copy is tests/.artifacts/real-app/<App>. The result is recorded against the
# framework's fingerprint in scripts/real-app/last-check.json, which update-framework.sh reads. --only-new compares with
# the old run kept in tests/.artifacts/real-app/<App>-run; --only-old keeps the old half for a later --only-new. For a
# stamp the kept half counts only while nothing it was run on has changed (tf-real-app.py old-half); else it is run again.
# Exit 0 nothing stopped, 1 a row only the new framework fails or a screen of the set ungraded, 2 the check could not run.
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# settings inherited from a session are not this check's: TF_REGRESSION_UTILS alone would prove another folder's scripts
for v in ${!TF_@}; do case "$v" in TF_LIMIT_*|TF_PLAYWRIGHT_DIR|TF_REAL_APP_STAMP|TF_CASE_JOBS|TF_OWNER_SCREEN) ;; *) unset "$v" ;; esac; done
source "$ROOT/.tfcore/utils/tf-limit.sh"
ROWS=(); SHOTARGS=()
APP="TrStudio"; FROM=""; BASEF=""; TESTS=1; PHASES=(); UNIT=1; KEEP=0; ONLY_NEW=0; ONLY_OLD=0; HEAD=""; SCREENS=(); MODE=named; CHANGED=()
while [ $# -gt 0 ]; do
  case "$1" in
    --rows) shift; while [[ $# -gt 0 && "$1" != --* ]]; do ROWS+=("$1"); shift; done
      [[ ${#ROWS[@]} -gt 0 ]] || { echo "name the rows"; exit 2; } ;;
    --from) FROM="${2:-}"; shift 2 ;; --base) BASEF="${2:-}"; MODE=affected; shift 2 ;; --phase) PHASES+=("${2:-}"); shift 2 ;;
    --head) HEAD="${2:-}"; shift 2 ;; --screen) SCREENS+=("${2:-}"); shift 2 ;;
    --affected) MODE=affected; shift ;; --full) MODE=full; shift ;; --faults-only) MODE=faults; shift ;;
    --changed) CHANGED+=("${2:-}"); MODE=affected; shift 2 ;;
    --no-unit) UNIT=0; shift ;; --no-tests) TESTS=0; UNIT=0; shift ;; --keep) KEEP=1; shift ;; --only-new) ONLY_NEW=1; shift ;; --only-old) ONLY_OLD=1; shift ;;
    -h|--help) sed -n '2,30p' "$0"; exit 0 ;;
    *) APP="$1"; shift ;;
  esac
done
if [[ ${#ROWS[@]} -gt 0 ]]; then
  [[ $MODE == named && ${#PHASES[@]} == 1 && ${PHASES[0]} =~ ^[1-9][0-9]*$ && $ONLY_OLD$ONLY_NEW == 00 ]] ||
    { echo "real-app check: --rows needs one named phase, not a release check"; exit 2; }
  HEAD="${HEAD:-web}"
fi
case "$HEAD" in ""|web|mac) ;; *) echo "real-app check: --head is web or mac"; exit 2 ;; esac
if [ -n "$HEAD" ] || [ ${#PHASES[@]} -gt 0 ] || [ ${#SCREENS[@]} -gt 0 ] || [ "$UNIT" = 0 ]; then
  [ "$MODE" = named ] || { echo "real-app check: named parts and omitted tests cannot be combined with release proof"; exit 2; }
elif [ "$MODE" = named ]; then MODE=full; fi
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
RUN="$ROOT/tests/.artifacts/real-app"
mkdir -p "$RUN" || exit 2
if [ "$MODE" != named ]; then   # one check of an app at a time: a second one would clear the first one's evidence
  RUNNING="$RUN/$APP.running"; echo $$ > "$RUNNING.$$"
  p="$(cat "$RUNNING" 2>/dev/null)"; [ -z "$p" ] || kill -0 "$p" 2>/dev/null || rm -f "$RUNNING"   # its process has ended
  if ! ln "$RUNNING.$$" "$RUNNING" 2>/dev/null; then rm -f "$RUNNING.$$"; echo "real-app check: a check of $APP is running already (process ${p:-unknown}); this one was not started"; exit 2; fi
  rm -f "$RUNNING.$$"; trap 'rm -f "$RUNNING"' EXIT
fi
if [ "$MODE" = named ]; then
  mkdir -p "$RUN/named" || exit 2
  if [ "$ONLY_OLD" = 1 ] || [ "$ONLY_NEW" = 1 ]; then
    RUN="$RUN/named/split"
    mkdir -p "$RUN" || exit 2
  else
    RUN="$(mktemp -d "$RUN/named/XXXXXXXX")" || exit 2
  fi
  echo "Named run: $RUN/$APP-run/result.json"
elif [ "$MODE" = faults ]; then
  RUN="$(mktemp -d "$RUN/faults-XXXXXXXX")" || exit 2
  echo "Supplementary faults log: $RUN/$APP-run/faults.log"
fi
COPY="$RUN/$APP"; OUT="$RUN/$APP-run"; WEBL="$RUN/$APP-weblists"
PY_="$ROOT/scripts/tf-real-app.py"
BEFORE="$(python3 "$PY_" hash)" || exit 2   # before anything is chosen: an edit made after the choice would be in the copy and not in the set
T0=$(date +%s); STARTED="$(date -u +%Y-%m-%dT%H:%M:%SZ)"; TOTAL="$(cd "$ROOT" && tf_limit_secs releaseCheck)"
python3 "$PY_" last-full
MACBOOT=""; [ "$(uname)" = Darwin ] && MACBOOT="$(cfg mac_boot)"
[ ${#PHASES[@]} -gt 0 ] || while IFS= read -r x; do [ -n "$x" ] && PHASES+=("$x"); done < <(cfg phases)
[ ${#PHASES[@]} -gt 0 ] || PHASES=(1)
# the heads and phases of this run: WEBP and MACP hold " 1 2 " style lists; MSCR the Mac screens of the set
WEBP=" ${PHASES[*]} "; MACP=" ${PHASES[*]} "; MSCR=""; SET="$OUT.set.json"
[ "$HEAD" = mac ] && WEBP=" "; [ "$HEAD" = web ] && MACP=" "; [ -n "$MACBOOT" ] || MACP=" "
if [ "$MODE" = affected ]; then
  SET="$RUN/$APP.choosing.json"   # the last approval's set stays until this one is known to run on the app
  python3 "$PY_" affected "$CFG" --from "$FROM" ${BASEF:+--base "$BASEF"} ${CHANGED[@]+--changed "${CHANGED[@]}"} --out "$SET" || exit 2
  WEBP=" $(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))["heads"].get("web", [])))' "$SET") "
  MACP=" $(python3 -c 'import json,sys; print(" ".join(json.load(open(sys.argv[1]))["heads"].get("mac", [])))' "$SET") "
  MSCR="$(python3 -c 'import json,sys; print("|".join(json.load(open(sys.argv[1]))["screens"].get("mac", [])))' "$SET")"
  [ -n "$MACBOOT" ] || MACP=" "
  PHASES=(); for x in $WEBP $MACP; do case " ${PHASES[*]-} " in *" $x "*) ;; *) PHASES+=("$x") ;; esac; done
  # nothing is run on the app: the copy and the results of the last approval stay as they are, for the next comparison
  if [ -z "${WEBP// /}" ] && [ -z "${MACP// /}" ]; then COPY="$RUN/no-head/$APP"; OUT="$RUN/no-head/$APP-run"; WEBL="$RUN/no-head/$APP-weblists"; mkdir -p "$RUN/no-head" || exit 2; export TF_CASE_JOBS="${TF_CASE_JOBS:-8}"; fi   # nothing runs beside the suite: as many parts as the build gives it
  mv "$SET" "$OUT.set.json" && SET="$OUT.set.json" || exit 2
elif [ "$MODE" != faults ]; then
  SETM="$MACP"; [ "$MODE" = full ] && [ -n "$(cfg mac_boot)" ] && SETM=" ${PHASES[*]} "   # an app with a Mac head owes it on Linux too: the check stops for want of it
  python3 - "$SET" "$MODE" "$WEBP" "$SETM" ${SCREENS[@]+"${SCREENS[@]}"} <<'PY'
import json, sys
p, mode, web, mac, scr = sys.argv[1], sys.argv[2], sys.argv[3].split(), sys.argv[4].split(), sys.argv[5:]
heads = {h: v for h, v in (("web", web), ("mac", mac)) if v}
json.dump({"mode": mode, "heads": heads, "screens": {h: scr for h in heads} if scr else {}, "why": []}, open(p, "w"), indent=1)
PY
  [ ${#SCREENS[@]} -gt 0 ] && MSCR="$(IFS='|'; echo "${SCREENS[*]}")"
fi
if [ "$MODE" != faults ]; then
  echo "real-app check: $MODE — web head: phases${WEBP:- none}; Mac head: phases${MACP:- none}${MSCR:+; Mac screens: $MSCR}${SCREENS[*]:+; screens: ${SCREENS[*]}}"
  [ "$MODE" = affected ] && [ -z "${WEBP// /}" ] && [ -z "${MACP// /}" ] && echo "real-app check: the changed files change nothing a verify does; the faults suite is the proof"
  if [ $ONLY_NEW -eq 1 ]; then
    bash "$ROOT/.tfcore/utils/tf-clean.sh" "$OUT"/new-* "$OUT"/update.log >/dev/null || exit 2
  else
    bash "$ROOT/.tfcore/utils/tf-clean.sh" "$OUT" >/dev/null || exit 2
  fi
  mkdir -p "$COPY" "$OUT" "$WEBL" || exit 2
  cp "$SET" "$OUT/set.json" || exit 2
fi
# a step: its own time limit (by its kind), and the whole check's; one plain line when either is reached
lim() { case "$1" in old-mac-*-screens) echo screens ;; *-unit) echo unitTests ;; *-tests) echo browserTests ;; *-boot) echo boot ;; *-mac-*-screens) echo macStart ;; *-screens) echo screens ;;
        *-mockup) echo mockup ;; *-assets) echo assets ;; *-verdict) echo verdict ;; faults) echo faults ;; *) echo releaseStep ;; esac; }
step() { local n="$1" a rc k left; shift; a=$(date +%s); k="$(lim "$n")"
  left=$(( TOTAL - (a - T0) )); if [ "$TOTAL" -gt 0 ] && [ $left -le 0 ]; then
    echo "STOPPED the release check at its time limit ($((TOTAL / 60)) min, timeLimits.releaseCheck) before $n; no stamp is written" | tee -a "$OUT/steps.txt"; exit 2; fi
  ( cd "$ROOT" && tf_limit_secs "$k" ) > "$OUT/.lim" 2>/dev/null; local s; s="$(cat "$OUT/.lim")"; [ "$TOTAL" -gt 0 ] && [ "$s" -gt $left ] && s=$left
  tf_timeout "$s" "$@" > "$OUT/$n.log" 2>&1; rc=$?
  [ $rc -eq 124 ] && echo "STOPPED $n at its time limit ($((s / 60)) min, timeLimits.$k); it was ended, with what it started" | tee -a "$OUT/$n.log" "$OUT/steps.txt"
  printf '%s exit=%s secs=%s\n' "$n" "$rc" "$(( $(date +%s) - a ))" | tee -a "$OUT/steps.txt"; return $rc; }

# The suite's browser cases use the Playwright the app has; four copies of the suite share its cases (tests/cases.sh).
[ -n "${TF_PLAYWRIGHT_DIR:-}" ] || [ ! -d "$FROM/node_modules/playwright" ] || export TF_PLAYWRIGHT_DIR="$FROM"
export TF_CASE_JOBS="${TF_CASE_JOBS:-4}"
# Both release routes require a complete suite. A supplement keeps the original comparison and its date.
FAULTS_PID=""
PROOF=()
if [ "$MODE" != named ]; then
  PROOF=(--faults-hash "$BEFORE" --faults-log "$OUT/faults.log")
  if [ "$MODE" = faults ]; then
    mkdir -p "$OUT" || exit 2
    step faults bash "$ROOT/tests/faults/run.sh"
    rc=$?
    python3 "$PY_" supplement "$LABEL" "${PROOF[@]}" --faults-exit "$rc"
    exit $?
  fi
  if [ $ONLY_OLD -eq 0 ]; then ( step faults bash "$ROOT/tests/faults/run.sh" ) >/dev/null 2>&1 & FAULTS_PID=$!; fi
fi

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
# copy_files: git-ignored files the app's tests read, copied as they are (never read here)
while IFS= read -r x; do [ -n "$x" ] && [ -f "$FROM/$x" ] && { mkdir -p "$(dirname "$COPY/$x")"; cp -p "$FROM/$x" "$COPY/$x"; }; done < <(cfg copy_files)
[ -d "$FROM/node_modules" ] && ln -sfn "$FROM/node_modules" "$COPY/node_modules"
[ -f "$FROM/docs/.last-verify.json" ] && cp "$FROM/docs/.last-verify.json" "$OUT/ledger-before.json"
BOOT=(); while IFS= read -r x; do BOOT+=("$x"); done < <(cfg boot)
RV=(); while IFS= read -r x; do [ -n "$x" ] && RV+=(--route-value "$x"); done < <(cfg route_values)
U=.tfcore/utils; V=tests/.artifacts/verify
unset CLAUDE_PROJECT_DIR TF_METRICS_ROOT
HALF=("$OUT/old-half.json" "$COPY" "$FROM" "$CFG" "$SET")
if [ "$MODE" != named ] && [ $ONLY_NEW -eq 1 ]; then
  if why="$(python3 "$PY_" old-half check "${HALF[@]}")"; then echo "real-app check: $why"
  else echo "real-app check: the kept old half cannot be used: $why; it is run again"; ONLY_NEW=0; bash "$ROOT/.tfcore/utils/tf-clean.sh" "$OUT"/old-* >/dev/null || exit 2; fi
fi
[ "$MODE" = named ] || [ $ONLY_NEW -eq 1 ] || bash "$ROOT/.tfcore/utils/tf-clean.sh" "$WEBL" >/dev/null || exit 2   # an earlier run's lists are not this one's
mkdir -p "$WEBL"
[ "$MODE" = named ] || [ $ONLY_NEW -eq 1 ] || python3 "$PY_" old-half start "${HALF[@]}" || exit 2

# tf-clean resolves relative names from its own framework root, not the app copy.
# Both paths must point into the copy. Never merge into a previous phase's tree.
FIXTURES="$COPY/$V/fixtures"
SNAPSHOT="$COPY/tests/.artifacts/app-data/web-screens-fixtures"
replace_fixtures() {
  local src="$1" dst="$2"
  [ -d "$src" ] || { echo "Missing fixture source: $src"; return 1; }
  bash "$ROOT/.tfcore/utils/tf-clean.sh" "$dst" >/dev/null || return 1
  mkdir -p "$dst" && cp -R "$src/." "$dst/" && diff -qr "$src" "$dst"
}

# a run without its unit tests would be compared as if they had passed: it ends here, whichever half it is
cut_short() { bash $U/tf-verify-boot.sh stop >/dev/null 2>&1; [ -z "$FAULTS_PID" ] || kill "$FAULTS_PID" 2>/dev/null; echo "STOP: $1; nothing was compared and no stamp is written"; exit 2; }

# the web head of one phase: boot, the one call that prepares the host, browser tests, screens (only the named ones),
# assets, mockup, verdict. "list" alone gives the Mac start check the web head's list of controls and grades nothing.
web_side() {   # <old|new> <phase> [list]
  local S="$1" P="$2" ONLY="${3:-}" BASE PREP ARGS f n="$1-p$2"
  [ "$ONLY" = list ] && n="$S-p$P-weblist"
  bash $U/tf-verify-boot.sh stop > /dev/null 2>&1
  # list: the web head's run for the Mac verdict, which reads its tests (unit and browser) and its screens; the web head's
  # own assets, mockup and verdict are not run (12 Dec 2026: without the tests every Mac row read NOT-TESTED)
  # --no-tests: no unit or browser tests, and no older run's results left for a verdict to read (rows read NOT-TESTED)
  [ $TESTS -eq 1 ] || bash $U/tf-clean.sh $V/tests.json $V/tests-unit.json > /dev/null
  if [ $UNIT -eq 1 ]; then
    step "$n-unit" bash $U/tf-verify-tests.sh --no-browser --json-out $V/tests-unit.json; f=$?
    [ $f -ne 124 ] || cut_short "the unit tests of $n reached their time limit"
    [ $f -eq 0 ] || [ -f $V/tests-unit.json ] || cut_short "the unit tests of $n left no result ($OUT/$n-unit.log)"
  fi
  step "$n-boot" bash $U/tf-verify-boot.sh start ${BOOT[@]+"${BOOT[@]}"}
  BASE="$(sed -n 's/.*BOOTED .*url=\([^ ]*\).*/\1/p' "$OUT/$n-boot.log" | tail -1)"
  [ -n "$BASE" ] || { echo "real-app check: the copy's host did not boot in phase $P ($OUT/$n-boot.log)"; tail -2 "$OUT/$n-boot.log" | cut -c1-400; exit 2; }
  # the one call that prepares the host is made again before each check that signs in: the app's own tests may undo it
  PREP="$(cfg prepare)"; PREP="${PREP//\{base\}/$BASE}"
  [ -z "$PREP" ] || step "$n-prepare-tests" bash -c "$PREP"
  # the list for the Mac start check signs in by the app's own form (login_path) when the settings name it
  local LP=(); [ "$ONLY" = list ] && [ -n "$(cfg login_path)" ] && LP=(--login-path "$(cfg login_path)")
  # the web head fresh, for the Mac start check (owner, 12 Dec 2026): before any test, signed in by the app's own form,
  # the screen sign-in leads to and the home screen are graded, and the app's data is saved as it is then (web_fresh_save);
  # the Mac starts on that copy, so neither head opens on what an earlier one left open
  if [ -f "$U/tf-mac-start.mjs" ] && [[ "$MACP" == *" $P "* ]] && [ -n "$(cfg login_path)" ]; then
    python3 "$PY_" fresh-list $V/list.json $V/list-fresh.json
    step "$n-fresh-screens" bash $U/tf-verify-screens.sh --list $V/list-fresh.json --base "$BASE" ${RV[@]+"${RV[@]}"} --login-path "$(cfg login_path)" --json-out "$OUT/$S-p$P-fresh-screens.json"
    f="$(cfg web_fresh_save)"; [ -z "$f" ] || step "$n-fresh-save" bash -c "${f//\{dest\}/tests/.artifacts/app-data/web-fresh}"
  fi
  [ $TESTS -eq 1 ] && step "$n-tests" bash $U/tf-verify-tests.sh --base "$BASE" --no-unit
  [ $UNIT -eq 1 ] && [ -f $V/tests-unit.json ] && { step "$n-merge" bash $U/tf-verify-tests.sh --merge $V/tests-unit.json $V/tests.json || cut_short "the unit and browser results of $n could not be put together ($OUT/$n-merge.log)"; }
  [ -z "$PREP" ] || step "$n-prepare-screens" bash -c "$PREP"
  # one seeded data folder for both heads (Chatur TF-064): the web head's data as its screen check starts is saved, the
  # Mac starts on that copy (mac_prepare) and each screen's seed runs on both, so every screen is compared on the same data
  f="$(cfg web_fresh_save)"; [[ "$f" == *"{dest}"* ]] && [[ "$MACP" == *" $P "* ]] && step "$n-data-save" bash -c "${f//\{dest\}/tests/.artifacts/app-data/web-screens}"
  # and the files the seeds wrote on disk (their projects under verify/fixtures): a later screen's seed must not reach the
  # Mac's copy of an earlier screen (Chatur's board drew Agent workspace's rows on the Mac only, 12 Dec 2026, late)
  if [[ "$f" == *"{dest}"* ]] && [[ "$MACP" == *" $P "* ]]; then
    # An empty starting state must also replace files created by the later screen checks.
    if ! mkdir -p "$FIXTURES" || ! replace_fixtures "$FIXTURES" "$SNAPSHOT"; then
      bash $U/tf-verify-boot.sh stop >/dev/null 2>&1
      echo "STOP: could not save the web fixtures for $S phase $P"; exit 2
    fi
    SAVED_FIXTURES=1
  fi
  step "$n-screens" bash $U/tf-verify-screens.sh --list $V/list.json --base "$BASE" ${SHOTARGS[@]+"${SHOTARGS[@]}"} ${RV[@]+"${RV[@]}"} ${LP[@]+"${LP[@]}"}
  [ -f "$U/tf-mac-start.mjs" ] && [ -z "$ONLY" ] && cp $V/screens.json "$WEBL/p$P-screens.json" 2>/dev/null   # the web head's lists, for a later Mac-only run
  if [ "$ONLY" = list ]; then bash $U/tf-verify-boot.sh stop > /dev/null 2>&1; cp $V/screens.json "$OUT/$n-screens.json" 2>/dev/null; return; fi
  ARGS="$(python3 - $V/list.json "$(cfg route_values | tr '\n' ' ')" <<'PY'
import json, os, re, sys
d = json.load(open(sys.argv[1])); vals = dict(x.split("=", 1) for x in sys.argv[2].split())
routes, screens = [], []
for s in d.get("screens", []):
    r = re.sub(r"\{(\w+)[^}]*\}", lambda m: vals.get(m.group(1), m.group(0)), s.get("route") or "")
    if not r or "{" in r:
        continue
    routes.append(r)
    if s.get("mockup") and not (s.get("variant_of") and s.get("role")):   # a role's variant is the screen check's
        screens.append("--screen %s=%s" % (os.path.splitext(os.path.basename(s["mockup"]))[0], r))
print(",".join(dict.fromkeys(routes))); print(" ".join(dict.fromkeys(screens)))
PY
)"
  step "$n-assets" bash $U/tf-assets.sh --base "$BASE" --paths "$(sed -n 1p <<<"$ARGS")" --json-out $V/assets.json
  [ -z "$PREP" ] || step "$n-prepare-mockup" bash -c "$PREP"
  # shellcheck disable=SC2046
  [ -n "$(sed -n 2p <<<"$ARGS")" ] && step "$n-mockup" bash $U/tf-mockup-parity.sh --base "$BASE" $(sed -n 2p <<<"$ARGS") --list $V/list.json --json-out $V/parity.json
  # the words at each named control (tf-mockup-words.mjs): a report, it stops nothing (owner, 12 Dec 2026)
  local LPW=(); [ -n "$(cfg login_path)" ] && LPW=(--login-path "$(cfg login_path)")
  [ -f "$U/tf-mockup-words.mjs" ] && step "$n-words" bash $U/tf-mockup-parity.sh --words --base "$BASE" --list $V/list.json ${RV[@]+"${RV[@]}"} ${LPW[@]+"${LPW[@]}"} --phase "$P" --json-out "$OUT/$n-words.json"
  step "$n-verdict" bash $U/tf-verify-verdict.sh "$APP" --started "$STARTED"
  cp $V/verdicts.json "$OUT/$n-verdicts.json" 2>/dev/null
  for f in screens parity tests list; do cp $V/$f.json "$OUT/$n-$f.json" 2>/dev/null; done
  python3 "$PY_" coverage $V/list.json $V/screens.json $V/parity.json --head web --out "$OUT/$n-web-coverage.json" >> "$OUT/$n-verdict.log"
  step "$n-stop" bash $U/tf-verify-boot.sh stop
}

# the Mac head (settings key mac_boot, on a Mac only): the app started, signed in, and every screen opened inside it by
# its address and compared with the web head's list of controls (a framework with tf-mac-start.mjs); an older
# framework clicks through as it did. mac_prepare runs before the boot, mac_sign_out the clicks that sign out.
mac_side() {   # <old|new> <phase>
  local S="$1" P="$2" URL MP NAV=() x START=() WL
  while IFS= read -r x; do [ -n "$x" ] && NAV+=(--nav "$x"); done < <(cfg mac_nav)
  x="$(cfg mac_sign_out)"; [ -z "$x" ] || NAV+=(--sign-out "$x")
  if [[ ${#ROWS[@]} -gt 0 ]]; then
    START=(--click-through)
  elif [ -f "$U/tf-mac-start.mjs" ]; then
    WL="$OUT/$S-p$P-screens.json"   # this run's web head: its tests are what the Mac verdict reads, never an older run's
    if ! grep -q '"controls"' "$WL" 2>/dev/null; then web_side "$S" "$P" list; WL="$OUT/$S-p$P-weblist-screens.json"; fi
    for x in "$OUT"/$S-p*-screens.json "$WEBL"/p*-screens.json; do [ -f "$x" ] && [ "$x" != "$WL" ] && WL="$WL,$x"; done   # the screen on view may be another phase's
    [ -f "$OUT/$S-p$P-fresh-screens.json" ] && WL="$OUT/$S-p$P-fresh-screens.json,$WL"   # the web head fresh first
    START=(--start-check "$WL")
  fi
  rm -f $V/boot.json $V/screens.json $V/parity.json $V/verdicts.json $V/assets.json
  [ -f "$OUT/ledger-before.json" ] && cp "$OUT/ledger-before.json" docs/.last-verify.json
  MP="$(cfg mac_prepare)"; [ -z "$MP" ] || step "$S-mac-p$P-prepare" bash -c "$MP"
  if [ "$SAVED_FIXTURES" = 1 ]; then
    replace_fixtures "$SNAPSHOT" "$FIXTURES" || { echo "STOP: restored Mac fixtures do not match the web fixtures for $S phase $P"; exit 2; }
    echo "$S-mac-p$P: restored fixtures match the web snapshot" | tee -a "$OUT/steps.txt"
  fi
  local B=(); while IFS= read -r x; do B+=("${x//\{copy\}/$COPY}"); done < <(cfg mac_boot)   # {copy}: the copy's folder
  step "$S-mac-p$P-boot" bash $U/tf-verify-boot.sh start --head maccatalyst "${B[@]}"
  URL="$(sed -n 's/.*BOOTED .*url=\([^ ]*\).*/\1/p' "$OUT/$S-mac-p$P-boot.log" | tail -1)"
  if [ -z "$URL" ]; then
    printf '{"head": "mac", "ungraded": [{"screen": "every screen", "check": "screen", "why": "the Mac app did not boot (%s-mac-p%s-boot.log)"}]}\n' "$S" "$P" > "$OUT/$S-mac-p$P-coverage.json"
    return
  fi
  local MPAR=(); while IFS= read -r x; do [ -n "$x" ] && MPAR+=(--screen "$x"); done < <(cfg mac_parity)
  [ ${#MPAR[@]} -eq 0 ] || step "$S-mac-p$P-mockup" bash $U/tf-mockup-parity.sh --appium "$URL" "${MPAR[@]}" --list $V/list.json --json-out $V/parity.json
  step "$S-mac-p$P-screens" bash $U/tf-verify-screens.sh --appium "$URL" --list $V/list.json ${SHOTARGS[@]+"${SHOTARGS[@]}"} ${NAV[@]+"${NAV[@]}"} ${START[@]+"${START[@]}"} ${RV[@]+"${RV[@]}"}
  step "$S-mac-p$P-verdict" bash $U/tf-verify-verdict.sh "$APP" --started "$STARTED"
  cp $V/verdicts.json "$OUT/$S-mac-p$P-verdicts.json" 2>/dev/null
  for x in screens parity list; do cp $V/$x.json "$OUT/$S-mac-p$P-$x.json" 2>/dev/null; done
  python3 "$PY_" coverage $V/list.json $V/screens.json --head mac ${MSCR:+--screens "$MSCR"} --out "$OUT/$S-mac-p$P-coverage.json" >> "$OUT/$S-mac-p$P-verdict.log"
  step "$S-mac-p$P-stop" bash $U/tf-verify-boot.sh stop --port "${URL##*:}"
}

side() {   # <old|new>: the verify of every phase of the set on the copy, with the framework the copy holds now
  local S="$1" P m
  cd "$COPY" || exit 2
  bash $U/tf-verify-boot.sh stop > /dev/null 2>&1
  # both sides start from the same state: no run material of the other side, the app's own record, its run material
  bash "$ROOT/.tfcore/utils/tf-clean.sh" "$COPY/tests/.artifacts/verify" "$COPY/tests/.artifacts/test-results" "$COPY/tests/.artifacts/testhost-data" "$COPY/tests/.artifacts/tmp" >/dev/null
  while IFS= read -r m; do [ -n "$m" ] && [ -e "$FROM/$m" ] && { bash "$ROOT/.tfcore/utils/tf-clean.sh" "$COPY/$m" >/dev/null || exit 2; mkdir -p "$COPY/$m"; rsync -a "$FROM/$m/" "$COPY/$m/"; }; done < <(cfg run_material)
  for P in ${PHASES[@]+"${PHASES[@]}"}; do   # none when the changed files touch no head (only the faults suite proves them)
    SAVED_FIXTURES=0
    bash $U/tf-verify-boot.sh stop > /dev/null 2>&1
    rm -f $V/*.json; [ -f "$OUT/ledger-before.json" ] && cp "$OUT/ledger-before.json" docs/.last-verify.json   # each phase starts from the app's own record
    step "$S-p$P-list" bash $U/tf-verify-list.sh "$APP" all --phase "$P" || { echo "real-app check: phase $P could not be listed ($OUT/$S-p$P-list.log)"; exit 2; }
    if [[ ${#ROWS[@]} -gt 0 ]]; then
      python3 "$PY_" select "$V/list.json" "${ROWS[@]}" || exit 2
      SHOTARGS=(--shots-dir "$OUT/$HEAD")
      if [[ "$APP:$HEAD" == TrStudio:mac ]]; then
        TF_PROMPT_SCREEN="$(python3 -c 'import json,sys; print(next((s["name"] for s in json.load(open(sys.argv[1]))["screens"] if "REQ-FN-171" in s["rows"]), ""))' "$V/list.json")"
        export TF_PROMPT_SCREEN
      fi
      cp "$V/list.json" "$OUT/selection.json"
    fi
    [ ${#SCREENS[@]} -eq 0 ] || python3 - $V/list.json ${SCREENS[@]+"${SCREENS[@]}"} <<'PY'
import json, sys   # --screen: only the named screens are driven, and only their rows graded
d = json.load(open(sys.argv[1])); keep = set(sys.argv[2:])
d["screens"] = [s for s in d.get("screens", []) if s.get("name") in keep]
rows = {r for s in d["screens"] for r in s.get("rows", [])}
d["rows"] = [r for r in d.get("rows", []) if r.get("id") in rows]
json.dump(d, open(sys.argv[1], "w"), indent=1)
PY
    case "$WEBP" in *" $P "*) web_side "$S" "$P" ;; esac
    case "$MACP" in *" $P "*) [ -z "$MACBOOT" ] || mac_side "$S" "$P" ;; esac
    if [ "$S" = old ] && [ "$MODE" != named ]; then   # a phase nothing passes in can show no difference: say so now, not hours later
      for m in "$OUT/old-p$P-verdicts.json" "$OUT/old-mac-p$P-verdicts.json"; do
        [ ! -f "$m" ] || python3 "$PY_" old-passes "$m" || { [ -z "$FAULTS_PID" ] || kill "$FAULTS_PID" 2>/dev/null; exit 2; }
      done
    fi
  done
  cd "$ROOT" || exit 2
}

# old: the framework the app has today. new: this framework, put into the copy exactly as it would go into the app.
if [ $ONLY_NEW -eq 0 ] && [ ${#ROWS[@]} -eq 0 ]; then side old; [ "$MODE" = named ] || python3 "$PY_" old-half end "${HALF[@]}" || exit 2; fi
[ $ONLY_OLD -eq 0 ] || { echo "real-app check: old half kept in $OUT; run --only-new to compare"; exit 0; }
step update env TF_REAL_APP_CHECK=off bash "$ROOT/update-framework.sh" "$COPY" || { echo "real-app check: update-framework.sh failed on the copy ($OUT/update.log)"; exit 2; }
if [ "$MODE" != named ]; then   # the copy must hold this framework, the one the check began with
  INSTALLED="$(python3 "$PY_" installed "$COPY")" || { echo "real-app check: $INSTALLED"; exit 2; }
  PROOF+=(--framework "$BEFORE" "$INSTALLED")
  [ "$INSTALLED" = "$BEFORE" ] || { echo "STOP: the framework changed while the check ran (it began with $BEFORE and put in $INSTALLED); run it again and edit nothing under .tfcore meanwhile"; [ -z "$FAULTS_PID" ] || kill "$FAULTS_PID" 2>/dev/null; exit 2; }
fi
[ "$MODE" = named ] || { bash "$ROOT/.tfcore/utils/tf-clean.sh" "$WEBL" >/dev/null; mkdir -p "$WEBL"; }   # both halves begin without saved lists of the web head
side new
if [[ ${#ROWS[@]} -gt 0 ]]; then
  python3 "$PY_" rows "$OUT" "$APP" "${PHASES[0]}" "$HEAD" "$T0" "${ROWS[@]}"
  exit $?
fi
if [ -n "$FAULTS_PID" ]; then wait "$FAULTS_PID"; PROOF+=(--faults-exit "$?"); fi
OLD=(); NEW=()
for f in "$OUT"/old-p*-verdicts.json "$OUT"/old-mac-p*-verdicts.json; do [ -f "$f" ] && OLD+=("$f"); done
for f in "$OUT"/new-p*-verdicts.json "$OUT"/new-mac-p*-verdicts.json; do [ -f "$f" ] && NEW+=("$f"); done
[ ${#NEW[@]} -gt 0 ] || [ "$MODE" = affected ] || { echo "real-app check: no verdict was written"; exit 2; }
[ ${#OLD[@]} -gt 0 ] || [ ${#NEW[@]} -eq 0 ] || { echo "real-app check: no run of the old framework on record to compare with; run without --only-new first"; exit 2; }
PRIV=""; [ "$(cfg private)" = "True" ] && PRIV="--private"
COV=(); for f in "$OUT"/old-*coverage.json "$OUT"/new-*coverage.json; do [ -f "$f" ] && COV+=("$f"); done
MLOG=(); for f in "$OUT"/new-mac-p*-screens.json; do [ -f "$f" ] && MLOG+=("$f"); done   # signed in on the Mac? (stamp-ok asks)
OLISTS=(); for f in "$OUT"/old-p*-list.json "$OUT"/old-mac-p*-list.json; do [ -f "$f" ] && OLISTS+=("$f"); done
LISTS=(); for f in "$OUT"/new-p*-list.json "$OUT"/new-mac-p*-list.json; do [ -f "$f" ] && LISTS+=("$f"); done
ACC=(); [ -f "$(dirname "$CFG")/$APP-accepted.json" ] && ACC=(--accept "$(dirname "$CFG")/$APP-accepted.json")
python3 "$PY_" compare "$LABEL" --old ${OLD[@]+"${OLD[@]}"} --new ${NEW[@]+"${NEW[@]}"} ${COV[@]+--coverage "${COV[@]}"} ${MLOG[@]+--mac-login "${MLOG[@]}"} \
  ${LISTS[@]+--lists "${LISTS[@]}"} ${OLISTS[@]+--old-lists "${OLISTS[@]}"} ${ACC[@]+"${ACC[@]}"} --set "$OUT/set.json" ${PROOF[@]+"${PROOF[@]}"} --secs "$(( $(date +%s) - T0 ))" --write $PRIV | tee "$OUT/result.md"
RC=${PIPESTATUS[0]}
python3 "$PY_" last-full
[ $KEEP -eq 1 ] || bash "$ROOT/.tfcore/utils/tf-clean.sh" "$COPY/tests/.artifacts/build" >/dev/null 2>&1
exit "$RC"
