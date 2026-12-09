#!/usr/bin/env python3
"""tf-profile-watch.py — did the app under test write its data outside the project? (owner, 30 Nov 2026, rule c)

    python3 .tfcore/utils/tf-profile-watch.py snapshot [<project file>]   tf-verify-boot.sh start, before a desktop head starts
    python3 .tfcore/utils/tf-profile-watch.py check                        tf-verify-boot.sh stop
    python3 .tfcore/utils/tf-profile-watch.py settings-back                tf-verify-boot.sh stop, once the app has quit

WHY. AstroLyfe's run of 29-30 Nov installed into %LOCALAPPDATA%\\Programs and the Start menu and wrote under
%LOCALAPPDATA%. An agent's own commands are refused by the run guard; the app the framework starts is not an agent
command, so no hook sees what IT writes. The test profile's data lives inside the project: the app is started with the
project's launch arguments (Verify:Launch:Arguments) that point it there. This watches the places a desktop app keeps a
user's data and says when the app under test wrote there anyway:
  Windows (from WSL) %LOCALAPPDATA%, %LOCALAPPDATA%\\Programs, %APPDATA%, the Start menu's Programs
  Mac                ~/Library/Application Support, ~/Library/Containers, ~/Library/Caches, ~/Library/Preferences
  Linux              ~/.local/share, ~/.config
(TF_PROFILE_ROOTS=<dir>:<dir> names other parents, for the self-tests.) Only entries whose name carries the app's name or
its project's name are read, at most 20,000 files each. `check` writes what changed to tests/.artifacts/outside-writes.json;
the closing check (tf-resources.sh stop-gate) lists each until a person has moved the profile inside the project and says
so with `tf-resources.sh forget outside <folder>`. It never deletes anything. Prints no file content. Exit 0 always.

THE INSTALLED COPY (owner, 5 Dec 2026; project A TF-074). A test build keeps the app's own id, so on a Mac it shares the
settings file and the cache of the copy the owner installed. When a copy with that id is installed (/Applications,
~/Applications; TF_INSTALLED_APPS=<dir>:<dir> for the self-tests), those are the installed app's and are left alone:
Preferences/<id>.plist, Caches/<id>, and inside Containers/<id> the Preferences, Caches, WebKit and HTTPStorages
folders. They are never listed as the test's to move, and nothing tells an agent to move or clear them. A SETTING the
run changed is put back: `snapshot` keeps every setting of each settings file it finds (a copy under
tests/.artifacts/verify/profile-settings/, removed afterwards), and `settings-back` compares after the app has quit and
writes back each one that differs (macOS's own `defaults`, else the file), then reads it again. One it could not put
back is listed for the closing check, by name, never its value.
"""
import datetime
import glob
import json
import os
import plistlib
import re
import shutil
import subprocess
import sys

ROOT = os.getcwd()
STATE = os.path.join(ROOT, "tests", ".artifacts", "verify", "profile-watch.json")
OUT = os.path.join(ROOT, "tests", ".artifacts", "outside-writes.json")
KEEP = os.path.join(ROOT, "tests", ".artifacts", "verify", "profile-settings")
CAP = 20_000
THEIRS = ("Data/Library/Preferences/", "Data/Library/Caches/", "Data/Library/WebKit/", "Data/Library/HTTPStorages/")


def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def app_name():
    d = os.path.join(ROOT, "docs")
    names = {m.group(1) for f in (os.listdir(d) if os.path.isdir(d) else []) if (m := re.match(r"^(.+?)-(?:P\d+-)?Checklist\.md$", f))}
    return names.pop() if len(names) == 1 else os.path.basename(ROOT)


def windows_dirs():
    """the Windows users' data places seen from WSL, found on disk: no Windows process is started"""
    out = []
    for user in glob.glob("/mnt/[a-z]/Users/*/AppData"):
        if os.path.basename(os.path.dirname(user)).lower() in ("public", "default", "default user", "all users"):
            continue
        local, roaming = os.path.join(user, "Local"), os.path.join(user, "Roaming")
        out += [local, os.path.join(local, "Programs"), roaming, os.path.join(roaming, "Microsoft", "Windows", "Start Menu", "Programs")]
    return out


