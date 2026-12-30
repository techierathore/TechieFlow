#!/usr/bin/env python3
"""tf-resources.py — every database, container, credential entry and folder a test makes is recorded when it is
made and removed when the run ends (owner, 30 Nov 2026, rule j). Run through tf-resources.sh:

    tf-resources.sh [--root <project>] [--app <App>] new-db [<purpose>]   prints a fresh test database name, recorded
    tf-resources.sh record <db|container|credential|folder> <name>         records something a test made
    tf-resources.sh cleanup [--quiet]   removes everything recorded that is still there; exit 1 while anything is left
    tf-resources.sh left                prints what is left; exit 1 if anything is
    tf-resources.sh orphans [<App>]     lists every database on the test server this project's tests made and left
    tf-resources.sh record prefs <bundle id>  a test, BEFORE it starts a throw-away Mac app of its own (Chatur TF-068)
    tf-resources.sh cleanup --prefs     the same, and those apps' settings files, on the proof tf_prefs.py names
    tf-resources.sh forget <kind> <name>  a person's call: marks one removed by hand, touches nothing
    tf-resources.sh stop-gate           the Stop hook's closing check (guard-status-html.sh)
    tf-resources.sh snapshot            the test server's databases as a run starts (tf-phase.sh start), so the closing
                                        check names a database a test made under any name, recorded or not

WHY. AstroLyfe's run of 29 Nov left four databases in the owner's PostgreSQL (two verify and two test
databases); TechieBlog left fxd_techieblog (since 27 Oct) and Lekhak a fixed test database (since 3 Nov, named
in its tests). Each test cleaned up after itself only when it ended well.

THE LEDGER is tests/.artifacts/resources.jsonl, one JSON object per line, appended to; test code in any language
may append its own line, the same shape this script writes:
    {"kind":"db","name":"tft_myapp_20261130101500_a1b2","made":"2026-11-30T10:15:00Z","run":""}
kind is db, container, credential, folder or prefs (a bundle id; "absent": true when no settings file was there as it was
recorded); made is UTC; run may be empty. A removal is a later line with
"removed" in place of "made". When nothing is left the ledger's lines move to resources.history.jsonl.

WHAT IS REMOVED, AND HOW. Only what the ledger names; nothing else is ever touched.
  db          DROP DATABASE through the engine's own client (tf-db-common.py finds it, the Windows one too on WSL),
              and only a name this framework makes, <Verify:Db:TestPrefix><UTC yyyymmddHHMMSS>_<4 hex>; any other
              name is refused and stays listed. sqlite: the file, when it is inside the project.
  container   docker rm -f
  credential  Windows Credential Manager (cmdkey.exe /delete:, from WSL too), else the Mac keychain
              (security delete-generic-password -s), else the Linux secret service (secret-tool clear service)
  folder      only a folder inside the project, never the project itself, .git or .tfcore
  prefs       a throw-away test app's macOS settings file: only `cleanup --prefs`, typed on purpose (tf_prefs.py)
Every client call has a time limit and reads no input, so an unattended run cannot hang on a prompt. No password,
key or connection string is printed. Python 3 standard library only.
"""
import datetime
import importlib.util
import json
import os
import re
import secrets
import shutil
import subprocess
import sys

_spec = importlib.util.spec_from_file_location("tf_db_common", os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                                            "tf-db-common.py"))
C = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C)
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
try:
    import tf_prefs  # noqa: E402  (Chatur TF-068; a fixture that copies this file alone has no prefs kind)
except ImportError:
    tf_prefs = None
KINDS = ("db", "container", "credential", "folder", "prefs")
BASELINE = os.path.join("tests", ".artifacts", "resources-baseline.json")
OUTSIDE = os.path.join("tests", ".artifacts", "outside-writes.json")


def outside_writes(root):
    try:
        path = os.path.join(root, OUTSIDE)
        if os.path.islink(path):
            raise ValueError()
        w = json.load(open(path, encoding="utf-8"))
        if not isinstance(w, list) or not all(isinstance(x, dict) and isinstance(x.get("path"), str) and x["path"]
                and "\0" not in x["path"] and isinstance(x.get("why",""),str)
                and isinstance(x.get("new_folder",False),bool) for x in w):
            raise ValueError()
        return w
    except FileNotFoundError:
        return []
    except (OSError, ValueError):
        return [{"path": OUTSIDE, "why": "cannot check: the watch could not be read", "invalid": True}]


