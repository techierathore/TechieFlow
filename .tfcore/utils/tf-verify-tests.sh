#!/usr/bin/env bash
# tf-verify-tests.sh — run the acceptance tests and map them to rows (Sitting 4c, 2026-09-06).
#
#   bash .tfcore/utils/tf-verify-tests.sh [--base URL] [--target <sln|csproj>] [--no-browser] [--no-unit]
#                                         [--shard N/M] [--spec <file or glob>]… [--list <list.json>] [--all-specs]
#                                         [--filter <dotnet test filter>] [--no-build] [--from-log <log>] [--json-out <json>]
#   bash .tfcore/utils/tf-verify-tests.sh --merge <tests-a.json> <tests-b.json>… [--json-out tests/.artifacts/verify/tests.json]
#
# Browser tests: `npx playwright test` over tests/verify/ (JSON reporter); unit tests: `tf-build.sh test`.
# A test belongs to a row when its name STARTS with the row's id (tf-req-ids.py); a row only named later
# in another test's name is listed under named_only_by_other_rows_tests (Chatur TF-012).
# A row is PASS when a test carrying its id passed and none failed, FAIL when one failed (reason and
# screenshot recorded), NOT-TESTED when every test carrying its id was SKIPPED, absent when none carries it.
# A skipped clause is a third outcome, never a failure: `test.skip(!SEEDED, …)` says the state does
# not exist in the data, which is not a defect (TF-022). Writes tests/.artifacts/verify/tests.json.
# A suite too long for one command runs in parts (AppManager TF-013): `--shard N/M` (browser only) and
# `--spec` each write their own playwright-<part>.json and tests-<part>.json; `--merge` combines the parts
# into one tests.json, and a later run of the same test stands for it (Lekhak TF-007).
# When tf-verify-list.sh was given a list of ids, the browser run keeps only the tests carrying them
# (`--grep`), and is skipped when no row has a screen and no browser test names one (Lekhak TF-017).
# On a project with several phase checklists, `ui`, `functional` and `all` keep only the tests carrying
# the graded phase's row ids too, and the spec files that ran are printed (Sevak TF-021). A test left
# out because its title carries no row id is printed by name as a finding and kept in tests.json.
# `--list` names another list.json; `--all-specs` runs every browser test whatever the scope. Set-up tests
# (@setup) run first; @boot:<kind> tests only on that boot; no unit tests while a head is up (tf-verify-around.sh).
# `--filter "DisplayName~REQ-RAG-150"` runs only the unit tests it selects into tests-filter-<expr>.json, to
# be merged: a memory-heavy test that skips itself when its whole project runs (TechieRag TF-010). Chatur TF-050: a unit
# run longer than one call: `--no-build` (after one build) goes to `dotnet test`; `--from-log <log>` only parses the log
# a cut-off call left once dotnet has finished it (refused while it has no end-of-run line), into the same JSON.
# The address reaches the tests as Verify:BaseUrl (Verify:CdpUrl for a desktop head) in testsettings.Local.json,
# put back after (tf-verify-settings.py), and for now as BASE_URL / CDP_URL too (Lekhak TF-021). A Mac Catalyst head
# (boot.json mode=appium) reaches them as APPIUM_URL, TF_BUNDLE_ID and TF_APP_PATH. Exit 0 ran (any results) · 2 nothing ran.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"; source "$HERE/tf-limit.sh"; case " $* " in *" --merge "*|*" --from-log "*) ;; *" --no-browser "*) tf_self_limit unitTests "$@" ;; *) tf_self_limit browserTests "$@" ;; esac   # its time limit (owner, 12 Dec 2026)
source "$HERE/tf-portable.sh"; source "$HERE/tf-verify-around.sh"; source "$HERE/tf-test-guard.sh"   # tf_read_lines (bash 3.2); tf_setup_first …
tf_test_guard "$PWD"; # no spec or unit test writes to the project's own git repository (Chatur TF-037)
BASE=""; TARGET=""; BROWSER=1; UNIT=1; OUT=""; SHARD=""; SPECS=(); MERGE=(); LIST="tests/.artifacts/verify/list.json"; ALLSPECS=0; FILTER=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --base) BASE="${2:-}"; shift 2 ;;
    --target) TARGET="${2:-}"; shift 2 ;;
    --no-browser) BROWSER=0; shift ;;
    --no-unit) UNIT=0; shift ;;
    --shard) SHARD="${2:-}"; UNIT=0; shift 2 ;;
    --spec) SPECS+=("${2:-}"); shift 2 ;;
    --list) LIST="${2:-}"; shift 2 ;;
    --all-specs) ALLSPECS=1; shift ;;
    --filter) FILTER="${2:-}"; BROWSER=0; shift 2 ;;
    --merge) shift; MERGING=1; while [[ $# -gt 0 && "$1" != --* ]]; do MERGE+=("$1"); shift; done ;;
    --json-out) OUT="${2:-}"; shift 2 ;;
    --no-build) NOBUILD=1; shift ;;
    --from-log) FROMLOG="${2:-}"; BROWSER=0; shift 2 ;;
    -h|--help) sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "tf-verify-tests: unknown argument $1" >&2; exit 2 ;;
  esac
