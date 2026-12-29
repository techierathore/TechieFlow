#!/usr/bin/env python3
"""tf-real-app.py — the reading half of the real-app check (scripts/tf-real-app-check.sh; owner, 7 Dec 2026).

A real app is the checker's test: before a framework version goes into any app, the whole verify is run twice on
one copy of an app, first with the framework the app has today (old), then with the new one.

    tf-real-app.py installed <copy>           the fingerprint, when the copy holds exactly this framework; else the files that differ, exit 1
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
    tf-real-app.py old-half start|end|check <proof.json> <copy> <from> <settings.json> <set.json>
                                              what the old half was run on, kept beside it; check: exit 0 when nothing of it changed
    tf-real-app.py old-passes <verdicts.json> exit 0 when some row passes in it; else says why none could and exits 1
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
  * passes on fewer checks: the old run made a check on the row (gates_run) that this one did not. It stops the release;
  * not measured before (29 Dec 2026, was "not sorted", which stopped nothing): the new run fails a row the old one never measured.
    It stops the release until somebody measures whether the app or the checker is wrong (--accept);
  * one side only (29 Dec 2026): a row is compared with the same row of the same head AND phase; phase 1 of the old run was
    once compared with phase 2 of the new one. Every row either run's own list names (--lists, --old-lists) must have exactly
    one result on each side; a missing one or a second one stops the release and cannot be accepted. A row only this
    framework lists is new: it stops the release unless it passes;
  * nothing to compare (29 Dec 2026): a head in a phase of the set where the framework the app has passes no row, or where one
    of the two runs left no verdict, stops the release. On 25 Dec one missing package turned all 186 rows of an app
    into BUILD-FAIL on both sides, so no row could differ and none was reported worse. The old half stops at such a phase
    (old-passes), before the hours after it are spent;
  * accepted: a row only the new framework fails whose finding was measured and is the app's (--accept <json>,
    {"<row> <head> <phase> <verdict>": "<what was measured>"}, kept beside the app's settings): listed with the
    measurement, recorded in the stamp, and does not stop the release. A row named there that the new framework passes is said to be stale.
A row not measured on both and never failing a check is left out unless it was Verified. A head whose set names screens
(--set; --lists maps rows to screens) is compared on those screens' rows only. A kept old half (--only-new) counts for a
stamp only while `old-half check` finds the app's files, its framework, the settings and the old verdicts as they were when
it ran, on this machine, within a day; otherwise the old half is run again. An approval also needs the set (--set), both
runs' lists and coverage reports for every part of it, and one framework from start to end (--framework: the fingerprint at
the start, and when it was put into the copy). It requires --affected or --full
and the complete faults suite; never a part named by hand (--head, --screen, --phase). Python 3 standard library only.
"""
import datetime
import hashlib
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_real_app_set as proof_set  # noqa: E402  which part of an app a change can touch (12 Dec 2026)
import tf_real_app_reads as reads  # noqa: E402  whether a file only the grading reads tells it anything new (29 Dec 2026)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
STAMP = os.environ.get("TF_REAL_APP_STAMP") or os.path.join(ROOT, "scripts", "real-app", "last-check.json")
PARTS = ("agents", "tasks", "templates", "checklists", "data", "utils", "hooks", "standards", "telemetry")


RULES = 2   # what an approval had to show; a record made under older rules is no approval (29 Dec 2026)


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
    """-> ({(row, head, phase): row}, {(head, phase)} the runs that left a verdict, [(row, head, phase)] graded twice)"""
    out, ran, twice = {}, set(), []
    for path in files:
        d = json.load(open(path, encoding="utf-8"))
        head, phase = "mac" if "-mac-" in os.path.basename(path) else "web", str(d.get("phase"))
        ran.add((head, phase))
        for x in d.get("rows", []):
            k = (x["id"], head, phase)
            if k in out:
                twice.append(k)
            out[k] = dict(x, phase=phase, head=head)
    return out, ran, twice


def passed(x):
    return x.get("verdict") == "PASS" and not held_by(x)


def lists_of(files):
    """-> {(head, phase): {row ids}} what each run's own list named"""
    out = {}
    for path in files:
        d = json.load(open(path, encoding="utf-8"))
        ph = d.get("phase")
        ph = str(ph) if ph is not None else os.path.basename(path).split("-p")[-1].split("-")[0]
        out.setdefault(("mac" if "-mac-" in os.path.basename(path) else "web", ph), set()).update(r["id"] for r in d.get("rows", []))
    return out


