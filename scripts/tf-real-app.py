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
    tf-real-app.py stamp-ok                   exit 0 when last-check.json holds a result with no stop, for the
                                              framework as it is now; else says why and exits 1 (update-framework.sh asks)

  * passes on the old, fails on the new (any verdict but PASS): the checker's, and it STOPS the release;
  * fails on both: the app's or the copy's; listed for the app, stops nothing;
  * fails on the old, passes on the new: counted.
  * held: the new run graded it "Verified, framework check disputed (TF-n)": listed apart and never counted as a pass;
    one the old run passed outright stops the release (the new checker fails it);
  * ungraded: a listed screen the screen check, or (web) the mockup check, did not grade on a head (on the Mac, one it
    never reached too): stops the release; and stamp-ok refuses a framework whose check graded no Mac app behind its own
    sign-in page (--mac-login, the new run's Mac screens.json files; owner, 10 Dec 2026);
  * accepted: a row only the new framework fails whose finding was measured and is the app's (--accept <json>,
    {"<row>": "<what was measured>"}, kept beside the app's settings): listed with the measurement, recorded in the
    stamp, and does not stop the release. A row named there that the new framework passes is said to be stale.
A row not measured on both and never failing a check is left out unless it was Verified. Python 3 standard library only.
"""
import datetime
import hashlib
import json
import os
import sys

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


def coverage(list_file, screens_file, parity_file, head):
    """-> [{screen, check, why}] the listed screens a check of this head did not grade"""
    load = lambda f: json.load(open(f, encoding="utf-8")) if f and os.path.isfile(f) else {}
    listed, scr, par = load(list_file).get("screens", []), load(screens_file).get("screens", []), load(parity_file).get("screens", [])
    out = []
    for s in listed:
        if s.get("variant_of") and s.get("role"):
            continue                        # a role's variant is graded with its screen
        name = s.get("name", "")
        r = next((x for x in scr if x.get("name") == name), None)
        # on the Mac a screen the check never reached was not graded either (Chatur TF-063: 10 of 12 "unreachable")
        if not r or r.get("render") in (None, "", "NOT-MEASURED", "SKIPPED") or (head == "mac" and r.get("render") == "UNREACHABLE"):
            out.append({"screen": name, "check": "screen", "why": (r or {}).get("render") or "not in the screen check's result"})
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


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0
    if argv[0] == "hash":
        print(fingerprint())
        return 0
    if argv[0] == "stamp-ok":
        s, now = read_stamp(), fingerprint()
        if not s:
            print("no real-app check is on record (scripts/real-app/last-check.json is missing)")
            return 1
        if s.get("framework") != now:
            print(f"the last real-app check ({s.get('date')}) was of another framework version ({s.get('framework')}); this one is {now}")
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
        # a Mac app behind its own sign-in page must have been graded (owner, 10 Dec 2026, Chatur TF-063)
        if not any(r.get("mac_signed_in") and not r.get("ungraded") for r in s["apps"].values()):
            print("the real-app check of this framework graded no Mac app behind its sign-in page; run it on a Mac app that opens on "
                  "Sign in (bash scripts/tf-real-app-check.sh Chatur) and grade every screen there")
            return 1
        print("real-app check clean: " + "; ".join(f"{a}, {r.get('date')}, {r.get('rows')} row(s)" for a, r in s["apps"].items()) + f"; framework {now}")
        return 0
    if argv[0] == "coverage" and len(argv) >= 3 and "--out" in argv:
        files = [a for a in argv[1:argv.index("--head") if "--head" in argv else argv.index("--out")]]
        head = argv[argv.index("--head") + 1] if "--head" in argv else "web"
        gaps = coverage(files[0], files[1], files[2] if len(files) > 2 else "", head)
        json.dump({"head": head, "ungraded": gaps}, open(argv[argv.index("--out") + 1], "w", encoding="utf-8"), indent=1)
        for g in gaps:
            print(f"UNGRADED {head} {g['check']}: {g['screen']} ({g['why']})")
        return 0
    if argv[0] == "compare" and "--old" in argv and "--new" in argv:
        app, rest = argv[1], argv[2:]
        take = lambda flag: [a for a in rest[rest.index(flag) + 1:][:next((i for i, a in enumerate(rest[rest.index(flag) + 1:]) if a.startswith("--")), None)]]
        secs = int(rest[rest.index("--secs") + 1]) if "--secs" in rest else None
        old, new = rows_of(take("--old")), rows_of(take("--new"))
        stops, both, better, unsorted, held = sort_rows(old, new)
        acc = json.load(open(rest[rest.index("--accept") + 1], encoding="utf-8")) if "--accept" in rest else {}
        accepted = [dict(f, why=acc[f["id"]]) for f in stops if f["id"] in acc]
        stops = [f for f in stops if f["id"] not in acc]
        stale = sorted(set(acc) - {f["id"] for f in accepted})
        gaps = []
        for f in (take("--coverage") if "--coverage" in rest else []):
            c = json.load(open(f, encoding="utf-8"))
            ph = os.path.basename(f).split("-p")[-1].split("-")[0]
            gaps += [dict(g, head=c.get("head"), phase=ph, side=os.path.basename(f).split("-")[0]) for g in c.get("ungraded", [])]
        gaps = [g for g in gaps if g["side"] == "new"]
        # --mac-login <new-mac screens.json…>: the Mac window was signed in through its own form in every phase
        logs = [json.load(open(f, encoding="utf-8")).get("login") or {} for f in (take("--mac-login") if "--mac-login" in rest else []) if os.path.isfile(f)]
        # every phase signed in, and at least one through the form (the app keeps its session for the next phase)
        mac_in = bool(logs) and all(l.get("driven") for l in logs) and any(not l.get("already") for l in logs)
        count = lambda rows: "; ".join(f"{h}: " + ", ".join(f"{v} {k}" for k, v in sorted(
            {x['verdict']: sum(1 for y in rows.values() if y['verdict'] == x['verdict'] and y['head'] == h) for x in rows.values() if x['head'] == h}.items()))
            for h in sorted({x['head'] for x in rows.values()}))
        print(f"# real-app check — {app} — framework {fingerprint()}")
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
        if gaps:
            print("\n## Ungraded: a listed screen a check of this framework did not grade (stops the release)\n\n| Screen | Head | Phase | Check | Why |\n|---|---|---|---|---|")
            print("\n".join(f"| {g['screen']} | {g['head']} | {g['phase']} | {g['check']} | {g['why']} |" for g in gaps))
        if better:
            print("\nOnly this framework passes: " + ", ".join(f"{f['id']} ({f['head']})" for f in better))
        print("\n" + ("STOP: fix the checker for each row of the first table, or show the run was not the same, and run this again."
                      if stops else "STOP: grade every screen the last table names on every head, and run this again." if gaps
                      else "CLEAN: no row passes on the framework the app has and fails on this one, and every screen was graded."))
        if "--write" in rest:
            s, now = read_stamp(), fingerprint()
            if s.get("framework") != now:
                s = {"framework": now, "apps": {}}
            s["date"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
            s["apps"][app] = {"date": s["date"], "rows": len(new), "passed_old": sum(1 for x in old.values() if x["verdict"] == "PASS"),
                              "passed_new": sum(1 for x in new.values() if x["verdict"] == "PASS" and not held_by(x)), "stops": [f["id"] for f in stops],
                              "fails_on_both": len(both) if "--private" in rest else [f["id"] for f in both], "not_sorted": len(unsorted) if "--private" in rest else [f["id"] for f in unsorted],
                              "held": len(held), "ungraded": len(gaps), "mac_signed_in": mac_in, "accepted": len(accepted) if "--private" in rest else [f["id"] for f in accepted], "secs": secs}
            os.makedirs(os.path.dirname(STAMP), exist_ok=True)
            with open(STAMP, "w", encoding="utf-8") as fh:
                json.dump(s, fh, indent=1)
                fh.write("\n")
        return 1 if stops or gaps else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