def parents():
    if os.environ.get("TF_PROFILE_ROOTS"):
        return [p for p in os.environ["TF_PROFILE_ROOTS"].split(":") if p]
    home = os.path.expanduser("~")
    if sys.platform == "darwin":
        lib = os.path.join(home, "Library")
        return [os.path.join(lib, x) for x in ("Application Support", "Containers", "Caches", "Preferences")]
    out = [os.path.join(home, ".local", "share"), os.path.join(home, ".config")]
    try:
        wsl = "microsoft" in open("/proc/version").read().lower()
    except OSError:
        wsl = False
    if wsl:
        out += windows_dirs()
    return out


def names(project):
    found = {app_name()}
    if project:
        stem = os.path.splitext(os.path.basename(project))[0]
        found |= {stem, stem.split(".")[0]}
    return {n.lower() for n in found if len(n) >= 4}


def scan(project):
    want, tree = names(project), {}
    for par in parents():
        try:
            entries = os.listdir(par)
        except OSError:
            continue
        for e in entries:
            if not any(n in e.lower() for n in want):
                continue
            top, files = os.path.join(par, e), {}
            if os.path.isfile(top):
                st = os.stat(top)
                files[""] = [int(st.st_mtime), st.st_size]
            for cur, dirs, fs in os.walk(top):
                for f in fs:
                    if len(files) >= CAP:
                        break
                    try:
                        st = os.stat(os.path.join(cur, f))
                    except OSError:
                        continue
                    files[os.path.relpath(os.path.join(cur, f), top)] = [int(st.st_mtime), st.st_size]
            tree[top] = files
    return tree


def installed_ids():
    """the bundle ids of the copies installed on this machine, lower case"""
    env = os.environ.get("TF_INSTALLED_APPS")
    dirs = env.split(":") if env is not None else ["/Applications", os.path.expanduser("~/Applications")] if sys.platform == "darwin" else []
    ids = set()
    for app in [a for d in dirs if d for a in glob.glob(os.path.join(d, "*.app"))]:
        try:
            with open(os.path.join(app, "Contents", "Info.plist"), "rb") as fh:
                ids.add(str(plistlib.load(fh).get("CFBundleIdentifier") or "").lower())
        except Exception:
            continue
    return ids - {""}


def theirs(top, rel, ids):
    """is this file the installed copy's settings file or cache?"""
    kind, name = os.path.basename(os.path.dirname(top)), os.path.basename(top).lower()
    if kind == "Preferences":
        return name.endswith(".plist") and name[:-6] in ids
    if name not in ids:
        return False
    return kind == "Caches" or (kind == "Containers" and rel.replace(os.sep, "/").startswith(THEIRS))


def settings_files(tree, ids):
    """every settings file on view, and the one an installed copy would have"""
    out = set()
    for top in tree:
        kind, name = os.path.basename(os.path.dirname(top)), os.path.basename(top)
        if kind == "Preferences" and name.endswith(".plist"):
            out.add(top)
        elif kind == "Containers":
            out.add(os.path.join(top, "Data", "Library", "Preferences", name + ".plist"))
    for par in parents():
        if os.path.basename(par) == "Preferences":
            out |= {os.path.join(par, i + ".plist") for i in ids if any(n in i for n in names(""))}
    return sorted(out)


def target(path):
    """what `defaults` is told: the domain for a file in the user's own Preferences folder, else the file"""
    own = os.path.join(os.path.expanduser("~"), "Library", "Preferences")
    return os.path.basename(path)[:-6] if os.path.dirname(path) == own else path


def read_settings(path):
    """-> the settings as a dict ({} when there is no file), or None when they cannot be read"""
    tool = shutil.which("defaults") if sys.platform == "darwin" else None
    if tool and os.path.isfile(path):
        r = subprocess.run([tool, "export", target(path), "-"], stdin=subprocess.DEVNULL, capture_output=True, timeout=30)
        if r.returncode == 0:
            try:
                return plistlib.loads(r.stdout)
            except Exception:
                pass
    try:
        with open(path, "rb") as fh:
            return plistlib.load(fh)
    except FileNotFoundError:
        return {}
    except Exception:
        return None


