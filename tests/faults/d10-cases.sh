# The faults found on 8 Dec 2026 while finishing the real-app comparison of 7 Dec (owner, Mac mini).
# Uses run.sh's ok/bad/$SCRATCH/$ROOT/N30_CASES. Each fails on the framework of 7 Dec and passes now.

# --- the sweep took half of a copy of a project -------------------------------------------------------------------------
# scripts/tf-real-app-check.sh copies an app into tests/.artifacts/real-app/<App> with rsync -a, which keeps the app's
# own file dates. The session-start sweep read every file older than seven days as run material and deleted it: the
# copy lost its framework scripts and its test host's project file, and could no longer boot. A folder holding .tfcore/
# is one thing now: removed whole once its newest file is old, else untouched. Control: a loose old log still goes, and
# a copy whose every file is old goes whole.
sweep_10() {
  local d="$SCRATCH/d10_sweep" c="tests/.artifacts/real-app/Fx" o="tests/.artifacts/real-app/Old"
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/$c/.tfcore/utils" "$d/$c/src" "$d/$c/tests/.artifacts/verify" "$d/$o/.tfcore" "$d/tests/.artifacts/logs"
  printf 'x\n' > "$d/$c/.tfcore/utils/tf-portable.sh"; printf 'x\n' > "$d/$c/src/App.csproj"; printf '{}\n' > "$d/$c/tests/.artifacts/verify/boot.json"
  printf 'x\n' > "$d/$o/.tfcore/core-config.yaml"; printf 'log\n' > "$d/tests/.artifacts/logs/old.log"
  touch -t 202401010000 "$d/$c/.tfcore/utils/tf-portable.sh" "$d/$c/src/App.csproj" "$d/tests/.artifacts/logs/old.log"
  find "$d/$o" -exec touch -t 202401010000 {} +
  printf 'appSize: S\n' > "$d/.tfcore/core-config.yaml"
  printf '{}' | CLAUDE_PROJECT_DIR="$d" TF_SWEEP_FORCE=1 bash "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}/sweep-artifacts.sh" >/dev/null 2>&1
  [[ -f "$d/$c/.tfcore/utils/tf-portable.sh" && -f "$d/$c/src/App.csproj" && ! -e "$d/$o" && ! -f "$d/tests/.artifacts/logs/old.log" ]] \
    && ok sweep_10 "a copy of a project with a new file in it keeps its old files; a copy all old goes whole; an old loose log still goes" \
    || bad sweep_10 "copy's old script: $([[ -f "$d/$c/.tfcore/utils/tf-portable.sh" ]] && echo kept || echo DELETED); all-old copy: $([[ -e "$d/$o" ]] && echo KEPT || echo gone); loose log: $([[ -f "$d/tests/.artifacts/logs/old.log" ]] && echo KEPT || echo gone)"
}
N30_CASES+=(sweep_10)

