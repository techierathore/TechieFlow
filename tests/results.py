#!/usr/bin/env python3
"""tests/results.py — what a run of tests/run-all.sh kept, and whether it may be used (owner, 29 Dec 2026).

    results.py start <folder>            writes run.json: this run's number, the files as they are, system, zone, browser
    results.py unchanged <folder>        exit 0 when no file of the repository changed since `start`; else names them, exit 1
    results.py match <folder> <run>      exit 0 when the kept results are of run <run>, of the files as they are now, and of
                                         this system, zone and browser; else says which differs, exit 1
    results.py suite <folder> <suite>    exit 0 the suite passed, 1 it failed (prints its first failure), 2 it has no result
    results.py case <folder> <suite> <case>...   the same for named cases; a case with no result is exit 2, and one that was
                                         skipped for want of a tool (a browser) is exit 3: not graded, never a pass

tests/requirements grades from these instead of running the same suites a second time. A result that is missing is never
a pass. Python 3 standard library only.
"""
import hashlib
import json
import os
import platform
import re
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = (".tfcore", "tests", "scripts", ".github", ".claude/commands", ".opencode")
SKIP = {".artifacts", ".session", "__pycache__", "node_modules", "chat-history", "metrics", "OldDocs"}


def tree():
    """{file: hash} of what a suite can read: code, commands, documents; never run material or a session's own files"""
    out = {}
    def add(p):
        try:
            with open(p, "rb") as fh:
                out[os.path.relpath(p, ROOT).replace(os.sep, "/")] = hashlib.sha256(fh.read()).hexdigest()[:16]
        except OSError:
            pass
    for f in FOLDERS + ("docs",):
        for cur, dirs, names in os.walk(os.path.join(ROOT, f)):
            dirs[:] = [d for d in dirs if d not in SKIP]
            for n in names:
                if n != ".DS_Store" and (f != "docs" or n.endswith(".md")):
                    add(os.path.join(cur, n))
    for n in os.listdir(ROOT):
        if os.path.isfile(os.path.join(ROOT, n)) and n.endswith((".sh", ".md", ".json", ".jsonc", ".html")):
            add(os.path.join(ROOT, n))
    return out


def browser():
    d = os.environ.get("TF_PLAYWRIGHT_DIR") or ROOT
    return os.path.isdir(os.path.join(d, "node_modules", "playwright"))


def here():
    return {"system": f"{platform.system()} {platform.machine()}", "zone": os.environ.get("TZ", ""), "browser": browser()}


def load(folder):
    try:
        with open(os.path.join(folder, "run.json"), encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {}


def moved(folder):
    was, now = load(folder).get("files") or {}, tree()
    return sorted(p for p in set(was) | set(now) if was.get(p) != now.get(p))


def first_failure(path):
    try:
        lines = open(path, encoding="utf-8", errors="replace").read().splitlines()
    except OSError:
        return ""
    hit = next((x for x in lines if re.match(r"FAIL|[A-Z]+-[0-9]+ +FAIL ", x)), "")
    return hit or next((x for x in reversed(lines) if x.strip()), "no output")


def main(a):
    if len(a) < 2:
        print(__doc__)
        return 2
    cmd, folder = a[0], a[1]
    if cmd == "start":
        os.makedirs(folder, exist_ok=True)
        run = f"{int(time.time())}-{os.getpid()}"
        with open(os.path.join(folder, "run.json"), "w", encoding="utf-8") as fh:
            json.dump({"run": run, "files": tree(), **here()}, fh)
        print(run)
        return 0
    if cmd == "unchanged":
        m = moved(folder)
        if m:
            print(f"{len(m)} file(s) changed while the suites ran, so their results are of no one version: {', '.join(m[:8])}")
        return 1 if m else 0
    if cmd == "match":
        r, now = load(folder), here()
        bad = [] if r else ["there is no run.json"]
        if r and (len(a) < 3 or r.get("run") != a[2]):
            bad.append("they are of another run")
        bad += [f"{k} was {r.get(k)!r} and is {now[k]!r}" for k in now if r and r.get(k) != now[k]]
        m = moved(folder) if r else []
        if m:
            bad.append(f"{len(m)} file(s) changed since: {', '.join(m[:5])}")
        if bad:
            print("the kept results cannot be used: " + "; ".join(bad))
        return 1 if bad else 0
    if cmd == "suite":
        try:
            line = open(os.path.join(folder, a[2] + ".line"), encoding="utf-8").read()
        except OSError:
            print(f"{a[2]} left no result in this run")
            return 2
        if re.search(r" exit=0 ", line) and not re.search(r" fail_lines=[1-9]", line):
            return 0
        print(first_failure(os.path.join(folder, a[2] + ".log"))[:300])
        return 1
    if cmd == "case":
        worst = 0
        for c in a[3:]:
            p = os.path.join(folder, "cases", a[2], c + ".out")
            text = open(p, encoding="utf-8", errors="replace").read() if os.path.isfile(p) else ""
            if re.search(r"^FAIL", text, re.M):
                print(first_failure(p)[:300])
                return 1
            skip = re.search(r"^skipped: .*", text, re.M)
            if skip:
                print(skip.group(0)[:200])
                worst = worst or 3
            elif not re.search(r"^ok ", text, re.M):
                print(f"{c}: " + (text.strip().splitlines()[-1][:200] if text.strip() else "no result in this run"))
                worst = 2
        return worst
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
