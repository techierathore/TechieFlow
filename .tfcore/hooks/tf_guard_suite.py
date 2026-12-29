"""tf_guard_suite.py — a framework script is not edited while a suite run this session started is still going
(owner, 1 Dec 2026), read by tf_guard.py (mode run).

On 1 Dec the maintainer changed scripts under .tfcore while a full run of tests/*/run.sh was going. The suites'
fixtures link to the live scripts, so that run's verify and requirements results could not be trusted, a test server
was left on port 5117, and the whole run had to be made again. The rule was a sentence nobody had written; now:

  note(root, session, command)   a Bash command that runs tests/<suite>/run.sh or tests/run-all.sh leaves a file in
                                 .tfcore/.session/suite-run/ named after the session (both harnesses send an id); one file
                                 for each, so two sessions starting at once never undo each other's mark
  going(root, session)           the words for a suite run of this session that is still going, or ''. Going means: the
                                 mark is this session's (or either side has no id) and a process whose command names
                                 tests/<suite>/run.sh has its working folder inside the project. No such process, and
                                 the mark older than ten seconds: the run has ended and the mark is removed.
  refuses(root, session, path)   the same words when `path` is a file under .tfcore (its .session folder apart)
  code(root, session, text)      the same words when program text names a .tfcore path and writes a file

Reading, and writing anywhere else in the project, is never refused. Python 3 standard library only.
"""
import os
import re
import subprocess
import time

NAME = r"tests/(?:[A-Za-z0-9_-]+/run|run-all)\.sh(?![A-Za-z0-9_.-])"
SUITE = re.compile(r"(?:^|[\s/;&|(\"'])" + NAME)   # in a process's command line
BARE = re.compile(r"sh\s+(?:-\S+\s+)*(?:\./)?(?:[\w-]+/)?run(?:-all)?\.sh(?![\w.-])")   # the same started from inside tests/: `cd tests && bash run-all.sh`
# In a command typed: run by a shell, or by its own path at the start of a command. A command that only reads or names a
# suite's file (grep, sed, cat) starts no run (29 Dec 2026: it held every edit under .tfcore for ten seconds).
RUNS = re.compile(r"(?:(?<![\w./-])(?:/[a-z/]*/)?(?:ba|z|da)?sh\s+(?:-(?!n\s)\S+\s+(?:pipefail\s+)?)*|(?:^|[;&|(\n]|\btime\s|\bnohup\s|\bexec\s)\s*(?:[A-Za-z_][A-Za-z0-9_]*=\S*\s+)*)"
                  r"[\"']?(?:[^\s\"';&|()]*/)?tests/(?:[^\s/\"';&|()]+/run|run-all)\.sh(?![A-Za-z0-9_.-])"
                  r"|\bcd\s+[\"']?(?:[^\s\"';&|]*/)?tests(?:/[^\s\"';&|]+)?/?[\"']?\s*(?:&&|;)(?:[^\n]*[;&|(]|\s)*\s*(?:[A-Za-z_][A-Za-z0-9_]*=\S*\s+)*(?:(?:/[a-z/]*/)?(?:ba|z|da)?sh\s+(?!-n\s)|\./)(?:\./)?(?:[\w-]+/)?run(?:-all)?\.sh(?![\w.-])"
                  r"|\bfor\s+(\w+)\s+in\b[^\n;]*tests/[^\s/;]+/run\.sh.*\b(?:ba|z)?sh\s+[\"']?\$\{?\1\b", re.S)
WRITES = re.compile(r"write_text|write_bytes|writeFileSync|appendFileSync|os\.replace|os\.rename|shutil\.|"
                    r"open\([^)\n]*,\s*(?:mode\s*=\s*)?[\"'][^\"']*[wax+]")
INSIDE = re.compile(r"\.tfcore/(?!\.session)[A-Za-z0-9_.-]")


def _mark(root, session):
    name = re.sub(r"[^A-Za-z0-9_.-]", "_", session or "") or "no-id"
    return os.path.join(root, ".tfcore", ".session", "suite-run", name.lstrip(".") or "no-id")


def note(root, session, command):
    if not RUNS.search(command or ""):
        return
    try:
        os.makedirs(os.path.dirname(_mark(root, session)), exist_ok=True)
        with open(_mark(root, session), "w") as fh:
            fh.write(session or "")
    except OSError:
        pass


def _runs(root, session):
    """{mark: when that run started} of this session's marks; one with no id counts for every session, and none asking sees all"""
    folder, out = os.path.dirname(_mark(root, session)), {}
    try:
        names = os.listdir(folder)
    except OSError:
        return out
    for n in names:
        p = os.path.join(folder, n)
        if not session or n == "no-id" or p == _mark(root, session):
            try:
                out[p] = os.stat(p).st_mtime
            except OSError:
                pass   # another hook has just removed it
    return out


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


def _alive(pid):
    try:
        os.kill(pid, 0)
    except ProcessLookupError:
        return False
    except OSError:
        pass
    return True


def _suites(root):
    """the suites running now from inside this project: [(pid, 'tests/<suite>/run.sh')]"""
    try:
        listing = subprocess.run(["ps", "-axo", "pid=,command="], capture_output=True, text=True, timeout=10).stdout
    except Exception:
        return []
    real, out = os.path.realpath(root), []
    for line in listing.splitlines():
        f = line.split(None, 1)
        m = (SUITE.search(f[1]) or BARE.search(f[1])) if len(f) == 2 and f[0].isdigit() else None
        if not m or int(f[0]) == os.getpid():
            continue
        cwd = _cwd(f[0])
        if not SUITE.search(f[1]) and not (os.path.realpath(cwd or "/") + "/").startswith(real + "/tests/"):
            continue   # some other project's run.sh
        if not cwd and not _alive(int(f[0])):
            continue   # it ended between the listing and the look: with suites side by side one always does (29 Dec 2026)
        if not cwd or (os.path.realpath(cwd) + "/").startswith(real + "/"):
            out.append((int(f[0]), m.group(0).strip(" /;&|(\"'")))
    return out


def going(root, session):
    runs = _runs(root, session)
    if not runs:
        return ""
    live = _suites(root)
    if live:
        return f"{live[0][1]} is still running (pid {live[0][0]}), started by this session"
    if time.time() - max(runs.values()) <= 10:
        return "a suite run this session started seconds ago"
    for p in runs:
        try:
            os.remove(p)
        except OSError:
            pass
    return ""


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
