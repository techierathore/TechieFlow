#!/usr/bin/env bash
# tests/install-scripts/run.sh — the four root scripts, typed the way the owner types them (2026-11-29).
#
# On the owner's Mac the two scaffold scripts answered "permission denied" when typed by path (they
# were stored without the execute bit), and `zsh update-framework.sh` stopped with "Refusing to update
# the reference template itself" (zsh has no BASH_SOURCE, so the script took the current folder for
# the framework). `sh update-framework.sh` stopped on a syntax error (bash in POSIX mode refuses
# process substitution). tests/install's npm check never saw any of it: it set 0755 itself and ran the
# scripts with `bash`. This test runs them on a Mac and on Linux (the Validate workflow runs every
# tests/*/run.sh in both jobs):
#
#   a  the four root scripts are executable in the repository
#   b  scaffold-greenfield, scaffold-brownfield and update-framework, typed by path from zsh (when
#      the machine has it), sh and bash, and started as `zsh <file>` and `sh <file>`, each into a
#      throw-away project under tests/.artifacts/: exit 0, the framework is there, the project's own
#      file untouched, and an update keeps the project's WORKFLOW.html
#   c  the same three with only the stock folders on PATH (a Mac with no Homebrew)
#   d  setup-machine.sh against a throw-away home: the right profile for zsh and for bash, one block
#      after two runs, the rest of the profile kept, nothing else in the home changed, tfyolo answers
#      in a new shell, and one line for each of node, dotnet, claude and opencode
#   e  WORKFLOW.html matches the command files, and --check fails once a command file changes
#
# Everything it writes is under tests/.artifacts/install-scripts/ (ignored), removed at the end.
# Run: bash tests/install-scripts/run.sh    (under a minute; exit 0 = every check passed)
set -u
export TF_REAL_APP_CHECK=off   # the suites update throw-away projects; the real-app gate is for real ones (tests/faults: real_app_08)
HERE="$(cd "$(dirname "$0")" && pwd)"; ROOT="$(cd "$HERE/../.." && pwd)"
WORK="$ROOT/tests/.artifacts/install-scripts/run.$$"
mkdir -p "$WORK"
trap 'rm -rf "$WORK"' EXIT
pass=0; fail=0
ok()  { pass=$((pass + 1)); echo "ok    $1"; }
bad() { fail=$((fail + 1)); echo "FAIL  $1"; [[ -n "${2:-}" ]] && echo "      $2"; return 0; }
OS="$(uname -s)"
STOCK=/usr/bin:/bin:/usr/sbin:/sbin

# ---- a: executable --------------------------------------------------------------------------
for f in scaffold-brownfield.sh scaffold-greenfield.sh update-framework.sh setup-machine.sh; do
  if [[ -f "$ROOT/$f" && -x "$ROOT/$f" ]]; then ok "a $f is executable"
  else bad "a $f is executable" "missing or not executable: chmod 755 $f, and commit the mode"; fi
done

# ---- b, c: the three scripts from each shell --------------------------------------------------
SHELLS="sh bash"
if command -v zsh >/dev/null 2>&1; then SHELLS="zsh $SHELLS"; else echo "note  zsh is not on this machine; the zsh cases are skipped"; fi

# one_round <label> <PATH> <how>   how: path (typed by path inside the shell) | interp (shell <file>)
one_round() {
  local label="$1" path="$2" sh="$3" how="$4" d out rc
  d="$WORK/$label"; mkdir -p "$d/brown"; echo "my code" > "$d/brown/app.txt"
  local run
  if [[ "$how" == path ]]; then run=""; else run="$sh "; fi
  out="$(cd "$d" && env -i HOME="$d" PATH="$path" TERM=dumb "$sh" -c "${run}'$ROOT/scaffold-greenfield.sh' '$d/green'" </dev/null 2>&1)"; rc=$?
  if [[ $rc -eq 0 && -f "$d/green/.tfcore/core-config.yaml" ]]; then ok "$label greenfield"
  else bad "$label greenfield" "exit $rc: $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; fi
  out="$(cd "$d/brown" && env -i HOME="$d" PATH="$path" TERM=dumb "$sh" -c "${run}'$ROOT/scaffold-brownfield.sh'" </dev/null 2>&1)"; rc=$?
  if [[ $rc -eq 0 && -f "$d/brown/.tfcore/core-config.yaml" && "$(cat "$d/brown/app.txt")" == "my code" ]]; then ok "$label brownfield"
  else bad "$label brownfield" "exit $rc: $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; fi
  echo "<html>my page</html>" > "$d/brown/WORKFLOW.html"
  out="$(cd "$d/brown" && env -i HOME="$d" PATH="$path" TERM=dumb "$sh" -c "${run}'$ROOT/update-framework.sh'" </dev/null 2>&1)"; rc=$?
  if [[ $rc -eq 0 && -f "$d/brown/WORKFLOW.html" && "$(cat "$d/brown/app.txt")" == "my code" ]] && printf '%s' "$out" | grep -q "Framework updated"; then ok "$label update (WORKFLOW.html kept)"
  else bad "$label update (WORKFLOW.html kept)" "exit $rc, page $( [[ -f "$d/brown/WORKFLOW.html" ]] && echo kept || echo deleted): $(printf '%s' "$out" | tail -2 | tr '\n' ' ')"; fi
}

