#!/usr/bin/env python3
"""tf-real-app.py — the reading half of the real-app check (scripts/tf-real-app-check.sh; owner, 7 Dec 2026).

A real app is the checker's test: before a framework version goes into any app, the whole verify is run twice on
one copy of an app, first with the framework the app has today (old), then with the new one.

    tf-real-app.py hash                       the framework's fingerprint (every file under .tfcore/ that a
                                              project receives; line endings ignored)
    tf-real-app.py compare <app> --old <verdicts.json>... --new <verdicts.json>... [--coverage <json>...] [--secs N]
                           [--write] [--private]
                                              sorts the rows, by head (a file named *-mac-* is the Mac head's); exit 1
                                              when one stops the release. --write records the app's result against the
                                              fingerprint in scripts/real-app/last-check.json (--private: counts and row ids only)
    tf-real-app.py coverage <list.json> <screens.json> [<parity.json>] --head web|mac --out <json>
                                              what the run left ungraded (owner, 9 Dec 2026: the 8 Dec check never
                                              graded Home's mockup, a tab screen or the Mac head, so it missed 38 rows)
    tf-real-app.py fresh-list <list.json> <out.json>   the sign-in screen's target and the home screen (the web head fresh)
    tf-real-app.py affected <settings.json> [--from <app>] [--base <folder>] [--changed <file>...] --out <set.json>
                                              the phases, head and screens the files changed since the framework the
                                              last clean stamp proved can affect (tf_real_app_set.py), printed and written
    tf-real-app.py last-full                  when the last full run (every phase, both heads) was
    tf-real-app.py start-list <list> <out>    the list of the screen the app opens on once signed in, alone
    tf-real-app.py supplement <app> --faults-hash <hash> --faults-log <log> --faults-exit <code>
                                              add the suite result to an existing comparison of this same framework
    tf-real-app.py stamp-ok                   exit 0 when last-check.json holds a result with no stop, for the
                                              framework as it is now; else says why and exits 1 (update-framework.sh asks)

  * passes on the old, fails on the new (any verdict but PASS): the checker's, and it STOPS the release;
  * fails on both: the app's or the copy's; listed for the app, stops nothing;
  * fails on the old, passes on the new: counted.
  * held: the new run graded it "Verified, framework check disputed (TF-n)": listed apart and never counted as a pass;
    one the old run passed outright stops the release (the new checker fails it);
  * ungraded: a screen in the set this proof covers (12 Dec 2026; was: any listed screen) that the screen check, or
    (web) the mockup check, did not grade on a head (on the Mac, one it
    never reached too): stops the release. Each new Mac phase must show a signed-in session and at least one
    screen opened on the Mac. stamp-ok also refuses a framework whose check graded no Mac app behind its own
    sign-in page (--mac-login, the new run's Mac screens.json files; owner, 10 Dec 2026);
  * accepted: a row only the new framework fails whose finding was measured and is the app's (--accept <json>,
    {"<row>": "<what was measured>"}, kept beside the app's settings): listed with the measurement, recorded in the
    stamp, and does not stop the release. A row named there that the new framework passes is said to be stale.
A row not measured on both and never failing a check is left out unless it was Verified. A head whose set names screens
(--set; --lists maps rows to screens) is compared on those screens' rows only. A stamp requires --affected or --full
and the complete faults suite; never a part named by hand (--head, --screen, --phase). Python 3 standard library only.
"""
import datetime
import hashlib
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_real_app_set as proof_set  # noqa: E402  which part of an app a change can touch (12 Dec 2026)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAMP = os.environ.get("TF_REAL_APP_STAMP") or os.path.join(ROOT, "scripts", "real-app", "last-check.json")
PARTS = ("agents", "tasks", "templates", "checklists", "data", "utils", "hooks", "standards", "telemetry")


def fingerprint(root=ROOT):
    h = hashlib.sha256()
    for part in PARTS:
        for d, dirs, files in os.walk(os.path.join(root, ".tfcore", part)):
            dirs[:] = sorted(x for x in dirs if x != "__pycache__")
            for f in sorted(files):
                p = os.path.join(d, f)
                h.update(os.path.relpath(p, root).replace(os.sep, "/").encode())
                with open(p, "rb") as fh:
                    h.update(fh.read().replace(b"\r\n", b"\n"))
    return h.hexdigest()[:16]


