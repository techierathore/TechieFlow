#!/usr/bin/env bash
# tf-verify-env.sh — make sure the browser tooling for a verify is present (Sitting 4c, 2026-09-06).
#
#   bash .tfcore/utils/tf-verify-env.sh [--check]
#
# Ensures, in the current project: package.json; the playwright and @playwright/test packages;
# the Chromium browser; playwright.config.ts with its output pinned under tests/.artifacts/ and its
# address read from BASE_URL, which tf-verify-tests.sh --base sets (TF-031);
# the .gitignore lines for everything this tooling generates. --check reports and changes nothing.
# Prints one line per item and READY at the end, or NOT-READY with the one command the owner
# must run once (only when a browser install needs sudo and sudo is unavailable).
# Exit 0 ready · 1 not ready · 2 node or npm missing.
set -u
source "$(dirname "${BASH_SOURCE[0]}")/tf-portable.sh"   # tf_sed_inplace: GNU and BSD sed
CHECK=0; [[ "${1:-}" == "--check" ]] && CHECK=1
command -v node >/dev/null 2>&1 && command -v npm >/dev/null 2>&1 || { echo "NOT-READY node and npm are required"; exit 2; }
ok=1

say() { echo "  $*"; }
# cfg_sub FILE ALL ERE TEXT: replace the first match of ERE on each line (ALL=1), or only on the
# first line that matches (ALL=0, what GNU sed's 0,/re/ address did), with TEXT; \n in TEXT is a
# newline. awk, so it reads the same on GNU and BSD systems.
cfg_sub() {
  local tmp
  tmp="$(mktemp "$1.XXXXXX")" || return 1
  awk -v all="$2" -v re="$3" -v rep="$4" '
    (all == 1 || !done) && match($0, re) { $0 = substr($0, 1, RSTART - 1) rep substr($0, RSTART + RLENGTH); done = 1 }
    { print }' "$1" > "$tmp" && cat "$tmp" > "$1"
  rm -f "$tmp"
}

# package.json
if [[ ! -f package.json ]]; then
  if [[ $CHECK -eq 1 ]]; then say "package.json: missing"; ok=0; else npm init -y >/dev/null 2>&1 && say "package.json: created"; fi
else say "package.json: present"; fi

