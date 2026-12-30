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
so with `tf-resources.sh forget outside <folder>`. It never deletes anything; `tf-resources.sh cleanup` removes an
unchanged private profile the boot created and handed to one process. Prints no file content.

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
import hashlib
import stat
import tempfile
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
                files[""] = [st.st_mtime_ns, st.st_size, st.st_ino]
            for cur, dirs, fs in os.walk(top):
                for f in fs:
                    if len(files) >= CAP:
                        break
                    try:
                        st = os.stat(os.path.join(cur, f))
                    except OSError:
                        continue
                    files[os.path.relpath(os.path.join(cur, f), top)] = [st.st_mtime_ns, st.st_size, st.st_ino]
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
        try:   # a tool that hangs or cannot start is "cannot be read", never a crash half way (Chatur TF-067)
            r = subprocess.run([tool, "export", target(path), "-"], stdin=subprocess.DEVNULL, capture_output=True,
                               timeout=float(os.environ.get("TF_DEFAULTS_TIMEOUT") or 30))
        except Exception:
            return None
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


def kept_ids(kept):
    """the bundle ids whose settings files a put-back would write"""
    return sorted({os.path.basename(k.get("file", ""))[:-6] for k in kept if str(k.get("file", "")).endswith(".plist")} - {""})


def running(ids, files=()):
    """-> (the ids of these that run now, None) or ([], why) when it cannot be told (TF_RUNNING_IDS for the self-tests)"""
    lib = os.path.realpath(os.path.join(os.path.expanduser("~"), "Library"))   # the self-tests' stand-in, never for the owner's files
    if os.environ.get("TF_RUNNING_IDS") is not None and files and not any(os.path.realpath(f).startswith(lib + os.sep) for f in files):
        return [i for i in ids if i in os.environ["TF_RUNNING_IDS"].split()], None
    if not ids:
        return [], None
    tool = shutil.which("lsappinfo")
    if not tool:
        return [], "cannot tell whether the app runs (no lsappinfo on this machine)"
    out = []
    for i in ids:
        try:
            r = subprocess.run([tool, "find", f"bundleid={i}"], stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=10)
        except Exception:
            return [], "cannot tell whether the app runs (lsappinfo did not answer)"
        if r.returncode != 0:
            return [], "cannot tell whether the app runs (lsappinfo failed)"
        if r.stdout.strip():
            out.append(i)
    return out, None


def keep_settings(tree):
    # Chatur TF-067 (29 Dec 2026): a stop whose app had not quit left the put-back pending, and the next start stopped on
    # "previous settings restoration unresolved", hidden, read as a failed build. Now it is done first when no copy of
    # those apps runs; when one runs, or it fails, the start stops and says so (tf-verify-boot.sh: kind=settings-pending).
    if os.path.isfile(os.path.join(KEEP, "kept.json")):   # main() puts them back first; never written over
        raise ValueError("the settings the last run changed are still to be put back")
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
    return put_back()[0]