def rows_of(files):
    out = {}
    for path in files:
        d = json.load(open(path, encoding="utf-8"))
        head = "mac" if "-mac-" in os.path.basename(path) else "web"
        for x in d.get("rows", []):
            out[(x["id"], head)] = dict(x, phase=d.get("phase"), head=head)
    return out


def start_screen(lst):
    """the screen the app opens on once signed in (list.json after_sign_in), else the first that is not Sign in"""
    key = lambda r: "/".join(g for g in str(r or "").split("?")[0].strip("/").lower().split("/") if g)
    want = key(lst.get("after_sign_in"))
    sc = lst.get("screens", [])
    hit = [s for s in sc if want and key(s.get("route")) == want] or [s for s in sc if not str(s.get("name", "")).lower().startswith(("sign in", "log in"))]
    return (hit or sc or [{}])[0].get("name", "")


def resolve(names, lst):
    return {start_screen(lst) if n == "@start" else n for n in names or []}


def mac_opened(screen, start):
    """A failed comparison on an opened screen and a screen never opened can both say ERROR."""
    if screen.get("graded_on") == "web":
        return False
    if start.get("open_screen") is True or "mac_opened" in screen:
        return screen.get("mac_opened") is True
    if start.get("open_screen") is False:
        return screen.get("start_check") is True
    return screen.get("render") == "OK"  # earlier click-through checks


def mac_unchecked(result):
    """Check the actual new Mac result even when replaying an older, empty coverage report."""
    if not result:
        return "no Mac screen result"
    start = result.get("start_check") or {}
    reasons = []
    if (result.get("login") or {}).get("driven") is not True:
        reasons.append("sign-in was not confirmed")
    if start.get("opened") == 0 or not any(mac_opened(s, start) for s in result.get("screens") or []):
        reasons.append("no screen was opened in the Mac app")
    return " and ".join(reasons)


def coverage(list_file, screens_file, parity_file, head, only=None):
    """-> [{screen, check, why}] the listed screens a check of this head did not grade; with only, the screens of the
    set this proof covers alone (owner, 12 Dec 2026: a screen in the set this proof covers and not graded stops it)"""
    load = lambda f: json.load(open(f, encoding="utf-8")) if f and os.path.isfile(f) else {}
    lst, result = load(list_file), load(screens_file)
    listed, scr, par = lst.get("screens", []), result.get("screens", []), load(parity_file).get("screens", [])
    start = result.get("start_check") or {}
    only = resolve(only, lst) if only else None
    out = []
    for s in listed:
        if (s.get("variant_of") and s.get("role")) or (only and s.get("name") not in only):
            continue                        # a role's variant is graded with its screen; a screen outside the set
        name = s.get("name", "")
        r = next((x for x in scr if x.get("name") == name), None)
        # on the Mac a screen the check never reached was not graded either (Chatur TF-063: 10 of 12 "unreachable")
        if not r or r.get("render") in (None, "", "NOT-MEASURED", "SKIPPED") or (head == "mac" and r.get("render") == "UNREACHABLE"):
            out.append({"screen": name, "check": "screen", "why": (r or {}).get("render") or "not in the screen check's result"})
        elif head == "mac" and r.get("graded_on") != "web" and not mac_opened(r, start):
            out.append({"screen": name, "check": "screen", "why": "not opened in the Mac app"})
        if head == "web" and s.get("mockup"):
            stem = os.path.splitext(os.path.basename(s["mockup"]))[0]
            p = next((x for x in par if x.get("screen") in (stem, name)), None)
            if not p or p.get("verdict") in ("NOT-MEASURED", "UNGRADEABLE", "NO-MOCKUP"):
                out.append({"screen": name, "check": "mockup", "why": (p or {}).get("verdict") or "no --screen line for its mockup"})
    return out


def held_by(x):
    return x.get("disputed") or ""


def says(x):
    return " ".join((x.get("remark") or "").split()[3:28]).replace("|", "/")


