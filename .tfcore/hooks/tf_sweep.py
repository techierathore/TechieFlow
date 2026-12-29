#!/usr/bin/env python3
"""tf_sweep.py — the program of .tfcore/hooks/sweep-artifacts.sh (its header says what it does). Run by that hook only;
reads the hook payload from TF_HOOK_INPUT. In a file of its own since 5 Dec 2026, when it outgrew an embedded block."""
import glob, json, os, re, shutil, sys, time, fnmatch

try:
    data = json.loads(os.environ.get("TF_HOOK_INPUT") or "{}")
except Exception:
    data = {}
root = os.environ.get("CLAUDE_PROJECT_DIR") or os.environ.get("TF_PROJECT_DIR") or data.get("cwd") or ""
if not root or not os.path.isdir(os.path.join(root, ".tfcore")):
    raise SystemExit(0)
root = os.path.realpath(root)
DRY = os.environ.get("TF_SWEEP_DRY_RUN") == "1"

# TrBlazeUI TF-007 (7 Dec 2026): the sweep emptied tests/.artifacts/tmp and removed it; TMPDIR still named it and every
# build then failed (MSB1025, "no rung could build"). The run's temporary folder is never removed, and the folder TMPDIR
# names (in this hook's environment or in the run environment file) is made again on every session start it is missing,
# before the throttle. Only a folder inside the project counts.
TEMP_DEFAULT = os.path.join(root, "tests", ".artifacts", "tmp")
def _temp_named():
    vals = [os.environ.get(n) or "" for n in ("TMPDIR", "TMP", "TEMP")]
    try:
        with open(os.path.join(root, ".tfcore", ".session", "run-env.sh"), encoding="utf-8", errors="replace") as fh:
            vals += re.findall(r"(?m)^export (?:TMPDIR|TMP|TEMP)=[\"']?([^\"'\n]+)", fh.read())
    except Exception:
        pass
    out = set()
    for v in vals:
        v = os.path.normpath(v.strip()) if v.strip() else ""
        if v and os.path.isabs(v) and os.path.realpath(v).startswith(root + os.sep) and not os.path.islink(v):
            out.add(os.path.realpath(v))
    return out
TEMP_REMAKE = _temp_named() | ({TEMP_DEFAULT} if os.path.isdir(TEMP_DEFAULT) and not os.path.islink(TEMP_DEFAULT) else set())
TEMP_DIRS = TEMP_REMAKE | {TEMP_DEFAULT}
def remake_temp():
    for d in sorted(TEMP_REMAKE):
        try:
            if not DRY:
                os.makedirs(d, exist_ok=True)
        except Exception:
            pass
remake_temp()

stamp = os.path.join(root, ".tfcore", ".session", "sweep.stamp")
if not DRY and os.environ.get("TF_SWEEP_FORCE") != "1":
    try:
        if time.time() - os.stat(stamp).st_mtime < 3600:
            raise SystemExit(0)
    except FileNotFoundError:
        pass
    try:
        os.makedirs(os.path.dirname(stamp), exist_ok=True)
        with open(stamp, "w") as fh:
            fh.write(time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()) + "\n")
    except Exception:
        pass

# ---- retention -------------------------------------------------------------
def retention_days():
    env = os.environ.get("TF_ARTIFACT_RETENTION_DAYS")
    if env is not None and env.strip() != "":
        try:
            return max(0, int(env))
        except ValueError:
            pass
    try:
        with open(os.path.join(root, ".tfcore", "core-config.yaml"), encoding="utf-8", errors="replace") as fh:
            for line in fh:
                m = re.match(r"^\s*artifactRetentionDays\s*:\s*(\d+)\s*(#.*)?$", line)
                if m:
                    return max(0, int(m.group(1)))
    except Exception:
        pass
    return 7
DAYS = retention_days()
CUTOFF = time.time() - DAYS * 86400
SWEEP_ROOTS = [os.path.join("tests", ".artifacts"), ".verify"]

# ---- what a test names is not litter (Lekhak TF-004) ---------------------------
KEEP_RE = re.compile(r"(?:tests[/\\]+\.artifacts|\.verify)[/\\]+[^'\"`\s)\]},;*?<>|${}+]+")
OUTPUTS = ("tests/.artifacts/verify/", "tests/.artifacts/build/", "tests/.artifacts/test-results",
           "tests/.artifacts/playwright", "tests/.artifacts/regression", "tests/.artifacts/doc-check/")