def put_back():
    """Each setting the run changed is written back as it was. Prints key names, never a value. -> (exit, why).
    Never while a copy of the app runs (it would write them again, or lose what it writes): checked before each file and
    again just before it is written. Refused, the settings as they are then are kept beside the backup (after-<n>.plist)
    and the closing check lists the put-back as pending; a later put-back writes back only the settings that still read
    as the run left them, so a change made after the run ended is kept and named (Chatur TF-067, 29 Dec 2026)."""
    try:
        kept = json.load(open(os.path.join(KEEP, "kept.json")))
    except FileNotFoundError:
        return 0, ""
    except (OSError, ValueError):
        save(records() + [{"path": KEEP, "why": "settings backup unreadable"}])
        return 1, "the settings backup cannot be read"
    failed = []
    first(kept)
    for n, k in enumerate(kept):
        runs, unknown = running(kept_ids([k]), [k.get("file", "")])
        if runs or unknown:
            return pending(kept, unknown or f"{', '.join(runs)} is running; quit it, then start again (nothing was written)")
        try:
            with open(k["copy"], "rb") as fh:
                was = plistlib.load(fh)
            after = None
            if k.get("after"):
                with open(k["after"], "rb") as fh:
                    after = plistlib.load(fh)
        except Exception:
            failed.append({"path": k["file"], "why": "settings backup unreadable"})
            continue
        now_ = read_settings(k["file"])
        if now_ is None:
            failed.append({"path": k["file"], "why": "cannot check restored settings"})
            continue
        if now_ == was:   # as it was, whoever put it back
            continue
        if k.get("after_missing") or after is None:
            failed.append({"path": k["file"], "why": "the settings as the run left them could not be read, so a change made since cannot be told apart; set them back by hand"})
            continue
        differs = lambda a, b, x: a.get(x, None) != b.get(x, None) or (x in a) != (x in b)
        diff = sorted(x for x in set(was) | set(now_) if differs(was, now_, x))
        since = [x for x in diff if after is not None and differs(now_, after, x)]   # changed after the run ended: kept
        back = [x for x in diff if x not in since]
        want = dict(now_)
        for x in back:
            if x in was:
                want[x] = was[x]
            else:
                want.pop(x, None)
        runs, unknown = running(kept_ids([k]), [k["file"]])   # once more, just before writing
        if runs or unknown:
            return pending(kept, unknown or f"{', '.join(runs)} is running; quit it, then start again (nothing was written)")
        copy = k["copy"]
        if since:
            copy = os.path.join(KEEP, f"want-{n}.plist")
            with open(copy, "wb") as fh:
                plistlib.dump(want, fh)
        try:
            if back:
                write_settings(k["file"], want, [x for x in back if x not in was], copy)
        except Exception:
            pass
        ok = read_settings(k["file"]) == want
        print(("SETTINGS put back " if ok else "SETTINGS NOT put back ") + f"{len(back)} setting(s) the run changed in {k['file']}: {', '.join(back[:8])}"
              + (f"; {len(since)} changed after the run ended were left as they are: {', '.join(since[:8])}" if since else ""))
        if not ok:
            failed.append({"path": k["file"], "files": len(back), "found": now(),
                           "why": f"{len(back)} setting(s) the run changed could not be put back ({', '.join(back[:8])}); set them back by hand"})
    if failed:
        save(records() + failed)
        return 1, "; ".join(f"{f['path']}: {f['why']}" for f in failed)[:400]
    # an earlier put-back of these files that failed, or waited, is resolved now: it no longer holds the closing check
    done = {k.get("file") for k in kept} | {KEEP}
    old = records()
    if any(w.get("why") and w.get("path") in done for w in old):
        save([w for w in old if not (w.get("why") and w.get("path") in done)])
    shutil.rmtree(KEEP, ignore_errors=True)
    return 0, ""


def first(kept):
    """each file's state as the run left it, before any backup is opened or anything written; the first look only (a later
    one may hold the owner's edits); unreadable, or missed by a pass that was cut off (its mark is left), is marked so"""
    mark, cut = os.path.join(KEEP, "capturing"), os.path.exists(os.path.join(KEEP, "capturing"))
    open(mark, "w").close()
    for n, k in enumerate(kept):
        if not (k.get("after") or k.get("after_missing")):
            got = None if cut else read_settings(k.get("file", ""))
            k["after_missing"] = got is None
            if got is not None:
                k["after"] = os.path.join(KEEP, f"after-{n}.plist")
                with open(k["after"], "wb") as fh:
                    plistlib.dump(got, fh)
    json.dump(kept, open(os.path.join(KEEP, "kept.json"), "w"))
    os.remove(mark)


def pending(kept, why):
    """a put-back that may not run now: the settings as they are kept beside the backup, the closing check told"""
    first(kept)
    if not any(w.get("path") == KEEP and w.get("why") for w in records()):
        save(records() + [{"path": KEEP, "found": now(), "why": f"settings put-back pending ({why}); the next start of the head puts them back"}])
    print(f"SETTINGS NOT put back: {why}")
    return 2, why