def sort_rows(old, new):
    """-> (stops, both, better, unsorted): rows only the new framework fails; rows that fail on both; rows only the
    new passes; rows the new one fails and the old run did not measure (no pass and no failed check to compare with)"""
    stops, both, better, unsorted, held = [], [], [], [], []
    for (rid, head), n in new.items():
        o = old.get((rid, head))
        if o is None:
            continue
        op, np_ = o.get("verdict") == "PASS" and not held_by(o), n.get("verdict") == "PASS" and not held_by(n)
        verified = (n.get("prior_verdict") or "").strip("`* ").lower().startswith("verified")
        row = {"id": rid, "head": head, "phase": n.get("phase"), "old": o.get("verdict") + (f" ({held_by(o)})" if held_by(o) else ""),
               "new": n.get("verdict") + (f" ({held_by(n)})" if held_by(n) else ""), "detail": says(n), "verified": verified}
        if held_by(n):
            held.append(row)
        if op and not np_:
            stops.append(row)
        elif held_by(n):
            pass
        elif not op and np_:
            better.append(row)
        elif not op and not np_ and n.get("gate") and not o.get("gate") and o.get("verdict") != n.get("verdict"):
            unsorted.append(row)
        elif not op and not np_ and (verified or n.get("gate") or o.get("gate")):
            both.append(dict(row, moved=o.get("verdict") != n.get("verdict")))
    return stops, both, better, unsorted, held


def read_stamp():
    try:
        s = json.load(open(STAMP, encoding="utf-8"))
        return s if isinstance(s.get("apps"), dict) else {}
    except (OSError, ValueError):
        return {}


def write_stamp(s):
    os.makedirs(os.path.dirname(os.path.abspath(STAMP)), exist_ok=True)
    tmp = f"{STAMP}.{os.getpid()}.tmp"
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(s, fh, indent=1)
        fh.write("\n")
    os.replace(tmp, STAMP)


def faults_result(args):
    """A zero exit is not proof: a skipped browser case does not fail the local suite."""
    def arg(name):
        return args[args.index(name) + 1] if name in args else ""
    try:
        with open(arg("--faults-log"), encoding="utf-8", errors="replace") as fh:
            lines = fh.read().splitlines()
        rc = int(arg("--faults-exit"))
    except (OSError, ValueError, IndexError):
        return {}
    return {"framework": arg("--faults-hash"), "date": datetime.datetime.now(datetime.timezone.utc).date().isoformat(),
            "passed": sum(x.startswith("ok   ") for x in lines), "failed": sum(x.startswith("FAIL ") for x in lines),
            "skipped": sum(x.startswith("skipped:") for x in lines), "exit": rc,
            "complete": lines[-2:] == ["# full faults suite finished", "# all fault cases hold"]}


def faults_ok(proof, framework):
    return (proof.get("framework") == framework and proof.get("date") and proof.get("complete") is True
            and proof.get("exit") == 0 and proof.get("passed", 0) > 0
            and proof.get("failed") == 0 and proof.get("skipped") == 0)


def faults_line(proof):
    if not proof:
        return "Faults: no execution counts recorded."
    return (f"Faults: {proof['passed']} passed, {proof['failed']} failed, {proof['skipped']} required cases skipped. "
            f"Suite date: {proof['date']}." + ("" if proof.get("complete") else f" Suite incomplete or failed (exit {proof['exit']})."))


def last_full_of(s):
    lf = s.get("last_full")
    if not lf:   # the stamps before 12 Dec were all full runs
        apps = [(a, r) for a, r in (s.get("apps") or {}).items() if not r.get("proof")]
        lf = {"date": apps[0][1].get("date"), "app": apps[0][0]} if apps else None
    return lf


def last_full_line(s):
    lf = last_full_of(s)
    if not lf or not lf.get("date"):
        return "Last full run (every phase, both heads): none on record. It is the weekly library run: --full."
    days = (datetime.date.today() - datetime.date.fromisoformat(lf["date"])).days
    return f"Last full run (every phase, both heads): {lf['date']} on {lf.get('app')}, {days} day(s) ago. It is the weekly library run: --full."