def baseline(root):
    try:
        b = json.load(open(os.path.join(root, BASELINE), encoding="utf-8"))
        return b if isinstance(b, dict) and isinstance(b.get("dbs"), list) else None
    except (OSError, ValueError):
        return None


def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def run_id(root):
    if os.environ.get("TF_RUN_ID"):
        return os.environ["TF_RUN_ID"]
    try:
        with open(os.path.join(root, ".tfcore", ".session", "phase.json"), encoding="utf-8") as fh:
            m = re.search(r'"started":"([^"]*)"', fh.read())
            return m.group(1) if m else ""
    except OSError:
        return ""


class Ledger:
    def __init__(self, proj):
        self.proj, self.path = proj, proj.ledger()

    def lines(self):
        out = []
        try:
            with open(self.path, encoding="utf-8", errors="replace") as fh:
                for raw in fh:
                    try:
                        r = json.loads(raw)
                    except ValueError:
                        continue
                    if isinstance(r, dict) and r.get("kind") in KINDS and r.get("name"):
                        out.append(r)
        except OSError:
            pass
        return out

    def outstanding(self):
        """[(kind, name, made record)] recorded and not yet removed, in the order made."""
        state = {}
        for r in self.lines():
            key = (r["kind"], str(r["name"]))
            if "removed" in r:
                state.pop(key, None)
            elif key not in state:
                state[key] = r
        return [(k[0], k[1], r) for k, r in state.items()]

    def append(self, rec):
        os.makedirs(os.path.dirname(self.path), exist_ok=True)
        with open(self.path, "a", encoding="utf-8") as fh:
            fh.write(C.jdump(rec) + "\n")

    def settle(self):
        """Nothing left: the lines move to the history file, so the next start finds no ledger at all."""
        if self.outstanding() or not os.path.isfile(self.path):
            return
        hist = os.path.join(os.path.dirname(self.path), "resources.history.jsonl")
        try:
            with open(self.path, encoding="utf-8", errors="replace") as src, open(hist, "a", encoding="utf-8") as dst:
                dst.write(src.read())
            os.remove(self.path)
        except OSError:
            pass


def inside(root, name):
    """The real path of a folder or file the ledger names, when it is inside the project and not a protected
    part of it; else None."""
    real_root = os.path.realpath(root)
    p = os.path.realpath(name if os.path.isabs(name) else os.path.join(root, name))
    if not p.startswith(real_root + os.sep):
        return None
    top = os.path.relpath(p, real_root).split(os.sep)[0]
    return None if top in (".git", ".tfcore") else p


def tool(*names):
    for n in names:
        hit = shutil.which(n) or (n if os.path.isabs(n) and os.path.isfile(n) else None)
        if hit:
            return hit
    return None


