#!/usr/bin/env bash
# tests/mockup-check/run.sh — the mockup quality check (tf-mockup-check.py) and its Stop-hook gate (tf-mockup-gate.py).
#
# as-reviewed/ holds Orchardly, an invented app: mockups that carry every fault of two invented owner's reviews
# (reviews/), its UI design, the reviews written as findings (docs/Orchardly-Owner-Findings.md), and two present
# pages of its source (Tree view, Profile). The faults are the ones the owner found by eye on a real project's mockups
# (4 Dec 2026); no file here is taken from a private project (case private_names). The check must fail on each fault,
# by name, and pass on the corrected twin make-fixtures.py writes. controls/ holds what must NOT be flagged:
# each one a wrong flag the check gave on another project's mockups before it was fixed.
#   bash tests/mockup-check/run.sh            # all
#   bash tests/mockup-check/run.sh gate       # one
# Exit 0 all held, 1 a case failed. Reads no clock. Python 3 standard library only.
set -u
unset CLAUDE_PROJECT_DIR TF_PROJECT_DIR
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/../.." && pwd)"
UTILS="$ROOT/.tfcore/utils"
CHK=(python3 "$UTILS/tf-mockup-check.py")
SCRATCH="$ROOT/tests/.artifacts/mockup-check.$$"
mkdir -p "$SCRATCH"
trap '[[ -n "${TF_KEEP:-}" ]] || rm -rf "$SCRATCH"' EXIT
fail=0
only="${1:-}"
R1="$HERE/reviews/Orchardly-Review-One.txt"; R2="$HERE/reviews/Orchardly-Review-Two.txt"
ok()  { printf 'ok   %s — %s\n' "$1" "$2"; }
bad() { printf 'FAIL %s — %s\n' "$1" "$2"; fail=1; }
want() { [[ -z "$only" || "$only" == "$1" ]]; }

python3 "$HERE/make-fixtures.py" "$SCRATCH" >/dev/null || { echo "FAIL fixtures — make-fixtures.py did not run"; exit 1; }
FIXED="$SCRATCH/corrected"

# --- every fault the owner found by eye, by name, on the mockups as reviewed ------------------------------------------
if want as_reviewed; then
  out="$("${CHK[@]}" --app Orchardly --root "$HERE/as-reviewed" --review "$R1" --review "$R2")"; rc=$?
  miss=0
  check() { grep -qE -- "$2" <<<"$out" || { printf '     not flagged: %s\n' "$1"; miss=$((miss+1)); }; }
  for s in varieties rootstocks sites settings user-profile advisor-notes pruning-rules spray-plans; do check "sentence beside the title on $s" "^FAIL header $s\.html: a sentence beside the title"; done
  nh="$(grep -c '^FAIL header ' <<<"$out")"
  [[ $nh -ge 22 && $nh -le 26 ]] || { printf '     %s header sentences flagged; the fixture draws 24\n' "$nh"; miss=$((miss+1)); }
  grep -q '^FAIL header index\.html' <<<"$out" && { echo "     index.html (the mockup index) was checked as a screen"; miss=$((miss+1)); }
  check "the toolbar's four buttons against six menus" "the toolbar has 4 button\(s\) against 6 menu\(s\)"
  check "two-row harvest by month" "harvest-table draws 2 row\(s\); OF-24"
  check "two-row spray links" "spray-table draws 2 row\(s\); OF-24"
  check "four counts on the rules tab against two kinds" "tree-view\.html: fired-counts gives 4 counts but lists 2 kind\(s\)"
  check "Refresh on sites" '^FAIL buttons ([0-9]+ screens \(.*)?sites\.html.*: "Refresh"'
  check "Open the tree list on home" '^FAIL buttons home\.html: "Open the tree list" opens tree-list\.html, whose list this page already draws'
  check "the Weather tab without the chart the present page draws" 'tree-view\.html: tab "Weather" draws no chart; the present page'
  check "user-profile without orchard details (present page)" 'user-profile\.html: the present page .* Orchard name, Orchard region, Orchard size'
  check "user-profile without orchard details (owner)" 'user-profile\.html: OF-30'
  check "the advisor's role banner" 'home-advisor\.html: "You are signed in as an advisor'
  check "the calculation stamp" 'tree-view\.html: OF-21'
  grep -q 'have no finding' <<<"$out" && { echo "     a point of the two reviews has no finding"; miss=$((miss+1)); }
  [[ $rc -eq 1 && $miss -eq 0 ]] && ok as_reviewed "every fault of the owner's two reviews fails by name ($(grep -c '^FAIL' <<<"$out") lines)" \
                                 || bad as_reviewed "exit $rc, $miss fault(s) not flagged as named"