# --- project A TF-082: a screen that is a tab of another screen was opened by its description ---------------------------
# `### Screen: Rules on a chart (the Rules on this chart tab of Chart view and Reading desk)` has no route of its own; the
# list took the brackets as its route and the screen check handed that sentence to the browser ("Cannot navigate to
# invalid URL"), so its rows could not pass. Now the list finds the parent by name in the UIDesigns and gives the screen
# the parent's route and the tab, and the screen check opens the parent and clicks the tab. Controls: a parent no
# UIDesign names leaves the screen NOT-MEASURED, a parent that draws no such tab is UNREACHABLE, the parent is graded as before.
_d10_tabs() {   # <dir>: an app whose Crate view has a Log tab, with a screen for the tab, one for a tab it lacks and one of an unknown parent
  local d="$1" n=0 s; mkdir -p "$d/docs/mockups" "$d/site"
  printf '%s\n' '# Fx — Checklist' '' '| ID | Title | Status | % | Remarks | Details |' '|---|---|---|---|---|---|' \
    '| REQ-UI-001 | One crate | Done | 90% | | |' '| REQ-UI-002 | The log of a crate | Done | 90% | | |' '| REQ-UI-003 | The weights of a crate | Done | 90% | | |' '| REQ-UI-004 | The notes of a shed | Done | 90% | | |' '' '## UI / Pages' > "$d/docs/Fx-Checklist.md"
  for s in 'Crate view|One crate' 'Crate log|The log of a crate' 'Crate weights|The weights of a crate' 'Shed notes|The notes of a shed'; do
    n=$((n + 1)); printf '%s\n' '' "### Page: ${s%%|*}" '' "<a id=\"d-req-ui-00$n\"></a>" "- **REQ-UI-00$n** — ${s#*|}. *Mockup:* mockups/crate-view.html" \
      "  - *Acceptance:* When the owner opens ${s%%|*}, then ${s#*|} shows." >> "$d/docs/Fx-Checklist.md"
  done
  printf '%s\n' '# Fx — UI Design' '' '### Screen: Crate view (`/crates/{id}`)' '' 'Mockup: mockups/crate-view.html' '' \
    '### Screen: Crate log (the Log tab of Crate view)' '' 'Mockup: mockups/crate-view.html (tab Log)' '' \
    '### Screen: Crate weights (the Weights tab of Crate view)' '' 'Mockup: mockups/crate-view.html (tab Weights)' '' \
    '### Screen: Shed notes (the Notes tab of Shed board)' '' 'Mockup: mockups/shed.html' > "$d/docs/Fx-UIDesign.md"
  _d09_page "$d/docs/mockups/crate-view.html" 'body{font:14px system-ui;padding:8px}' '<h1 data-testid="page-crate">Crate C-4</h1><p data-testid="crate-sum">Twelve kilos</p>'
  ( cd "$d" && python3 "$UTILS/tf-verify-list.py" Fx ui --phase 1 --json-out list.json > list.out 2>&1 )
}
as_082() {
  local d="$SCRATCH/as082" out
  rm -rf "$d"; _d10_tabs "$d"; out="$(_d09_listed "$d/list.json")"
  grep -q '^Crate log|/crates/{id}||REQ-UI-002|' <<<"$out" && grep -q "Crate log (/crates/{id}).*the tab 'Log' of Crate view" "$d/list.out" \
    && ok as_082a "a screen that is a tab of another is listed with its parent's route and the tab to open" \
    || bad as_082a "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  grep -q '^Shed notes|||REQ-UI-004|.*no UIDesign names a screen Shed board' <<<"$out" && grep -q '^Crate view|/crates/{id}|docs/mockups/crate-view.html|REQ-UI-001|' <<<"$out" \
    && ! grep -q 'the Log tab of' "$d/list.json" \
    && ok as_082b "control: a tab of a screen no UIDesign names gets no route and is not measured; the parent is listed as before" \
    || bad as_082b "$(tr '\n' '/' <<<"$out" | cut -c1-500)"
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_082c — needs playwright\n'; return; }
  cat > "$d/site/index.html" <<'HTML'
<!doctype html><html><head><meta charset="utf-8"><style>body{font:14px system-ui;padding:8px}</style></head><body><div id="app"></div>
<script>var a=document.getElementById('app');
if(/^\/crates\/\d+$/.test(location.pathname))a.innerHTML='<h1 data-testid="page-crate">Crate C-4</h1><p data-testid="crate-sum">Twelve kilos</p><div role="tablist"><button role="tab" onclick="document.getElementById(\'log\').hidden=false">Log</button></div><p id="log" hidden>Ten entries</p>';
else a.innerHTML='<p>Nothing here</p>';
</script></body></html>
HTML
  _d09_up "$d"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$D09_PORT" --list list.json --route-value id=4 --widths 1280 --themes light --no-menus \
      --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  _d09_down; out="$(_d09_screens "$d/s.json")"
  grep -q '^Crate log|OK||$' <<<"$out" && grep -q '^Crate view|OK||$' <<<"$out" \
    && ok as_082c "the screen check opens the parent and clicks the tab, and grades what it draws; the parent is graded as before" \
    || bad as_082c "$(tr '\n' '/' <<<"$out" | cut -c1-500) $(tail -2 "$d/s.log" | cut -c1-200)"
  grep -q '^Crate weights|UNREACHABLE||/crates/4 drew no tab "Weights" to open' <<<"$out" && grep -q '^Shed notes|NOT-MEASURED||not measured: Shed notes: ' <<<"$out" \
    && ok as_082d "control: a parent that draws no such tab is unreachable, and a tab of an unknown screen is not measured" \
    || bad as_082d "$(grep -E '^(Crate weights|Shed notes)' <<<"$out" | tr '\n' '/' | cut -c1-500)"
}
N30_CASES+=(as_082)
