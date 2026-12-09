#!/usr/bin/env bash
# tests/mirror/run.sh — harness parity (FR-40; Session 5, 2026-09-07, from MISS-TechieFlow-20260905-02:
# six task files edited in .tfcore were not copied to the Claude Code mirror for five days and no
# check ran). Checks:
#   1. every persona and task under .tfcore/{agents,tasks}/ is byte-identical in .claude/commands/TechieFlow/
#   2. the mirror holds nothing .tfcore no longer has (a removed command must be gone from both)
#   3. every .tfcore/tasks/*.md and .tfcore/agents/*.md is referenced from opencode.jsonc,
#      and every {file:./.tfcore/...} reference in opencode.jsonc resolves to a file
#   4. every task file is under the FR-43 frontier budget of 7,000 words, and the shared rule files
#      together stay under 3,000 (FR-44); every persona under 1,500
#   6. no script, embedded python or node block, or test file grows past its size limit, and one
#      already past it does not grow (size-check.py, ceilings in size-ceilings.txt)
# Run: bash tests/mirror/run.sh   (a second's work; the distribution pipeline runs it too)
set -u
export TF_REAL_APP_CHECK=off   # the suites update throw-away projects; the real-app gate is for real ones (tests/faults: real_app_08)
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; ROOT="$(cd "$HERE/../.." && pwd)"
source "$ROOT/.tfcore/utils/tf-portable.sh"   # tf_relpath, tf_read_lines: a stock Mac has neither
pass=0; fail=0
ok()  { pass=$((pass+1)); echo "ok   $*"; }
bad() { fail=$((fail+1)); echo "FAIL $*"; }
M="$ROOT/.claude/commands/TechieFlow"