def one_side(old, new, twice, listed_old, listed_new, wanted):
    """-> rows without exactly one result on each side (they stop the release), and how many new ones pass.
    `may`: a person may accept it with a measurement; a result that is missing or double can only be made again."""
    out, fresh = [], 0
    named = {(r, h, p) for l in (listed_old, listed_new) for (h, p), ids in l.items() for r in ids if wanted((r, h, p))}
    for k in sorted(set(old) | set(new) | named, key=str):
        o, n, part = old.get(k), new.get(k), (k[1], k[2])
        if o and n and k not in twice:
            continue
        may = False
        if k in twice:
            said = "graded twice in one phase"
        elif not o and not n:
            said = "listed, and neither run graded it"
        elif not o:
            if part in listed_old and k[0] not in listed_old[part]:   # the app's framework does not know the row
                if passed(n):
                    fresh += 1
                    continue
                said, may = "a row only this framework lists", True
            else:
                said = "the old run gave no result for it"
        else:
            may = part in listed_new and k[0] not in listed_new[part]
            said = "this framework no longer lists it" if may else "the new run gave no result for it"
        out.append({"id": k[0], "head": k[1], "phase": k[2], "old": o.get("verdict") if o else "no result",
                    "new": n.get("verdict") if n else "no result", "may": may, "detail": said + (": " + says(n) if n and says(n) else "")})
    return out, fresh


def accept_key(f):
    """how the accepted list names what was measured: the row, its head, its phase and the verdict it got; another verdict is another finding"""
    return f"{f['id']} {f['head']} {f['phase']} {f['new']}"


def nothing_to_compare(old, old_ran, new_ran, heads):
    """-> [(head, phase, why)] the parts of the set in which no row could have shown a difference"""
    want = {(h, str(p)) for h, ps in (heads or {}).items() for p in ps} or old_ran | new_ran
    out = []
    for h, p in sorted(want):
        if (h, p) not in new_ran:
            out.append((h, p, "the run of this framework left no verdict"))
        elif (h, p) not in old_ran:
            out.append((h, p, "the run of the framework the app has left no verdict"))
        elif not any(passed(x) for k, x in old.items() if k[1:] == (h, p)):
            c = {}
            for k, x in old.items():
                if k[1:] == (h, p):
                    c[x.get("verdict")] = c.get(x.get("verdict"), 0) + 1
            first = next((x for k, x in old.items() if k[1:] == (h, p)), {})
            out.append((h, p, "with the framework the app has no row passes (" + (", ".join(f"{v} {k}" for k, v in sorted(c.items(), key=str)) or "no row")
                        + ")" + (": " + says(first) if first else "")))
    return out


def app_files(copy):
    """{path: hash} of the copy as rsync left it: the app's own files, its framework and settings; never build output or run material"""
    out, skip = {}, {"bin", "obj", "node_modules", ".git", ".artifacts", "__pycache__", ".session"}
    for d, dirs, fs in os.walk(copy):
        dirs[:] = sorted(x for x in dirs if x not in skip and not os.path.islink(os.path.join(d, x)))
        for f in sorted(fs):
            p = os.path.join(d, f)
            if not os.path.isfile(p):
                continue
            with open(p, "rb") as fh:
                out[os.path.relpath(p, copy).replace(os.sep, "/")] = hashlib.sha256(fh.read()).hexdigest()[:16]
    return out


