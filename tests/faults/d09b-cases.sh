# tests/faults/d09b-cases.sh — sourced by tests/faults/run.sh; the hook faults of 7 Dec 2026, evening (TrBlazeUI TF-007 and
# TF-008, and a false refusal of the run guard found the same day). Uses run.sh's ok/bad/$SCRATCH/$ROOT/N30_CASES.
# Each case fails on the hooks of that afternoon and passes now; each carries a control that must read as before.
# Point the cases at another hooks folder with TF_REGRESSION_HOOKS=<folder>.

_d09b_hooks() { printf '%s' "${TF_REGRESSION_HOOKS:-$ROOT/.tfcore/hooks}"; }
# <hook file> <project root> <command> [<folder the command runs in>] -> prints BLOCK or ALLOW and the hook's last line
_d09b_ask() {
  local hook="$(_d09b_hooks)/$1" root="$2" err rc
  err="$(python3 -c "import json,sys;print(json.dumps({'tool_name':'Bash','cwd':sys.argv[2],'permission_mode':'bypassPermissions','tool_input':{'command':sys.argv[1]}}))" "$3" "${4:-$2}" \
    | CLAUDE_PROJECT_DIR="$root" TF_PROJECT_DIR="$root" TF_OWNER_SCREEN=0 bash "$hook" 2>&1 >/dev/null)"; rc=$?
  case $rc in 2) printf 'BLOCK %s' "$(tail -1 <<<"$err" | cut -c1-120)" ;; 0) printf 'ALLOW' ;; *) printf 'rc=%s' "$rc" ;; esac
}
# <label> <want> <hook> <root> <command>: appends to $_d09b_bad when the verdict is another
_d09b_want() {
  local got; got="$(_d09b_ask "$3" "$4" "$5")"
  [[ "$got" == "$2"* ]] || _d09b_bad="$_d09b_bad [$1: want $2, got $got: $(cut -c1-60 <<<"$5")]"
}

# --- TrBlazeUI TF-007: the sweep removed the folder TMPDIR points to, and every build then failed ---------------------
# The start sweep took the old files of tests/.artifacts/tmp, found the folder empty and removed it ("removed 0 file(s),
# 1 dir(s)"); TMPDIR still named it, so MSBuild could not make its temporary folder (MSB1025) and the build was reported
# as "no rung could build". Now the run's temporary folder is never removed, and the folder the run environment names
# as TMPDIR is made again on every session start it is missing, inside the hourly throttle too.
# Controls: its old files still go; another emptied folder is still removed; a dry run makes nothing.
# The fixture is a project of its own inside the scratch folder; the real TMPDIR is never touched.
_d09b_sweep() {   # <project> [<extra env assignment>]
  printf '{}' | env CLAUDE_PROJECT_DIR="$1" TF_PROJECT_DIR="$1" TMPDIR="$1/tests/.artifacts/tmp" TMP="$1/tests/.artifacts/tmp" TEMP="$1/tests/.artifacts/tmp" \
    ${2:+"$2"} bash "$(_d09b_hooks)/sweep-artifacts.sh" 2>&1
}
sweep_09b() {
  local d="$SCRATCH/sweep09b" t out
  rm -rf "$d"; t="$d/tests/.artifacts/tmp"
  mkdir -p "$d/.tfcore/.session" "$t/npm-cache" "$d/tests/.artifacts/old/run1"
  printf 'export TMPDIR=%s\nexport TMP=%s\nexport TEMP=%s\n' "$t" "$t" "$t" > "$d/.tfcore/.session/run-env.sh"
  printf 'x\n' > "$t/stale.txt"; printf 'x\n' > "$t/npm-cache/stale.json"; printf 'x\n' > "$d/tests/.artifacts/old/run1/stale.log"
  touch -t 202601010000 "$t/stale.txt" "$t/npm-cache/stale.json" "$d/tests/.artifacts/old/run1/stale.log"
  out="$(_d09b_sweep "$d" TF_SWEEP_FORCE=1)"
  [ -d "$t" ] && ok sweep_09ba "the sweep empties the run's temporary folder and leaves the folder itself, which TMPDIR names" \
    || bad sweep_09ba "tests/.artifacts/tmp is gone after the sweep: $(cut -c1-120 <<<"$out")"
  [ ! -e "$t/stale.txt" ] && [ ! -e "$t/npm-cache" ] && [ ! -e "$d/tests/.artifacts/old" ] && grep -q 'removed 3 file(s), ' <<<"$out" \
    && ok sweep_09bb "control: its old files, the emptied folder under it and another emptied folder still go" \
    || bad sweep_09bb "$(cut -c1-120 <<<"$out"); left: $(cd "$d/tests/.artifacts" && find . | tr '\n' ' ')"
  # the folder is missing when a session starts, inside the throttle hour (the stamp of the sweep above is seconds old)
  rm -rf "$t"; out="$(_d09b_sweep "$d")"
  [ -d "$t" ] && ok sweep_09bc "a session that starts with the folder missing gets it back, inside the hourly throttle too" \
    || bad sweep_09bc "TMPDIR names tests/.artifacts/tmp and the session start left it missing"
  rm -rf "$t"; out="$(_d09b_sweep "$d" TF_SWEEP_DRY_RUN=1)"
  [ ! -e "$t" ] && ok sweep_09bd "control: a dry run makes nothing" || bad sweep_09bd "a dry run made tests/.artifacts/tmp"
}
N30_CASES+=(sweep_09b)