def named_rows(folder, app, phase, head, start, *ids):
    from pathlib import Path
    out = Path(folder).resolve()
    prefix = "new-" + ("mac-" if head == "mac" else "") + "p" + phase
    def read(name):
        try:
            return json.loads((out / (name+".json")).read_text())
        except (ValueError, OSError):
            return {}
    listing = read("selection")
    results = read(prefix+"-verdicts")
    screens = read(prefix+"-screens")
    rows = []
    for rid in ids:
        names = [s["name"] for s in listing.get("screens",[]) if rid in s.get("rows",[])]
        name = names[0] if len(names)==1 else None
        sc = next((s for s in screens.get("screens",[]) if name and s["name"]==name),{})
        verdict = next((v for v in results.get("rows",[]) if v["id"]==rid),{})
        if str(results.get("phase"))!=phase or results.get("app",app)!=app:
            verdict = {}
        measured = verdict.get("verdict","")
        row = dict(id=rid, app=app, phase=phase, head=head, run=out.parent.name, screen=name,
                   verdict=measured, screenshot=None, time=None, status="not measured", reason="never reached")
        rows.append(row)
        reached = sc and sc.get("render") not in (None,"UNREACHABLE","NOT-MEASURED")
        if reached:
            row["reason"]="no screenshot from this run"
            for w in sc.get("widths",[]):
                if not w.get("screenshot"):
                    continue
                shot = Path(w["screenshot"])
                if shot.is_symlink() or not shot.resolve().is_relative_to(out/head):
                    row["reason"]="screenshot from another run or head"
                    continue
                if shot.is_file() and shot.stat().st_size and shot.stat().st_mtime>=float(start):
                    row.update(screenshot=str(shot),time=shot.stat().st_mtime,reason="a screenshot alone is no pass")
                    break
        if measured=="FAIL" or measured.endswith("-FAIL"):
            row.update(status="failed",reason="measured failure")
        elif measured=="PASS" and row["screenshot"] and not held_by(verdict):
            row.update(status="passed",reason="measured pass")
        if rid=="REQ-FN-171" and app=="TrStudio" and row["status"]!="failed":
            detail=sc.get("prompt",{}) if head=="mac" else {}
            row["typing"]=detail.get("why","not measured")
            if row["typing"]=="the box holds different text":
                row.update(status="failed",reason="measured failure: different text")
            elif not (detail.get("ok") and row["typing"]=="read back exact"):
                row.update(status="not measured",reason="no exact long-text record")
    rc=1 if any(r["status"]=="failed" for r in rows) else 4 if not rows or any(r["status"]!="passed" for r in rows) else 0
    for r in rows:
        print(r["id"],r["status"],r["reason"])
    (out/"rows.json").write_text(json.dumps(rows,indent=2))
    (out/"result.json").write_text(json.dumps(dict(exit=rc,release=False,rows=len(rows))))
    return rc