fi

# --- the corrected twin passes, and the document check runs the mockup check ---------------------------------------------
if want corrected; then
  out="$("${CHK[@]}" --app Orchardly --root "$FIXED" --review "$R1" --review "$R2")"; rc=$?
  [[ $rc -eq 0 && "$out" == *"0 FAIL on 30 screen(s)"* && "$out" == *"3 question(s) to answer"* ]] && ok corrected "the corrected set passes; three questions stay for the analyst" \
    || { bad corrected "exit $rc on the corrected set"; grep '^FAIL' <<<"$out" | head -5; }
  d1="$(bash "$UTILS/tf-doc-check.sh" --root "$HERE/as-reviewed" --app Orchardly --quiet --strict | grep -c '\[mockup ')"
  d2="$(bash "$UTILS/tf-doc-check.sh" --root "$FIXED" --app Orchardly --quiet --strict | grep -c '^FAIL.*\[mockup ')"
  [[ $d1 -gt 20 && $d2 -eq 0 ]] && ok doc_check "tf-doc-check runs the mockup check ($d1 findings as reviewed, none corrected)" || bad doc_check "doc-check gave $d1 and $d2 mockup findings"
fi

# --- owner findings are kept: a fault fixed on one screen cannot come back on another ------------------------------------
if want findings; then
  d="$SCRATCH/back"; rm -rf "$d"; cp -R "$FIXED" "$d"
  python3 - "$d/docs/mockups/sites.html" <<'PY'
import sys; p = sys.argv[1]; h = open(p, encoding="utf-8").read()
open(p, "w", encoding="utf-8").write(h.replace('<main class="page" data-testid="page-sites">', '<main class="page" data-testid="page-sites"><div class="alert info">You are signed in as an admin: sites belong to the owner.</div>', 1))
PY
  out="$("${CHK[@]}" --app Orchardly --root "$d")"
  grep -q '^FAIL owner sites\.html: OF-32' <<<"$out" && ok findings_back "the role banner, removed from home, is caught when it comes back on Sites" || bad findings_back "a fixed fault came back on another screen unflagged"
  grep -v 'Orchardly-Review-Two.txt 3.6 ' "$FIXED/docs/Orchardly-Owner-Findings.md" > "$d/docs/Orchardly-Owner-Findings.md"
  out="$("${CHK[@]}" --app Orchardly --root "$d" --review "$R2")"
  grep -q 'point(s) of Orchardly-Review-Two.txt have no finding.*3\.6' <<<"$out" && ok findings_cover "a review point with no finding is refused (3.6)" || bad findings_cover "a review point with no finding passed"
  printf '| OF-99 | 2026-12-04 | x 1 | x | every screen | colour: green |\n| OF-98 | 2026-12-04 | x 2 | x |  | no-text: x |\n' >> "$d/docs/Orchardly-Owner-Findings.md"
  out="$("${CHK[@]}" --app Orchardly --root "$d")"
  grep -q 'OF-99: check "colour: green" is not one of' <<<"$out" && grep -q 'OF-98: no scope' <<<"$out" && ok findings_shape "a finding with an unknown check or no scope is refused" || bad findings_shape "a malformed finding passed"
fi

# --- what must not be flagged ---------------------------------------------------------------------------------------------
if want controls; then
  out="$("${CHK[@]}" --root "$HERE/controls" --app Ctl)"; rc=$?
  [[ $rc -eq 0 ]] && ok controls "none of the wrong flags of the four-project run comes back ($(grep -c . "$HERE/controls/docs/Ctl-UIDesign.md") lines of UI design)" \
                  || { bad controls "exit $rc on the controls"; grep '^FAIL' <<<"$out"; }
  out="$("${CHK[@]}" --root "$HERE/controls" --app Ctl --findings /dev/null --mockups "$HERE/controls/bad")"; rc=$?
  n="$(grep -c '^FAIL' <<<"$out")"
  [[ $rc -eq 1 && $n -eq 3 ]] && ok controls_bad "their faulty twins are flagged (header, Refresh, toolbar action); a menu's drop-down in the toolbar is not" || { bad controls_bad "exit $rc, $n FAIL on the faulty twins"; echo "$out"; }