def main(argv):
    cmd = argv[1] if len(argv) > 1 else ""
    if cmd in ("create", "bind"):
        return profile(cmd, argv[2:])
    if cmd == "snapshot":
        project = argv[2] if len(argv) > 2 else ""
        records()  # refuse to start a second watch over unreadable evidence
        if os.path.isfile(os.path.join(KEEP, "kept.json")):   # Chatur TF-067: the last run's put-back first
            code, why = put_back()
            if code != 0:
                print(f"NOT-STARTED the settings the last run changed are still to be put back: {why}", file=sys.stderr)
                return 2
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
        if not isinstance(before,dict) or not isinstance(before.get("tree"),dict):
            raise ValueError()
    except FileNotFoundError:
        return 0
    except (OSError, ValueError):
        save(records() + [{"path": STATE, "why": "cannot check: the watch could not be read"}])
        return 1
    after, found, ids, left = scan(before.get("project") or ""), [], installed_ids(), 0
    for top, files in after.items():
        old = before["tree"].get(top)
        changed = [f for f, v in files.items() if old is None or old.get(f) != v]
        left += len([f for f in changed if theirs(top, f, ids)])
        changed = [f for f in changed if not theirs(top, f, ids)]
        if changed:
            found.append({"path": top, "files": len(changed), "new_folder": old is None, "found": now()})
    kept = records()
    seal(kept)
    for f in found:
        f["run"] = run()
        if not any(w["path"] == f["path"] and w.get("created") and w.get("run") == run() for w in kept):
            kept.append(f)
    save(kept)
    os.remove(STATE)
    if left:
        print(f"KEPT {left} file(s) of the installed copy's settings file and cache changed and were left alone (a test build keeps the app's own id)")
    if not found:
        return 0
    for f in found:
        print(f"OUTSIDE the app under test wrote {f['files']} file(s) in {f['path']}" + (" (new path, creator unknown)" if f["new_folder"] else "")
              + " — its test profile's data belongs inside the project: start it with arguments that point there (Verify:Launch:Arguments)")
    return 0


def run():
    if os.getenv("TF_RUN_ID"):
        return os.environ["TF_RUN_ID"]
    try:
        return json.load(open(".tfcore/.session/phase.json"))["started"]
    except (OSError, ValueError, KeyError):
        return ""


def records():
    if os.path.islink(OUT):
        raise ValueError("unreadable watch")
    try:
        items = json.load(open(OUT))
    except FileNotFoundError:
        return []
    if not isinstance(items, list) or not all(isinstance(x, dict) and x.get("path") for x in items):
        raise ValueError("unreadable watch")
    return items


def save(items):
    with tempfile.NamedTemporaryFile(mode="w", dir=os.path.dirname(OUT), delete=False) as f:
        json.dump(items, f, indent=1)
    os.replace(f.name, OUT)


def identity(s):
    return [s.st_dev, s.st_ino, getattr(s, "st_birthtime", None)]