def call(argv, timeout=30):
    try:
        r = subprocess.run(argv, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=timeout)
        return r.returncode, (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return 124, f"took over {timeout}s"
    except OSError as x:
        return 127, str(x)


class Remover:
    """Knows whether a recorded thing is still there, and removes it. Each answer: (state, detail), where state is
    removed, gone (already not there), refused or failed."""

    def __init__(self, proj):
        self.proj = proj
        self.client = C.Client(proj) if proj.engine in C.CLIENT else None
        self._dbs = None

    def server_dbs(self):
        """-> (names or None, why not)"""
        if self._dbs is None:
            if not self.client or not self.client.ok():
                self._dbs = (None, self.client.why if self.client else f"engine {self.proj.engine or '(none)'} has no server")
            else:
                self._dbs = self.client.databases()
        return self._dbs

    def present(self, kind, name):
        """True, False, or None when it cannot be told."""
        if kind == "folder" or (kind == "db" and self.proj.engine == "sqlite"):
            p = inside(self.proj.root, name)
            return None if p is None else os.path.exists(p)
        if kind == "db":
            dbs, _ = self.server_dbs()
            return None if dbs is None else name in dbs
        if kind == "prefs":
            return os.path.lexists(tf_prefs.prefs_file(name)) if tf_prefs else None
        return None

    def remove(self, kind, name):
        if kind == "db" and self.proj.engine == "sqlite":
            return self._remove_path(name, files=True)
        if kind == "db":
            dbs, why = self.server_dbs()
            if dbs is None:
                return "failed", f"cannot reach the test server: {why}"
            if name not in dbs:
                return "gone", "not on the test server"
            if not self.proj.is_framework_name(name):
                return "refused", (f"not a name this framework makes ({self.proj.prefix}<yyyymmddHHMMSS>_<4 hex>); "
                                   "left as it is")
            done, err = self.client.drop(name)
            return ("removed", "dropped") if done else ("failed", err or "the drop failed")
        if kind == "folder":
            return self._remove_path(name, files=False)
        if kind == "container":
            docker = tool("docker", "docker.exe")
            if not docker:
                return "failed", "docker is not on PATH"
            rc, _ = call([docker, "inspect", "--format", "{{.Name}}", name])
            if rc != 0:
                return "gone", "no such container"
            rc, out = call([docker, "rm", "-f", name], timeout=60)
            return ("removed", "docker rm -f") if rc == 0 else ("failed", out[:200])
        return self._remove_credential(name)

    def _remove_path(self, name, files):
        p = inside(self.proj.root, name)
        if p is None:
            return "refused", "not inside the project (or the project itself, .git or .tfcore); left as it is"
        if not os.path.exists(p):
            return "gone", "not there"
        try:
            if os.path.isdir(p) and not os.path.islink(p):
                shutil.rmtree(p)
            else:
                os.remove(p)
            if files:
                for extra in ("-wal", "-shm", "-journal"):
                    if os.path.exists(p + extra):
                        os.remove(p + extra)
            return "removed", "deleted"
        except OSError as x:
            return "failed", str(x)[:200]

    def _remove_credential(self, name):
        cmdkey = tool("cmdkey.exe", "/mnt/c/Windows/System32/cmdkey.exe", "cmdkey")
        if cmdkey:
            rc, out = call([cmdkey, f"/delete:{name}"])
            if rc == 0 and not re.search(r"(?i)not found|cannot find", out):
                return "removed", "Credential Manager"
            return ("gone", "not in Credential Manager") if re.search(r"(?i)not found|cannot find|1168", out) \
                else ("failed", out[:200])
        if sys.platform == "darwin" and tool("security"):
            rc, out = call(["security", "delete-generic-password", "-s", name])
            return ("removed", "keychain") if rc == 0 else ("gone", "not in the keychain") if rc == 44 \
                else ("failed", f"security exited {rc}")
        if tool("secret-tool"):
            rc, out = call(["secret-tool", "clear", "service", name])
            return ("removed", "secret service") if rc == 0 else ("failed", out[:200])
        return "failed", "no credential store tool found (cmdkey.exe, security, secret-tool)"


def names(proj):
    return (proj.app or "", os.path.basename(proj.root))


def drop_outside(root, path):
    """the watch's entries for a file removed on proof; an entry that holds a reason (a failed put-back) stays"""
    records = outside_writes(root)
    if any(w.get("invalid") for w in records):
        return
    keep = [w for w in records if w.get("path") != path or w.get("why")]
    if len(keep) != len(records):
        json.dump(keep, open(os.path.join(root, OUTSIDE), "w", encoding="utf-8"), indent=1)


def outside_reason(root, w, remove=False):
    p = w["path"]
    if w.get("why"):
        return w["why"]
    if "Preferences" in p.split(os.sep) or p.endswith(".plist"):
        return "shared preferences: never cleared"
    if os.path.islink(p):
        return "a link: left as it is"
    if not w.get("run"):
        return "no record of this run making it"
    if w["run"] != run_id(root):
        return "from an earlier run"
    if not w.get("created"):
        return "no direct evidence this run made it: a new path seen while one copy ran proves nothing"
    try:
        spec = importlib.util.spec_from_file_location("tf_profile_watch", os.path.join(os.path.dirname(os.path.abspath(__file__)), "tf-profile-watch.py"))
        pw = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(pw)
        return pw.review(w, remove)
    except Exception:
        return "cannot check: the watch could not be read"


def cleanup(proj, quiet=False, say=print, prefs=False):
    """-> list of the things still left after trying, as printable lines."""
    led, rem = Ledger(proj), Remover(proj)
    left, counts = [], {"removed": 0, "gone": 0}
    for kind, name, rec in led.outstanding():   # Chatur TF-068: before the watch's entries, which name the same file
        if kind != "prefs" or not prefs or not tf_prefs:
            continue
        recs = [r for r in led.lines() if r.get("kind") == "prefs" and r.get("name") == name and "made" in r]
        state, detail = tf_prefs.remove(proj.root, names(proj), name, recs, run_id(proj.root))
        if state in counts or state == "kept":
            counts[state] = counts.get(state, 0) + (state != "kept")
            led.append({"kind": kind, "name": name, "removed": now(), "how": state if state != "kept" else "left alone", "run": run_id(proj.root)})
            if state == "removed":
                drop_outside(proj.root, tf_prefs.prefs_file(name))
            say(f"{state if state != 'kept' else 'LEFT ALONE'} prefs {name} ({detail})")
        else:
            left.append(f"prefs {name} — {state.upper()}: {detail}")
            say(f"{state.upper()} prefs {name} — {detail}")
    if not quiet:  # phase startup and stop-gate both use quiet cleanup
        for w in outside_writes(proj.root):
            reason = outside_reason(proj.root, w, True)
            if not reason:
                counts["removed"] += 1
                say(f"removed outside {w['path']}")
            else:
                say(f"LEFT outside {w['path']} — {reason}")
                if w.get("why") or reason.startswith("cannot check") or (w.get("created") or not w.get("new_folder")) and os.path.lexists(w["path"]):
                    left.append(reason)
    for kind, name, rec in led.outstanding():
        if kind == "prefs":
            continue
        state, detail = rem.remove(kind, name)
        if state in counts:
            counts[state] += 1
            led.append({"kind": kind, "name": name, "removed": now(), "how": state, "run": run_id(proj.root)})
            if not quiet or state == "removed":
                say(f"{state} {kind} {name} ({detail})")
        else:
            left.append(f"{kind} {name} — {state.upper()}: {detail} (recorded {rec.get('made', '?')})")
            say(f"{state.upper()} {kind} {name} — {detail}")
    led.settle()
    if not quiet or counts["removed"] or left:
        say(f"tf-resources: cleanup — {counts['removed']} removed, {counts['gone']} already gone, {len(left)} left")
    return left


def left_lines(proj):
    led, rem = Ledger(proj), Remover(proj)
    out, mine = [], set()
    for kind, name, rec in led.outstanding():
        mine.add((kind, name))
        if rem.present(kind, name) is False:
            continue
        out.append(f"{kind} {name} — recorded {rec.get('made', '?')} and not removed"
                   + (" (bash .tfcore/utils/tf-resources.sh cleanup --prefs removes it on its proof)" if kind == "prefs" else ""))
    notes = []
    if proj.engine in C.CLIENT and proj.server:
        dbs, why = rem.server_dbs()
        if dbs is None:
            notes.append(f"could not list the test server's databases: {why}")
        for d in dbs or []:
            if d.lower().startswith(proj.prefix.lower()) and ("db", d) not in mine:
                out.append(f"db {d} — on the test server with this project's test prefix, not in the ledger "
                           f"(to have it dropped: tf-resources.sh record db {d}, then tf-resources.sh cleanup)")
        # a database new since this run began, under any name: a test made it outside the framework's names, so it is
        # never dropped here; a person drops it, then `forget db <name>` (owner, 30 Nov 2026: rule j, any name)
        b = baseline(proj.root)
        if b is not None and dbs is not None:
            known = {x.lower() for x in b.get("dbs", []) + b.get("accepted", [])} | proj.owners
            for d in dbs:
                if d.lower() not in known and not d.lower().startswith(proj.prefix.lower()) and ("db", d) not in mine:
                    out.append(f"db {d} — new on the test server since this run began ({b.get('made', '?')}), under a name "
                               f"the framework does not make: a test made it; drop it by hand, then tf-resources.sh forget db {d}")
    # what the app under test wrote outside the project while the framework ran it (tf-profile-watch.py, rule c)
    for w in outside_writes(proj.root):
        if w.get("why"):   # a setting of the installed copy the run changed and could not put back (tf-profile-watch.py)
            out.append(f"outside {w.get('path')} — {w['why']}, then tf-resources.sh forget outside \"{w.get('path')}\"")
            continue
        if w.get("new_folder") is True:
            try:
                os.lstat(w["path"])
            except FileNotFoundError:
                continue
            except OSError:
                out.append("cannot check: the watch could not be read")
                continue
            reason = outside_reason(proj.root, w)
            (out if w.get("created") or reason.startswith("cannot check") else notes).append(f"outside {w['path']} — {reason}")
            continue
        out.append(f"outside {w.get('path')} — the app under test wrote {w.get('files')} file(s) there ({w.get('found', '?')}); "
                   f"its test profile belongs inside the project (Verify:Launch:Arguments). Once it is moved: "
                   f"tf-resources.sh forget outside \"{w.get('path')}\"")
    return out, notes


def orphans(proj):
    rem = Remover(proj)
    dbs, why = rem.server_dbs()
    if dbs is None:
        print(f"tf-resources: orphans — cannot list the test server's databases: {why}")
        print("  set Verify:Db:Engine and Verify:Db:Server (the test server's maintenance database) in "
              "tests/verify/testsettings.Local.json, and have the engine's client installed")
        return 2
    app = proj.app.lower()
    mentioned = {n.lower(): f"{os.path.relpath(p, proj.root)}:{no}" for p, no, n in C.fixed_test_names(proj)}
    found = []
    for d in sorted(dbs, key=str.lower):
        low = d.lower()
        if low in proj.owners:
            continue
        if low.startswith(proj.prefix.lower()):
            found.append((d, f"carries the test prefix {proj.prefix}"))
        elif app and app in low and C.TEST_LOOKING.search(d):
            found.append((d, f"a test-looking name with the app's name ({proj.app})"))
        elif low in mentioned:
            found.append((d, f"the project's test code names it ({mentioned[low]})"))
    print(f"tf-resources: orphans — {proj.app} — {len(dbs)} database(s) on the test server, {len(found)} made by "
          f"this project's tests and left (the owner's: {', '.join(sorted(proj.owners))}, never listed)")
    for d, w in found:
        print(f"ORPHAN {d} — {w}")
    q = {"postgres": '"{n}"', "sqlserver": "[{n}]", "mysql": "`{n}`"}.get(proj.engine, "{n}")
    if found:
        print(f"Nothing was dropped. To drop one, one at a time, run on the test server with the engine's own client: "
              f"DROP DATABASE {q.format(n=found[0][0])};")
    return 0


def main(argv):
    args = argv[1:]
    opts = {}
    for flag in ("--root", "--app"):
        if flag in args:
            i = args.index(flag)
            opts[flag] = args[i + 1] if i + 1 < len(args) else ""
            del args[i:i + 2]
    quiet, prefs = "--quiet" in args, "--prefs" in args
    args = [a for a in args if a not in ("--quiet", "--prefs")]
    if not args or args[0] in ("-h", "--help"):
        print(__doc__)
        return 0 if args else 3
    cmd, rest = args[0], args[1:]
    root = os.path.abspath(opts.get("--root") or os.environ.get("TF_PROJECT_DIR") or os.getcwd())
    app = opts.get("--app") or (rest[0] if cmd == "orphans" and rest else None)
    proj = C.Project(root, app)
    led = Ledger(proj)
    if cmd == "new-db":
        stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%d%H%M%S")
        name = f"{proj.prefix}{stamp}_{secrets.token_hex(2)}"
        rec = {"kind": "db", "name": name, "made": now(), "run": run_id(root)}
        if rest:
            rec["purpose"] = " ".join(rest)
        led.append(rec)
        print(name)
        return 0
    if cmd == "record" and len(rest) >= 2:
        if rest[0] not in KINDS:
            print(f"tf-resources: kind must be one of {', '.join(KINDS)}", file=sys.stderr)
            return 3
        if rest[0] == "folder" and inside(root, rest[1]) is None:
            print(f"tf-resources: {rest[1]} is not inside the project; a test makes its folders inside it",
                  file=sys.stderr)
            return 3
        if rest[0] == "prefs" and (not tf_prefs or not tf_prefs.own_id(names(proj), rest[1])):
            print(f"tf-resources: {rest[1]} is not an id of this project's ({os.path.basename(root)}); only a test app of the "
                  "project's own is recorded", file=sys.stderr)
            return 3
        rec = {"kind": rest[0], "name": rest[1], "made": now(), "run": run_id(root)}
        if rest[0] == "prefs":
            rec.update(tf_prefs.record(rest[1]))   # the proof: no such file before the test started its app
        led.append(rec)
        return 0
    if cmd == "forget" and len(rest) >= 2 and rest[0] == "outside":
        records = outside_writes(root)
        if any(w.get("invalid") for w in records):
            return 2
        keep = [w for w in records if w.get("path") != rest[1]]
        json.dump(keep, open(os.path.join(root, OUTSIDE), "w", encoding="utf-8"), indent=1)
        print(f"tf-resources: {rest[1]} no longer listed; nothing was touched")
        return 0
    if cmd == "forget" and len(rest) >= 2:
        b = baseline(root)
        if rest[0] == "db" and b is not None:   # dropped by hand: no longer named as new since the run began
            b["accepted"] = sorted(set(b.get("accepted", [])) | {rest[1]})
            json.dump(b, open(os.path.join(root, BASELINE), "w", encoding="utf-8"))
        led.append({"kind": rest[0], "name": rest[1], "removed": now(), "how": "forgotten", "run": run_id(root)})
        print(f"tf-resources: {rest[0]} {rest[1]} marked removed by hand; nothing was touched")
        led.settle()
        return 0
    if cmd == "cleanup":
        return 1 if cleanup(proj, quiet, prefs=prefs and not quiet) else 0
    if cmd == "left":
        out, notes = left_lines(proj)
        for n in notes:
            print(f"note: {n}")
        for line in out:
            print(f"LEFT {line}")
        if not out:
            print("tf-resources: nothing a test made is left")
        return 1 if out else 0
    if cmd == "orphans":
        return orphans(proj)
    if cmd == "stop-gate":
        return stop_gate(proj, led)
    if cmd == "snapshot":
        if proj.engine not in C.CLIENT or not proj.server:
            return 0
        dbs, why = Remover(proj).server_dbs()
        if dbs is None:
            print(f"tf-resources: no snapshot of the test server ({why})")
            return 0
        os.makedirs(os.path.dirname(os.path.join(root, BASELINE)), exist_ok=True)
        json.dump({"made": now(), "dbs": sorted(dbs), "accepted": []}, open(os.path.join(root, BASELINE), "w", encoding="utf-8"))
        return 0
    print(__doc__)
    return 3


def stop_gate(proj, led):
    """The closing check: try cleanup once, then refuse to end the turn while anything a test made is left. A
    second stop of the same turn (stop_hook_active) always passes, so an unattended run cannot loop here."""
    try:
        data = json.loads(os.environ.get("TF_HOOK_INPUT") or "{}")
    except ValueError:
        data = {}
    if isinstance(data, dict) and data.get("stop_hook_active") and not outside_writes(proj.root):
        return 0
    if not os.path.isfile(led.path) and not (proj.engine in C.CLIENT and proj.server) and not outside_writes(proj.root):
        return 0
    tried = []
    cleanup(proj, quiet=True, say=tried.append)
    out, notes = left_lines(proj)
    for note in notes:
        print(f"warning: {note}", file=sys.stderr)
    if not out:
        return 0
    err = sys.stderr
    print("BLOCKED by TechieFlow policy: what this run's tests made is not all removed (owner rule, 30 Nov 2026: "
          "every database, container, credential entry and folder a test makes is removed when the run ends).", file=err)
    for line in out:
        print(f" - LEFT {line}", file=err)
    tried = [t for t in tried if not t.startswith("tf-resources:")]
    if tried:
        print(" Cleanup was tried once: " + "; ".join(tried)[:600], file=err)
    print(" Remove each (bash .tfcore/utils/tf-resources.sh cleanup), or, for one removed by hand, "
          "bash .tfcore/utils/tf-resources.sh forget <kind> <name>; then end the turn.", file=err)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