done
# `--merge` with no part files is refused: it would fall through to a full run of the suite it meant to combine.
[[ "${MERGING:-0}" == 1 && ${#MERGE[@]} -eq 0 ]] && { echo "tf-verify-tests: --merge needs the part files to combine (--merge tests-1of2.json tests-2of2.json); nothing was run" >&2; exit 2; }
PART=""
if [[ -n "$SHARD" ]]; then
  [[ "$SHARD" =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] || { echo "tf-verify-tests: --shard takes N/M, such as 2/4" >&2; exit 2; }
  PART="${BASH_REMATCH[1]}of${BASH_REMATCH[2]}"
fi
if [[ -n "$FILTER" ]]; then
  [[ $UNIT -eq 1 ]] || { echo "tf-verify-tests: --filter selects unit tests, so it cannot go with --no-unit or --shard" >&2; exit 2; }
  # its own part file, named for the filter, so it merges beside the full run instead of replacing it
  [[ -z "$PART" ]] && PART="filter-$(printf '%s' "$FILTER" | tr -c 'A-Za-z0-9' '-' | cut -c1-40)"
fi
[[ -n "${FROMLOG:-}" ]] && { UNIT=0; [[ -f "$FROMLOG" ]] && grep -qiE '^[[:space:]]*(Passed!|Failed!|Test Run (Successful|Failed|Aborted)|Test run summary|Total tests:)' "$FROMLOG" \
  || { echo "tf-verify-tests: --from-log $FROMLOG: no such file, or no end-of-run line in it yet (dotnet may still be running); nothing was written" >&2; exit 2; }; }
[[ -n "$OUT" ]] || OUT="tests/.artifacts/verify/tests${PART:+-$PART}.json"
mkdir -p "$(dirname "$OUT")" tests/.artifacts/verify

# ---- --merge: the parts into one tests.json, no test run ------------------------------------------
if [[ ${#MERGE[@]} -gt 0 ]]; then
  TF_HERE="$HERE" TF_OUT="$OUT" python3 - "${MERGE[@]}" <<'PY'
import json, os, re, sys
import importlib.util
_spec = importlib.util.spec_from_file_location("tf_req_ids", os.path.join(os.environ.get("TF_HERE", ".tfcore/utils"), "tf-req-ids.py"))
rq = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(rq)
# The parts are read oldest first (by the time each ran, else in the order given), and a later run of
# the SAME test stands for it. A later skip never replaces a run that happened. A part written before
# tests carried their own outcome counts each of its tests as the row's result.
loaded = []
for i, p in enumerate(sys.argv[1:]):
    try:
        loaded.append((json.load(open(p, encoding="utf-8")), i, p))
    except Exception as e:
        print(f"merge: {p} unreadable ({str(e)[:80]}); skipped")
loaded.sort(key=lambda x: (x[0].get("ran_at") or "", x[1]) if all(y[0].get("ran_at") for y in loaded) else (x[1],))
reqs, browser, unit, parts = {}, {"ran": False, "passed": 0, "failed": 0, "skipped": 0, "tests": 0}, {"ran": False, "line": ""}, []
outs, sources, superseded, elsewhere = {}, {}, 0, {}
for d, _i, p in loaded:
    parts.append(p)
    for rid, r in d.get("reqs", {}).items():
        oc = r.get("outcomes")
        if oc is None:   # an older part: every test it lists carries the row's result
            res = {"PASS": "pass", "FAIL": "fail"}.get(r.get("result"), "skip")
            oc = {t: {"outcome": res, "reason": r.get("reason", "") if res == "fail" else "", "screenshot": r.get("screenshot", "")} for t in r.get("tests", [])}
            oc.update({t: {"outcome": "skip", "reason": r.get("reason", ""), "screenshot": ""} for t in r.get("skipped", [])})
        o = outs.setdefault(rid, {})
        for name, rec in oc.items():
            # an older part counted a test for every id its name carried: a test that does not claim
            # this row is dropped here, and the row noted if that test passed
            # (a browser test's name was stored with its describe titles joined on, so there each title is read)
            segs = re.split(r"\s+(?=REQ-)", name) if rec.get("source", r.get("source")) == "browser" else [name]
            if not any(rid in rq.ids_of(seg) for seg in segs):
                if rec.get("outcome") == "pass":
                    elsewhere.setdefault(rid, []).append(name[:160])
                continue
            # a part written before outcomes carried their source: the row's, when it had only one
            if "source" not in rec:
                rec = dict(rec, source=r.get("source") if r.get("source") in ("browser", "unit") else "")
            old = o.get(name)
            if old and rec["outcome"] == "skip" and old["outcome"] != "skip":
                continue
            if old and old["outcome"] != rec["outcome"]:
                superseded += 1
            o[name] = rec
        src = sources.get(rid)
        sources[rid] = r.get("source", "") if src in (None, r.get("source", "")) else "browser+unit"
    b = d.get("browser", {})
    if b.get("ran"):
        browser["ran"] = True
        for k in ("passed", "failed", "skipped", "tests"):
            browser[k] += b.get(k, 0)
    u = d.get("unit", {})
    if u.get("ran") and not unit["ran"]:
        unit = u
for d, _i, p in loaded:
    for rid, names in (d.get("named_only_by_other_rows_tests") or {}).items():
        elsewhere.setdefault(rid, []).extend(names)
for rid, o in outs.items():
    if not o:
        continue
    fails = [(n, x) for n, x in o.items() if x["outcome"] == "fail"]
    npass = sum(1 for x in o.values() if x["outcome"] == "pass")
    skips = [(n, x) for n, x in o.items() if x["outcome"] == "skip"]
    result = "FAIL" if fails else "PASS" if npass else "NOT-TESTED"
    reason = fails[0][1]["reason"] if fails else (skips[0][1]["reason"] if skips and not npass else "")
    # a unit pass does not stand in for a row's on-app tests when they were all skipped
    app = [x for x in o.values() if x.get("source") == "browser"]
    if result == "PASS" and app and all(x["outcome"] == "skip" for x in app):
        why = next((x["reason"] for x in app if x["reason"]), "the test was skipped")
        result = "NOT-TESTED"
        reason = ("on-app test skipped (" + why + "); a unit test does not measure on-app acceptance")[:200]
    reqs[rid] = {"result": result, "source": sources.get(rid, ""), "tests": [n for n, x in o.items() if x["outcome"] != "skip"],
                 "skipped": [n for n, _ in skips], "passed": npass, "failed": len(fails), "reason": reason,
                 "screenshot": fails[0][1].get("screenshot", "") if fails else "", "outcomes": o}
mentioned = {rid: sorted(set(v))[:3] for rid, v in elsewhere.items() if rid not in reqs}
unnumbered = []   # the tests a phase verify left out for carrying no row id, from every part, once each
for d, _i, p in loaded:
    for t in d.get("unnumbered_not_run") or []:
        if t not in unnumbered:
            unnumbered.append(t)
json.dump({"reqs": reqs, "browser": browser, "unit": unit, "merged_from": parts, "superseded": superseded,
           "named_only_by_other_rows_tests": mentioned, "unnumbered_not_run": unnumbered},
          open(os.environ["TF_OUT"], "w"), indent=1)
p = sum(1 for r in reqs.values() if r["result"] == "PASS"); f = sum(1 for r in reqs.values() if r["result"] == "FAIL")
ns = sum(1 for r in reqs.values() if r["result"] == "NOT-TESTED")
print(f"merged {len(parts)} part(s): rows with a test: {len(reqs)} — {p} PASS, {f} FAIL, {ns} NOT-TESTED (every clause skipped)"
      + (f" (browser {browser['passed']}/{browser['tests']} tests passed, {browser['skipped']} skipped)" if browser["ran"] else "")
      + (f"; {superseded} test(s) ran again in a later part, and the later run stands" if superseded else ""))
for rid, r in sorted(reqs.items()):
    if r["result"] == "FAIL":
        print(f"  FAIL {rid} — {r['reason']}" + (f" — {r['screenshot']}" if r["screenshot"] else ""))
for rid, names in sorted(mentioned.items()):
    print(f"  NO TEST {rid} — only named inside another row's passing test, which does not test it: {names[0]}")
print(f"JSON: {os.environ['TF_OUT']}")
PY
  exit 0
fi

source "$HERE/tf-lock.sh"; tf_take_lock "verify-tests${PART:+ $PART}"   # one browser check at a time
PWJSON="tests/.artifacts/verify/playwright${PART:+-$PART}.json"; PWLOG="tests/.artifacts/verify/playwright${PART:+-$PART}.log"; UNITLOG="${FROMLOG:-}"; UNITLINE="${FROMLOG:+read from $FROMLOG}"; ran_any=$([[ -n "${FROMLOG:-}" ]] && echo 1 || echo 0)

if [[ $BROWSER -eq 1 ]]; then
  # A desktop head is reached over its debugging address (tf-verify-boot.sh prints mode=cdp). The tests
  # get it as CDP_URL as well as BASE_URL, so a helper never falls back to its own default port. --base
  # is that address when it answers /json/version; without --base, boot.json's url when its mode is cdp.
  CDPURL=""
  if [[ -n "$BASE" ]]; then
    curl -s -m 3 "${BASE%/}/json/version" 2>/dev/null | grep -q webSocketDebuggerUrl && CDPURL="${BASE%/}"
  elif [[ -f tests/.artifacts/verify/boot.json ]]; then
    CDPURL="$(python3 -c 'import json,sys
b = json.load(open(sys.argv[1]))
print(b.get("url", "") if b.get("mode") == "cdp" and not b.get("stopped") else "")' tests/.artifacts/verify/boot.json 2>/dev/null)"
    [[ -n "$CDPURL" ]] && BASE="$CDPURL"
  fi
  # A Mac Catalyst head (boot.json mode=appium) is reached through Appium: its tests get APPIUM_URL
  # TF_BUNDLE_ID and TF_APP_PATH, and open their session with .tfcore/utils/tf-appium.mjs.
  APPIUMURL=""; BUNDLEID=""; APPPATH=""
  [[ -f tests/.artifacts/verify/boot.json ]] && read -r APPIUMURL BUNDLEID APPPATH < <(python3 -c 'import json,sys
b = json.load(open(sys.argv[1]))
print(b.get("url", ""), b.get("bundle_id", ""), b.get("app_path", "")) if b.get("mode") == "appium" and not b.get("stopped") else print()' tests/.artifacts/verify/boot.json 2>/dev/null)
  bash "$HERE/tf-screen.sh" status >/dev/null 2>&1 && { export TF_OWNER_SCREEN=1; APPIUMURL=""; }   # the owner's screen: no desktop session
  if ls tests/verify/*.spec.* >/dev/null 2>&1 || ls tests/verify/**/*.spec.* >/dev/null 2>&1; then
    # --base reaches the tests only as BASE_URL, which Playwright never reads by itself. When neither
    # the config nor a spec reads it, every test opens the config's own address, where an older build
    # may still be running and pass in the new one's name: refuse instead.
    if [[ -n "$BASE" ]] && ! grep -qsE "BASE_URL|BaseUrl" playwright.config.* tests/verify/*.ts tests/verify/**/*.ts; then
      echo "browser tests: NOT RUN — nothing reads BASE_URL, so the tests would open another address than --base $BASE; run bash .tfcore/utils/tf-verify-env.sh, which makes playwright.config.ts read it"
      rm -f "$PWJSON"
    elif [[ -n "$CDPURL" ]] && ! grep -qsE "env(\.|\[['\"])CDP_URL|CdpUrl" playwright.config.* tests/verify/*.ts tests/verify/**/*.ts; then
      echo "browser tests: NOT RUN — $CDPURL is a desktop app's debugging address and no test reads CDP_URL, so they would attach to another address; make the connectOverCDP helper read process.env.CDP_URL first"
      rm -f "$PWJSON"
    elif node -e "require.resolve('@playwright/test')" >/dev/null 2>&1; then
      PWARGS=(--reporter=json); [[ -n "$SHARD" ]] && PWARGS+=("--shard=$SHARD")
      # (the block below ends in SCOPEPY, not PY: tests/regression lifts the PY blocks out verbatim)
      # A verify of a list of ids runs only the browser tests carrying those ids, and none when no row
      # in scope has a screen and no file under tests/verify/ names one of them. ui, functional and
      # all run everything; so do --spec, --all-specs and a run without list.json.
      # On a project with several phase checklists a word scope keeps the tests carrying the graded
      # phase's row ids, as a list of ids does; a project with one checklist runs everything.
      SCOPE=""
      [[ $ALLSPECS -eq 0 && ${#SPECS[@]} -eq 0 && -f "$LIST" ]] && SCOPE="$(python3 - "$LIST" <<'SCOPEPY'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(0)
word = str(d.get("scope", "")).strip().lower() in ("", "ui", "functional", "all")
if word and len(d.get("phases") or []) < 2:
    sys.exit(0)
rows = d.get("rows", [])
ids = [r["id"] for r in rows if r.get("id")]
if ids:
    # a word scope is never skipped for having no screen row: "phase" runs what carries the ids
    print(("phase%s " % d.get("phase", "") if word else "screen " if any(r.get("screen") for r in rows) else "none ") + "|".join(ids))
SCOPEPY
)"
      if [[ "$SCOPE" == none\ * ]] && ! grep -rqsE "${SCOPE#none }" tests/verify; then
        echo "browser tests: skipped — no row in scope (${SCOPE#none }) has a screen and no file under tests/verify/ names one; its tests are unit tests (--all-specs runs every spec anyway)"
        rm -f "$PWJSON"
      else
        TF_BOOT_ARGS=(); [[ ${#SPECS[@]} -eq 0 && $ALLSPECS -eq 0 ]] && tf_boot_grep "$LIST" "${SCOPE#* }" || { [[ -n "$SCOPE" ]] && TF_BOOT_ARGS=(--grep "${SCOPE#* }"); }; PWARGS+=(${TF_BOOT_ARGS[@]+"${TF_BOOT_ARGS[@]}"})
        # A test whose title carries no row id belongs to no phase, so a phase's filter leaves it out. It
        # is named, never dropped in silence. Listed before the run, by asking Playwright for every test
        # it would collect; each is printed below as a finding and kept in tests.json
        # (unnumbered_not_run), which the verdict prints again under its table.
        UNNUM="tests/.artifacts/verify/unnumbered${PART:+-$PART}.json"; rm -f "$UNNUM"
        if [[ "$SCOPE" == phase* ]]; then
          PLAYWRIGHT_JSON_OUTPUT_NAME="$UNNUM.list" npx playwright test --list --reporter=json > /dev/null 2>&1 || true
          TF_HERE="$HERE" python3 - "$UNNUM.list" "$UNNUM" <<'UNNUMPY'
import importlib.util, json, os, sys
_spec = importlib.util.spec_from_file_location("tf_req_ids", os.path.join(os.environ.get("TF_HERE", ".tfcore/utils"), "tf-req-ids.py"))
rq = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(rq)
try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(0)   # Playwright could not list: nothing is claimed either way
found = []
def walk(s, path, f):
    f = s.get("file") or f
    t = s.get("title") or ""
    here = path if (not t or t.endswith((".ts", ".js", ".mjs", ".tsx", ".jsx"))) else path + [t]
    for sp in s.get("specs", []):
        names = here + [sp.get("title", "")]   # a set-up test (@setup) ran first: tf-verify-around.sh
        if not rq.ID.search(" ".join(names)) and not any(x.lstrip("@") == "setup" or "@setup" in x for x in names + sp.get("tags", [])):
            found.append({"file": sp.get("file") or f, "title": sp.get("title", "")})
    for c in s.get("suites", []):
        walk(c, here, f)
for s in data.get("suites", []):
    walk(s, [], s.get("file", ""))
json.dump(found, open(sys.argv[2], "w"), indent=1)
UNNUMPY
          rm -f "$UNNUM.list"
        fi
        tf_keep_drawing start "$CDPURL"; [[ -n "$BASE" ]] && python3 "$HERE/tf-verify-settings.py" put "$BASE" "$CDPURL"   # AstroLyfe: through the settings file
        [[ "$SCOPE" == phase* ]] && tf_setup_first APPIUM_URL="$APPIUMURL" TF_BUNDLE_ID="$BUNDLEID" TF_APP_PATH="$APPPATH" CDP_URL="$CDPURL" BASE_URL="$BASE"
        APPIUM_URL="$APPIUMURL" TF_BUNDLE_ID="$BUNDLEID" TF_APP_PATH="$APPPATH" CDP_URL="$CDPURL" BASE_URL="$BASE" PLAYWRIGHT_JSON_OUTPUT_NAME="$PWJSON" npx playwright test "${PWARGS[@]}" ${SPECS[@]+"${SPECS[@]}"} > "$PWLOG" 2>&1
        tf_keep_drawing stop; [[ -n "$BASE" ]] && python3 "$HERE/tf-verify-settings.py" back
        if [[ "$SCOPE" == phase* ]]; then
          NIDS="$(tr '|' '\n' <<<"${SCOPE#* }" | grep -c .)"
          echo "browser tests: ran${SHARD:+ shard $SHARD} only the tests carrying the $NIDS row id(s) of phase $(tr -d a-z <<<"${SCOPE%% *}") in $LIST, not the other phases' specs (--all-specs runs every spec) (log $PWLOG)"
          # which spec files ran, so a reader sees no other phase's spec took part
          python3 - "$PWJSON" <<'RANPY'
import json, sys
try:
    data = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    sys.exit(0)
ran = {}
def walk(s, f):
    f = s.get("file") or f
    for sp in s.get("specs", []):
        ran[sp.get("file") or f] = ran.get(sp.get("file") or f, 0) + len(sp.get("tests", []))
    for c in s.get("suites", []):
        walk(c, f)
for s in data.get("suites", []):
    walk(s, s.get("file", ""))
if ran:
    print("browser tests: specs run (%d file(s)): %s" % (len(ran), ", ".join("%s (%d)" % (k, v) for k, v in sorted(ran.items()))))
else:
    print("browser tests: specs run: none — no test title carries one of those ids")
RANPY
          [[ -f "$UNNUM" ]] && python3 - "$UNNUM" <<'SAYPY'
import json, sys
try:
    un = json.load(open(sys.argv[1], encoding="utf-8"))
except Exception:
    un = []
if un:
    print("browser tests: FINDING — %d test(s) carry no row id in their title, so this phase verify did not run them. "
          "Put the row's id at the start of the title, or run the file with --spec:" % len(un))
    for t in un[:30]:
        print('  NOT RUN (no row id) %s — "%s"' % (t["file"], t["title"][:120]))
    if len(un) > 30:
        print("  … and %d more, all in %s" % (len(un) - 30, sys.argv[1]))
SAYPY
        else
          echo "browser tests: ran${SHARD:+ shard $SHARD}${SPECS:+ (${#SPECS[@]} spec argument(s))}${SCOPE:+ only the tests carrying ${SCOPE#* } (the scope in $LIST)} (log $PWLOG)"
        fi
        ran_any=1
      fi
    else
      echo "browser tests: @playwright/test is not installed here (bash .tfcore/utils/tf-verify-env.sh); skipped"; rm -f "$PWJSON"
    fi
  else
    echo "browser tests: no spec under tests/verify/; skipped"; rm -f "$PWJSON"
  fi
else rm -f "$PWJSON"; fi

HELD="$([[ $UNIT -eq 1 ]] && tf_head_holds_build)"
[[ -n "$HELD" ]] && { UNIT=0; echo "unit tests: NOT RUN — the desktop head at $HELD is up and holds the build output (Sevak TF-026); run them before the boot (--no-browser --json-out tests/.artifacts/verify/tests-unit.json) and --merge that part"; }
if [[ $UNIT -eq 1 ]]; then
  # each pattern alone (`ls *.sln *.slnx` fails if one matches nothing); tf-build.sh finds a root solution, else is
  # handed the only test project at any depth under tests/; several are named, not guessed between
  ROOTSLN="$(compgen -G '*.sln'; compgen -G '*.slnx'; compgen -G '*.csproj')"
  tf_read_lines TESTPROJ < <(find tests -name '*.csproj' -not -path 'tests/.artifacts/*' -not -path '*/bin/*' -not -path '*/obj/*' -not -path '*/node_modules/*' 2>/dev/null | sort)
  [[ -z "$TARGET" && -z "$ROOTSLN" && ${#TESTPROJ[@]} -eq 1 ]] && TARGET="${TESTPROJ[0]}"
  if [[ -z "$TARGET" && -z "$ROOTSLN" && ${#TESTPROJ[@]} -gt 1 ]]; then
    echo "unit tests: NOT RUN — no solution here and ${#TESTPROJ[@]} test projects under tests/ (${TESTPROJ[*]}); name one with --target"
  elif [[ -n "$TARGET" || -n "$ROOTSLN" ]]; then
    # A test project on Microsoft.Testing.Platform ignores --logger and prints no line per test, so it is asked for a TRX
    # report (both platforms write one) through the property `dotnet test` passes on. One switch for all, or none is
    # passed: an unknown switch stops a test app.
    MTP="$(python3 - <<'PY'
import os, re
flags, mtp = set(), 0
for root, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if d not in ("bin", "obj", "node_modules", ".git") and not (root == "./tests" and d == ".artifacts")]
    for fn in files:
        if not fn.endswith(".csproj"):
            continue
        t = open(os.path.join(root, fn), encoding="utf-8", errors="replace").read()
        if not re.search(r"<(TestingPlatformDotnetTestSupport|UseMicrosoftTestingPlatformRunner|EnableMSTestRunner|EnableNUnitRunner)>\s*true", t, re.I) and 'Sdk="MSTest.Sdk' not in t:
            continue
        mtp += 1
        if re.search(r'Include="xunit\.v3"', t, re.I):
            flags.add("--report-xunit-trx")
        elif re.search(r'Include="Microsoft\.Testing\.Extensions\.TrxReport"|Sdk="MSTest\.Sdk', t, re.I):
            flags.add("--report-trx")
        else:
            flags.add("?")
print(next(iter(flags)) if mtp and len(flags) == 1 and "?" not in flags else ("mixed" if mtp else ""))
PY
)"
    UARGS=(--logger "console;verbosity=normal")
    [[ -n "$FILTER" ]] && UARGS+=(--filter "$FILTER"); [[ -n "${NOBUILD:-}" ]] && UARGS+=(--no-build)
    case "$MTP" in
      --report-*) UARGS+=("-p:TestingPlatformCommandLineArguments=$MTP") ;;
      mixed) echo "unit tests: note  the Testing Platform projects here take different report switches, so none was passed; their tests are not mapped to rows" ;;
    esac
    # the stamp on the project's drive: /tmp keeps WSL's clock and /mnt/c Windows', which drift apart
    mkdir -p tests/.artifacts; STAMP="$(mktemp tests/.artifacts/.unit-stamp.XXXXXX)"
    echo "unit tests: running; if this call is cut off, dotnet still writes the newest tests/.artifacts/build/*-test-*.log: once it ends, run again with --from-log <that log>"
    UNITLINE="$(bash "$HERE/tf-build.sh" test ${TARGET:+"$TARGET"} -- "${UARGS[@]}" 2>&1 | grep -m1 -E '^(PASS|FAIL|NOT-RUN)' || true)"
    UNITLOG="$(sed -n 's/.*log \(tests\/\.artifacts\/build\/[^ ;]*\).*/\1/p' <<<"$UNITLINE" | head -1)"
    TRX="$(find . -name '*.trx' -newer "$STAMP" -not -path '*/node_modules/*' 2>/dev/null)"; rm -f "$STAMP"
    echo "unit tests: $UNITLINE"; [[ "$UNITLINE" != NOT-RUN* && "$UNITLINE" != *"refused its arguments"* ]] && ran_any=1
  else
    echo "unit tests: no solution or test project found; skipped"
  fi
fi

TF_UNNUM="${UNNUM:-}" TF_HERE="$HERE" TF_LIST="$LIST" TF_PWJSON="$PWJSON" TF_UNITLOG="$UNITLOG" TF_UNITLINE="$UNITLINE" TF_TRX="${TRX:-}" TF_OUT="$OUT" python3 - <<'PY'
import json, os, re
import xml.etree.ElementTree as ET
import importlib.util
_spec = importlib.util.spec_from_file_location("tf_req_ids", os.path.join(os.environ.get("TF_HERE", ".tfcore/utils"), "tf-req-ids.py"))
rq = importlib.util.module_from_spec(_spec); _spec.loader.exec_module(rq)
ID, ids_of = rq.ID, rq.ids_of   # a test claims the ids its name starts with (tf-req-ids.py)
elsewhere = {}   # row -> names of passing tests that mention it without claiming it
def claims(names, outcome):
    """the ids a test claims: the leading run of each name given (a browser test's describe titles and
    its own title are separate names); the other ids it mentions are noted against those rows"""
    own = {i for n in names for i in ids_of(n)}
    for n in names:
        for rid in {x.upper() for x in ID.findall(n)} - own:
            if outcome == "pass":
                elsewhere.setdefault(rid, []).append(" ".join(names).strip()[:160])
    return own
reqs = {}
browser = {"ran": False, "passed": 0, "failed": 0, "skipped": 0, "tests": 0}
unit = {"ran": False, "line": os.environ.get("TF_UNITLINE", "")}

def add(rid, outcome, name, source, reason="", shot=""):
    """Record one test against a row. `outcome` is "pass", "fail" or "skip".

    A SKIPPED clause is the third outcome and neither of the other two. A conditional
    `test.skip(!SEEDED, "needs the seeded dataset")` says the state does not exist in the
    data yet: that is not a pass, and it is not a defect either. Counting it as a failure
    put FAIL on rows no code could clear and sent build-phase back into FIX mode against
    them (TF-022, TfLens 2026-09-09). A row whose clauses were ALL skipped ends
    NOT-TESTED, which the verdict script reads as not measured — never Verified, never a
    defect. tests/regression/run.sh tf_022."""
    r = reqs.setdefault(rid.upper(), {"result": "NOT-TESTED", "source": source, "tests": [],
                                      "skipped": [], "passed": 0, "failed": 0,
                                      "reason": "", "screenshot": "", "outcomes": {}})
    # each test's own outcome, so a merge can let a later run of the same test stand,
    # and where it ran, so a unit pass never stands in for a skipped on-app test
    r["outcomes"][name] = {"outcome": outcome, "reason": (reason or "")[:200], "screenshot": shot, "source": source}
    if r["source"] != source:
        r["source"] = "browser+unit"
    if outcome == "skip":
        r["skipped"].append(name)
        if not r["reason"]:
            r["reason"] = (reason or "the test was skipped")[:200]
        return
    r["tests"].append(name)
    if outcome == "pass":
        r["passed"] += 1
    else:
        if r["result"] != "FAIL":          # the first real failure owns the reason
            r["reason"] = reason[:200]
        r["failed"] += 1
        if shot and not r["screenshot"]:
            r["screenshot"] = shot
    r["result"] = "FAIL" if r["failed"] else "PASS"

pw = os.environ.get("TF_PWJSON", "")
if pw and os.path.isfile(pw):
    try:
        data = json.load(open(pw, encoding="utf-8"))
        browser["ran"] = True
        def walk(suite, path):
            for sp in suite.get("specs", []):
                title = " ".join(path + [sp.get("title", "")])
                for t in sp.get("tests", []):
                    res = t.get("results", [])
                    last = res[-1] if res else {}
                    status = last.get("status", t.get("status", "unexpected"))
                    # skipped is read FIRST: it is neither a pass nor a failure
                    if status == "skipped" or t.get("status") == "skipped":
                        outcome = "skip"
                    elif status in ("passed", "expected") or t.get("status") == "expected":
                        outcome = "pass"
                    else:
                        outcome = "fail"
                    browser["tests"] += 1
                    browser[{"pass": "passed", "fail": "failed", "skip": "skipped"}[outcome]] += 1
                    err = ""
                    if outcome == "skip":
                        why = [a.get("description") for a in (t.get("annotations") or [])
                               if a.get("type") == "skip" and a.get("description")]
                        err = "skipped" + (": " + str(why[0]) if why else "")
                    elif last.get("error"):
                        err = re.sub(r"\x1b\[[0-9;]*m", "", str(last["error"].get("message", "")).split("\n")[0])
                    shot = ""
                    for a in last.get("attachments", []):
                        if a.get("name") == "screenshot" and a.get("path"):
                            shot = a["path"].replace("\\", "/")
                            shot = shot[shot.find("tests/"):] if "tests/" in shot else shot
                            break
                    for rid in claims(path + [sp.get("title", "")], outcome):
                        add(rid, outcome, title.strip(), "browser", err, shot)
            for s in suite.get("suites", []):
                walk(s, path + [s.get("title", "")] if s.get("title") and not s["title"].endswith(".ts") and not s["title"].endswith(".js") and not s["title"].endswith(".mjs") else path)
        for s in data.get("suites", []):
            walk(s, [])
    except Exception as e:
        browser["error"] = str(e)

seen = set()   # one test read from both a TRX report and the console is counted once
for trx in [p for p in os.environ.get("TF_TRX", "").splitlines() if p.strip()]:
    try:
        tree = ET.parse(trx).getroot()
    except Exception as e:
        unit.setdefault("trx_unreadable", []).append(f"{trx}: {str(e)[:80]}")
        continue
    unit["ran"] = True
    unit.setdefault("trx", []).append(trx)
    for el in tree.iter():
        if not el.tag.endswith("UnitTestResult"):
            continue
        name = (el.get("testName") or "").strip()
        oc = (el.get("outcome") or "").lower()          # Passed / Failed / NotExecuted …, any case
        outcome = "pass" if oc == "passed" else "skip" if oc in ("notexecuted", "inconclusive", "pending", "notrunnable", "disconnected") else "fail"
        if (name, outcome) in seen:
            continue
        seen.add((name, outcome))
        msg = next(((m.text or "").strip() for m in el.iter() if m.tag.endswith("Message") and (m.text or "").strip()), "")
        for rid in claims([name], outcome):
            add(rid, outcome, name, "unit",
                ("unit test failed: " + (msg.splitlines()[0] if msg else name))[:200] if outcome == "fail"
                else ("unit test skipped: " + name[:120]) if outcome == "skip" else "")

ul = os.environ.get("TF_UNITLOG", "")
if ul and os.path.isfile(ul):
    unit["ran"] = True
    for line in open(ul, encoding="utf-8", errors="replace"):
        # any case, and a "(133ms)" tail: the Testing Platform's own log writes "failed REQ-NFR-007 … (133ms)"
        m = re.match(r"\s*(passed|failed|skipped)\s+(\S.*?)\s*(?:\[[^\]]*\]|\(\d+(?:\.\d+)?\s*m?s\))?\s*$", line, re.I)
        if not m:
            continue
        # a skipped unit test is recorded as skipped, not dropped: the row then reads
        # NOT-TESTED with the evidence, rather than looking as if no test exists
        outcome = {"passed": "pass", "failed": "fail", "skipped": "skip"}[m.group(1).lower()]
        name = m.group(2).strip()
        if (name, outcome) in seen:
            continue
        seen.add((name, outcome))
        # a pass has no reason; only a failure or a skip is given one
        for rid in claims([name], outcome):
            add(rid, outcome, name, "unit",
                "unit test failed: " + name[:120] if outcome == "fail"
                else "unit test skipped: " + name[:120] if outcome == "skip" else "")
# A row that has an on-app test is accepted on the app. When every on-app test of the row was skipped
# (`test.skip()`: not observable on this host) and none failed, a passing unit test with the same id
# does not measure it: the row is NOT-TESTED, with the skip's reason. A failure, from either side,
# still makes it FAIL; a row with no on-app test is graded on its unit tests.
for rid, r in reqs.items():
    app = [x for x in r["outcomes"].values() if x.get("source") == "browser"]
    if app and all(x["outcome"] == "skip" for x in app) and r["result"] == "PASS":
        why = next((x["reason"] for x in app if x["reason"]), "the test was skipped")
        r["result"] = "NOT-TESTED"
        r["reason"] = ("on-app test skipped (" + why + "); a unit test does not measure on-app acceptance")[:200]
# a row no test claims, whose id a passing test about another row carries, is flagged: that test
# does not test it
mentioned = {rid: sorted(set(v))[:3] for rid, v in elsewhere.items() if rid not in reqs}
# A row logged by triage ("logged from UAT <date>") whose tests carried its id before that day is
# warned about: the tests may be about something else. The day an id first appeared is read from
# the history (the first commit that added it under tests/ or src/), else from the files' own dates.
import datetime
import subprocess
def first_seen(rid):
    try:
        out = subprocess.run(["git", "log", "--reverse", "--format=%cs", "-S", rid, "--", "tests", "test", "src", "source"],
                             capture_output=True, text=True, timeout=60).stdout.split()
        if out:
            return out[0]
    except Exception:
        pass
    days = []
    for top in ("tests", "test", "src", "source"):
        for d, dirs, files in os.walk(top):
            dirs[:] = [x for x in dirs if x not in ("bin", "obj", "node_modules", ".artifacts", "TestResults", ".git")]
            for f in files:
                p = os.path.join(d, f)
                try:
                    if rid in open(p, encoding="utf-8", errors="replace").read():
                        days.append(datetime.date.fromtimestamp(os.path.getmtime(p)).isoformat())
                except OSError:
                    pass
    return min(days) if days else None
predates = {}
try:
    listed = {r["id"]: r for r in json.load(open(os.environ.get("TF_LIST", ""), encoding="utf-8")).get("rows", [])}
except Exception:
    listed = {}
for rid, r in reqs.items():
    m = re.search(r"logged from \w+ (\d{4}-\d\d-\d\d)", (listed.get(rid) or {}).get("remarks") or "")
    if m and r["tests"]:
        seen = first_seen(rid)
        if seen and seen < m.group(1):
            predates[rid] = {"logged": m.group(1), "tests_from": seen}
            r["predates"] = predates[rid]
unit["passed"] = sum(1 for r in reqs.values() if r["source"] == "unit" and r["result"] == "PASS")
unit["failed"] = sum(1 for r in reqs.values() if r["source"] == "unit" and r["result"] == "FAIL")
unit["not_tested"] = sum(1 for r in reqs.values() if r["source"] == "unit" and r["result"] == "NOT-TESTED")

import datetime
ran_at = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
# the tests a phase verify left out because their title carries no row id (named, never silent)
unnumbered = []
try:
    unnumbered = json.load(open(os.environ.get("TF_UNNUM", ""), encoding="utf-8"))
except Exception:
    pass
json.dump({"reqs": reqs, "browser": browser, "unit": unit, "ran_at": ran_at, "named_only_by_other_rows_tests": mentioned,
           "tests_older_than_row": predates, "unnumbered_not_run": unnumbered},
          open(os.environ["TF_OUT"], "w"), indent=1)
p = sum(1 for r in reqs.values() if r["result"] == "PASS")
f = sum(1 for r in reqs.values() if r["result"] == "FAIL")
ns = sum(1 for r in reqs.values() if r["result"] == "NOT-TESTED")
print(f"rows with a test: {len(reqs)} — {p} PASS, {f} FAIL, {ns} NOT-TESTED (every clause skipped)"
      + (f" (browser {browser['passed']}/{browser['tests']} tests passed, {browser['skipped']} skipped)" if browser["ran"] else ""))
for rid, r in sorted(reqs.items()):
    if r["result"] == "FAIL":
        print(f"  FAIL {rid} — {r['reason']}" + (f" — {r['screenshot']}" if r["screenshot"] else ""))
    elif r["result"] == "NOT-TESTED":
        print(f"  NOT-TESTED {rid} — {len(r['skipped'])} test(s) skipped, none ran — {r['reason']}")
for rid, names in sorted(mentioned.items()):
    print(f"  NO TEST {rid} — only named inside another row's passing test, which does not test it: {names[0]}")
for rid, w in sorted(predates.items()):
    print(f"  WARN {rid} — logged {w['logged']}, but tests carried its id from {w['tests_from']}: they may test something else; rename them or the row")
print(f"JSON: {os.environ['TF_OUT']}")
PY
[[ $ran_any -eq 1 ]] && exit 0 || exit 2
