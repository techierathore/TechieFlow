#!/usr/bin/env python3
"""tf-verify-verdict.py — turn a verify run's evidence into one verdict per row (see tf-verify-verdict.sh).

    bash .tfcore/utils/tf-verify-verdict.sh <App> [--apply] [--dir tests/.artifacts/verify] [--started <ISO>]

Reads, from the evidence folder: list.json (the rows), boot.json (what was booted), tests.json (the
acceptance tests), screens.json (render and visual), assets.json (tf-assets.sh --json-out),
parity.json (tf-mockup-parity.sh --json-out) and perf/<REQ>.json (tf-perf.sh --json-out per budget
row). A file that is absent means that check did not run.

First failure wins: build, test-users, acceptance, render, assets, visual, mockup, speed.

Writes docs/.last-verify.json (the ledger the verify hook reads: date, app, scope, booted, the checks
that ran, and every row's verdict) and <dir>/verdicts.json (for tf-verify-emit.sh). With --apply it
rewrites the Status, % and Remarks cells of every graded row in the checklist. Prints the table.
Exit 0 · 2 could not run.
"""
import datetime
import importlib.util
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import tf_cause, tf_defect, tf_dispute  # noqa: E401,E402
import tf_signin  # noqa: E402
import tf_stack_check  # noqa: E402
from tf_verdict_text import label_rows, limit_said, limit_secs, norm_route, parity_for, quoted, remark_form, stem, words  # noqa: E402
FAILING = {"BUILD-FAIL": "build", "TEST-USERS-FAIL": "test-users", "FAIL": "acceptance", "RENDER-FAIL": "render", "ASSET-FAIL": "assets",
           "VISUAL-FAIL": "visual", "MOCKUP-FAIL": "mockup-parity", "PERF-FAIL": "perf"}
STATUS = {"PASS": "Verified", "FAIL": "FAIL", "BUILD-FAIL": "FAIL", "TEST-USERS-FAIL": "Needs re-verify", "RENDER-FAIL": "Needs re-verify", "ASSET-FAIL": "Needs re-verify",
          "VISUAL-FAIL": "Needs re-verify", "MOCKUP-FAIL": "Needs re-verify", "PERF-FAIL": "Needs re-verify"}


def die(msg):
    print(f"tf-verify-verdict: {msg}", file=sys.stderr)
    sys.exit(2)


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return None
    except Exception as e:
        die(f"{path} is not valid JSON: {e}")


