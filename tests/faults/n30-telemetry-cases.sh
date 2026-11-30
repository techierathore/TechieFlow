# tests/faults/n30-telemetry-cases.sh — sourced by tests/faults/run.sh (owner, 30 Nov 2026; MISS-TechieFlow-20261130-17).
# A run record written with a wrong figure is voided, and the right record is written after it. Both carry the same
# command and start (the start is measured, never typed again), and every reader named a void's run by that pair alone,
# so the corrected record was voided too and the run's time left every figure. A void now names the matching records
# above it on the stream (append-only, so line order is write order; the two were written in the same second), and a
# record written after it counts. A void written after its run, as every old one was, is unchanged.

void_30() {
  local d="$SCRATCH/void30" T="${TF_REGRESSION_TELEMETRY:-$(dirname "$UTILS")/telemetry}" v
  rm -rf "$d"; mkdir -p "$d/docs/metrics" "$d/.tfcore"
  for s in gates sessions commits misses; do : > "$d/docs/metrics/$s.jsonl"; done
  cat > "$d/docs/metrics/runs.jsonl" <<'JS'
{"kind":"run","cmd":"build-phase","app":"Fx","started":"2026-11-30T03:31:09Z","ended":"2026-11-30T08:32:15Z","duration_s":18066,"files_written":52,"ts":"2026-11-30T08:32:15Z"}
{"kind":"run-void","app":"Fx","cmd":"build-phase","started":"2026-11-30T03:31:09Z","reason":"files_written was typed","ts":"2026-11-30T08:32:30Z"}
{"kind":"run","cmd":"build-phase","app":"Fx","started":"2026-11-30T03:31:09Z","ended":"2026-11-30T08:32:35Z","duration_s":18086,"files_written":58,"ts":"2026-11-30T08:32:30Z"}
{"kind":"run","cmd":"fix-issues","app":"Fx","started":"2026-11-29T09:00:00Z","ended":"2026-11-29T10:00:00Z","duration_s":3600,"ts":"2026-11-29T10:00:00Z"}
{"kind":"run-void","app":"Fx","cmd":"fix-issues","started":"2026-11-29T09:00:00Z","reason":"guessed start","ts":"2026-11-29T11:00:00Z"}
JS
  v="$(bash "$T/tf-metrics.sh" --rollup "$d" --json 2>/dev/null | python3 -c '
import json, sys
try:
    d = json.load(sys.stdin)
except Exception:
    print("unparsable"); raise SystemExit
ph = (d.get("phases") or {}).get("phases") or {}
print("%s|%s|%s" % (d.get("runs_voided_n"), (ph.get("build-phase") or {}).get("runs"), "gone" if not ph.get("fix-issues") else "kept"))' 2>&1)"
  [[ "$v" == "2|1|gone" ]] \
    && ok void_30 "a void takes out the records written before it, not the corrected record written after it with the same start; a plain void still takes its run out" \
    || bad void_30 "voided count | build-phase runs counted | the plainly voided run: $v (want 2|1|gone)"
}

N30_CASES+=(void_30)
