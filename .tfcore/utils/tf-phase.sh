#!/usr/bin/env bash
# tf-phase.sh — mark which TechieFlow command is running (Sitting 4b, 2026-09-05).
#
#   bash .tfcore/utils/tf-phase.sh start <command> [App]   # step 0 of every task: prints the start
#                                                          # time and writes the marker
#   bash .tfcore/utils/tf-phase.sh show                    # prints the marker, or "none"
#   bash .tfcore/utils/tf-phase.sh end [command] [App]     # removes the marker; inside another command,
#                                                          # gives the marker back to that one (TfLens TF-057)
#   bash .tfcore/utils/tf-phase.sh goal [App]              # tf-goal.sh only: an unclaimed marker the first
#                                                          # command's `start` claims, keeping its started
#
# The marker is .tfcore/.session/phase.json:
#   {"cmd":"build-phase","app":"MyApp","started":"2026-09-05T16:19:38Z"}
# Who reads it:
#   - .tfcore/hooks/guard-db.sh: a migration runner is allowed only while the marker says
#     build-phase or fix-issues (MISS-TechieFlow-20260905-09: day-1 patched a database).
#   - tf-emit.sh: a run record that leaves `started` out gets it from here, so the start
#     time is a measurement, never reconstructed.
# A marker older than 24 h is ignored by the readers (a killed session must not keep a
# grant alive). The next `start` overwrites; `end` is optional tidiness.
# Never committed: .tfcore/.session/ is git-ignored. Exit 0 always except a usage error (2).
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DIR="$ROOT/.tfcore/.session"
FILE="$DIR/phase.json"
case "${1:-}" in
  start)
    CMD="${2:-}"
    [[ -z "$CMD" ]] && { echo "tf-phase: usage: tf-phase.sh start <command> [App]" >&2; exit 2; }
    CMD="${CMD#\*}"
    APP="${3:-}"
    NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    mkdir -p "$DIR"
    # A supervisor (tf-goal.sh) writes an unclaimed marker {"cmd":"goal",…} when its first cycle
    # starts. The first command of that run claims it and KEEPS its started: the run began when
    # the harness began reading, not when the agent got round to step 0 (MISS-TechieFlow-20260905-20:
    # a 38-minute stage 2 recorded a 27-second run because step 0 ran last).
    if [[ -f "$FILE" ]] && grep -q '"cmd":"goal"' "$FILE" && [[ -z "$(find "$FILE" -mmin +1440 2>/dev/null)" ]]; then
      NOW="$(sed -n 's/.*"started":"\([^"]*\)".*/\1/p' "$FILE")"
      echo "tf-phase: started taken from the supervisor's marker ($NOW)" >&2
    fi
    # A command started inside another one (*fix-issues and *build-phase run *verify inline) keeps
    # the outer command as "outer", written FIRST so a greedy `.*"started":"…"` read still takes this
    # command's own start. tf-verify-emit.sh and tf-fix-close.sh read it to tell the two starts
    # apart (TF-052: the inline verify took the fix's start and its record swallowed the fix's).
    OUTER=""; CHAINED=""
    if [[ -f "$FILE" && -z "$(find "$FILE" -mmin +1440 2>/dev/null)" ]]; then
      OC="$(sed -n 's/.*"cmd":"\([^"]*\)".*/\1/p' "$FILE")"; OA="$(sed -n 's/.*"app":"\([^"]*\)".*/\1/p' "$FILE")"
      OS="$(sed -n 's/.*"started":"\([^"]*\)".*/\1/p' "$FILE")"
      # Two starts inside one second are still two commands: the old `"$OS" != "$NOW"` test dropped the outer
      # command then, so a document step started in the build's first second ended by removing the build's marker
      # and the document guard with it (docs_30 failed on every fast machine, 30 Nov 2026).
      [[ -n "$OC" && -n "$OS" && "$OC" != "$CMD" && "$OC" != "goal" ]] \
        && OUTER="\"outer\":{\"cmd\":\"$OC\",\"app\":\"$OA\",\"started\":\"$OS\"},"
      # A command the task files run inside another one keeps the outer command's document baseline
      # (TrBlazeUI TF-002: *triage-and-fix started verify-phase and metrics-report, each wrote a new
      # baseline, and the rows the triage had just added had their findings relabelled OLD). The pairs
      # are the chains the task files name: build-phase, fix-issues and triage-and-fix run verify-phase;
      # triage-and-fix runs metrics-report. The marker is never ended, so a standalone verify after a
      # fix also keeps the fix's baseline: that can only make the gate stricter, never hide a finding.
      OOC="$(sed -n 's/^{"outer":{"cmd":"\([^"]*\)".*/\1/p' "$FILE")"
      case "$CMD" in
        verify-phase|metrics-report)
          for c in "$OC" "$OOC"; do
            case "$c" in build-phase|fix-issues|triage-and-fix) CHAINED="$c"; break ;; esac
          done ;;
      esac
    fi
    printf '{%s"cmd":"%s","app":"%s","started":"%s"}\n' "$OUTER" "$CMD" "$APP" "$NOW" > "$FILE"
    echo "$NOW"
    echo "tf-phase: $CMD${APP:+ $APP} started $NOW (marker .tfcore/.session/phase.json)" >&2
    # What a killed or failed run's tests made and left in the ledger is removed before this command starts
    # (owner, 30 Nov 2026: AstroLyfe's run left four test databases on the server). Not for a command run inside
    # another (a verify inside a build): the outer command's tests may still be using what they made.
    if [[ -z "$CHAINED" && -s "$ROOT/tests/.artifacts/resources.jsonl" && -f "$ROOT/.tfcore/utils/tf-resources.sh" ]]; then
      bash "$ROOT/.tfcore/utils/tf-resources.sh" --root "$ROOT" cleanup --quiet 2>&1 | sed 's/^/tf-phase: /' >&2 || true
    fi
    # and the test server's databases as this command starts: the closing check names one a test made under any name
    if [[ -z "$CHAINED" && -f "$ROOT/.tfcore/utils/tf-resources.sh" ]] && grep -qs '"Engine"' "$ROOT"/tests/verify/testsettings*.json; then
      bash "$ROOT/.tfcore/utils/tf-resources.sh" --root "$ROOT" snapshot 2>&1 | sed 's/^/tf-phase: /' >&2 || true
    fi
    # The document-check baseline (Sitting 4c, 2026-09-06): the findings the checklists and the
    # status file already carry when the command starts are recorded, so the gate and the Stop
    # hook block only on findings this command introduces (Schemas §7.1 decision 8: old projects
    # are repaired through *amend-docs, never by whichever command happens to run next).
    if [[ -n "$CHAINED" ]]; then
      echo "tf-phase: $CMD runs inside $CHAINED — keeping its document baseline (findings since $CHAINED started stay FAIL)" >&2
    elif [[ -x "$ROOT/.tfcore/utils/tf-doc-check.sh" || -f "$ROOT/.tfcore/utils/tf-doc-check.sh" ]]; then
      # Every file `tf-doc-check.sh --app` reads, not only the checklists and the status file: *amend-docs
      # and day-1 close on `--app`, so the BRD's, the Architecture's and the mockups' old findings read
      # as new and blocked the run (Lekhak TF-023, 131 of them). A baseline only relabels what was
      # already there, so a finding the command introduces still FAILs.
      docs=(); for f in "$ROOT"/docs/*-Checklist.md "$ROOT"/PROJECT-STATUS.md; do [[ -f "$f" ]] && docs+=("$f"); done
      appargs=(); [[ -n "$APP" && -d "$ROOT/docs" ]] && appargs=(--app "$APP")
      if [[ ${#docs[@]} -gt 0 || ${#appargs[@]} -gt 0 ]]; then
        ( cd "$ROOT" && bash .tfcore/utils/tf-doc-check.sh --root "$ROOT" --baseline-write ${appargs[@]+"${appargs[@]}"} ${docs[@]+"${docs[@]}"} 2>/dev/null | tail -1 >&2 ) || true
      fi
    fi
    # The framework's own scripts, against THIS project's real files, before the command
    # does anything (2026-09-09). Nine framework defects reached TfLens by being met
    # mid-build, and each cost a switch to the framework repo and back. Step 0 is the one
    # place every command already passes through, so the check lives here and no task file
    # has to mention it -- including commands added later.
    #
    # It NEVER blocks: a framework defect is reported and the command carries on, exactly
    # as a library gap does. Set TF_SKIP_SELFCHECK=1 to skip it (the self-tests do).
    if [[ "${TF_SKIP_SELFCHECK:-0}" != "1" && -f "$ROOT/.tfcore/utils/tf-selfcheck.sh" ]]; then
      sc="$(cd "$ROOT" && bash .tfcore/utils/tf-selfcheck.sh 2>/dev/null)" || true
      if grep -q '^FAIL' <<<"$sc"; then
        echo "tf-phase: the framework is broken on this project — log these in the feedback file and carry on:" >&2
        grep '^FAIL' <<<"$sc" >&2
        echo "tf-phase: entries to paste: bash .tfcore/utils/tf-selfcheck.sh --report" >&2
      else
        echo "tf-phase: framework self-check clean" >&2
      fi
      # upstream fixes this project has not re-checked: passed through whole, because "clean"
      # alone let an agent report two fixed problems to the owner as open (2026-09-11)
      sed -n '/^Fixed upstream, not yet re-checked here/,/tf-feedback.sh <App> --close/p' <<<"$sc" | sed 's/^/tf-phase: /' >&2
    fi
    ;;
  goal)
    # written by tf-goal.sh at the start of a run's first cycle; claimed by the first `start`
    NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    mkdir -p "$DIR"
    printf '{"cmd":"goal","app":"%s","started":"%s"}\n' "${2:-}" "$NOW" > "$FILE"
    echo "$NOW"
    ;;
  show)
    if [[ -f "$FILE" ]]; then cat "$FILE"; else echo "none"; fi
    ;;
  end)
    # A command started inside another one ends by giving the marker back to the outer one, whose start
    # tf-triage.sh close, tf-fix-close.sh and tf-emit.sh still read (TfLens TF-057: `end amend-docs`
    # inside *triage-and-fix deleted it). Ending the outer command by name, or a marker with no outer,
    # removes it.
    E="${2:-}"; E="${E#\*}"
    OUT="$(sed -n 's/^{"outer":\({[^}]*}\),.*/\1/p' "$FILE" 2>/dev/null)"
    IC="$(sed -n 's/.*"cmd":"\([^"]*\)".*/\1/p' "$FILE" 2>/dev/null)"
    if [[ -n "$OUT" && ( -z "$E" || "$E" == "$IC" ) ]]; then
      printf '%s\n' "$OUT" > "$FILE"
      echo "tf-phase: $IC ended — marker back to the outer command: $OUT"
    else
      rm -f "$FILE"
      echo "tf-phase: marker removed"
    fi
    ;;
  *)
    sed -n '2,20p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
    exit 2
    ;;
esac
exit 0
