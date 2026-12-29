#!/usr/bin/env python3
"""tf_real_app_reads.py — a changed file that only the grading step reads: does it tell the grading anything new?
Read by tf-real-app.py (owner, 29 Dec 2026: four hours of app check for a change to the reader of the feedback files).

The one such file is tf_feedback.py. Of a whole verify only tf-verify-verdict.py takes something from it, through
tf_dispute.py: the ordered list of feedback entries that can excuse a row. Boot, tests, screens, assets and mockup never
read it. The rest of the grading and its inputs being the same, the same list gives the same verdicts. So the list is
made twice from the same bytes, by the approved pair (tf_feedback.py and tf_dispute.py, found by the hashes the approval
kept) and by the present pair, for every feedback file of every app here, the app under check among them, and for the
copy the approval was given on while it is still here:

  the same everywhere   the file costs no head; the faults suite is asked for as always
  one app differs       the check stops at once and names the app and the entries, --full too. When somebody has looked and the
                        new reader is right, it is written down in scripts/real-app/private/reads-accepted.json, for this
                        reader and these bytes only: {"<App>": {"reader": "…", "input": "…", "found": "what was looked at"}}
  it cannot be shown    (no approval on record, the approved pair not found, no feedback file of the app, an error) the
                        check stops and says why

When the changed files make every phase of both heads run anyway, nothing is spared: only a difference is looked for, and
an app that could not be read stops the approval as a difference does. An approval stands for the feedback files of its day:
a project that uses what the new reader brings (an entry opened again) makes the two differ, as it should.

It never starts the hours of a run on both heads by itself: that is --full, which somebody asks for by name.

What was compared stays in tests/.artifacts/real-app/reads/ with the apps' names; the record that is checked in holds
hashes and counts only. Python 3 standard library only.
"""
import hashlib
import json
import os
import shutil
import stat
import subprocess
import sys

UTILS = ".tfcore/utils/"
COMPARED = UTILS + "tf_feedback.py"
PAIR = ("tf_feedback.py", "tf_dispute.py")
GRADING = (UTILS + "tf_dispute.py", UTILS + "tf-verify-verdict.py")   # what stands between the file and a verdict
LIST = """
import json, sys
sys.path.insert(0, sys.argv[1])
import tf_dispute, tf_feedback, os
assert all(os.path.dirname(os.path.abspath(m.__file__)) == os.path.abspath(sys.argv[1]) for m in (tf_dispute, tf_feedback))
print(json.dumps([{**e, "rows": sorted(e["rows"]), "checks": sorted(e["checks"])} for e in tf_dispute.entries(sys.argv[2], sys.argv[3])]))
"""


def sha(path):
    with open(path, "rb") as fh:
        return hashlib.sha256(fh.read().replace(b"\r\n", b"\n")).hexdigest()[:16]


def told(utils, home, app):
    """the list the grading gets, its order kept"""
    r = subprocess.run([sys.executable, "-B", "-c", LIST, utils, home, app], capture_output=True, text=True, timeout=60)
    if r.returncode:
        raise RuntimeError((r.stderr.strip().splitlines() or ["no answer"])[-1])
    return json.loads(r.stdout)


def folder(p):
    """like isdir, but a folder that may not be looked at is an error and not an absence"""
    try:
        return stat.S_ISDIR(os.stat(p).st_mode)
    except (FileNotFoundError, NotADirectoryError):
        return False


def inside(p):
    return [os.path.join(p, n) for n in sorted(os.listdir(p))] if folder(p) else []


def feedback_files(root, projects, source):
    """[(app, file)]: the app under check, every app here with the framework, and the copy the last approval was given on.
    A folder that cannot be read is an error, never an app without a feedback file."""
    out, kept = {}, os.path.join(root, "tests/.artifacts/real-app")
    for home in ([source] if source else []) + inside(projects) + inside(kept):
        home = os.path.realpath(home)
        if home == os.path.realpath(root) or not folder(os.path.join(home, ".tfcore")):
            continue
        for f in inside(os.path.join(home, "docs")):
            n = os.path.basename(f)
            if not n.endswith("-TechieFlow-Feedback.md") or os.path.dirname(home) == os.path.realpath(kept) and not approved_copy(home, f):
                continue
            out[f] = n[: -len("-TechieFlow-Feedback.md")]
    return [(app, f) for f, app in out.items()]