def old_half(step, proof, copy, src, cfg, pset):
    """The old half may be used again only when nothing it was run on has changed (owner's plan, 28 Dec 2026)."""
    import glob
    import platform
    import time
    import subprocess
    digest = lambda p: hashlib.sha256(open(p, "rb").read()).hexdigest()[:16] if os.path.isfile(p) else ""

    def said(*cmd):
        try:
            return subprocess.run(cmd, capture_output=True, text=True, timeout=60).stdout.strip()
        except (OSError, subprocess.SubprocessError):
            return ""

    def packages():
        """the installed packages as they are on disk, not as a lock file says: every file's name and size"""
        h, top = hashlib.sha256(), os.path.join(src, "node_modules")
        for d, dirs, fs in os.walk(top):
            dirs.sort()
            for f in sorted(fs):
                p = os.path.join(d, f)
                h.update(f"{os.path.relpath(p, top)} {os.lstat(p).st_size}\n".encode())
        return h.hexdigest()[:16]

    def inputs():
        """what the old half reads besides the app's own files: the runner, the tools, the packages, the libraries its tests use"""
        c, runner = json.load(open(cfg, encoding="utf-8")), {}
        for f in ("scripts/tf-real-app-check.sh", "scripts/tf-real-app.py", "scripts/tf_real_app_set.py", ".tfcore/utils/tf-clean.sh", ".tfcore/utils/tf-limit.sh", ".tfcore/utils/tf-portable.sh"):
            runner[f] = digest(os.path.join(ROOT, f))
        material = {}
        for m in list(c.get("run_material") or []) + list(c.get("copy_files") or []):
            top = os.path.join(src, m)
            for d, _, fs in os.walk(top):
                for f in fs:
                    material[os.path.relpath(os.path.join(d, f), src)] = digest(os.path.join(d, f))
            if os.path.isfile(top):
                material[m] = digest(top)
        return {"the check's own scripts": runner, "the test libraries": material,
                "the packages": packages(),
                "the settings of this session": hashlib.sha256(json.dumps(sorted((k, v) for k, v in os.environ.items() if re.match(r"(?i)(ASPNETCORE|DOTNET|NUGET|NODE|PLAYWRIGHT|APPIUM)_|(ConnectionStrings|Verify|AppManager)|(TZ|LANG|LC_ALL)$", k))).encode()).hexdigest()[:16],
                "the tools of this machine": [platform.platform(), said("dotnet", "--version"), said("node", "--version")]}
    heads = lambda: {h: sorted(map(str, v)) for h, v in (json.load(open(pset, encoding="utf-8")).get("heads") or {}).items()}
    kept = lambda: {os.path.basename(p): digest(p) for p in sorted(glob.glob(os.path.join(os.path.dirname(proof), "old-*")) + [os.path.join(os.path.dirname(proof), "ledger-before.json")]) if os.path.isfile(p) and p != proof}
    if step == "start":
        json.dump({"machine": platform.node(), "began": time.time(), "settings": digest(cfg), "heads": heads(), "files": app_files(copy), "inputs": inputs()}, open(proof, "w", encoding="utf-8"))
        return 0
    try:
        was = json.load(open(proof, encoding="utf-8"))
    except (OSError, ValueError):
        print("the old half has no record of what it was run on")
        return 1
    if step == "end":
        was.update(ended=time.time(), results=kept())
        json.dump(was, open(proof, "w", encoding="utf-8"))
        return 0
    now, why = app_files(copy), []
    # a file the old run itself wrote is in the copy and not in the app: that is no change of the app
    moved = [p for p in sorted(set(was["files"]) | set(now)) if was["files"].get(p) != now.get(p) and (p in was["files"] or os.path.exists(os.path.join(src, p)))]
    if moved:
        why.append(f"{len(moved)} file(s) of the app changed: {', '.join(moved[:4])}")
    if was.get("settings") != digest(cfg):
        why.append("the app's settings for this check changed")
    now_in = inputs()
    why += [f"{k} changed" for k in now_in if (was.get("inputs") or {}).get(k) != json.loads(json.dumps(now_in[k]))]
    if was.get("machine") != platform.node():
        why.append("it was run on another machine")
    if not was.get("ended"):
        why.append("it never finished")
    elif time.time() - was["ended"] > 24 * 3600:
        why.append("it is more than a day old")
    if not any(k.endswith("-verdicts.json") for k in was.get("results") or {}) or was["results"] != kept():
        why.append("its result files are not the ones it wrote")
    if heads() != was.get("heads"):   # a wider one leaves rows the new half never graded, a narrower one rows it never had
        why.append("it covered other heads or phases")
    print("; ".join(why) or "the old half stands: the app, its framework, the settings, the tools and the results are as they were")
    return 1 if why else 0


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
    for (rid, head, phase), n in new.items():
        o = old.get((rid, head, phase))
        if o is None:
            continue   # one_side() sorts it
        op, np_ = o.get("verdict") == "PASS" and not held_by(o), n.get("verdict") == "PASS" and not held_by(n)
        verified = (n.get("prior_verdict") or "").strip("`* ").lower().startswith("verified")
        row = {"id": rid, "head": head, "phase": n.get("phase"), "old": o.get("verdict") + (f" ({held_by(o)})" if held_by(o) else ""),
               "new": n.get("verdict") + (f" ({held_by(n)})" if held_by(n) else ""), "detail": says(n), "verified": verified}
        if held_by(n):
            held.append(row)
        lost = [g for g in o.get("gates_run") or [] if n.get("gates_run") and g not in n["gates_run"]] if np_ else []
        if lost:   # a pass on fewer checks: a check that crashed or left no report is no pass (29 Dec 2026)
            stops.append(dict(row, new=row["new"] + " without " + ", ".join(lost), detail="the old run made this check and this one did not"))
        elif op and not np_:
            stops.append(row)
        elif held_by(n):
            pass
        elif not op and np_:
            better.append(row)
        elif not op and not np_ and n.get("gate") and o.get("verdict") != n.get("verdict") and (not o.get("gate") or o.get("gates_run") and n["gate"] not in o["gates_run"]):
            unsorted.append(row)   # the old run never made the check this one fails, whatever else it failed the row for
        elif not op and not np_ and (verified or n.get("gate") or o.get("gate")):
            both.append(dict(row, moved=o.get("verdict") != n.get("verdict")))
    return stops, both, better, unsorted, held


def grading_reads(st, paths, source=""):
    """what the grading is told by the approved tf_feedback.py and by this one, for every app here"""
    trusted = st.get("base_files") if st.get("base_rules") == RULES else None
    return reads.compare(ROOT, trusted, paths, os.environ.get("TF_PROJECTS_ROOT") or os.path.dirname(ROOT),
                         os.path.join(ROOT, "tests", ".artifacts", "real-app", "reads"), source)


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


