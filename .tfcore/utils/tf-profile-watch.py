#!/usr/bin/env python3
"""tf-profile-watch.py — did the app under test write its data outside the project? (owner, 30 Nov 2026, rule c)

    python3 .tfcore/utils/tf-profile-watch.py snapshot [<project file>]   tf-verify-boot.sh start, before a desktop head starts
    python3 .tfcore/utils/tf-profile-watch.py check                        tf-verify-boot.sh stop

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
"""
import datetime
import glob
import json
import os
import re
import sys

ROOT = os.getcwd()
STATE = os.path.join(ROOT, "tests", ".artifacts", "verify", "profile-watch.json")
OUT = os.path.join(ROOT, "tests", ".artifacts", "outside-writes.json")
CAP = 20_000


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


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    if cmd == "snapshot":
        project = argv[2] if len(argv) > 2 else ""
        os.makedirs(os.path.dirname(STATE), exist_ok=True)
        json.dump({"made": now(), "project": project, "tree": scan(project)}, open(STATE, "w"))
        return 0
    if cmd != "check":
        print(__doc__)
        return 0
    try:
        before = json.load(open(STATE))
    except (OSError, ValueError):
        return 0
    after, found = scan(before.get("project") or ""), []
    for top, files in after.items():
        old = before["tree"].get(top)
        changed = [f for f, v in files.items() if old is None or old.get(f) != v]
        if changed:
            found.append({"path": top, "files": len(changed), "new_folder": old is None, "found": now()})
    os.remove(STATE)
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