# --- TrBlazeUI TF-008: ordinary package and search commands read as forbidden ones ------------------------------------
# `npm install --no-save @playwright/test` was refused as `playwright install` (the word playwright anywhere near the
# word install), and `grep -r "process\.env" tests` as reading .env, a file that holds secrets (the text searched FOR
# was read as a file). Now `playwright install` is matched only as the command being run, and for a search command the
# text it searches for is not a file. Controls: installing the browsers is still refused however it is started, and a
# search IN a secrets file is still refused.
guard_09b() {
  local d="$SCRATCH/guard09b" _d09b_bad=""
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/tests/.artifacts"; printf '{"name":"fx","private":true}\n' > "$d/package.json"
  _d09b_want a ALLOW guard-run.sh "$d" 'npm install --no-save @playwright/test'
  _d09b_want a ALLOW guard-run.sh "$d" 'npm install -D playwright'
  [[ -z "$_d09b_bad" ]] && ok guard_09ba "installing the Playwright library into a project that has a package.json is allowed" || bad guard_09ba "$_d09b_bad"
  _d09b_bad=""
  _d09b_want b ALLOW guard-run.sh "$d" 'grep -r "process\.env" tests'
  _d09b_want b ALLOW guard-run.sh "$d" 'grep -rn -E "appsettings|\.env" tests docs'
  _d09b_want b ALLOW guard-run.sh "$d" 'grep -rn -e "\.env" tests | head -5'
  _d09b_want b ALLOW guard-run.sh "$d" 'rg -n "process\.env" tests'
  [[ -z "$_d09b_bad" ]] && ok guard_09bb "searching source for a text that ends in .env is allowed (grep and rg, plain, -E and -e)" || bad guard_09bb "$_d09b_bad"
  _d09b_bad=""
  _d09b_want c BLOCK guard-run.sh "$d" 'npx playwright install chromium'
  _d09b_want c BLOCK guard-run.sh "$d" 'npx --yes playwright@1.50.0 install'
  _d09b_want c BLOCK guard-run.sh "$d" 'python3 -m playwright install'
  _d09b_want c BLOCK guard-run.sh "$d" './node_modules/.bin/playwright install --with-deps'
  _d09b_want c BLOCK guard-run.sh "$d" 'npm install -g playwright'
  _d09b_want c BLOCK guard-run.sh "$d" 'cd tests/.artifacts && npm install --no-save @playwright/test'
  [[ -z "$_d09b_bad" ]] && ok guard_09bc "control: installing the browsers is still refused however it is started, and so is a global install and an install where no package.json is" || bad guard_09bc "$_d09b_bad"
  _d09b_bad=""
  _d09b_want d BLOCK guard-run.sh "$d" 'grep -r KEY .env'
  _d09b_want d BLOCK guard-run.sh "$d" 'grep -r "process\.env" src/.env'
  _d09b_want d BLOCK guard-run.sh "$d" 'grep -e KEY -e "\.env" .env.local'
  _d09b_want d BLOCK guard-run.sh "$d" 'grep -A 3 "\.env" .env'
  _d09b_want d BLOCK guard-run.sh "$d" 'grep -f .env notes.txt'
  _d09b_want d BLOCK guard-run.sh "$d" 'rg -g .env KEY'
  _d09b_want d BLOCK guard-run.sh "$d" 'cat .env'
  [[ -z "$_d09b_bad" ]] && ok guard_09bd "control: a search in a secrets file, or one that takes its text from it, is still refused, and so is reading it" || bad guard_09bd "$_d09b_bad"
}
N30_CASES+=(guard_09b)