def refusal(s, now, faults_later=False):
    """-> why the record of the last check approves nothing for this framework, or "". `faults_later`: a supplement is being
    made, so the faults suite and what is asked after it are left to the second look."""
    if not s or not s["apps"]:
        return ("no real-app check is on record (scripts/real-app/last-check.json is missing)")
    if s.get("framework") != now:
        return (f"the last real-app check ({s.get('date')}) was of another framework version ({s.get('framework')}); this one is {now}")
    named = [(a, r) for a, r in s["apps"].items() if r.get("proof") == "named"]
    if named:
        return (f"the real-app check of {named[0][1].get('date')} on {named[0][0]} ran a part named by hand; a stamp comes from "
              "--affected (the faults suite and the part the changed files touch) or --full")
    gaps = [(a, r) for a, r in s["apps"].items() if r.get("ungraded")]
    if gaps:
        a, r = gaps[0]
        return (f"the real-app check of {r.get('date')} on {a} left {r['ungraded']} screen check(s) ungraded; a version is not put "
              "into projects with a screen or a head its check did not grade")
    blind = [(a, r) for a, r in s["apps"].items() if r.get("nothing_to_compare") or r.get("one_side") or (r.get("rows") and not r.get("passed_old"))]
    if blind:
        a, r = blind[0]
        return (f"the real-app check of {r.get('date')} on {a} could not have shown a difference: "
              + ("; ".join(r.get("nothing_to_compare") or []) or (f"{len(r['one_side'])} row(s) have a result on one side only: " + ", ".join(r["one_side"][:8]) if r.get("one_side")
                 else f"none of its {r['rows']} rows passes with the framework the app has")))
    bad = [(a, r) for a, r in s["apps"].items() if r.get("stops")]
    if bad:
        a, r = bad[0]
        return (f"the real-app check of {r.get('date')} on {a} found {len(r['stops'])} row(s) that pass on the framework the app has "
              "and fail on this one: " + ", ".join(r["stops"][:8]) + (" …" if len(r["stops"]) > 8 else ""))
    loose = [(a, r) for a, r in s["apps"].items() if r.get("not_sorted")]
    if loose:
        return (f"the real-app check of {loose[0][1].get('date')} on {loose[0][0]} fails row(s) the old run never measured, and nobody has measured whose fault it is")
    old_rules = [(a, r) for a, r in s["apps"].items() if r.get("rules") != RULES or "blockers" not in r or r.get("framework") != [now, now]]
    if old_rules:
        a, r = old_rules[0]
        return (f"the real-app check of {r.get('date')} on {a} does not show which framework it ran from start to end, or was made before the "
              "rules of 29 Dec 2026; run it again")
    lack = [(a, r) for a, r in s["apps"].items() if r.get("blockers")]
    if lack:   # the comparison itself refused the approval: its reasons stay on the record (29 Dec 2026)
        return f"the real-app check of {lack[0][1].get('date')} on {lack[0][0]} gave no approval: " + "; ".join(lack[0][1]["blockers"][:4])
    for app, record in s["apps"].items():
        why = reads.lacking(record, reads.sha(os.path.join(ROOT, reads.COMPARED))) if os.path.isfile(os.path.join(ROOT, reads.COMPARED)) else ""
        if why:
            return f"the real-app check of {record.get('date')} on {app}: {why}; run it again"
    if faults_later:
        return ""
    for app, record in s["apps"].items():
        proof = record.get("faults_proof") or {}
        if not faults_ok(proof, now):
            return (f"{app}: {faults_line(proof)} Release approval: REFUSED. The comparison has no passing faults suite beside it.")
    # a Mac app behind its own sign-in page must have been graded (owner, 10 Dec 2026, Chatur TF-063)
    ran = [(r.get("set") or {}).get("heads") for r in s["apps"].values()]
    mac_owed = any(h is None or "mac" in h for h in ran)   # a proof that ran no Mac head owes none; an empty set is one
    if mac_owed and not any(r.get("mac_signed_in") and not r.get("ungraded") for r in s["apps"].values()):
        return ("the real-app check of this framework graded no Mac app behind its sign-in page; run it on a Mac app that opens on "
              "Sign in (bash scripts/tf-real-app-check.sh Chatur) and grade every screen there")
    return ""


