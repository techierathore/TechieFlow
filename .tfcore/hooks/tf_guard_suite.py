"""tf_guard_suite.py — a framework script is not edited while a suite run this session started is still going
(owner, 1 Dec 2026), read by tf_guard.py (mode run).

On 1 Dec the maintainer changed scripts under .tfcore while a full run of tests/*/run.sh was going. The suites'
fixtures link to the live scripts, so that run's verify and requirements results could not be trusted, a test server
was left on port 5117, and the whole run had to be made again. The rule was a sentence nobody had written; now:

  note(root, session, command)   a Bash command that names tests/<suite>/run.sh marks .tfcore/.session/suite-run.json
                                 with the session's id (both harnesses send one)
  going(root, session)           the words for a suite run of this session that is still going, or ''. Going means: the
                                 mark is this session's (or either side has no id) and a process whose command names
                                 tests/<suite>/run.sh has its working folder inside the project. No such process, and
                                 the mark older than ten seconds: the run has ended and the mark is removed.
  refuses(root, session, path)   the same words when `path` is a file under .tfcore (its .session folder apart)
  code(root, session, text)      the same words when program text names a .tfcore path and writes a file

Reading, and writing anywhere else in the project, is never refused. Python 3 standard library only.
"""
import json
import os
import re
import subprocess
import time

SUITE = re.compile(r"(?:^|[\s/;&|(\"'])tests/[A-Za-z0-9_-]+/run\.sh(?![A-Za-z0-9_.-])")
WRITES = re.compile(r"write_text|write_bytes|writeFileSync|appendFileSync|os\.replace|os\.rename|shutil\.|"
                    r"open\([^)\n]*,\s*(?:mode\s*=\s*)?[\"'][^\"']*[wax+]")
INSIDE = re.compile(r"\.tfcore/(?!\.session)[A-Za-z0-9_.-]")


def _mark(root):
    return os.path.join(root, ".tfcore", ".session", "suite-run.json")


def note(root, session, command):
    if not SUITE.search(command or ""):
        return
    try:
        os.makedirs(os.path.dirname(_mark(root)), exist_ok=True)
        json.dump({"session": session or "", "started": time.time()}, open(_mark(root), "w"))
    except OSError:
        pass


def _cwd(pid):
    try:
        return os.readlink(f"/proc/{pid}/cwd")
    except OSError:
        pass
    try:
        out = subprocess.run(["lsof", "-a", "-d", "cwd", "-p", str(pid), "-Fn"], capture_output=True, text=True, timeout=10).stdout
        return next((l[1:] for l in out.splitlines() if l.startswith("n")), "")
    except Exception:
        return ""


def _suites(root):
    """the suites running now from inside this project: [(pid, 'tests/<suite>/run.sh')]"""
    try:
        listing = subprocess.run(["ps", "-axo", "pid=,command="], capture_output=True, text=True, timeout=10).stdout
    except Exception:
        return []
    real, out = os.path.realpath(root), []
    for line in listing.splitlines():
        f = line.split(None, 1)
        m = SUITE.search(f[1]) if len(f) == 2 and f[0].isdigit() else None
        if not m or int(f[0]) == os.getpid():
            continue
        cwd = _cwd(f[0])
        if not cwd or (os.path.realpath(cwd) + "/").startswith(real + "/"):
            out.append((int(f[0]), m.group(0).strip(" /;&|(\"'")))
    return out


def going(root, session):
    try:
        mark = json.load(open(_mark(root)))
    except (OSError, ValueError):
        return ""
    if session and mark.get("session") and mark["session"] != session:
        return ""
    live = _suites(root)
    if not live:
        if time.time() - float(mark.get("started") or 0) > 10:
            try:
                os.remove(_mark(root))
            except OSError:
                pass
            return ""
        return "a suite run this session started seconds ago"
    return f"{live[0][1]} is still running (pid {live[0][0]}), started by this session"


def refuses(root, session, path):
    rel = os.path.relpath(path, root).replace(os.sep, "/")
    if not rel.startswith(".tfcore/") or rel.startswith(".tfcore/.session/"):
        return ""
    why = going(root, session)
    return f"{rel} is a framework script and {why}" if why else ""


def code(root, session, text):
    if not (INSIDE.search(text) and WRITES.search(text)):
        return ""
    why = going(root, session)
    return f"this program writes under .tfcore and {why}" if why else ""
