"""tf_prefs.py — a throw-away test app's macOS settings file, for tf-resources.py (Chatur TF-068, owner, 29 Dec 2026: "Clean-up may
remove it only when the run's own record shows that a test made it and that app is not installed. Never a file of an installed
app.").

A test records the id BEFORE it starts its own small app: `tf-resources.sh record prefs <bundle id>`. The record keeps the
file's path and whether a file was there. `tf-resources.sh cleanup --prefs`, typed on purpose, removes the file only when all
hold; anything uncertain leaves it where it is and says why:
  - every record of that id was made while no such file (or link) existed, for this same path;
  - the id carries the project's or the app's name as one of its dotted parts (com.chatur.tests.x for Chatur);
  - no copy with that id is installed: /Applications, ~/Applications, one folder below them, or anywhere outside the project
    that Spotlight knows; an unreadable bundle or a search that fails counts as installed;
  - no process with that id runs (lsappinfo); when that cannot be told, it is not removed.
Never at a start, by the closing check or by any automatic clean-up. macOS's own `defaults delete <id>`, then the file if it is
still there. TF_PREFS_DIR, TF_INSTALLED_APPS and TF_RUNNING_IDS are for the self-tests: the last two count only together with
TF_PREFS_DIR, so they never decide over the owner's real settings. Python 3 standard library only.
"""
import glob
import os
import plistlib
import re
import shutil
import subprocess
import sys

GENERIC = {"com", "org", "net", "io", "app", "apps", "test", "tests", "dev", "debug", "mac", "macos", "ios"}


def fixture():
    """the self-tests' folder: set, and not the owner's own Library or anything inside it"""
    d = os.environ.get("TF_PREFS_DIR")
    if not d:
        return False
    real, lib = os.path.realpath(d), os.path.realpath(os.path.join(os.path.expanduser("~"), "Library"))
    return real != lib and not real.startswith(lib + os.sep)


def prefs_file(bid):
    return os.path.join((os.environ.get("TF_PREFS_DIR") if fixture() else None) or os.path.join(os.path.expanduser("~"), "Library", "Preferences"), bid + ".plist")


def _call(argv, timeout=30):
    try:
        r = subprocess.run(argv, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=timeout)
        return r.returncode, r.stdout
    except Exception:
        return 127, ""


def own_id(names, bid):
    """the id is well formed and one of its dotted parts is the project's or the app's name"""
    want = {n.lower() for n in names if n and len(n) >= 3} - GENERIC
    return bool(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9.-]{2,200}", bid)) and bool(want & set(bid.lower().split(".")))


def installed_copy(root, bid):
    """where a copy with this id is installed, '' when none, None when it cannot be told"""
    env = os.environ.get("TF_INSTALLED_APPS") if fixture() else None
    tops = env.split(":") if env is not None else ["/Applications", os.path.expanduser("~/Applications")]
    for app in [a for t in tops if t for pat in ("*.app", "*/*.app") for a in glob.glob(os.path.join(t, pat))]:
        try:
            with open(os.path.join(app, "Contents", "Info.plist"), "rb") as fh:
                if str(plistlib.load(fh).get("CFBundleIdentifier") or "").lower() == bid.lower():
                    return app
        except Exception:
            return None   # an unreadable or broken bundle could be this app
    if env is not None:
        return ""
    if sys.platform != "darwin" or not shutil.which("mdfind"):
        return None
    rc, out = _call(["mdfind", f"kMDItemCFBundleIdentifier == '{bid}'"])
    if rc != 0:
        return None
    inside = os.path.realpath(root) + os.sep
    far = [p for p in out.splitlines() if p.endswith(".app") and not os.path.realpath(p).startswith(inside)]
    return far[0] if far else ""


def runs(bid):
    """True, False, or None when it cannot be told"""
    if fixture() and os.environ.get("TF_RUNNING_IDS") is not None:
        return bid in os.environ["TF_RUNNING_IDS"].split()
    tool = shutil.which("lsappinfo")
    if not tool:
        return None
    rc, out = _call([tool, "find", f"bundleid={bid}"], timeout=10)
    return None if rc != 0 else bool(out.strip())


def absent(path):
    """True only when the file is surely not there; a refused or failed look is not absence"""
    try:
        os.lstat(path)
        return False
    except FileNotFoundError:
        return True
    except OSError:
        return False


def record(bid):
    path = prefs_file(bid)
    return {"path": path, "absent": absent(path)}


def remove(root, names, bid, recs, run=""):
    """-> (state, why): removed, gone, kept (left alone for good) or failed (tried again at the next cleanup --prefs)"""
    path = prefs_file(bid)
    if not os.path.lexists(path):
        return "gone", "not there"
    if sys.platform != "darwin" and not fixture():
        return "kept", "macOS settings: removed on a Mac only"
    if os.path.islink(path):
        return "kept", "a link: left as it is"
    if not recs or any(r.get("absent") is not True or r.get("path") != path for r in recs):
        return "kept", "the file was there before the test recorded the id, so nothing shows the test made it; left alone"
    if not run or any(r.get("run", "") != run for r in recs):
        return "kept", "not recorded in this same run (or no run is marked), so nothing shows this run's test made the file now there; left alone"
    if not own_id(names, bid):
        return "kept", "the id does not carry the project's name; left alone"
    where = installed_copy(root, bid)
    if where:
        return "kept", f"a copy with this id is installed ({where}): an installed app's settings are never removed"
    if where is None:
        return "kept", "could not tell whether a copy with this id is installed; left alone"
    r = runs(bid)
    if r is None:
        return "failed", "could not tell whether it runs; not removed"
    if r:
        return "failed", f"{bid} runs: its settings are not removed while it runs; cleanup --prefs again once it has quit"
    if not fixture() and shutil.which("defaults"):
        _call(["defaults", "delete", bid])
    try:
        if os.path.lexists(path):
            os.remove(path)
    except OSError as x:
        return "failed", str(x)[:200]
    return "removed", "a throw-away test app's settings file, recorded by its test before it ran"