def prove(s, now):
    """the next --affected compares with this framework, from the moment its record approves it and not before"""
    if not refusal(s, now) and all(r.get("proof") == "affected" or len((r.get("set") or {}).get("heads") or {}) == 2 for r in s["apps"].values()):
        s["base_files"], s["base_date"], s["base_rules"] = proof_set.files(ROOT), s["date"], RULES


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
    if argv[0] == "installed" and len(argv) == 2:
        mine, there = proof_set.files(ROOT), proof_set.files(argv[1])
        differ = sorted(p for p in mine if there.get(p) != mine[p])
        print(", ".join(differ[:6]) + f": {len(differ)} file(s) of the copy are not this framework's" if differ else fingerprint())
        return 1 if differ else 0
    if argv[0] == "hash":
        print(fingerprint())
        return 0
    if argv[0] in ("stamp-ok", "supplement"):
        s, now = read_stamp(), fingerprint()
        why = refusal(s, now, argv[0] == "supplement")
        if why:
            print(why)
            return 1
        if argv[0] == "supplement":
            record = s["apps"].get(argv[1], {})
            proof = faults_result(argv)
            if (not record.get("rows") or record.get("proof") not in ("affected", "full")
                    or proof.get("framework") != now):
                print("Release approval: REFUSED. No matching comparison and faults run for this app and framework.")
                return 1
            record["faults_proof"] = proof
            prove(s, now)
            write_stamp(s)
        why = refusal(s, now)
        if why:
            print(why)
            return 1
        print("real-app check clean: " + "; ".join(f"{a}, comparison {r.get('date')}, {r.get('rows')} row(s), "
              f"{r.get('proof') or 'full'}. {faults_line(r['faults_proof'])}" for a, r in s["apps"].items()) + f" framework {now}")
        return 0
    if argv[0] == "old-half" and len(argv) == 7 and argv[1] in ("start", "end", "check"):
        return old_half(*argv[1:])
    if argv[0] == "old-passes" and len(argv) == 2:
        old, ran, _ = rows_of([argv[1]])
        blind = nothing_to_compare(old, ran, ran, None)
        for h, p, why in blind:
            print(f"real-app check: nothing to compare on the {h} head in phase {p}: {why}")
        return 1 if blind else 0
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
        named = [x if x.startswith(".tfcore/") else ".tfcore/utils/" + os.path.basename(x) for x in named]
        st = read_stamp()
        # what really changed since a proved framework, or since the one the app has. Files named by hand, and a folder to
        # compare with (--base), only add to it: "--changed tf-close.mjs" had left every other change unproved
        frm = argv[argv.index("--from") + 1] if "--from" in argv else ""
        if st.get("base_files") and st.get("base_rules") == RULES:   # one recorded under older rules is not trusted: the app's own framework is
            real, base_said = proof_set.changed(ROOT, st["base_files"]), f"the framework the check of {st.get('base_date')} proved"
        elif frm:
            real, base_said = proof_set.changed(ROOT, proof_set.files(frm)), "the framework the app has (no proved framework on record)"
        else:
            real, base_said = None, "the files named (no proved framework on record, so this set gives no approval)"
        extra = list(named)
        if "--base" in argv:   # a folder holding the framework to compare with (.tfcore), e.g. a copy kept before a change
            bdir = argv[argv.index("--base") + 1]
            extra += proof_set.changed(ROOT, proof_set.files(bdir))
            base_said += f", or since the one in {bdir}"
        paths = sorted(set(real or []) | set(extra))
        phases = [str(p) for p in cfg.get("phases") or ["1"]]
        start = str(cfg.get("mac_start_phase") or phases[0])
        lost = proof_set.unknown(paths)
        if lost:   # at once, not after hours of proof
            print("real-app check: not listed in scripts/tf_real_app_set.py, so what it can change is not known: " + ", ".join(lost)
                  + ". Add it to the list of the head that runs it (or to NO_VERIFY), then run this again.")
            return 2
        spared, seen = [], None
        had = next((r["reads"] for r in (st.get("apps") or {}).values() if r.get("reads") and st.get("framework") == fingerprint()), None)
        if had and reads.COMPARED not in (real or []):   # a second check of the same framework: compared again with what the first one was, on the files of now
            paths, st = sorted(set(paths) | {reads.COMPARED}), dict(st, base_files=dict(st["base_files"], **{reads.COMPARED: had["old"]}))
        both = len(proof_set.affected([p for p in paths if p != reads.COMPARED], phases, start, "@start")["heads"]) == 2   # owed anyway: nothing to spare
        if reads.COMPARED in paths and real is not None and not both:
            seen = grading_reads(st, paths, frm)
            if not seen["same"]:   # never hours of both heads by itself: somebody asks for those by name
                print("real-app check: STOP: tf_feedback.py changed, and " + (f"with it the grading would be told something else in {seen['differs']}. Look whether the new reader is right about them, and write down what you found (scripts/tf_real_app_reads.py says where)"
                      if seen["differs"] else f"that the grading is told the same by it cannot be shown: {seen['why']}") + ". A run of everything, for hours, is --full.")
                return 2
            spared = [reads.COMPARED]
        a = proof_set.affected([p for p in paths if p not in spared], phases, start, "@start")
        if seen:
            a.update(reads=seen, source=frm, approved=st["base_files"])
            a["why"].append(f"{reads.COMPARED}: only the grading reads it, and it tells it the same as the approved one for each of {len(seen['files'])} feedback file(s), "
                            f"{sum(f['entries'] for f in seen['files'])} entries: no head")
        a.update(mode="affected", changed=paths, base=base_said, unproved_base=real is None)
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
        (old, old_ran, tw_old), (new, new_ran, tw_new) = rows_of(take("--old")), rows_of(take("--new"))
        pset = json.load(open(rest[rest.index("--set") + 1], encoding="utf-8")) if "--set" in rest and os.path.isfile(rest[rest.index("--set") + 1]) else {}
        proof = faults_result(rest)
        # a head whose set names screens: only the rows of those screens are compared (the rest are not in this proof)
        keep, listed_new, listed_old = {}, lists_of(take("--lists") if "--lists" in rest else []), lists_of(take("--old-lists") if "--old-lists" in rest else [])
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
        lone, fresh = one_side(old, new, {k for k in tw_old + tw_new if k in old or k in new}, listed_old, listed_new, lambda k: k[1] not in keep or k[0] in keep[k[1]])
        blind = nothing_to_compare(old, old_ran, new_ran, pset.get("heads")) if (pset.get("heads") or old_ran or new_ran) else []
        lone = [f for f in lone if (f["head"], f["phase"]) not in {(h, p) for h, p, _ in blind}]   # a whole head missing is said once
        acc = json.load(open(rest[rest.index("--accept") + 1], encoding="utf-8")) if "--accept" in rest else {}
        blank = sorted(k for k, v in acc.items() if not str(v or "").strip())   # accepted by nobody: what was measured is not written down
        acc = {k: v for k, v in acc.items() if k not in blank}
        may = stops + unsorted + [f for f in lone if f["may"]]   # a missing or a double result is never accepted
        covered = lambda f: accept_key(f) in acc
        accepted = [dict(f, why=acc[accept_key(f)]) for f in may if covered(f)]
        stops, unsorted, lone = [f for f in stops if not covered(f)], [f for f in unsorted if not covered(f)], [f for f in lone if not (f["may"] and covered(f))]
        stale = sorted(set(acc) - {accept_key(f) for f in may})
        gaps = []
        expected = {str(p) for p in (pset.get("heads") or {}).get("mac", [])}
        expected.update(str(row["phase"]) for row in new.values() if row["head"] == "mac" and row["phase"] is not None)
        reports, old_gaps = set(), []   # a part of the set whose coverage was never written had passed as fully graded
        for f in (take("--coverage") if "--coverage" in rest else []):
            c = json.load(open(f, encoding="utf-8"))
            reports.add((os.path.basename(f).split("-")[0], c.get("head"), os.path.basename(f).split("-p")[-1].split("-")[0]))
            ph = os.path.basename(f).split("-p")[-1].split("-")[0]
            if not os.path.basename(f).startswith("new-"):   # said, and stops nothing: a row the old run could not grade and this one fails is "not sorted", which does
                old_gaps += [f"{g['screen']} ({c.get('head')}, phase {ph})" for g in c.get("ungraded", [])]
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
        parts = [(h, str(p)) for h, ps in (pset.get("heads") or {}).items() for p in ps]
        lacks = [f"{side} run, {h} head phase {p}: no coverage report" for h, p in parts for side in ("old", "new") if (side, h, p) not in reports]
        lacks += [f"{side} run, {h} head phase {p}: no list of its rows" for h, p in parts for side, l in (("old", listed_old), ("new", listed_new)) if (h, p) not in l]
        started = take("--framework") if "--framework" in rest else []
        # the tests behind the rows: a unit or browser run that left no result on one side makes the two sides unlike
        ran = {}
        for f in take("--old") + take("--new"):
            t = f.replace("-verdicts.json", "-tests.json")
            if t != f and os.path.isfile(t):
                d, stem = json.load(open(t, encoding="utf-8")), os.path.basename(t)
                ran.setdefault(stem.split("-p")[-1].split("-")[0], {})[stem.split("-")[0]] = {k for k in ("unit", "browser") if (d.get(k) or {}).get("ran")}
        for ph, by in sorted(ran.items()):
            if by.get("old") != by.get("new"):
                lacks.append(f"phase {ph}: the tests ran on one side only (old: {', '.join(sorted(by.get('old') or [])) or 'none'}; new: {', '.join(sorted(by.get('new') or [])) or 'none'})")
        count = lambda rows: "; ".join(f"{h}: " + ", ".join(f"{v} {k}" for k, v in sorted(
            {x['verdict']: sum(1 for y in rows.values() if y['verdict'] == x['verdict'] and y['head'] == h) for x in rows.values() if x['head'] == h}.items()))
            for h in sorted({x['head'] for x in rows.values()}))
        mode = pset.get("mode") or "full"
        now = fingerprint()
        faults = "pass" if faults_ok(proof, now) else "fail" if proof else "not run"
        if "heads" not in pset:
            lacks.append("the set this proof covers was not given")
        if pset.get("unproved_base"):
            lacks.append("what changed was named by hand, with no proved framework to compare with")
        if started != [now, now]:
            lacks.append(f"the framework changed while the check ran, or was not recorded (now {now}, at the start and in the copy: {', '.join(started) or 'not said'})")
        if pset.get("reads") and pset["reads"].get("same") and "--write" in rest:   # a feedback file may have changed since the set was chosen
            again = grading_reads(dict(read_stamp(), base_files=pset.get("approved")), pset.get("changed") or [], pset.get("source") or "")
            if (again["same"], again["old"], again["new"], again["files"]) != tuple(pset["reads"].get(k) for k in ("same", "old", "new", "files")):
                lacks.append("what the grading reads from tf_feedback.py is not what it was when the check began" + (f" ({again['why']})" if again["why"] else ""))
        st = read_stamp()
        if mode != "named" and "--write" in rest and not pset.get("reads") and st.get("base_files") and st["base_files"].get(reads.COMPARED) != proof_set.files(ROOT).get(reads.COMPARED):
            far = grading_reads(st, [], "")   # both heads ran on this app; another app may still be told something else
            if far.get("error"):
                lacks.append("whether the grading is told the same by this tf_feedback.py in every app could not be read")
                print(far["why"], file=sys.stderr)
            if far["differs"]:
                lacks.append(f"with this tf_feedback.py the grading would be told something else in {far['differs'] if '--private' not in rest else 'an app here (named in the line above)'}")
                print(f"The grading would be told something else in {far['differs']}. scripts/tf_real_app_reads.py says where to write down what you found.", file=sys.stderr)
        blockers = list(lacks)   # kept on the record; only the faults suite can be made up for later
        if faults != "pass":
            lacks.append("the faults suite did not pass in full")
        refused = lacks if mode != "named" and "--write" in rest else []
        print(f"# real-app check — {app} — framework {now} — {mode}")
        if pset:
            print("The set this proof covers: " + ("; ".join(f"{h} head phase(s) {', '.join(v)}" + (f", screens {', '.join(x.replace('@start', 'the one it opens on') for x in pset['screens'][h])}" if (pset.get('screens') or {}).get(h) else "")
                  for h, v in (pset.get("heads") or {}).items()) or "no head") + f". Faults suite: {faults}." + (f" Changed: {', '.join(pset.get('changed', [])[:12])}." if pset.get("changed") else ""))
        print(f"Rows graded: {len(new)}. With the framework the app has: {count(old)}. With this framework: {count(new)}."
              + (f" Time, both runs: {secs // 60} min {secs % 60} s." if secs is not None else ""))
        print(f"Only this framework fails (stops the release): {len(stops)}. Fails on both (the app's or the copy's, stops nothing): {len(both)}. "
              f"Only this framework passes: {len(better)}." + (f" Not sorted, stops the release (the old run did not measure the row, this one fails it): {len(unsorted)}." if unsorted else "")
              + f" Held by a framework check with an open entry (counted done, re-graded when it closes): {len(held)}."
              + f" Screen checks left ungraded (stop the release): {len(gaps)}."
              + (f" On one side only (stop the release): {len(lone)}." if lone else "") + (f" Passed now and never graded before: {fresh}." if fresh else "")
              + (f" Parts of the set with nothing to compare (stop the release): {len(blind)}." if blind else "")
              + (f" Accepted (only this framework fails, the finding measured and the app's): {len(accepted)}." if acc else ""))
        table = lambda rows: "\n".join(f"| {f['id']} | {f['head']} | {f['phase']} | {f['old']} | {f['new']} | {f['detail']} |" for f in rows)
        th = "| Row | Head | Phase | Old | New | What the new run said |\n|---|---|---|---|---|---|" 
        if stops:
            print("\n## Stops the release: passes on the framework the app has, fails on this one\n\n" + th)
            print(table(stops))
        if blind:
            print("\n## Nothing to compare: no row of these could have shown a difference (stops the release)\n\n| Head | Phase | Why |\n|---|---|---|")
            print("\n".join(f"| {h} | {p} | {why} |" for h, p, why in blind))
        if lone:
            print("\n## On one side only: no result to compare with (stops the release)\n\n" + th)
            print(table(lone))
        if both:
            print("\n## For the app: fails on both, so it is the app's or the copy's\n\n" + th)
            print(table(both))
        moved = [f for f in both if f.get("moved")]
        if moved:
            print("\nFailing on both, but with another verdict than before; look whether this framework is right about them: "
                  + ", ".join(f"{f['id']} ({f['head']}, phase {f['phase']}: {f['old']}, now {f['new']})" for f in moved[:12]) + (" …" if len(moved) > 12 else ""))
        if unsorted:
            print("\n## Not sorted: the old run did not measure the row and this one fails it (stops the release until it is measured whose fault it is)\n\n" + th)
            print(table(unsorted))
        if accepted:
            print("\n## Accepted: only this framework fails them, and the finding was measured and is the app's\n\n| Row | Head | Phase | Old | New | Measured |\n|---|---|---|---|---|---|")
            print("\n".join(f"| {f['id']} | {f['head']} | {f['phase']} | {f['old']} | {f['new']} | {f['why'][:200]} |" for f in accepted))
        if blank:
            print("\nAccepted rows with no measurement written down, so not accepted: " + ", ".join(blank))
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
        if old_gaps:
            print(f"\nThe old run left {len(old_gaps)} screen check(s) ungraded, so nothing here says whether they got worse: " + ", ".join(old_gaps[:8]) + (" …" if len(old_gaps) > 8 else ""))
        if better:
            print("\nOnly this framework passes: " + ", ".join(f"{f['id']} ({f['head']})" for f in better))
        if mode != "named" and "--write" in rest:
            print("\n" + faults_line(proof))
        if unchecked:
            for ph, why in unchecked.items():
                print(f"\nSTOP: the Mac side was not checked in phase {ph}: {why}.")
        else:
            print("\n" + ("STOP: fix the checker for each row of the first table, or show the run was not the same, and run this again."
                       if stops else "STOP: a part of the set had nothing to compare; find why (often one app-wide finding, such as BUILD-FAIL, hides every row), and run this again."
                       if blind else "STOP: a row has a result on one side only; both runs must grade the same rows of the same phase." if lone else "STOP: measure each row of the \"Not sorted\" table: fix the checker, or accept it as the app's with what was measured." if unsorted else "STOP: grade every screen the last table names on every head, and run this again." if gaps
                       else "STOP: " + "; ".join(refused) + ". Release approval: REFUSED." if refused
                       else "CLEAN: no row passes on the framework the app has and fails on this one, and every screen was graded."))
        if "--write" in rest:
            s = {} if mode == "named" else read_stamp()
            if s.get("framework") != now:   # the proved framework and the last full run outlive a new fingerprint
                lf = last_full_of(s)   # one found from older records only is kept too (it was dropped, 12 Dec 2026)
                s = {"framework": now, "apps": {}, **{k: s[k] for k in ("base_files", "base_date", "base_rules") if k in s}, **({"last_full": lf} if lf else {})}
            s["date"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%d")
            s["apps"][app] = {"rules": RULES, "framework": started, "date": s["date"], "rows": len(new), "passed_old": sum(1 for x in old.values() if x["verdict"] == "PASS"),
                              "passed_new": sum(1 for x in new.values() if x["verdict"] == "PASS" and not held_by(x)), "stops": [f["id"] for f in stops],
                              "one_side": [f["id"] for f in lone], "nothing_to_compare": [f"{h} head phase {p}: " + why.split(":")[0] for h, p, why in blind],
                              "fails_on_both": len(both) if "--private" in rest else [f["id"] for f in both], "not_sorted": len(unsorted) if "--private" in rest else [f["id"] for f in unsorted],
                              "held": len(held), "ungraded": len(gaps), "mac_signed_in": mac_in, "accepted": len(accepted) if "--private" in rest else [f["id"] for f in accepted], "secs": secs,
                              "proof": mode, "set": {"heads": pset.get("heads"), "screens": pset.get("screens")}, "changed": pset.get("changed", []), "faults": faults, "blockers": blockers,
                              **({"reads": {k: pset["reads"].get(k) for k in ("same", "old", "new", "count", "files")}} if pset.get("reads") else {})}
            if mode == "named":
                result = os.path.join(os.path.dirname(rest[rest.index("--set") + 1]), "result.json")
                with open(result, "w", encoding="utf-8") as fh:
                    json.dump(dict(s["apps"][app], framework=now, app=app), fh, indent=1)
                    fh.write("\n")
                return 1 if stops or gaps or lone or blind or unsorted else 0
            s["apps"][app]["faults_proof"] = proof
            clean = not (stops or gaps or refused or lone or blind or unsorted)
            why = refusal(s, now)
            if clean:
                prove(s, now)
                print("Approval: given." if not why else f"No approval yet: {why}.")
            if why and s.get("base_files") == proof_set.files(ROOT):   # this very framework was proved before and is not now: the next set compares with what the app has
                for k in ("base_files", "base_date", "base_rules"):
                    s.pop(k, None)
            if clean and not why and mode == "full" and len(pset.get("heads") or {}) == 2:
                s["last_full"] = {"date": s["date"], "app": app, "framework": now}
            write_stamp(s)
        return 1 if stops or gaps or refused or lone or blind or unsorted else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