def approved_copy(home, f):
    """whether this file of a kept copy is still what the run on it was given (its record: <App>-run/old-half.json)"""
    try:
        with open(home + "-run/old-half.json", encoding="utf-8") as fh:
            was = json.load(fh)["files"].get(os.path.relpath(f, home).replace(os.sep, "/"))
    except (OSError, ValueError, KeyError):
        return False
    with open(f, "rb") as fh:
        raw = fh.read()
    return bool(was) and any(hashlib.sha256(b).hexdigest().startswith(was) for b in (raw, raw.replace(b"\r\n", b"\n")))


def approved_pair(base, folders):
    """the folder whose two scripts are the approved ones, by their hashes"""
    for u in folders:
        if all(os.path.isfile(u + f) and sha(u + f) == base.get(UTILS + f) for f in PAIR):
            return u
    return ""


def written_down(root):
    try:
        with open(os.path.join(root, "scripts/real-app/private/reads-accepted.json"), encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {}


def compare(root, base, paths, projects, keep, source=""):
    """-> {"same", "why", "differs", "old", "new", "count", "files": [{"input", "entries"}]}; what was compared is kept in <keep>"""
    out = {"same": False, "why": "", "differs": "", "old": (base or {}).get(COMPARED, ""), "new": sha(os.path.join(root, COMPARED)), "count": 0, "files": []}
    if not base:
        return dict(out, why="no approved framework is on record")
    also = [p for p in GRADING if p in paths or sha(os.path.join(root, p)) != base.get(p)]
    if also:
        return dict(out, why=f"{', '.join(map(os.path.basename, also))} changed too")
    try:
        files = feedback_files(root, projects, source)
    except OSError as e:
        return dict(out, error=True, why=f"an app's folder could not be read: {e}")
    if not files or source and not any(f.startswith(os.path.realpath(source) + os.sep) for _, f in files):
        return dict(out, why="the app under check has no feedback file here" if files else "no feedback file of any app was found")
    pair, looked = os.path.join(keep, "approved", ""), written_down(root)
    old = approved_pair(base, sorted({os.path.join(os.path.dirname(os.path.dirname(f)), UTILS) for _, f in files}) + [pair])   # or the one kept from before the apps were updated
    if not old:
        return dict(out, why="the approved scripts are in no app here, so there is nothing to compare with")
    try:
        os.makedirs(pair, exist_ok=True)
        for f in PAIR if old != pair else ():
            shutil.copyfile(old + f, pair + f)
        named = []
        for n, (app, f) in enumerate(files, 1):
            home = os.path.join(keep, "inputs", str(n))   # one copy read by both, so both read the same bytes
            os.makedirs(os.path.join(home, "docs"), exist_ok=True)
            here = os.path.join(home, "docs", os.path.basename(f))
            shutil.copyfile(f, here)
            a, b = told(pair, home, app), told(os.path.join(root, UTILS), home, app)
            out["files"].append({"input": sha(here), "entries": len(a)})
            named.append({"app": app, "file": f, "input": sha(here), "old": a, "new": b})
            if a != b and app in looked:
                named[-1]["accepted"] = looked[app]
            w = looked.get(app) or {}
            if a != b and not (w.get("reader") == out["new"] and w.get("input") == sha(here) and isinstance(w.get("found"), str) and w["found"].strip()):   # at once: nothing read after it may hide it
                ids = [x["id"] for x in a if x not in b] + [x["id"] for x in b if x not in a] or ["the same entries in another order"]
                return dict(out, differs=f"{app}: {', '.join(dict.fromkeys(ids))} (reader {out['new']}, input {sha(here)})", why="the grading would be told something else")
        out.update(same=True, count=len(files))
        with open(os.path.join(keep, "result.json"), "w", encoding="utf-8") as fh:
            json.dump(dict(out, apps=named), fh, indent=1)
    except (OSError, RuntimeError, ValueError, subprocess.SubprocessError) as e:
        return dict(out, same=False, error=True, files=[], why=f"it could not be compared: {e}")
    return out


def lacking(record, now_hash):
    """-> why a record whose set spared both heads this file proves nothing about it, or "" """
    if COMPARED not in (record.get("changed") or []) or {"web", "mac"} <= set((record.get("set") or {}).get("heads") or {}):
        return ""
    r = record.get("reads") or {}
    if not (r.get("same") is True and r.get("files") and len(r["files"]) == r.get("count") and all(f.get("input") for f in r["files"]) and r.get("old")):
        return "tf_feedback.py changed, and nothing shows that the grading reads the same from it"
    return "" if r.get("new") == now_hash else "tf_feedback.py is not the one whose answers were compared"