# packages
need=()
node -e "require.resolve('playwright')" >/dev/null 2>&1 || need+=("playwright")
node -e "require.resolve('@playwright/test')" >/dev/null 2>&1 || need+=("@playwright/test")
if [[ ${#need[@]} -gt 0 ]]; then
  if [[ $CHECK -eq 1 ]]; then say "packages: missing ${need[*]}"; ok=0
  else say "packages: installing ${need[*]}"; npm install -D "${need[@]}" >/dev/null 2>&1 || { say "packages: npm install failed"; ok=0; }; fi
else say "packages: playwright and @playwright/test present"; fi

# browser
if node -e "const {chromium}=require('playwright'); const p=chromium.executablePath(); require('fs').existsSync(p)?process.exit(0):process.exit(1)" >/dev/null 2>&1; then
  say "chromium: present"
else
  if [[ $CHECK -eq 1 ]]; then say "chromium: missing"; ok=0
  else
    say "chromium: installing"
    if ! npx playwright install chromium >/dev/null 2>&1; then
      if ! npx playwright install --with-deps chromium >/dev/null 2>&1; then
        if command -v sudo >/dev/null 2>&1 && sudo -n true 2>/dev/null; then
          sudo npx playwright install --with-deps chromium >/dev/null 2>&1 || { say "chromium: install failed even with sudo"; ok=0; }
        else
          say "chromium: needs system libraries; run once: sudo npx playwright install --with-deps chromium"; ok=0
        fi
      fi
    fi
  fi
fi

# playwright.config.ts
CFG='import { defineConfig } from '"'"'@playwright/test'"'"';
export default defineConfig({
  testDir: '"'"'./tests/verify'"'"',
  outputDir: '"'"'./tests/.artifacts/test-results'"'"',
  reporter: '"'"'line'"'"',
  use: { baseURL: process.env.BASE_URL, headless: true, screenshot: '"'"'only-on-failure'"'"', trace: '"'"'retain-on-failure'"'"' },
});'
if [[ ! -f playwright.config.ts ]]; then
  if [[ $CHECK -eq 1 ]]; then say "playwright.config.ts: missing"; ok=0; else printf '%s\n' "$CFG" > playwright.config.ts; say "playwright.config.ts: written"; fi
elif ! grep -q "tests/.artifacts" playwright.config.ts; then
  if [[ $CHECK -eq 1 ]]; then say "playwright.config.ts: outputDir not under tests/.artifacts"; ok=0
  else
    if grep -q "outputDir" playwright.config.ts; then
      tf_sed_inplace "s#outputDir:[^,]*,#outputDir: './tests/.artifacts/test-results',#" playwright.config.ts
    else
      cfg_sub playwright.config.ts 1 "defineConfig[(][{]" "defineConfig({\n  outputDir: './tests/.artifacts/test-results',"
    fi
    say "playwright.config.ts: outputDir pinned under tests/.artifacts"
  fi
else say "playwright.config.ts: present, output pinned"; fi
# the address: tf-verify-tests.sh --base passes it as BASE_URL, which Playwright never reads by
# itself; a config that ignores it tests whatever is on its default port, an older build included
# (TfLens TF-031, 2026-09-11). A baseURL of the project's own is kept, as the fallback.
if [[ -f playwright.config.ts ]] && ! grep -q "BASE_URL" playwright.config.ts; then
  if [[ $CHECK -eq 1 ]]; then say "playwright.config.ts: does not read BASE_URL, so --base is ignored"; ok=0
  elif grep -qE "baseURL[\"']?[[:space:]]*:" playwright.config.ts; then
    tf_sed_inplace -E "s#(baseURL[\"']?[[:space:]]*:[[:space:]]*)#\1process.env.BASE_URL || #" playwright.config.ts
    say "playwright.config.ts: baseURL now reads BASE_URL first, its own address after"
  elif grep -qE "use[[:space:]]*:[[:space:]]*\{" playwright.config.ts; then
    cfg_sub playwright.config.ts 0 "use[[:space:]]*:[[:space:]]*[{]" "use: { baseURL: process.env.BASE_URL,"
    say "playwright.config.ts: baseURL added, read from BASE_URL"
  else
    cfg_sub playwright.config.ts 0 "defineConfig[(][{]" "defineConfig({\n  use: { baseURL: process.env.BASE_URL },"
    say "playwright.config.ts: baseURL added, read from BASE_URL"
  fi
fi

# .gitignore
missing=()
for line in "node_modules/" "tests/.artifacts/" "test-results/" "playwright-report/" "/docs/.last-verify.json" ".verify/"; do
  grep -qsF -- "$line" .gitignore || missing+=("$line")
done
if [[ ${#missing[@]} -gt 0 ]]; then
  if [[ $CHECK -eq 1 ]]; then say ".gitignore: missing ${missing[*]}"; ok=0
  else
    { [[ -f .gitignore ]] && [[ -n "$(tail -c1 .gitignore)" ]] && echo; echo "# TechieFlow agent artifacts — machine-generated test harness & logs, never commit"; printf '%s\n' "${missing[@]}"; } >> .gitignore
    say ".gitignore: added ${missing[*]}"
  fi
else say ".gitignore: complete"; fi

mkdir -p tests/.artifacts/verify tests/verify 2>/dev/null

# sign-in for the screen checks (TrStudio TF-020: READY on a new machine whose test settings could not sign in, and
# 76 rows went unmeasured). Read from the settings' keys only; no value is printed.
TS="$(dirname "${BASH_SOURCE[0]}")/tf-testsettings.py"
if [[ -f "$TS" && -f tests/verify/testsettings.json ]]; then
  lscript="$(python3 "$TS" get Verify:Login:Script 2>/dev/null)"; lpath="$(python3 "$TS" get Verify:Login:Path 2>/dev/null)"
  luser="$(python3 "$TS" get Verify:Login:User 2>/dev/null)"; lpass="$(python3 "$TS" get Verify:Login:Password 2>/dev/null)"
  if [[ -n "$lscript" ]]; then
    if [[ -f "$lscript" ]]; then say "sign-in: the screen checks sign in through $lscript (Verify:Login:Script)"
    else say "sign-in: Verify:Login:Script names $lscript, which does not exist; the screen checks cannot sign in"; ok=0; fi
  elif [[ -n "$lpath" && ( -z "$luser" || -z "$lpass" ) ]]; then
    say "sign-in: Verify:Login:Path is set but $([[ -z "$luser" ]] && printf 'Verify:Login:User')$([[ -z "$luser" && -z "$lpass" ]] && printf ' and ')$([[ -z "$lpass" ]] && printf 'Verify:Login:Password') $([[ -z "$luser" || -z "$lpass" ]] && printf 'is empty'); the screen checks cannot sign in. The owner fills it once (! python3 .tfcore/utils/tf-testsettings.py set-local <key> <value>), or the project names a module that signs in: Verify:Login:Script"
    ok=0
  fi
fi
if [[ $ok -eq 1 ]]; then echo "READY"; exit 0; else echo "NOT-READY"; exit 1; fi