# 1. byte-identical mirror
for kind in agents tasks; do
  n=0; d=0
  for f in "$ROOT/.tfcore/$kind"/*.md; do
    b="$(basename "$f")"; n=$((n+1))
    if [[ ! -f "$M/$kind/$b" ]]; then bad "$kind/$b is missing from the Claude Code mirror"; d=$((d+1))
    elif ! cmp -s "$f" "$M/$kind/$b"; then bad "$kind/$b differs from the Claude Code mirror (cp -p .tfcore/$kind/$b .claude/commands/TechieFlow/$kind/$b)"; d=$((d+1)); fi
  done
  [[ $d -eq 0 ]] && ok "$n $kind file(s) byte-identical in the Claude Code mirror"
done

# 2. nothing stale in the mirror
stale=0
for kind in agents tasks; do
  for f in "$M/$kind"/*.md; do
    [[ -f "$f" ]] || continue
    b="$(basename "$f")"
    [[ -f "$ROOT/.tfcore/$kind/$b" ]] || { bad "mirror holds $kind/$b, which .tfcore no longer has (remove it)"; stale=$((stale+1)); }
  done
done
[[ $stale -eq 0 ]] && ok "the mirror holds nothing .tfcore no longer has"

# 3. opencode.jsonc references
OC="$ROOT/opencode.jsonc"
if [[ -f "$OC" ]]; then
  miss=0
  for f in "$ROOT/.tfcore/tasks"/*.md "$ROOT/.tfcore/agents"/*.md; do
    rel="${f#$ROOT/}"
    [[ "$(basename "$f")" == _* ]] && continue    # a shared rule file is read by the tasks that name it, not registered as a command
    grep -qF "{file:./$rel}" "$OC" || { bad "opencode.jsonc does not reference $rel"; miss=$((miss+1)); }
  done
  [[ $miss -eq 0 ]] && ok "every command task and persona is referenced from opencode.jsonc"
  broken=0
  while IFS= read -r ref; do
    [[ -f "$ROOT/$ref" ]] || { bad "opencode.jsonc references $ref, which does not exist"; broken=$((broken+1)); }
  done < <(grep -o '{file:\./[^}]*}' "$OC" | sed 's/{file:\.\///; s/}$//' | sort -u)
  [[ $broken -eq 0 ]] && ok "every {file:} reference in opencode.jsonc resolves"
else
  bad "opencode.jsonc not found"
fi

# 4. instruction budgets
over=0
for f in "$ROOT/.tfcore/tasks"/*.md; do
  w=$(( $(wc -w < "$f") )); [[ $w -le 7000 ]] || { bad "$(basename "$f") is $w words, over the 7,000-word frontier budget (FR-43)"; over=$((over+1)); }
done
[[ $over -eq 0 ]] && ok "every task file is under 7,000 words (FR-43)"
# FR-26: the verify task specifically, which was 11,850 words and caused 63 of 128 recorded
# misses. Its own cap is 4,000, tighter than the 7,000 every task shares.
vw=$(( $(wc -w < "$ROOT/.tfcore/tasks/verify-phase.md" 2>/dev/null || echo 99999) ))   # $(( )): BSD wc pads
[[ $vw -le 4000 ]] && ok "verify-phase.md is $vw words (FR-26: at most 4,000)" \
                   || bad "verify-phase.md is $vw words, over the 4,000-word cap (FR-26)"
shared=$(( $(cat "$ROOT/.tfcore/tasks"/_*.md | wc -w) ))
[[ $shared -le 3000 ]] && ok "shared rule files total $shared words (FR-44: under 3,000)" || bad "shared rule files total $shared words, over 3,000 (FR-44)"

# FR-67: the same rule written in two places. A word cap stops a file growing; nothing
# stopped the SAME rule being copied into a second and a third file, which is how a rule
# set rots — the copies drift and a reader who finds one never learns there was another.
# 32 deliberate duplicates are baselined; the 33rd fails. MISS-TechieFlow-20260908-04.
# FR-68: a persona command that exists in one harness only. The mirror check above covers
# TASK FILES; a command with no task file of its own slipped past it for the whole reset --
# seven did (MISS-TechieFlow-20260908-06). OpenCode cannot alias, so every command name needs
# its own registration.
if cp_out="$(python3 "$ROOT/tests/mirror/cmd-parity.py" 2>&1)"; then
  ok "${cp_out#ok   }"
else
  bad "a persona command does not resolve in both harnesses"
  printf '%s\n' "$cp_out" | sed 's/^/     /'
fi

if dup_out="$(python3 "$ROOT/tests/mirror/dup-check.py" 2>&1)"; then
  ok "${dup_out#ok   }"
else
  bad "a rule is written in more than one place"
  printf '%s\n' "$dup_out" | sed 's/^/     /'
fi
overp=0
for f in "$ROOT/.tfcore/agents"/*.md; do
  w=$(( $(wc -w < "$f") )); [[ $w -le 1500 ]] || { bad "$(basename "$f") is $w words, over the 1,500-word persona cap (FR-44)"; overp=$((overp+1)); }
done
[[ $overp -eq 0 ]] && ok "every persona is under 1,500 words (FR-44)"

# 5. the two readable surfaces (Session 6, 2026-09-07)
#    The briefing and the README are what a person reads first. They grew to 344 KB and 121 KB, and
#    nothing counted them or noticed when they named a command the framework had removed.
brief="$ROOT/WorkFlow-Context.md"; readme="$ROOT/README.md"
if [[ -f $brief ]]; then
  w=$(( $(wc -w < "$brief") ))
  [[ $w -le 3000 ]] && ok "WorkFlow-Context.md is $w words (budget 3,000)" \
                    || bad "WorkFlow-Context.md is $w words, over the 3,000-word budget; the log belongs in docs/CHANGELOG.md"
else bad "WorkFlow-Context.md not found"; fi
if [[ -f $readme ]]; then
  w=$(( $(wc -w < "$readme") ))
  [[ $w -le 4000 ]] && ok "README.md is $w words (budget 4,000)" \
                    || bad "README.md is $w words, over the 4,000-word budget; move the detail into docs/"
else bad "README.md not found"; fi

# 5b. no readable surface names a command the framework removed in Sitting 4c
gone_hits=0
for f in "$brief" "$readme"; do
  [[ -f $f ]] || continue
  while read -r cmd; do
    if grep -qi -- "$cmd" "$f"; then
      bad "$(basename "$f") names '$cmd', a command removed in Sitting 4c"; gone_hits=$((gone_hits+1))
    fi
  done <<< "author-brd
create-brd
advanced-elicitation
document-project
index-docs
shard-doc
execute-checklist
kb-mode-interaction
create-competitor-analysis
perform-market-research
create-backend-architecture
create-brownfield-architecture
create-front-end-architecture
create-full-stack-architecture"
done
[[ $gone_hits -eq 0 ]] && ok "no readable surface names a removed command"

# 5c. FR-47 — a public-facing document names no private project.
#     The names themselves are never written into this repository: they are read from a per-machine
#     file, ~/.techieflow/private-names.txt (one name per line, '#' comments). Without it the check
#     says so and passes, because a clone on another machine cannot know the owner's private repos.
priv_file="${TF_PRIVATE_NAMES:-$HOME/.techieflow/private-names.txt}"
if [[ -f $priv_file ]]; then
  leaks=0
  tf_read_lines priv < <(grep -v '^[[:space:]]*#' "$priv_file" | grep -v '^[[:space:]]*$' | tr -d '\r')
  while IFS= read -r f; do
    for n in ${priv[@]+"${priv[@]}"}; do
      grep -q -w -- "$n" "$f" 2>/dev/null && { bad "FR-47: $(tf_relpath "$ROOT" "$f") names a private project"; leaks=$((leaks+1)); }
    done
  done < <(printf '%s\n' "$readme" "$brief"; find "$ROOT/.tfcore/templates" -name '*.md' -o -name '*.yaml' 2>/dev/null)
  [[ $leaks -eq 0 ]] && ok "FR-47: the README, the briefing and the templates name no private project (${#priv[@]} names checked)"
else
  ok "FR-47: skipped, no private-name list at $priv_file"
fi

# 5c2. The framework is technology-neutral WHERE IT SAYS IT IS: no persona, task or shared rule
#      names a language, database, UI library, browser driver or host. Those belong to a project's
#      stack answers, never to the instructions every project receives. The scripts are another
#      matter and are not checked here: tf-build.sh is .NET's and the verify tools are Playwright's,
#      which is a known limit of this version, recorded in WorkFlow-Context §6.
stack_words='dotnet|\.NET|blazor|maui|csproj|playwright|chromium|react|angular|vue|postgres|postgresql|mysql|sqlite|mongodb|azure|aws|gcp|kubernetes|django|rails|spring boot'
hits=0
while IFS= read -r f; do
  m="$(grep -oniE "(^|[^[:alnum:].])($stack_words)([^[:alnum:]]|$)" "$f" 2>/dev/null | head -1)"
  [[ -n "$m" ]] && { bad "a task or persona names a technology: $(tf_relpath "$ROOT" "$f"):$m"; hits=$((hits+1)); }
done < <(find "$ROOT/.tfcore/agents" "$ROOT/.tfcore/tasks" -name '*.md' 2>/dev/null)
[[ $hits -eq 0 ]] && ok "no persona, task or shared rule names a language, database, UI library, driver or host"

# 5d. FR-42 — the Codex adapter is gone and stays gone (removed 2026-09-07, D-14).
#     The one allowed mention is the telemetry schema's note that `codex` is a RETIRED harness
#     value: records written before the removal carry it and a reader must still understand them.
#     Two checks, because the delivery scripts legitimately still name the paths they REMOVE.
#     (a) the shipped framework and the readable files may not say Codex at all;
#     (b) the delivery scripts may not carry a Codex code path — the markers that would deploy,
#         generate or dispatch to it. The install test is exempt: its job is to prove removal.
codex_hits=0
while IFS= read -r hit; do
  file="${hit%%:*}"
  [[ "$file" == "$ROOT/.tfcore/telemetry/SCHEMA.md" ]] && continue
  bad "FR-42: $(tf_relpath "$ROOT" "$file") still names Codex"
  codex_hits=$((codex_hits+1))
done < <(grep -rilI 'codex' "$ROOT/.tfcore" "$ROOT/.claude/commands" "$ROOT/.opencode" \
           "$ROOT/package.json" "$ROOT/README.md" "$ROOT/WorkFlow-Context.md" 2>/dev/null \
         | grep -vE '/\.session/|/node_modules/' | sed 's/$/:/')
[[ $codex_hits -eq 0 ]] && ok "FR-42: the shipped framework and the readable files name no Codex"

paths=0
for f in "$ROOT/scaffold-brownfield.sh" "$ROOT/scaffold-greenfield.sh" "$ROOT/update-framework.sh" "$ROOT/scripts/install.mjs"; do
  if grep -qiE 'tf-codex-bind|tf-codex-telemetry|codex-adapter|codex exec|harness codex|deployCodexAdapter' "$f" 2>/dev/null; then
    bad "FR-42: $(basename "$f") still carries a Codex code path"; paths=$((paths+1))
  fi
done
[[ $paths -eq 0 ]] && ok "FR-42: no delivery script carries a Codex code path"
for leftover in "$ROOT/.codex" "$ROOT/.agents" \
                "$ROOT/.tfcore/hooks/codex-adapter.py" "$ROOT/.tfcore/utils/tf-codex-bind.py"; do
  [[ -e "$leftover" ]] && bad "FR-42: $(basename "$leftover") is still on disk"
done
[[ ! -e "$ROOT/.codex" && ! -e "$ROOT/.agents" ]] && ok "FR-42: .codex/ and .agents/ are gone from the framework"
# WORKFLOW.html came back on 2026-11-29 (owner), but only as the page scripts/workflow-page.mjs builds
# from the command files; the hand-written one removed on 2026-09-07 must not return.
if [[ ! -e "$ROOT/WORKFLOW.html" ]] || grep -q 'Built by scripts/workflow-page.mjs' "$ROOT/WORKFLOW.html"; then
  ok "FR-62: WORKFLOW.html, when present, is the page built from the command files"
else bad "FR-62: WORKFLOW.html is not the built page (rebuild it: node scripts/workflow-page.mjs)"; fi

# 7. no file under tests/ names a private project (owner, 5 Dec 2026: this repository is public, and a night's run had
#    put one project's mockups and review findings under tests/). Unlike 5c, the case needs names on every machine,
#    so the two the owner named are kept here ROT13 (add one: printf '%s\n' <name> | tr a-z n-za-m), and 5c's
#    per-machine list is read as well. A fixture needs an app: invent one (Orchardly).
PRIVATE_ROT13="nfgebylsr nfgebylhsr yrxunx"
_private_names() { printf '%s\n' $PRIVATE_ROT13 | tr 'a-z' 'n-za-m'; [[ -f $priv_file ]] && grep -v '^[[:space:]]*#' "$priv_file" | grep -v '^[[:space:]]*$' | tr -d '\r'; }
_private_in() {   # <dir>: the files under it that name a private project, any case
  grep -rIliF --exclude-dir=.artifacts --exclude-dir=node_modules -f <(_private_names) "$1" 2>/dev/null
}
pv="$ROOT/tests/.artifacts/tmp/private.$$"; mkdir -p "$pv/t"
printf 'a fixture of %s\n' "$(printf 'yrxunx' | tr 'a-z' 'n-za-m' | tr 'a-z' 'A-Z')" > "$pv/t/x.txt"; printf 'Orchardly\n' > "$pv/t/y.txt"
ctl="$(_private_in "$pv/t")"; rm -rf "$pv"
hits="$(_private_in "$ROOT/tests" | sed "s|^$ROOT/||")"
if [[ -z "$hits" && "$ctl" == */x.txt ]]; then ok "no file under tests/ names a private project (and a file that does is found)"
else bad "a file under tests/ names a private project, or the control was missed (control: ${ctl:-none})"; printf '%s\n' "$hits" | sed 's/^/     /'; fi

# 6. size limits: 600 lines and 40,000 bytes a script, 30 lines a python or node block inside
#    bash, 1,500 lines a test file. A file already over is listed with its size and may not grow.
if sz_out="$(python3 "$ROOT/tests/mirror/size-check.py" 2>&1)"; then
  ok "${sz_out#ok   }"
else
  bad "a script, an embedded block or a test file grew past its size limit"
  printf '%s\n' "$sz_out" | sed 's/^/     /'
fi

echo
echo "mirror self-test: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