def manifest(path):
    result = {}
    def visit(fd, prefix):
        for name in os.listdir(fd):
            key = prefix + name
            s = os.stat(name, dir_fd=fd, follow_symlinks=False)
            if stat.S_ISLNK(s.st_mode):
                raise ValueError("a link: left as it is")
            if len(result) >= CAP or not (stat.S_ISDIR(s.st_mode) or stat.S_ISREG(s.st_mode)):
                raise OSError()
            child = os.open(name, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd)
            try:
                if not os.path.samestat(s, os.fstat(child)):
                    raise OSError()
                if stat.S_ISDIR(s.st_mode):
                    result[key] = [identity(s), "folder"]
                    visit(child, key + "/")
                else:
                    if s.st_nlink != 1:
                        raise ValueError("a link: left as it is")
                    h = hashlib.sha256()
                    for chunk in iter(lambda: os.read(child, 65536), b""):
                        h.update(chunk)
                    result[key] = [identity(s), "file", s.st_size, h.hexdigest(), s.st_ctime_ns]
            finally:
                os.close(child)
    fd = os.open(path, os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        visit(fd, "")
        return identity(os.fstat(fd)), result
    finally:
        os.close(fd)


def copies(exe):
    lines = subprocess.check_output(["ps", "-axo", "pid=,command="], text=True).splitlines()
    return [(int(pid), cmd) for pid, cmd in (line.split(None, 1) for line in lines if line.strip())
            if cmd.startswith(exe + " ") or cmd == exe]


def profile(cmd, args):
    """Create only an explicitly named private folder. No inference from a new path."""
    items = records()
    if cmd == "create":
        paths = []
        for i, a in enumerate(args):
            for flag in ("--profile", "--user-data-dir", "--profile-dir"):
                if a == flag or a.startswith(flag + "="):
                    paths.append(args[i+1] if a == flag else a.split("=", 1)[1])
        if not paths:
            return
        rid = run()
        if len(paths) != 1 or not rid or rid not in os.path.basename(paths[0]):
            raise ValueError("name one unique profile including this run's id")
        p = os.path.abspath(paths[0])
        inside = os.path.commonpath([p, ROOT]) == ROOT
        if os.path.realpath(p) != p or (not inside and os.path.dirname(p) not in parents()) or "Preferences" in p.split(os.sep):
            raise ValueError("use a private profile inside the project")
        if any(x["path"] == p for x in items):
            raise ValueError("earlier profile record")
        os.mkdir(p, 0o700)
        if inside:
            print("Unique profile inside the project:", p)
            return
        save(items + [dict(path=p, run=rid, created=identity(os.lstat(p)), new_folder=True, type="folder")])
        print("Private outside profile:", p)
    else:
        pid, exe = args
        for w in items:
            if w.get("created") and w.get("run") == run() and not w.get("pid"):
                seen = copies(exe)
                w.update(pid=int(pid), exe=exe, exclusive=len(seen)==1 and seen[0][0]==int(pid)
                         and re.search(r" --(?:profile|profile-dir|user-data-dir)(?:=| )"+re.escape(w["path"])+r"(?: |$)", seen[0][1]) is not None)
        save(items)


def seal(items):
    for w in items:
        if w.get("created") and w.get("run") == run() and "manifest" not in w:
            try:
                if not w.get("exclusive") or [p for p, _ in copies(w["exe"])] != [w["pid"]]:
                    w["exclusive"] = False
                    continue
                w["checked"], w["manifest"] = manifest(w["path"])
            except (OSError, ValueError, KeyError):
                w["exclusive"] = False


def review(w, remove):
    p, rid = w["path"], w["run"]
    if not (w.get("exclusive") is True and w.get("pid") and w.get("exe")):
        return "ownership uncertain: another copy of the app ran during the run"
    if (w.get("type") != "folder" or not rid or rid not in os.path.basename(p) or
            os.path.dirname(p) not in parents() or os.path.realpath(p) != p or not w.get("new_folder")):
        return "no record of this run making it"
    if copies(w["exe"]):
        return "ownership uncertain: app still running"
    try:
        folder, files = manifest(p)
    except ValueError as e:
        return str(e)
    old = w["manifest"]
    if folder != w["created"] or folder != w["checked"]:
        return "replaced since the check"
    if files.keys() - old.keys():
        return "a file added since the check"
    if any(k not in files or files[k][:2] != v[:2] for k,v in old.items()):
        return "replaced since the check"
    if files != old:
        return "changed in place since the check"
    if not remove:
        return "confirmed leftover: explicit cleanup required"
    # Delete just the checked entries, never recursively delete unexpected arrivals.
    def empty(fd, prefix):
        for name in os.listdir(fd):
            key = prefix + name
            s = os.stat(name, dir_fd=fd, follow_symlinks=False)
            if identity(s) != files[key][0]:
                raise OSError()
            if stat.S_ISDIR(s.st_mode):
                child = os.open(name, os.O_DIRECTORY | os.O_NOFOLLOW, dir_fd=fd)
                try:
                    empty(child, key + "/")
                finally:
                    os.close(child)
                os.rmdir(name, dir_fd=fd)
            elif s.st_ctime_ns == files[key][-1]:
                os.unlink(name, dir_fd=fd)
            else:
                raise OSError()
    fd = os.open(p, os.O_DIRECTORY | os.O_NOFOLLOW)
    try:
        if identity(os.fstat(fd)) != folder:
            raise OSError()
        empty(fd, "")
        if identity(os.lstat(p)) == folder:
            os.rmdir(p)
        else:
            raise OSError()
    finally:
        os.close(fd)
    return ""


if __name__ == "__main__":
    sys.exit(main(sys.argv))