TEXT_EXT = (".ts", ".js", ".mjs", ".cjs", ".cs", ".py", ".json", ".sh", ".cmd", ".ps1", ".yaml", ".yml", ".txt", ".md")
keep = set()
def scan_refs(fp):
    try:
        if os.path.getsize(fp) > 2 * 1024 * 1024:
            return
        with open(fp, encoding="utf-8", errors="replace") as fh:
            for m in KEEP_RE.finditer(fh.read()):
                k = re.sub(r"/+", "/", m.group(0).replace("\\", "/")).rstrip("/.")
                if k.count("/") >= (2 if k.startswith(".verify/") else 3) and not (k + "/").startswith(OUTPUTS):
                    keep.add(k)
    except Exception:
        pass
tests_dir = os.path.join(root, "tests")
if os.path.isdir(tests_dir) and not os.path.islink(tests_dir):
    for dp, dns, fns in os.walk(tests_dir, followlinks=False):
        dns[:] = [d for d in dns if d not in (".artifacts", "node_modules", "bin", "obj", ".git")]
        for f in fns:
            if f.endswith(TEXT_EXT):
                scan_refs(os.path.join(dp, f))
# Sevak TF-063 (30 Nov 2026): a 2.6 GB model cache under tests/.artifacts/models went in one sweep, and every test that
# needs the model skipped. A cache a run reads is kept: any folder holding a file named .tf-keep, and every path the
# project lists under artifactKeep: in .tfcore/core-config.yaml ("artifactKeep: [tests/.artifacts/cache]"). A folder named
# models directly under either root needs neither (owner, 29 Dec 2026: marking it is not a person's work).
keep.update(r.replace(os.sep, "/") + "/models" for r in SWEEP_ROOTS)
for rel_root in SWEEP_ROOTS:
    for dp, dns, fns in os.walk(os.path.join(root, rel_root), followlinks=False):
        if ".tf-keep" in fns:
            keep.add(os.path.relpath(dp, root).replace(os.sep, "/")); dns[:] = []
try:
    cfg = open(os.path.join(root, ".tfcore", "core-config.yaml"), encoding="utf-8", errors="replace").read()
    m = re.search(r"(?m)^artifactKeep\s*:\s*(\[[^\]\n]*\]|\n(?:\s+-\s*\S[^\n]*\n?)+)", cfg)
    for k in re.findall(r"[\w./-]+", re.sub(r"(?m)^\s+-\s*", " ", m.group(1)) if m else ""):
        if k.startswith(tuple(r + "/" for r in SWEEP_ROOTS)):
            keep.add(k.rstrip("/"))
except Exception:
    pass
kept_n = 0
def kept(fp):
    rel = os.path.relpath(fp, root).replace(os.sep, "/")
    return any(rel == k or rel.startswith(k + "/") for k in keep)
LEGACY_ROOT_GLOBS = ["test-results", "test-results-*", "scripts-*", "playwright-report"]
removed_files = 0
removed_dirs = 0
removed_bytes = 0
legacy = []
def inside(p):
    rp = os.path.realpath(p)
    return rp == root or rp.startswith(root + os.sep)

def rm_file(p):
    global removed_files, removed_bytes
    try:
        sz = os.lstat(p).st_size
        if not DRY:
            os.unlink(p)
        removed_files += 1
        removed_bytes += sz
    except Exception:
        pass

def rm_tree(p):
    """Delete a directory tree. Symlinks are unlinked, never followed."""
    global removed_dirs, removed_bytes, removed_files
    if os.path.islink(p):
        rm_file(p)
        return
    for dp, dns, fns in os.walk(p, topdown=False, followlinks=False):
        for f in fns:
            rm_file(os.path.join(dp, f))
        for d in dns:
            fp = os.path.join(dp, d)
            if os.path.islink(fp):
                rm_file(fp)
            else:
                try:
                    if not DRY:
                        os.rmdir(fp)
                except Exception:
                    pass
    try:
        if not DRY:
            os.rmdir(p)
        removed_dirs += 1
    except Exception:
        pass

# ---- 1. age sweep under the sanctioned roots --------------------------------
# A folder holding .git (a test's own repository) goes whole or stays whole (Chatur TF-037): a .git left
# with HEAD but no objects is no repository to git, which then walks up and writes to the project's own.
def _alive(pid):
    try:
        os.kill(int(pid), 0); return True
    except PermissionError:
        return True
    except Exception:
        return False