for sh in $SHELLS; do
  one_round "b-$sh-by-path" "$PATH" "$sh" path
  [[ "$sh" != bash ]] && one_round "b-$sh-as-interpreter" "$PATH" "$sh" interp
done
if [[ "$OS" == Darwin ]]; then
  one_round "c-stock-zsh-by-path" "$STOCK" /bin/zsh path
  one_round "c-stock-sh-as-interpreter" "$STOCK" /bin/sh interp
else
  one_round "c-stock-sh-by-path" "$STOCK" sh path
fi

# ---- d: setup-machine.sh against a throw-away home ---------------------------------------------
listing() { ( cd "$1" && find . -print | LC_ALL=C sort ); }
# setup_case <label> <login shell> <profile basename the machine should get>
setup_case() {
  local label="$1" login="$2" want="$3" h="$WORK/home-$1" out rc
  mkdir -p "$h"
  printf 'export KEEP=1\n' > "$h/$want"; echo "keep" > "$h/other.txt"
  local before; before="$(listing "$h")"
  out="$(TF_HOME="$h" SHELL="$login" "$ROOT/setup-machine.sh" 2>&1)"; rc=$?
  TF_HOME="$h" SHELL="$login" "$ROOT/setup-machine.sh" >/dev/null 2>&1
  local blocks; blocks="$(grep -c '^# >>> TechieFlow tfyolo >>>$' "$h/$want" 2>/dev/null)"
  if [[ $rc -eq 0 && "$blocks" == 1 ]] && grep -qx 'export KEEP=1' "$h/$want"; then ok "d $label: one block in ~/$want after two runs, the rest kept"
  else bad "d $label: one block in ~/$want after two runs, the rest kept" "exit $rc, $blocks block(s): $(printf '%s' "$out" | head -2 | tr '\n' ' ')"; fi
  if [[ "$(listing "$h")" == "$before" && "$(cat "$h/other.txt")" == keep ]]; then ok "d $label: nothing else in the home changed"
  else bad "d $label: nothing else in the home changed" "$(diff <(echo "$before") <(listing "$h") | tr '\n' ' ')"; fi
  local lines; lines="$(printf '%s\n' "$out" | grep -cE '^(ok|missing) +(node|dotnet|claude|opencode)[ :]')"
  [[ "$lines" == 4 ]] && ok "d $label: one line for each of node, dotnet, claude and opencode" \
    || bad "d $label: one line for each of node, dotnet, claude and opencode" "$lines line(s): $(printf '%s' "$out" | tr '\n' '|')"
}
if command -v zsh >/dev/null 2>&1; then setup_case zsh "$(command -v zsh)" .zshrc; fi
if [[ "$OS" == Darwin ]]; then setup_case bash /bin/bash .bash_profile; else setup_case bash /bin/bash .bashrc; fi