def main(argv):
    if argv and argv[0]=="rows":
        return named_rows(*argv[1:])
    if argv and argv[0]=="select":
        d=json.load(open(argv[1]))
        want=set(argv[2:])
        missing=want-{r["id"] for r in d["rows"]}
        if missing:
            print("not in this phase:",*sorted(missing))
            return 2
        d["rows"]=[r for r in d["rows"] if r["id"] in want]
        d["screens"]=[s for s in d["screens"] if want.intersection(s.get("rows",[]))]
        json.dump(d,open(argv[1],"w"))
        return 0
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if argv[0] == "hash":
        print(fingerprint())
        return 0
    if argv[0] in ("stamp-ok", "supplement"):
        s, now = read_stamp(), fingerprint()
        if not s or not s["apps"]:
            print("no real-app check is on record (scripts/real-app/last-check.json is missing)")
            return 1
        if s.get("framework") != now:
            print(f"the last real-app check ({s.get('date')}) was of another framework version ({s.get('framework')}); this one is {now}")
            return 1
        named = [(a, r) for a, r in s["apps"].items() if r.get("proof") == "named"]
        if named:
            print(f"the real-app check of {named[0][1].get('date')} on {named[0][0]} ran a part named by hand; a stamp comes from "
                  "--affected (the faults suite and the part the changed files touch) or --full")
            return 1
        gaps = [(a, r) for a, r in s["apps"].items() if r.get("ungraded")]
        if gaps:
            a, r = gaps[0]
            print(f"the real-app check of {r.get('date')} on {a} left {r['ungraded']} screen check(s) ungraded; a version is not put "
                  "into projects with a screen or a head its check did not grade")
            return 1
        bad = [(a, r) for a, r in s["apps"].items() if r.get("stops")]
        if bad:
            a, r = bad[0]
            print(f"the real-app check of {r.get('date')} on {a} found {len(r['stops'])} row(s) that pass on the framework the app has "
                  "and fail on this one: " + ", ".join(r["stops"][:8]) + (" …" if len(r["stops"]) > 8 else ""))
            return 1
        if argv[0] == "supplement":
            record = s["apps"].get(argv[1], {})
            proof = faults_result(argv)
            if (not record.get("rows") or record.get("proof") not in ("affected", "full")
                    or proof.get("framework") != now):
                print("Release approval: REFUSED. No matching comparison and faults run for this app and framework.")
                return 1
            record["faults_proof"] = proof
            write_stamp(s)
        for app, record in s["apps"].items():
            proof = record.get("faults_proof") or {}
            if not faults_ok(proof, now):
                print(f"{app}: {faults_line(proof)} Release approval: REFUSED. The comparison has no passing faults suite beside it.")
                return 1
        # a Mac app behind its own sign-in page must have been graded (owner, 10 Dec 2026, Chatur TF-063)
        mac_owed = any("mac" in ((r.get("set") or {}).get("heads") or {"mac": 1}) for r in s["apps"].values())   # a proof that ran no Mac head owes none
        if mac_owed and not any(r.get("mac_signed_in") and not r.get("ungraded") for r in s["apps"].values()):
            print("the real-app check of this framework graded no Mac app behind its sign-in page; run it on a Mac app that opens on "
                  "Sign in (bash scripts/tf-real-app-check.sh Chatur) and grade every screen there")
            return 1
        print("real-app check clean: " + "; ".join(f"{a}, comparison {r.get('date')}, {r.get('rows')} row(s), "
              f"{r.get('proof') or 'full'}. {faults_line(r['faults_proof'])}" for a, r in s["apps"].items()) + f" framework {now}")
        return 0
    if argv[0] == "last-full":
        print(last_full_line(read_stamp()))
        return 0
    if argv[0] == "fresh-list" and len(argv) == 3:   # the screen sign-in leads to and the home screen: the web head fresh, for the Mac start check
        d = json.load(open(argv[1], encoding="utf-8")); name = start_screen(d)
        d["screens"] = [x for x in d.get("screens", []) if x.get("name") == name or (x.get("route") or "") == "/"]
        json.dump(d, open(argv[2], "w", encoding="utf-8"), indent=1)
        return 0
    if argv[0] == "start-list" and len(argv) == 3:   # the list of the start screen alone (the web head's list for the Mac start check)
        d = json.load(open(argv[1], encoding="utf-8")); name = start_screen(d)
        d["screens"] = [x for x in d.get("screens", []) if x.get("name") == name]
        json.dump(d, open(argv[2], "w", encoding="utf-8"), indent=1)
        return 0
    if argv[0] == "affected" and len(argv) >= 2 and "--out" in argv:
        cfg = json.load(open(argv[1], encoding="utf-8"))
        named = argv[argv.index("--changed") + 1:] if "--changed" in argv else []
        named = [x for x in named[:next((i for i, x in enumerate(named) if x.startswith("--")), len(named))]]
        st = read_stamp()
        if named:
            paths, base_said = [x if x.startswith(".tfcore/") else ".tfcore/utils/" + os.path.basename(x) for x in named], "the files named"
        elif "--base" in argv:   # a folder holding the framework to compare with (.tfcore), e.g. a copy kept before a change
            bdir = argv[argv.index("--base") + 1]
            paths, base_said = proof_set.changed(ROOT, proof_set.files(bdir)), f"the framework in {bdir}"
        elif st.get("base_files"):
            paths, base_said = proof_set.changed(ROOT, st["base_files"]), f"the framework the check of {st.get('base_date')} proved"
        else:
            frm = argv[argv.index("--from") + 1] if "--from" in argv else ""
            paths = proof_set.changed(ROOT, proof_set.files(frm)) if frm else []
            base_said = f"the framework the app has (no proved framework on record)"
        phases = [str(p) for p in cfg.get("phases") or ["1"]]
        start = str(cfg.get("mac_start_phase") or phases[0])
        a = proof_set.affected(paths, phases, start, "@start")
        a.update(mode="affected", changed=paths, base=base_said)
        json.dump(a, open(argv[argv.index("--out") + 1], "w", encoding="utf-8"), indent=1)
        print(f"Changed since {base_said}: {len(paths)} file(s).")
        for w in a["why"][:40]:
            print("  " + w)
        heads = a["heads"]
        print("The set this proof covers: " + ("; ".join(f"{'web head' if h == 'web' else 'Mac head'} phase(s) {', '.join(v)}"
              + (" (its start check: the screen the app opens on)" if h == "mac" and a["screens"].get("mac") else "") for h, v in heads.items())
              or "no head (no verify reads these files)") + ", and the faults suite.")
        return 0
    if argv[0] == "coverage" and len(argv) >= 3 and "--out" in argv:
        files = [a for a in argv[1:argv.index("--head") if "--head" in argv else argv.index("--out")]]
        head = argv[argv.index("--head") + 1] if "--head" in argv else "web"
        only = argv[argv.index("--screens") + 1].split("|") if "--screens" in argv else None
        files = [x for x in files if x != "--screens" and (not only or x != "|".join(only))]
        gaps = coverage(files[0], files[1], files[2] if len(files) > 2 else "", head, only)
        json.dump({"head": head, "ungraded": gaps}, open(argv[argv.index("--out") + 1], "w", encoding="utf-8"), indent=1)
        for g in gaps:
            print(f"UNGRADED {head} {g['check']}: {g['screen']} ({g['why']})")
        return 0
    if argv[0] == "compare" and "--old" in argv and "--new" in argv:
        app, rest = argv[1], argv[2:]
        take = lambda flag: [a for a in rest[rest.index(flag) + 1:][:next((i for i, a in enumerate(rest[rest.index(flag) + 1:]) if a.startswith("--")), None)]]
        secs = int(rest[rest.index("--secs") + 1]) if "--secs" in rest else None
        old, new = rows_of(take("--old")), rows_of(take("--new"))
        pset = json.load(open(rest[rest.index("--set") + 1], encoding="utf-8")) if "--set" in rest and os.path.isfile(rest[rest.index("--set") + 1]) else {}
        proof = faults_result(rest)
        # a head whose set names screens: only the rows of those screens are compared (the rest are not in this proof)
        keep = {}
        for lf in (take("--lists") if "--lists" in rest else []):
            lst = json.load(open(lf, encoding="utf-8"))
            head = "mac" if "-mac-" in os.path.basename(lf) else "web"
            names = resolve((pset.get("screens") or {}).get(head), lst)
            if names:
                keep.setdefault(head, set()).update(r for x in lst.get("screens", []) if x.get("name") in names for r in x.get("rows", []))
        if keep:
            old = {k: v for k, v in old.items() if k[1] not in keep or k[0] in keep[k[1]]}
            new = {k: v for k, v in new.items() if k[1] not in keep or k[0] in keep[k[1]]}
        stops, both, better, unsorted, held = sort_rows(old, new)
        acc = json.load(open(rest[rest.index("--accept") + 1], encoding="utf-8")) if "--accept" in rest else {}
        accepted = [dict(f, why=acc[f["id"]]) for f in stops if f["id"] in acc]
        stops = [f for f in stops if f["id"] not in acc]
        stale = sorted(set(acc) - {f["id"] for f in accepted})
        gaps = []
        expected = {str(p) for p in (pset.get("heads") or {}).get("mac", [])}
        expected.update(str(row["phase"]) for row in new.values() if row["head"] == "mac" and row["phase"] is not None)
        for f in (take("--coverage") if "--coverage" in rest else []):
            c = json.load(open(f, encoding="utf-8"))
            ph = os.path.basename(f).split("-p")[-1].split("-")[0]
            if not os.path.basename(f).startswith("new-"):
                continue
            if c.get("head") == "mac":
                expected.add(ph)
            gaps += [dict(g, head=c.get("head"), phase=ph) for g in c.get("ungraded", [])]
        # Each requested Mac phase needs its own sign-in and screen evidence. The
        # release stamp still requires at least one sign-in through the form.
        unchecked, aside, webgraded = {}, [], []
        mac_in = False
        mac_files = take("--mac-login") if "--mac-login" in rest else []
        if not mac_files and not expected and any("-mac-" in os.path.basename(f) for f in take("--new")):
            expected.add("unknown")
        for f in mac_files:
            result = json.load(open(f, encoding="utf-8")) if os.path.isfile(f) else {}
            name = os.path.basename(f)
            ph = name.split("-p")[-1].split("-")[0]
            if "-p" not in name and len(mac_files) == len(expected) == 1:
                ph = next(iter(expected))  # single-phase callers may supply screens.json
            expected.discard(ph)
            why = mac_unchecked(result)
            if why:
                unchecked[ph] = why
                continue
            mac_in = mac_in or not result["login"].get("already")
            sc = result.get("start_check") or {}
            aside += [(ph, sc.get("screen", ""), d) for d in ((sc.get("controls") or {}).get("data") or [])]
            if sc.get("open_screen") is False and sc.get("info"):   # an app without Verify:OpenScreen: information, stops nothing
                webgraded.append((ph, sc["info"]))
        for ph in sorted(expected):
            unchecked[ph] = "no Mac screen result"
        for ph, why in unchecked.items():
            if not any(g["head"] == "mac" and g["phase"] == ph for g in gaps):
                gaps.append(dict(screen="every screen", head="mac", phase=ph, check="screen", why=why))
        mac_in = mac_in and not unchecked
        count = lambda rows: "; ".join(f"{h}: " + ", ".join(f"{v} {k}" for k, v in sorted(
            {x['verdict']: sum(1 for y in rows.values() if y['verdict'] == x['verdict'] and y['head'] == h) for x in rows.values() if x['head'] == h}.items()))
            for h in sorted({x['head'] for x in rows.values()}))
        mode = pset.get("mode") or "full"
        now = fingerprint()
        faults = "pass" if faults_ok(proof, now) else "fail" if proof else "not run"
        refused = mode != "named" and "--write" in rest and faults != "pass"
        print(f"# real-app check — {app} — framework {now} — {mode}")
        if pset:
            print("The set this proof covers: " + ("; ".join(f"{h} head phase(s) {', '.join(v)}" + (f", screens {', '.join(x.replace('@start', 'the one it opens on') for x in pset['screens'][h])}" if (pset.get('screens') or {}).get(h) else "")
                  for h, v in (pset.get("heads") or {}).items()) or "no head") + f". Faults suite: {faults}." + (f" Changed: {', '.join(pset.get('changed', [])[:12])}." if pset.get("changed") else ""))
        print(f"Rows graded: {len(new)}. With the framework the app has: {count(old)}. With this framework: {count(new)}."
              + (f" Time, both runs: {secs // 60} min {secs % 60} s." if secs is not None else ""))
        print(f"Only this framework fails (stops the release): {len(stops)}. Fails on both (the app's or the copy's, stops nothing): {len(both)}. "
              f"Only this framework passes: {len(better)}." + (f" Not sorted (the old run did not measure the row, this one fails it): {len(unsorted)}." if unsorted else "")
              + f" Held by a framework check with an open entry (counted done, re-graded when it closes): {len(held)}."
              + f" Screen checks left ungraded (stop the release): {len(gaps)}."
              + (f" Accepted (only this framework fails, the finding measured and the app's): {len(accepted)}." if acc else ""))
        table = lambda rows: "\n".join(f"| {f['id']} | {f['head']} | {f['phase']} | {f['old']} | {f['new']} | {f['detail']} |" for f in rows)
        th = "| Row | Head | Phase | Old | New | What the new run said |\n|---|---|---|---|---|---|" 
        if stops:
            print("\n## Stops the release: passes on the framework the app has, fails on this one\n\n" + th)
            print(table(stops))
        if both:
            print("\n## For the app: fails on both, so it is the app's or the copy's\n\n" + th)
            print(table(both))
        if unsorted:
            print("\n## Not sorted: the old run did not measure the row and this one fails it; run again to sort\n\n" + th)
            print(table(unsorted))
        if accepted:
            print("\n## Accepted: only this framework fails them, and the finding was measured and is the app's\n\n| Row | Head | Phase | Old | New | Measured |\n|---|---|---|---|---|---|")
            print("\n".join(f"| {f['id']} | {f['head']} | {f['phase']} | {f['old']} | {f['new']} | {f['why'][:200]} |" for f in accepted))
        if stale:
            print("\nAccepted rows this run did not stop (take them out of the list): " + ", ".join(stale))
        if held:
            print("\n## Held by a framework check with an open entry: graded Verified, disputed; re-grade when the entry closes\n\n" + th)
            print(table(held))
        if webgraded:
            print("\n## Mac head: information, stops nothing\n")
            print("\n".join(f"- Phase {p}: {line}." for p, line in sorted(webgraded)))
        if aside:
            print("\n## Set aside by the Mac start check: the same control on both heads, showing each head's own data\n\n| Phase | Screen | Web head, Mac head |\n|---|---|---|")
            print("\n".join(f"| {p} | {sc} | {d} |" for p, sc, d in aside))
        if gaps:
            print("\n## Ungraded: a listed screen a check of this framework did not grade (stops the release)\n\n| Screen | Head | Phase | Check | Why |\n|---|---|---|---|---|")
            print("\n".join(f"| {g['screen']} | {g['head']} | {g['phase']} | {g['check']} | {g['why']} |" for g in gaps))
        if better:
            print("\nOnly this framework passes: " + ", ".join(f"{f['id']} ({f['head']})" for f in better))
        if mode != "named" and "--write" in rest:
            print("\n" + faults_line(proof))
        if unchecked:
            for ph, why in unchecked.items():
                print(f"\nSTOP: the Mac side was not checked in phase {ph}: {why}.")
        else:
            print("\n" + ("STOP: fix the checker for each row of the first table, or show the run was not the same, and run this again."
                       if stops else "STOP: grade every screen the last table names on every head, and run this again." if gaps
                       else "STOP: the faults suite did not pass in full. Release approval: REFUSED." if refused
                       else "CLEAN: no row passes on the framework the app has and fails on this one, and every screen was graded."))
        if "--write" in rest:
            s = {} if mode == "named" else read_stamp()
            if s.get("framework") != now:   # the proved framework and the last full run outlive a new fingerprint
                lf = last_full_of(s)   # one found from older records only is kept too (it was dropped, 12 Dec 2026)
                s = {"framework": now, "apps": {}, **{k: s[k] for k in ("base_files", "base_date") if k in s}, **({"last_full": lf} if lf else {})}
            s["date"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
            s["apps"][app] = {"date": s["date"], "rows": len(new), "passed_old": sum(1 for x in old.values() if x["verdict"] == "PASS"),
                              "passed_new": sum(1 for x in new.values() if x["verdict"] == "PASS" and not held_by(x)), "stops": [f["id"] for f in stops],
                              "fails_on_both": len(both) if "--private" in rest else [f["id"] for f in both], "not_sorted": len(unsorted) if "--private" in rest else [f["id"] for f in unsorted],
                              "held": len(held), "ungraded": len(gaps), "mac_signed_in": mac_in, "accepted": len(accepted) if "--private" in rest else [f["id"] for f in accepted], "secs": secs,
                              "proof": mode, "set": {"heads": pset.get("heads"), "screens": pset.get("screens")}, "changed": pset.get("changed", []), "faults": faults}
            if mode == "named":
                result = os.path.join(os.path.dirname(rest[rest.index("--set") + 1]), "result.json")
                with open(result, "w", encoding="utf-8") as fh:
                    json.dump(dict(s["apps"][app], framework=now, app=app), fh, indent=1)
                    fh.write("\n")
                return 1 if stops or gaps else 0
            s["apps"][app]["faults_proof"] = proof
            clean = not stops and not gaps and not refused
            if clean:   # the next --affected compares with this framework
                s["base_files"], s["base_date"] = proof_set.files(ROOT), s["date"]
            if clean and mode == "full" and len(pset.get("heads") or {}) == 2:
                s["last_full"] = {"date": s["date"], "app": app, "framework": now}
            write_stamp(s)
        return 1 if stops or gaps or refused else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