def write_settings(path, want, extra, copy):
    """the settings as they were: the keys the run added taken out, then the kept copy imported, by macOS's own tool"""
    tool = shutil.which("defaults") if sys.platform == "darwin" else None
    if tool:
        for k in extra:
            subprocess.run([tool, "delete", target(path), k], stdin=subprocess.DEVNULL, capture_output=True, timeout=30)
        subprocess.run([tool, "import", target(path), copy], stdin=subprocess.DEVNULL, capture_output=True, timeout=30)
    if read_settings(path) != want:
        with open(path, "wb") as fh:
            plistlib.dump(want, fh)


def keep_settings(tree):
    shutil.rmtree(KEEP, ignore_errors=True)
    kept = []
    for n, path in enumerate(settings_files(tree, installed_ids())):
        was = read_settings(path)
        if was is None:
            continue
        os.makedirs(KEEP, exist_ok=True)
        with open(os.path.join(KEEP, f"{n}.plist"), "wb") as fh:
            plistlib.dump(was, fh)
        kept.append({"file": path, "copy": os.path.join(KEEP, f"{n}.plist")})
    return kept


def settings_back():
    """Each setting the run changed is written back as it was. Prints key names, never a value."""
    try:
        kept = json.load(open(os.path.join(KEEP, "kept.json")))
    except (OSError, ValueError):
        return 0
    failed = []
    for k in kept:
        try:
            with open(k["copy"], "rb") as fh:
                was = plistlib.load(fh)
        except Exception:
            continue
        now_ = read_settings(k["file"])
        if now_ is None or now_ == was:
            continue
        diff = sorted(x for x in set(was) | set(now_) if was.get(x, None) != now_.get(x, None) or (x in was) != (x in now_))
        try:
            write_settings(k["file"], was, [x for x in diff if x not in was], k["copy"])
        except Exception:
            pass
        ok = read_settings(k["file"]) == was
        print(("SETTINGS put back " if ok else "SETTINGS NOT put back ") + f"{len(diff)} setting(s) the run changed in {k['file']}: {', '.join(diff[:8])}")
        if not ok:
            failed.append({"path": k["file"], "files": len(diff), "found": now(),
                           "why": f"{len(diff)} setting(s) the run changed could not be put back ({', '.join(diff[:8])}); set them back by hand"})
    shutil.rmtree(KEEP, ignore_errors=True)
    if failed:
        try:
            old = json.load(open(OUT))
        except (OSError, ValueError):
            old = []
        json.dump(old + failed, open(OUT, "w"), indent=1)
    return 0


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    if cmd == "snapshot":
        project = argv[2] if len(argv) > 2 else ""
        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        tree = scan(project)
        json.dump({"made": now(), "project": project, "tree": tree}, open(STATE, "w"))
        kept = keep_settings(tree)
        if kept:
            json.dump(kept, open(os.path.join(KEEP, "kept.json"), "w"))
        return 0
    if cmd == "settings-back":
        return settings_back()
    if cmd != "check":
        print(__doc__)
        return 0
    try:
        before = json.load(open(STATE))
    except (OSError, ValueError):
        return 0
    after, found, ids, left = scan(before.get("project") or ""), [], installed_ids(), 0
    for top, files in after.items():
        old = before["tree"].get(top)
        changed = [f for f, v in files.items() if old is None or old.get(f) != v]
        left += len([f for f in changed if theirs(top, f, ids)])
        changed = [f for f in changed if not theirs(top, f, ids)]
        if changed:
            found.append({"path": top, "files": len(changed), "new_folder": old is None, "found": now()})
    os.remove(STATE)
    if left:
        print(f"KEPT {left} file(s) of the installed copy's settings file and cache changed and were left alone (a test build keeps the app's own id)")
    if not found:
        return 0
    try:
        kept = json.load(open(OUT))
    except (OSError, ValueError):
        kept = []
    have = {k["path"] for k in kept}
    json.dump(kept + [f for f in found if f["path"] not in have], open(OUT, "w"), indent=1)
    for f in found:
        print(f"OUTSIDE the app under test wrote {f['files']} file(s) in {f['path']}" + (" (a folder it made)" if f["new_folder"] else "")
              + " — its test profile's data belongs inside the project: start it with arguments that point there (Verify:Launch:Arguments)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