# tfyolo answers in a new shell: outside a project (/) it refuses with its own message and exit 2,
# inside one it reaches the project's tf-yolo-start.sh (a stand-in here)
h="$WORK/home-bash"; prof="$h/.bash_profile"; [[ "$OS" == Darwin ]] || prof="$h/.bashrc"
p="$WORK/proj"; mkdir -p "$p/.tfcore/utils" "$p/sub"
printf '#!/usr/bin/env bash\necho "started with: $*"\n' > "$p/.tfcore/utils/tf-yolo-start.sh"
out="$(cd / && env -i HOME="$h" PATH="$STOCK" /bin/bash -c "source '$prof'; tfyolo" 2>&1)"; rc=$?
in="$(cd "$p/sub" && env -i HOME="$h" PATH="$STOCK" /bin/bash -c "source '$prof'; tfyolo -c" 2>&1)"
if [[ $rc -eq 2 && "$out" == *"no TechieFlow project"* && "$in" == "started with: -c" ]]; then ok "d tfyolo answers in a new bash"
else bad "d tfyolo answers in a new bash" "outside: exit $rc '$out'; inside: '$in'"; fi
if command -v zsh >/dev/null 2>&1; then
  in="$(cd "$p/sub" && env -i HOME="$WORK/home-zsh" PATH="$STOCK" zsh -f -c "source '$WORK/home-zsh/.zshrc'; tfyolo -c" 2>&1)"
  [[ "$in" == "started with: -c" ]] && ok "d tfyolo answers in a new zsh" || bad "d tfyolo answers in a new zsh" "'$in'"
fi
# the OpenCode folder lands on PATH only when it exists, and once
mkdir -p "$h/.opencode/bin"
got="$(env -i HOME="$h" PATH="$STOCK" /bin/bash -c "source '$prof'; source '$prof'; echo \"\$PATH\"")"
[[ "$got" == "$h/.opencode/bin:$STOCK" ]] && ok "d the OpenCode folder is put on PATH once" || bad "d the OpenCode folder is put on PATH once" "PATH=$got"
# a tool found in its own folder, not on PATH, is reported where it is: claude in ~/.local/bin, or opencode in
# ~/.opencode/bin on a machine whose stock PATH already holds a claude (a WSL with an npm-installed one, 29 Nov 2026)
tool=claude; tdir="$h/.local/bin"
if env -i PATH="$STOCK" /bin/sh -c 'command -v claude' >/dev/null 2>&1; then tool=opencode; tdir="$h/.opencode/bin"; fi
mkdir -p "$tdir"; printf '#!/bin/sh\n' > "$tdir/$tool"; chmod +x "$tdir/$tool"
out="$(env -i PATH="$STOCK" TF_HOME="$h" SHELL=/bin/bash /bin/bash "$ROOT/setup-machine.sh" 2>&1)"
printf '%s\n' "$out" | grep -qx "ok       $tool ($tdir/$tool)" && ok "d a tool in its own folder is found there" \
  || bad "d a tool in its own folder is found there" "$(printf '%s' "$out" | grep "$tool")"

# ---- e: WORKFLOW.html -------------------------------------------------------------------------
if command -v node >/dev/null 2>&1; then
  out="$(node "$ROOT/scripts/workflow-page.mjs" --check 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && ok "e WORKFLOW.html matches the command files" || bad "e WORKFLOW.html matches the command files" "$out"
  c="$WORK/page"; mkdir -p "$c/scripts" "$c/.tfcore"
  cp "$ROOT/scripts/workflow-page.mjs" "$c/scripts/"; cp -R "$ROOT/.tfcore/agents" "$c/.tfcore/"
  cp "$ROOT/opencode.jsonc" "$ROOT/WORKFLOW.html" "$ROOT"/*.sh "$c/"
  node "$c/scripts/workflow-page.mjs" --check >/dev/null 2>&1; rc0=$?
  printf '| `*new-thing {App}` | a command added after the page was built | `new-thing.md` |\n' >> "$c/.tfcore/agents/verifier.md"
  out="$(node "$c/scripts/workflow-page.mjs" --check 2>&1)"; rc=$?
  node "$c/scripts/workflow-page.mjs" >/dev/null 2>&1
  if [[ $rc0 -eq 0 && $rc -eq 1 && "$out" == *"older than the command files"* ]] && grep -q 'new-thing' "$c/WORKFLOW.html"; then ok "e a changed command file fails --check until the page is rebuilt"
  else bad "e a changed command file fails --check until the page is rebuilt" "copy check $rc0, after the change $rc: $out"; fi
else
  bad "e WORKFLOW.html" "node is not on PATH"
fi

echo
echo "install-scripts self-test: $pass passed, $fail failed"
[[ $fail -eq 0 ]] || exit 1
exit 0