def newest(p):
    return max([os.lstat(os.path.join(d, n)).st_mtime for d, ds, fs in os.walk(p) for n in ds + fs] + [0])
def near_keep(u):
    r = os.path.relpath(u, root).replace(os.sep, "/")
    return any(k == r or k.startswith(r + "/") or r.startswith(k + "/") for k in keep)
if DAYS > 0:
    for rel in SWEEP_ROOTS:
        top = os.path.join(root, rel)
        if os.path.islink(top) or not os.path.isdir(top) or not inside(top):
            continue
        # TrStudio TF-021: a build's bin/ or obj/ is one thing too. An unpacked archive (obj/…/onnxruntime.xcframework.zip/)
        # keeps the archive's old dates; the sweep took those files, the build's stamp said they were unpacked, and
        # every Mac build failed MT7091 until the folders were deleted by hand.
        # So is a copy of a project (it holds .tfcore/): rsync keeps the app's old dates, and on 8 Dec the sweep took half of
        # the real-app check's TrStudio copy, its framework scripts and its test host's project file among them.
        units = [d for d, ds, fs in os.walk(top) if d != top and (".git" in ds or ".git" in fs or ".tfcore" in ds or os.path.basename(d) in ("bin", "obj"))]
        units = [u for u in units if not any(u.startswith(v + os.sep) for v in units)]
        for u in units:
            try:
                if newest(u) < CUTOFF and not near_keep(u):
                    rm_tree(u)
            except Exception:
                pass
        # TrStudio TF-019: a running head's copy (verify/run-<port>/) keeps its files' own old dates, and the sweep
        # took portal.js while the host served it. A run-<port> folder is one thing, and never touched while the
        # boot-<port>.json beside it names a process that is alive.
        for u in glob.glob(os.path.join(top, "verify", "run-*")):
            try:
                live = any(_alive(p) for p in json.load(open(os.path.join(os.path.dirname(u), "boot-%s.json" % os.path.basename(u)[4:]))).get("pids", []))
            except Exception:
                live = False
            if not live and newest(u) < CUTOFF and os.lstat(u).st_ctime < CUTOFF and not near_keep(u):
                rm_tree(u)
            else:   # whole or not at all: a half-swept copy is what broke the host
                units.append(u)
        for dp, dns, fns in os.walk(top, topdown=False, followlinks=False):
            if not inside(dp) or any(dp == u or dp.startswith(u + os.sep) for u in units):
                continue
            for f in fns:
                fp = os.path.join(dp, f)
                try:
                    st = os.lstat(fp)
                except Exception:
                    continue
                if st.st_mtime < CUTOFF:
                    if keep and kept(fp):
                        kept_n += 1
                        continue
                    rm_file(fp)
            # remove dirs emptied by this sweep (never the root itself, never the run's temporary folder)
            if dp != top and dp not in TEMP_DIRS:
                try:
                    if not os.listdir(dp):
                        if not DRY:
                            os.rmdir(dp)
                        removed_dirs += 1
                except Exception:
                    pass

# ---- 2. banned repo-root legacy dirs — any age -------------------------------
try:
    for name in os.listdir(root):
        p = os.path.join(root, name)
        if not os.path.isdir(p) or os.path.islink(p):
            continue
        if any(fnmatch.fnmatch(name, g) for g in LEGACY_ROOT_GLOBS) and inside(p):
            legacy.append(name)
            rm_tree(p)
except Exception:
    pass
remake_temp()   # a temporary folder that went as part of a whole unit (it held a .git, or sat under bin/ or obj/)

# ---- summary (stdout -> session context) -------------------------------------
if removed_files or removed_dirs or legacy:
    mb = removed_bytes / (1024 * 1024)
    parts = [f"TechieFlow sweep-artifacts{' (DRY RUN)' if DRY else ''}: removed {removed_files} file(s), "
             f"{removed_dirs} dir(s), {mb:.1f} MB — run material older than {DAYS}d under "
             f"tests/.artifacts/ and .verify/"]
    if legacy:
        parts.append("banned repo-root legacy dirs removed: " + ", ".join(sorted(legacy)))
    if kept_n:
        parts.append(f"kept {kept_n} old file(s) a test names by path (move them to tests/verify/fixtures/)")
    print("; ".join(parts))
elif kept_n:
    print(f"TechieFlow sweep-artifacts: kept {kept_n} file(s) older than {DAYS}d because a test names them by path; "
          "move them to tests/verify/fixtures/")