fi

# --- the Stop hook's gate -------------------------------------------------------------------------------------------------
_proj() {   # <dir> <source> <cmd>: a project closing a command this session
  rm -rf "$1"; cp -R "$2" "$1"; mkdir -p "$1/.tfcore/.session"
  printf '{"session_id":"t"}\n' > "$1/.tfcore/.session/claude-code.json"; touch -t 202601010000 "$1/.tfcore/.session/claude-code.json"
  printf '{"cmd":"%s","app":"Orchardly","started":"2026-12-04T00:00:00Z"}\n' "$3" > "$1/.tfcore/.session/phase.json"
  printf '# status\n' > "$1/PROJECT-STATUS.md"
}
_gate() {   # <dir> <message> [transcript] -> exit code; stderr in $SCRATCH/gate.err
  TF_HOOK_INPUT="$(python3 -c 'import json,sys; print(json.dumps({"last_assistant_message":sys.argv[1],"transcript_path":sys.argv[2]}))' "$2" "${3:-}")" \
    python3 "$UTILS/tf-mockup-gate.py" --root "$1" 2>"$SCRATCH/gate.err"
}
if want gate; then
  g="$SCRATCH/g1"; _proj "$g" "$HERE/as-reviewed" mockups
  _gate "$g" "done"; rc=$?
  [[ $rc -eq 2 ]] && grep -q "fail the mockup check" "$SCRATCH/gate.err" && ok gate_fails "a mockups run on the reviewed set may not end" || bad gate_fails "the gate let it end (exit $rc)"
  g="$SCRATCH/g2"; _proj "$g" "$FIXED" mockups
  _gate "$g" "done"; rc=$?
  [[ $rc -eq 2 ]] && grep -q "not answered per screen" "$SCRATCH/gate.err" && ok gate_asks "a clean set still waits for the three answers" || bad gate_asks "exit $rc without the answers"
  table="$(python3 "$UTILS/tf-mockup-check.py" --app Orchardly --root "$g" --ask | sed 's/|  |$/| yes, drawn so |/')"
  _gate "$g" "Mockups done.
$table"; rc=$?
  [[ $rc -eq 0 ]] && ok gate_passes "a clean set with every question answered ends" || { bad gate_passes "exit $rc with the answers"; cat "$SCRATCH/gate.err"; }
  g="$SCRATCH/g3"; _proj "$g" "$FIXED" amend-docs
  grep -v 'Orchardly-Review-One.txt 10 ' "$FIXED/docs/Orchardly-Owner-Findings.md" > "$g/docs/Orchardly-Owner-Findings.md"
  cp "$R1" "$g/docs/Orchardly-Review-One.txt"
  printf '{"type":"user","message":{"content":"*amend-docs Orchardly docs/Orchardly-Review-One.txt"}}\n' > "$SCRATCH/t.jsonl"
  _gate "$g" "$table" "$SCRATCH/t.jsonl"; rc=$?
  [[ $rc -eq 2 ]] && grep -q "have no finding" "$SCRATCH/gate.err" && ok gate_review "*amend-docs given a review may not end with a point unrecorded" || bad gate_review "exit $rc"
  g="$SCRATCH/g4"; _proj "$g" "$HERE/as-reviewed" build-phase; find "$g/docs" -type f -exec touch -t 202501010000 {} +
  _gate "$g" "done"; rc=$?
  [[ $rc -eq 0 ]] && ok gate_other "a command that touched no mockup is not held by them" || bad gate_other "exit $rc"
  g="$SCRATCH/g1"
  TF_HOOK_INPUT='{"stop_hook_active":true}' python3 "$UTILS/tf-mockup-gate.py" --root "$g" 2>/dev/null; rc=$?
  [[ $rc -eq 0 ]] && ok gate_loop "stop_hook_active lets a wedged turn end" || bad gate_loop "exit $rc"
fi
exit $fail