def perf_grader():
    spec = importlib.util.spec_from_file_location("tf_perf_grade", os.path.join(HERE, "tf-perf-grade.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.grade


def test_users(app, d):
    """tf-test-users-check.py over the app's test files (FW-001): {REQ: [finding]} and the run's JSON.
    A finding no row owns (a helper no test calls) is printed, never dropped."""
    import subprocess
    out = os.path.join(d, "test-users.json")
    secs = limit_secs("testUsers", 5)   # its own time limit (owner, 12 Dec 2026; TF-093 ran for hours): said, never a hang
    try:
        subprocess.run([sys.executable, os.path.join(HERE, "tf-test-users-check.py"), "--app", app, "--json-out", out, "--quiet"],
                       capture_output=True, text=True, timeout=secs)
    except subprocess.TimeoutExpired:
        return {}, {"stopped": limit_said("testUsers", secs, "tf-test-users-check.py", d)}
    except (OSError, subprocess.SubprocessError):
        return {}, None
    j = load(out) or {}
    by = {}
    for k, f in enumerate(j.get("findings") or []):
        for rid in f.get("reqs") or []:
            by.setdefault(rid, []).append(f)
    return by, j


def mac_why(r, scr):
    """why a Mac web-view head did not measure a screen, in the Remark (Chatur TF-016, Sevak TF-014)"""
    f = next((x for w in scr.get("widths", []) for x in w.get("findings", [])), {})
    why = f.get("detail", "") if f.get("class") == "not-measured" else ""
    return (why or f"screen {r['screen']} not measured on the Mac head: Appium sees the web view as one empty "
            "element and cannot sign in, so a screen behind Sign in is never reached") \
        + ("" if f.get("not_drawing") else " (grade it on the web or Windows head)")


def home_of(cl):
    """One place for all a verify writes (Chatur TF-038): run from a separate copy, the project the session names
    (the root tf-emit.sh sends records to) gets the checklist cells and the ledger too, when it holds that checklist."""
    for v in ("TF_METRICS_ROOT", "TF_PROJECT_DIR", "CLAUDE_PROJECT_DIR"):
        p = os.environ.get(v) or ""
        if os.path.isdir(p):
            if cl and os.path.isfile(os.path.join(p, cl)) and os.path.realpath(p) != os.path.realpath("."):
                print(f"home: this verify runs in {os.getcwd()}; its checklist cells, ledger and records go to {p} ({v})")
                return p
            return "."
    return "."


def test_result(path):
    data = load(path) or {}
    attempt = load(path+".attempt") or {}
    run, step = data.get("run"), data.get("step")
    if attempt and (run,step) != (attempt.get("run"),attempt.get("step")):
        die(f"{path}: result from another run")
    if run and step:
        for folder in {os.path.dirname(path), "tests/.artifacts/verify"}:
            limits = os.path.join(folder,"limits.txt")
            if os.path.isfile(limits):
                for line in open(limits):
                    if "STOPPED " in line and f"run={run} step={step}" in line:
                        die(line.strip())
    if data.get("complete") is False or (run or attempt) and data.get("complete") is not True:
        die(f"{step}: not complete")
    return data


def main(argv):
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print(__doc__)
        return 0
    app = argv[1]
    apply = "--apply" in argv
    d = argv[argv.index("--dir") + 1] if "--dir" in argv else os.path.join("tests", ".artifacts", "verify")
    started = argv[argv.index("--started") + 1] if "--started" in argv else ""
    today = datetime.date.today().isoformat()

    lst = load(os.path.join(d, "list.json")) or die("list.json missing: run tf-verify-list.sh first")
    boot = load(os.path.join(d, "boot.json")) or {"mode": "none", "reason": "tf-verify-boot.sh was not run", "reason_kind": "host", "head": "none"}
    tests = test_result(os.path.join(d,"tests.json")).get("reqs", {})
    form = remark_form()
    machine = {"macos": "Mac", "wsl": "Windows", "windows": "Windows", "linux": "Linux"}.get(
        boot.get("platform") or "", {"darwin": "Mac", "win32": "Windows"}.get(sys.platform, "Linux"))
    screens = load(os.path.join(d, "screens.json")) or {}
    scr_by_name = {s["name"]: s for s in screens.get("screens", [])}
    # screens tf-verify-screens did not drive because their route needs a sample value
    scr_skipped = {s["name"]: s for s in screens.get("skipped", []) or []}
    assets = load(os.path.join(d, "assets.json")) or {}
    pages = {norm_route(p.get("path")): p for p in assets.get("pages", [])}
    parity = load(os.path.join(d, "parity.json")) or {}
    comparisons = parity.get("screens", []) or []
    # the mockup each listed screen is graded against; a row's own *Mockup:* line when its screen has none
    mock_of = {s.get("name"): s.get("mockup") or "" for s in lst.get("screens", []) or []}
    # a tab of another screen (project A TF-082) has no mockup line of its own: its mockup draws the parent's first tab
    tab_of = {s.get("name"): s for s in lst.get("screens", []) or [] if s.get("tab")}
    grade = perf_grader()
    tu_by, tu = test_users(app, d)
    tu_on = bool(tu) and tu.get("enforced", False)

    # the last ledger: an earlier PASS lets a row this run could not measure keep its Verified
    home = home_of(lst.get("checklist") or "")
    prev = load(os.path.join(home, "docs", ".last-verify.json")) if os.path.isfile(os.path.join(home, "docs", ".last-verify.json")) else None
    prev_ok = isinstance(prev, dict) and prev.get("app") in (None, app) and isinstance(prev.get("rows"), dict)
    was_disputed = (prev.get("disputed") or {}) if prev_ok else {}
    disputes = tf_dispute.entries(home, app)

    def earlier_pass(rid, remarks):
        # both forms: "<date> verify: PASS" and "<date> verify: [<id>] Mac: PASS" (Chatur TF-066); a pass on another
        # machine proves nothing for this one
        # machine for this one; with the form set only this machine's own part of a labelled remark, or a ledger row
        # graded on this machine, counts
        if form:
            m = re.search(r"(\d{4}-\d\d-\d\d) verify: \[[^\]]*\] (.*?)(?= — |$)", remarks or "")
            if m and re.search(rf"(?:^|; ){machine}: (?:PASS\b|Verified(?!, framework check disputed))", m.group(2)):
                return m.group(1)
            if not (prev_ok and (prev.get("row_machines") or {}).get(rid) == machine):
                return None
        else:
            m = re.search(r"(\d{4}-\d\d-\d\d) verify: PASS\b", remarks or "") or re.search(r"Verified on (\d{4}-\d\d-\d\d) stands", remarks or "")
            if m:
                return m.group(1)
        if prev_ok and prev["rows"].get(rid) == "PASS" and rid not in was_disputed:   # a disputed pass is no earlier PASS
            return (prev.get("row_dates") or {}).get(rid) or prev.get("date") or "an earlier run"
        return None

    booted = boot.get("mode") not in (None, "none")
    build_failed = boot.get("reason_kind") == "build-error"
    # the packages the Architecture requires are in the code (tf_stack_check.py): no row is Verified on an
    # app that replaced a mandated library with a workaround
    stack = tf_stack_check.check(os.getcwd(), app)
    if stack["verdict"] == "FAIL":
        build_failed = True
        boot = dict(boot, reason=f"the Architecture requires {', '.join(stack['missing'])} and no project file references "
                    + ("it" if len(stack["missing"]) == 1 else "them") + " (tf-stack-check.sh): add the package, never a workaround")
    boot_text = (f"{boot.get('head')} via {boot.get('rung')} at {boot.get('url')}" if booted
                 else f"not booted: {boot.get('reason')}")
    checks_ran = set()
    if booted or build_failed:
        checks_ran.add("build")

    rows_out, ledger_rows, table = [], {}, []
    for r in lst["rows"]:
        rid = r["id"]
        prior = r.get("status_raw") or ""
        notes = []
        scr = scr_by_name.get(r.get("screen") or "")
        # A Mac web-view head shows the web view to Appium as one empty element, so a screen behind Sign in
        # (or the first-run screen) is never reached. That is a tool limit, not the app's: the screen is
        # not measured, and the row is graded as not driven.
        unmeasured = bool(scr) and (scr.get("render") == "NOT-MEASURED"
                                    or (scr.get("render") == "UNREACHABLE" and scr.get("anchors_not_measured")
                                        and boot.get("mode") == "appium"))
        driven = bool(scr) and scr.get("render") not in ("UNREACHABLE", "NOT-MEASURED")
        nonames = f"; {scr['note']}" if scr and scr.get("graded_on") else " (names not measured on a Mac)" if scr and scr.get("anchors_not_measured") else ""
        t = tests.get(rid)
        # tests that carried the id before triage logged the row may test something else
        if t and t.get("predates"):
            notes.append(f"⚠ its tests carried {rid} from {t['predates']['tests_from']}, before the row was logged on "
                         f"{t['predates']['logged']}: check they test this row")
        # A row whose every clause was SKIPPED is NOT-TESTED: the acceptance gate did not run on
        # it. It is neither a pass nor a defect, so it grades exactly like a row with no test at
        # all — never Verified, no gate record. `t` is kept for the note.
        skipped_only = bool(t) and t.get("result") == "NOT-TESTED"
        # a row whose unit tests passed while its on-app test was skipped: the Remark says the tests
        # ran and do not count, never "no unit test carrying its id"
        unit_only = ""
        if skipped_only and t.get("passed"):
            why = re.sub(r"^on-app test skipped [(](.*)[)]; a unit test.*$", r"\1", t.get("reason") or "")
            unit_only = f"{t['passed']} unit test(s) named {rid} passed but do not count while its on-app test was skipped" \
                + (f": {why}" if why else "")
        if skipped_only:
            if not unit_only:
                notes.append(f"acceptance not measured ({len(t.get('skipped') or [])} test(s) skipped, none ran)")
            t = None
        # A skipped test carrying the id is part of the row's acceptance, so a row whose tests partly
        # passed and partly SKIPPED is not measured until the skipped ones run (any test, not only on-app).
        elif t and t.get("result") == "PASS" and t.get("skipped") and not t.get("failed"):
            sk = t.get("skipped") or []
            why = (t.get("outcomes") or {}).get(sk[0], {}).get("reason") or ""
            unit_only = (f"{t.get('passed', 0)} test(s) named {rid} passed and {len(sk)} skipped "
                         f"({quoted(sk[0], 50)}{': ' + why[:60] if why else ''}); a skipped test is part of the row's "
                         f"acceptance, so it is not measured until that test runs")
            t = None
        # the OS zoom keys (coding-standards-dotnet.md §9b): a row whose acceptance carries "zoom-check: keys"
        # or "zoom-check: kept" is graded by tf-verify-zoom.sh --json-out zoom/<REQ>.json, which stands as its
        # test; a failing zoom outranks a passing test, and "kept" counts only a run made after a restart
        if r.get("zoom_check"):
            zf = load(os.path.join(d, "zoom", f"{rid}.json"))
            if zf is None:
                notes.append("zoom not measured (no tf-verify-zoom run for this row)")
            elif r["zoom_check"] == "kept" and not zf.get("kept_checked"):
                notes.append("zoom kept across a restart not measured (run with --expect-restored after a restart)")
            else:
                zfail = [c for c in zf.get("checks", []) if not c.get("ok")]
                zt = {"result": "FAIL" if zfail else "PASS", "tests": [f"tf-verify-zoom {zf.get('head', '')}".strip()],
                      "reason": f"zoom: {zfail[0]['text']}" if zfail else "", "screenshot": zf.get("evidence", "")}
                if not t or (zfail and t.get("result") == "PASS"):
                    t = zt
        # every check on its own: (name, ran, failed, verdict, class, detail, evidence); the first failure wins
        checks = []

        # 1 build
        checks.append(("build", booted or build_failed, build_failed, "BUILD-FAIL", "build-error", boot.get("reason", "build failed"), ""))
        # 1b test-users: a test that creates an account on the shared AppManager is wrong whatever it proved
        if rid in tu_by:
            f = tu_by[rid][0]
            checks.append(("test-users", True, True, "TEST-USERS-FAIL", "test-users",
                           f"{f['file']}:{f['line']} {f['detail']}" + (f" (+{len(tu_by[rid]) - 1} more)" if len(tu_by[rid]) > 1 else "")
                           + "; a verify test never creates an account: register is checked by hand once per release",
                           os.path.join(d, "test-users.json")))
        elif tu_on and t:
            checks.append(("test-users", True, False, "TEST-USERS-FAIL", None, "", ""))
        # 2 acceptance
        if t:
            checks.append(("acceptance", True, t["result"] != "PASS", "FAIL", "assert-fail", quoted(t.get("reason")) or "test failed", t.get("screenshot") or ""))
        # 3 render
        bad = []   # set here: an UNREACHABLE screen never fills it, and the Mac note below reads it
        if scr and not unmeasured:
            if scr.get("render") == "UNREACHABLE":
                f = next((x for w in scr["widths"] for x in w.get("findings", [])), {})
                checks.append(("render", True, True, "RENDER-FAIL", "other", f.get("detail", "screen unreachable"), ""))
            else:
                bad = [(w, f) for w in scr["widths"] for f in w.get("findings", []) if f["check"] == "render"]
                w, f = bad[0] if bad else (None, None)
                checks.append(("render", True, bool(bad), "RENDER-FAIL", f["class"] if f else None,
                               f"{f['detail']} on {r['screen']} @{w['width']}" if f else "", w.get("screenshot", "") if w else ""))
            # a Mac web view head: blank, error bar, overlap and the picture are checked, the
            # controls by name are not: said, never counted as a pass
            if scr.get("anchors_not_measured") and bad:
                notes.append(f"control names not measured on {r['screen']} (a Mac web view does not show them)")
        # 4 assets
        pg = pages.get(norm_route(r.get("route"))) if r.get("route") else None
        if pg and pg.get("graded", 0) > 0:
            bad = next((a for a in pg.get("assets", []) if a.get("graded") and (a.get("status") in (None, 0) or a.get("status") >= 400 or a.get("bytes", 1) == 0)), None)
            checks.append(("assets", True, pg.get("failed", 0) > 0, "ASSET-FAIL", "missing-asset",
                           f"{pg.get('failed', 0)} declared asset(s) did not arrive on {r['route']}" + (f": {bad.get('url')} → {bad.get('status')}" if bad else ""), ""))
        elif pg and pg.get("redirected"):
            notes.append("assets not graded (auth wall)")
        # 5 visual
        if scr and driven:
            bad = [(w, f) for w in scr["widths"] for f in w.get("findings", []) if f["check"] == "visual"]
            w, f = bad[0] if bad else (None, None)
            checks.append(("visual", True, bool(bad), "VISUAL-FAIL", f["class"] if f else None,
                           f"{f['detail']} on {r['screen']}" if f else "", w.get("screenshot", "") if w else ""))
        # 6 mockup parity
        parity_unmeasured = ""
        tab = tab_of.get(r.get("screen"))
        mockup = "" if tab else mock_of.get(r.get("screen")) or r.get("mockup") or ""
        ps = parity_for(r, mockup, comparisons) if r.get("screen") and not tab else None
        if tab and r.get("screen") and not ps:
            ps = next((c for c in comparisons if (c.get("screen") or "").lower() == r["screen"].lower()), None)
        if tab and not ps and driven:
            # project A TF-084: no comparison is made of a tab, so none is missing; said, never counted as a pass
            notes.append(f"mockup not compared: {r['screen']} is the tab {tab['tab']!r} of {tab.get('tab_of')}, "
                         "whose mockup draws its first tab")
        elif not ps and driven and mockup and boot.get("mode") == "appium":
            # a Mac head compares only the screen on view (tf-mockup-parity.sh --appium, AstroLyfe TF-072), so
            # another screen's missing comparison never fails the row; said, not counted as a pass
            notes.append("mockup not compared on a Mac head (only the screen on view is: tf-mockup-parity.sh --appium; "
                         "compare the rest on the web or Windows head)")
        elif not ps and driven and mockup:
            # A driven screen that has a mockup and no comparison fails: a missing comparison is never
            # read as a pass.
            checks.append(("mockup-parity", True, True, "MOCKUP-FAIL", "other",
                           f"mockup-parity not found: {r['screen']} ({r.get('route')}) has mockup {mockup} and "
                           + ("parity.json has no comparison for it" if comparisons else "no mockup comparison ran")
                           + f"; run tf-mockup-parity.sh --screen {stem(mockup) or 'name'}={r.get('route')} with its value filled in",
                           os.path.join(d, "parity.json") if comparisons else ""))
        if ps:
            v = ps.get("verdict")
            if v in ("PASS", "FAIL"):
                f = (ps.get("findings") or [{}])[0]
                checks.append(("mockup-parity", True, v == "FAIL", "MOCKUP-FAIL", "mockup-drift",
                               f"{f.get('class', 'drift')} on {f.get('key', ps.get('screen'))} @{f.get('width', '')}"
                               + (f" in {f['theme']} mode" if f.get("theme") else "") + f": {str(f.get('detail', ''))[:80]}",
                               os.path.join(d, "parity.json")))
            elif v == "ERROR":
                checks.append(("mockup-parity", True, True, "MOCKUP-FAIL", "other",
                               f"mockup-parity could not open {ps.get('route')}: "
                               + str(next((w.get("error") for w in ps.get("widths", []) if w.get("error")), "every width failed"))[:80],
                               os.path.join(d, "parity.json")))
            elif v == "UNGRADEABLE":
                notes.append("mockup-parity UNGRADEABLE (add data-testid anchors to the mockup)")
            elif v == "NOT-MEASURED" and boot.get("mode") == "appium" and "one screen at a time" in str(ps.get("widths")):
                # a Mac head compares only the screen on view; another one given is as one not given (9 Dec)
                notes.append("mockup not compared on a Mac head (only the screen on view is: tf-mockup-parity.sh --appium; "
                             "compare the rest on the web or Windows head)")
            elif v == "NOT-MEASURED":   # the desktop window drew no frames; not compared, not a pass
                parity_unmeasured = next((w.get("error") for w in ps.get("widths", []) if w.get("error")), "") or "not measured"
            nm = (ps.get("coverage") or {}).get("not_measured") or []
            if nm:   # sample rows the app had no data for
                notes.append(f"mockup-parity: {len(nm)} sample box(es) not measured, the app drew no data there "
                             "(a tests/verify/seed/ script puts it in the drawn state)")
            elif v == "NO-MOCKUP":
                notes.append("no mockup to compare")
        # 7 speed
        if r.get("perf_budget"):
            pf = load(os.path.join(d, "perf", f"{rid}.json"))
            if pf is None:
                notes.append("perf not measured (no tf-perf run for this row)")
            else:
                g = grade(r["perf_budget"], pf)
                if g["verdict"] in ("PERF-OK", "PERF-MARGINAL", "PERF-FAIL"):
                    checks.append(("perf", True, g["verdict"] == "PERF-FAIL", "PERF-FAIL", g.get("failure_class") or "slow-ttfb", g["reason"], ""))
                if g["verdict"] == "PERF-MARGINAL":
                    notes.append(f"⚠ perf: {g['reason']}")
                elif g["verdict"] == "PERF-UNMEASURED":
                    notes.append(f"perf not measured: {g['reason']}")

        ran = [c[0] for c in checks if c[1]]
        failed = [c for c in checks if c[1] and c[2]]
        first = failed[0] if failed else None
        verdict, cls, detail, evidence = (first[3], first[4], first[5], first[6]) if first else (None, None, "", "")
        # the sign-in itself failed: a row behind it is not measured and keeps its status (tf_signin.py, TfLens TF-061)
        no_signin = tf_signin.why(screens, r, scr, t) if verdict not in ("BUILD-FAIL", "TEST-USERS-FAIL") else ""
        if no_signin:
            verdict, cls, detail, evidence = "NOT-MEASURED", None, no_signin, ""
        # a Not Started row whose only failing check is its route answering 404 (the mockup comparison
        # cannot open it either, for the same reason) is not built yet; it is not a defect to re-verify,
        # so it keeps Not Started and emits no miss
        if verdict == "RENDER-FAIL" and all(re.search(r"HTTP 404\b", c[5] or "") for c in failed) \
                and scr and scr.get("render") == "UNREACHABLE" \
                and (r.get("status") or prior).strip("`* ").lower().startswith("not started") \
                and all(re.search(r"answered HTTP 404\b", f.get("detail", "")) for w in scr["widths"] for f in w.get("findings", [])[:1]):
            verdict, cls, evidence = "NOT-BUILT", None, ""
            detail = f"{detail}: the screen is not built yet, nothing to re-verify"

        # the honest non-verdicts
        if verdict is None:
            if unit_only:
                verdict = "NOT-TESTED"
                detail = unit_only + (f"; screen {r['screen']} renders and looks right{nonames}" if driven else "")
            elif r["class"] == "NFR" and not r.get("perf_budget") and not t:
                verdict = "NOT-OBSERVABLE"
                detail = "NFR row with no perf-budget and no unit test carrying its id"
            elif not t and r.get("screen") and not driven:
                verdict = "NOT-DRIVEN"
                sk = scr_skipped.get(r["screen"])
                detail = (mac_why(r, scr) if unmeasured
                          else f"{boot.get('head', 'the app')} not driven: {boot.get('reason')}" if not booted
                          else f"screen {r['screen']} was not driven: {sk['reason']}" if sk and sk.get("reason")
                          else f"screen {r['screen']} was not driven: its route {sk['route']} needs --route-value "
                               + ", ".join(f"{n}=<id>" for n in sk.get("needs", [])) if sk
                          else f"screen {r['screen']} was not driven in this run")
            elif not t:
                verdict = "NOT-TESTED"
                detail = (f"every test named {rid} was skipped" if skipped_only else f"no test named {rid} ran") \
                    + (f"; screen {r['screen']} renders and looks right{nonames}" if driven else "")
            elif r.get("screen") and not driven:
                # a passing test is not a screen check: a row on a screen that was not driven is never
                # Verified, booted or not.
                verdict = "NOT-DRIVEN"
                sk = scr_skipped.get(r["screen"])
                detail = ("test passed but " + (mac_why(r, scr) if unmeasured
                          else f"{boot.get('head', 'the app')} was not driven: {boot.get('reason')}" if not booted
                          else f"screen {r['screen']} was not driven: {sk['reason']}" if sk and sk.get("reason")
                          else f"screen {r['screen']} was not driven: its route {sk['route']} needs --route-value "
                               + ", ".join(f"{n}=<id>" for n in sk.get("needs", [])) if sk
                          else f"screen {r['screen']} was not driven in this run"))
            elif parity_unmeasured and not unit_only:
                verdict = "NOT-DRIVEN"
                detail = f"mockup comparison of {r['screen']} {parity_unmeasured}"
            else:
                verdict = "PASS"
                parts = [f"test {quoted(t['tests'][0], 60)}" if t and t.get("tests") else "test passed"]
                if driven:
                    ws = list(dict.fromkeys(str(w['width']) for w in scr['widths']))
                    th = list(dict.fromkeys(w['theme'] for w in scr['widths'] if w.get('theme')))
                    parts.append(f"{r['screen']} renders and looks right @{'/'.join(ws)}" + (f" in {' and '.join(th)} mode" if len(th) > 1 else "") + nonames)
                if "mockup-parity" in ran:
                    parts.append("matches its mockup")
                if "perf" in ran:
                    parts.append("within its speed budget")
                detail = "; ".join(parts)

        # project A, owner 9 Dec 2026: the app's own checks pass and only a framework check with an open entry fails:
        # Verified, the entry named, listed for a re-grade when it closes (tf_dispute.py)
        dispute = ""
        if t and t.get("result") == "PASS" and booted and not build_failed \
                and verdict in ("RENDER-FAIL", "ASSET-FAIL", "VISUAL-FAIL", "MOCKUP-FAIL", "NOT-DRIVEN"):
            dispute = tf_dispute.disputed(rid, ["not-driven"] if verdict == "NOT-DRIVEN" else [c[0] for c in failed], disputes)
            if dispute:
                verdict, cls, evidence = "PASS", None, ""
        # A defect found by the guide, the owner's testing or production is not in the acceptance line, so
        # a pass cannot clear it and a rewrite must not erase it.
        kept = tf_defect.unseen(r.get("remarks"))
        if kept and verdict == "PASS":
            verdict = "DEFECT-OPEN"
        # A Blocked row waits on something no test measures (an owner decision, a device, a library gap), so whatever this
        # run found it keeps its Status, its % and its reason; the finding is appended to its Remark, no gate record or miss.
        held_from = None
        if prior.strip("`* ").lower().startswith("blocked"):
            if verdict == "PASS":
                detail = f"{detail}; stays Blocked: the tests measure the part that is built, not what the row waits on"
            else:
                held_from = verdict
            verdict, cls, kept = "BLOCKED-HELD", None, []
        status = STATUS.get(verdict, "Needs re-verify" if verdict == "DEFECT-OPEN" else prior)
        pct = r.get("pct")
        # A row that did not PASS in this run keeps Verified only on an earlier PASS, named in the Remark
        # so the next run still finds it; without one it is re-verified.
        if verdict not in ("PASS", "NOT-MEASURED") and status.strip("`* ").lower().startswith("verified"):
            when = earlier_pass(rid, r.get("remarks")) or tf_signin.as_it_was(boot, verdict)
            if when:
                status = "Verified"
                detail = f"{detail}; {tf_signin.stands(when)}"
            else:
                status = "Needs re-verify"
                pct = min(pct if pct is not None else 75, 75)
                detail = f"{detail}; no earlier PASS on record, so it is not Verified"
        if verdict != "PASS":
            dispute = ""
        if verdict == "PASS":
            pct = 100
        elif verdict in ("DEFECT-OPEN", "TEST-USERS-FAIL", "RENDER-FAIL", "ASSET-FAIL", "VISUAL-FAIL", "MOCKUP-FAIL", "PERF-FAIL"):
            pct = min(pct if pct is not None else 75, 75)
        gate = FAILING.get(verdict)
        marks = {"FAIL": "⚠ acceptance", "BUILD-FAIL": "⚠ build", "TEST-USERS-FAIL": "⚠ test-users", "RENDER-FAIL": "⚠ render", "ASSET-FAIL": "⚠ assets",
                 "VISUAL-FAIL": "⚠ visual", "MOCKUP-FAIL": "⚠ mockup-parity", "PERF-FAIL": "⚠ perf",
                 "NOT-TESTED": "not measured", "NOT-OBSERVABLE": "not observable", "NOT-DRIVEN": "not measured", "NOT-MEASURED": "not measured", "PASS": "PASS",
                 "NOT-BUILT": "not built", "BLOCKED-HELD": "tests pass, still Blocked",
                 "DEFECT-OPEN": "checks pass, defect open"}
        remark = f"{today} verify: {f'Verified, framework check disputed ({dispute})' if dispute and verdict == 'PASS' else marks[verdict]} — {detail}"
        if held_from:
            remark = f"{today} verify: still Blocked; this run found {marks[held_from]} — {detail}"
        if evidence:
            remark += f" ({evidence})"
        if notes:
            remark += "; " + "; ".join(notes[:2])
        carried = words(" ".join(kept).replace("|", "/"), 30) if kept else ""
        remark = words(remark.replace("|", "/"), 60 - len(carried.split())) + (f" {carried}" if carried else "")
        remark = tf_signin.old_remark(r, detail) or remark
        if verdict == "BLOCKED-HELD":
            # the reason first and whole (up to 35 words), then this run in what is left of the 60; an
            # earlier run's appended finding is dropped, so the Remark does not grow run after run
            why = re.split(r"\s*·\s*\d{4}-\d\d-\d\d verify: ", (r.get("remarks") or "").strip())[0]
            why = "" if re.match(r"\d{4}-\d\d-\d\d verify: ", why) else words(why.replace("|", "/"), 35)
            if why:
                remark = f"{why} · " + words(remark, 59 - len(why.split()))
        emit = verdict == "PASS" or gate is not None
        row = {"id": rid, "class": r["class"], "verdict": verdict, "gate": gate, "gates_run": ran, "failure_class": cls if gate else None,
               "prior_verdict": prior or None, "status": status, "pct": pct, "remark": remark, "screen": r.get("screen"),
               "emit_gate": emit, "title": r.get("title", ""), **({"disputed": dispute} if dispute else {})}
        rows_out.append(row)
        ledger_rows[rid] = verdict
        table.append((rid, f"PASS, disputed ({dispute})" if dispute else verdict, gate or "-", status, detail[:70]))
    tf_cause.regrade(rows_out, lst["rows"], ledger_rows, table, today)   # one same finding on 3 or more screens: not measured
    label_rows(rows_out, lst["rows"], machine, boot.get("head") if booted else "", form, today)   # Chatur TF-066
    checks = []
    for c in ("build", "test-users", "acceptance", "render", "assets", "visual", "mockup-parity", "perf"):
        if any(c in x["gates_run"] for x in rows_out):
            checks.append(c)
    # The ledger is kept row by row: a row this run graded is replaced, with the date and run it was
    # graded in; the rest keep theirs. The verify guard unlocks a Verified only for a row graded today,
    # and fix-close reads only the rows graded since its fix began, by these dates.
    # Every row carries the phase whose checklist it was graded in, and a scope-all run starts afresh
    # only for its own phase. A row from an older ledger that names no phase is kept.
    phase = lst.get("phase") or 1
    all_rows, row_dates, row_runs = dict(ledger_rows), {k: today for k in ledger_rows}, {k: started for k in ledger_rows}
    row_phases = {k: phase for k in ledger_rows}
    if isinstance(prev, dict) and prev.get("app") in (None, app) \
            and isinstance(prev.get("rows"), dict) and prev.get("mode") != "reconcile":
        for k, v in prev["rows"].items():
            was = (prev.get("row_phases") or {}).get(k, prev.get("phase"))
            if k not in all_rows and (lst.get("scope", "all") != "all" or was != phase):
                all_rows[k] = v
                row_dates[k] = (prev.get("row_dates") or {}).get(k, prev.get("date", ""))
                row_runs[k] = (prev.get("row_runs") or {}).get(k, prev.get("run_id", ""))
                if was is not None:
                    row_phases[k] = was
    row_machines = dict({k: v for k, v in ((prev or {}).get("row_machines") or {}).items() if k in all_rows and k not in ledger_rows},
                        **{k: machine for k in ledger_rows}) if form else {}
    ledger = {"date": today, "app": app, **({"row_machines": row_machines} if form else {}), "scope": lst.get("scope", "all"), "phase": phase, "checklist": lst.get("checklist"),
              "booted": boot_text, "gates": checks,
              "evidence": d, "run_id": started, "rows": all_rows, "row_dates": row_dates, "row_runs": row_runs,
              "row_phases": row_phases, "this_run": sorted(ledger_rows),
              "disputed": dict({k: v for k, v in was_disputed.items() if k in all_rows and k not in ledger_rows},
                               **{x["id"]: x["disputed"] for x in rows_out if x.get("disputed")})}
    os.makedirs(os.path.join(home, "docs"), exist_ok=True)
    with open(os.path.join(home, "docs", ".last-verify.json"), "w", encoding="utf-8") as f:
        json.dump(ledger, f, indent=1)
    with open(os.path.join(d, "verdicts.json"), "w", encoding="utf-8") as f:
        json.dump({"app": app, "scope": lst.get("scope", "all"), "phase": phase, "date": today, "started": started, "booted": boot_text,
                   "build_result": "fail" if build_failed else ("pass" if booted else "not-run"), "checks": checks,
                   "checklist": lst.get("checklist"), "home": os.path.abspath(home), "rows": rows_out}, f, indent=1)

    applied = 0
    if apply:
        cl = os.path.join(home, lst.get("checklist"))
        text = open(cl, encoding="utf-8").read()
        by_id = {x["id"]: x for x in rows_out}
        out = []
        for line in text.splitlines(keepends=True):
            m = re.match(r"^(\s*\|\s*`?)(REQ-[A-Z]+-\d+)(`?\s*\|)", line)
            if m and m.group(2) in by_id:
                c = line.rstrip("\r\n").strip().strip("|").split("|")
                if len(c) >= 6:
                    x = by_id[m.group(2)]
                    c[2] = f" {x['status']} "
                    c[3] = f" {x['pct'] if x['pct'] is not None else ''}{'%' if x['pct'] is not None and '%' in c[3] else ''} "
                    c[4] = f" {x['remark']} "
                    nl = "\r\n" if line.endswith("\r\n") else "\n"
                    line = "|" + "|".join(c) + "|" + nl
                    applied += 1
            out.append(line)
        with open(cl, "w", encoding="utf-8") as f:
            f.write("".join(out))

    counts = {}
    for x in rows_out:
        counts[x["verdict"]] = counts.get(x["verdict"], 0) + 1
    print(f"# tf-verify-verdict — {app} — phase {phase} ({lst.get('checklist')}) — scope {lst.get('scope')} — booted: {boot_text}")
    print(f"Checks that ran: {', '.join(checks) or 'none'}. Rows: " + ", ".join(f"{v} {k}" for k, v in sorted(counts.items())))
    sc_ = screens.get("start_check") or {}
    if sc_.get("open_screen") is False and sc_.get("info"):   # no Verify:OpenScreen: information, stops nothing
        print(f"Mac head: {sc_['info']}.")
    print()
    print("| ID | Verdict | First failing check | Status | Detail |")
    print("|---|---|---|---|---|")
    for t in table:
        print("| " + " | ".join(str(x).replace("|", "/") for x in t) + " |")
    if tu and tu.get("verdict") == "FAIL":
        loose = [f for f in tu.get("findings") or [] if not f.get("reqs")]
        print(f"test-users: FAIL — {len(tu.get('findings') or [])} finding(s) ({os.path.join(d, 'test-users.json')})"
              + (f"; {len(loose)} in no row's test, fix them too: " + ", ".join(f"{f['file']}:{f['line']}" for f in loose[:4]) if loose else ""))
    # a phase verify runs only the tests carrying the phase's row ids; one with no id at all is named here
    un = (load(os.path.join(d, "tests.json")) or {}).get("unnumbered_not_run") or []
    if un:
        print(f"tests not run: {len(un)} test(s) carry no row id in their title, so this phase verify left them out "
              "(put the row's id at the start of the title, or run the file with --spec): "
              + "; ".join(f"{t.get('file')} \"{str(t.get('title'))[:60]}\"" for t in un[:6]) + (" …" if len(un) > 6 else ""))
    print()
    print(f"Ledger: docs/.last-verify.json ({len(ledger_rows)} rows graded now, {len(all_rows)} in all). Verdicts: {os.path.join(d, 'verdicts.json')}."
          + (f" Checklist: {applied} row(s) rewritten in {lst.get('checklist')}." if apply else " Checklist untouched (no --apply).") + tf_cause.filed(home, app, screens, rows_out, apply))
    for tf, ids in tf_dispute.regrade_list(home).items():
        print(f"disputed: {tf} holds {len(ids)} row(s) Verified on a framework check it disputes; re-grade them when it closes: "
              f"{', '.join(ids)}")
    if os.path.isfile(os.path.join(d, "limits.txt")):   # a step that reached its time limit is said as that, never a hang
        for line in dict.fromkeys(x.split(" ", 1)[-1].strip() for x in open(os.path.join(d, "limits.txt"), encoding="utf-8") if x.strip()):
            if not re.search(r" step=(unitTests|browserTests)$",line):
                print("time limit: " + line + " Its rows were not measured by that step.")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