# --- the framework's own script, run inside a copy of a project under tests/.artifacts, was refused ---------------------
# `cd tests/.artifacts/real-app/<App> && bash .tfcore/utils/tf-verify-boot.sh stop --port 5099` was refused with "a
# redirect writes /,": a script under tests/.artifacts is read as run material, and a comment of the framework's own
# script ("into tests/.artifacts/verify/run-<port>/, and …") read as a redirect. Now a script at .tfcore/utils or
# .tfcore/hooks of a project copy under tests/.artifacts that is byte for byte this project's own script of that name
# is the framework's code: read for git, not for outside writes. Controls: a copy that differs is read in full; so is
# a script there with no framework script of its name; a hand-written run-material script that redirects outside the
# project is refused; git inside an identical copy is still refused.
copy_09b() {
  local d="$SCRATCH/copy09b" c _d09b_bad=""
  rm -rf "$d"; c="$d/tests/.artifacts/real-app/Fx"
  mkdir -p "$d/.tfcore/.session" "$d/.tfcore/utils" "$d/.tfcore/hooks" "$c/.tfcore/utils" "$c/.tfcore/hooks" "$d/tests/.artifacts/harness"
  printf '%s\n' '#!/usr/bin/env bash' '# stop: one build at a time into tests/.artifacts/verify/run-<port>/, and that copy is served' \
    'echo "stopped ${2:-}"' > "$d/.tfcore/utils/tf-fx-boot.sh"
  printf '%s\n' '#!/usr/bin/env bash' '# the log of a run > /var/log/fx-hook.log, kept by the owner' 'exit 0' > "$d/.tfcore/hooks/fx-hook.sh"
  printf '%s\n' 'git status --short' > "$d/.tfcore/utils/tf-fx-git.sh"   # one line: the guard reads a script's first command
  cp "$d/.tfcore/utils/tf-fx-boot.sh" "$d/.tfcore/utils/tf-fx-git.sh" "$c/.tfcore/utils/"; cp "$d/.tfcore/hooks/fx-hook.sh" "$c/.tfcore/hooks/"
  _d09b_want a ALLOW guard-run.sh "$d" 'cd tests/.artifacts/real-app/Fx && bash .tfcore/utils/tf-fx-boot.sh stop --port 5099'
  _d09b_want a ALLOW guard-run.sh "$d" 'bash tests/.artifacts/real-app/Fx/.tfcore/hooks/fx-hook.sh'
  _d09b_want a ALLOW guard-run.sh "$d" "bash $c/.tfcore/utils/tf-fx-boot.sh stop"
  [[ -z "$_d09b_bad" ]] && ok copy_09ba "the framework's own script, byte for byte, run inside a project copy under tests/.artifacts is not refused for a line of its own text" || bad copy_09ba "$_d09b_bad"
  _d09b_bad=""
  cp "$c/.tfcore/utils/tf-fx-boot.sh" "$c/.tfcore/utils/tf-fx-changed.sh"; cp "$c/.tfcore/utils/tf-fx-boot.sh" "$d/.tfcore/utils/tf-fx-changed.sh"
  printf 'echo done > /var/log/fx-changed.log\n' >> "$c/.tfcore/utils/tf-fx-changed.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'echo x > /var/log/fx-lone.log' > "$c/.tfcore/utils/tf-fx-lone.sh"
  printf '%s\n' '#!/usr/bin/env bash' 'echo x > /var/log/fx-hand.log' > "$d/tests/.artifacts/harness/hand.sh"
  mkdir -p "$d/tests/.artifacts/harness/.tfcore/other"; cp "$d/tests/.artifacts/harness/hand.sh" "$d/tests/.artifacts/harness/.tfcore/other/tf-fx-boot.sh"
  _d09b_want b BLOCK guard-run.sh "$d" 'cd tests/.artifacts/real-app/Fx && bash .tfcore/utils/tf-fx-changed.sh'
  _d09b_want b BLOCK guard-run.sh "$d" 'cd tests/.artifacts/real-app/Fx && bash .tfcore/utils/tf-fx-lone.sh'
  _d09b_want b BLOCK guard-run.sh "$d" 'bash tests/.artifacts/harness/hand.sh'
  _d09b_want b BLOCK guard-run.sh "$d" 'bash tests/.artifacts/harness/.tfcore/other/tf-fx-boot.sh'
  [[ -z "$_d09b_bad" ]] && ok copy_09bb "control: a copy that differs from the framework's, a script with no framework script of its name, and a hand-written run-material script that redirects outside are still refused" || bad copy_09bb "$_d09b_bad"
  _d09b_bad=""
  _d09b_want c BLOCK block-git.sh "$d" 'cd tests/.artifacts/real-app/Fx && bash .tfcore/utils/tf-fx-git.sh'
  _d09b_want c ALLOW block-git.sh "$d" 'cd tests/.artifacts/real-app/Fx && bash .tfcore/utils/tf-fx-boot.sh stop'
  [[ -z "$_d09b_bad" ]] && ok copy_09bc "control: git inside an identical copy is still refused by the git guard; a copy without git is not" || bad copy_09bc "$_d09b_bad"
}
N30_CASES+=(copy_09b)
