#!/usr/bin/env python3
"""tf_guard.py — what an agent's command or file write may do, read by two hooks (owner, 29 Nov 2026).

    TF_HOOK_INPUT='<PreToolUse payload>' python3 .tfcore/hooks/tf_guard.py git|run [<project root>]

Four agent runs in two days broke rules the owner had written as sentences: git run "only to read" (in YOLO, and
in a test fixture), files written outside the project (115 MB in the system temp folder, a build cache under the
user's Library, npm writing above its test folder), and the owner's screen taken (a test app opened about 130
times). Each rule is now a refusal here:

  git   (block-git.sh, every mode)  any git or gh the command runs: after if/then/!/time, inside $( ) or ` `, in
        bash -c, eval, xargs, find -exec, in python -c / node -e code, and in a script it runs that lives in run
        material (tests/.artifacts, .verify) or outside the project. The framework's own scripts, and a project's
        own committed scripts (its seeds), may still run git inside them; their insides are not read.
  run   (guard-run.sh)  a write, folder or temporary file outside the project: redirects, mkdir/touch/cp/mv/ln/
        tee/dd/rm, output flags, mktemp, npm/yarn/pnpm installing where no package.json is (npm climbs to the
        folder above), global or machine installs, `dotnet run <file>.cs` (its cache is the user's folder), and the
        Write/Edit tools on a path outside. Exceptions: the agent's own memory folder (~/.claude/projects/<this
        project>/memory) and /dev/null and its kin. With the owner's screen switch on (tf-screen.sh), also: a
        browser that is not headless, an app window, the desktop driver and a screenshot of the screen.

Prints one line: ALLOW, ASK_SUDO, or BLOCK <guard> followed by the message lines. Python 3 standard library only.
An agent's rm, rmdir, unlink, shred or find -delete is BLOCK rm in mode git: scratch goes through tf-clean.sh (11 Dec 2026).
"""
import json
import os
import re
import shlex
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_guard_suite as suite  # noqa: E402  no edit under .tfcore while this session's suite run is going (1 Dec 2026)
import tf_guard_data as data  # noqa: E402  the owner's data rules of 30 Nov: secrets, settings, the Windows side, builds

SEPS = {";", "&&", "||", "|", "&", "(", ")", "\n", "|&", ";;", "{", "}"}
KEYWORDS = {"if", "then", "elif", "else", "fi", "do", "done", "while", "until", "!", "[[", "]]", "time", "coproc", "esac"}
WRAPPERS = {"command", "builtin", "exec", "sudo", "doas", "env", "nohup", "time", "nice", "ionice", "stdbuf", "timeout",
            "tf_timeout", "gtimeout", "xargs", "chronic", "unbuffer", "caffeinate", "arch", "winrun", "busybox", "script"}
SHELLS = {"bash", "sh", "zsh", "dash", "ksh", "fish"}
INTERPRETERS = {"python", "python3", "node", "perl", "ruby", "deno", "bun", "tsx", "ts-node", "php", "osascript"}
CODE_FLAGS = {"-c", "-e", "--eval", "-p", "--print", "eval"}
GIT_HEADS = {"git", "git.exe", "gh", "gh.exe", "hub"}
GIT_IN_CODE = re.compile(r"""(?:subprocess|Popen|check_output|check_call|os\.system|os\.popen|execSync|execFileSync|spawnSync|"""
                         r"""spawn|execFile|exec|execa|system|run)\s*\(\s*\[?\s*["'`]\s*git(?:\.exe)?\b""")
OUT_LITERAL = re.compile(r"""["'`](?:/tmp/|/private/tmp/|/var/folders/|/private/var/folders/|~/Library/)"""
                         r"""|Library/(?:Caches|Application Support|Developer)/""")
HEADED = re.compile(r"""headless\s*[:=]\s*(?:false|False|0)\b|--headed\b|PWDEBUG\s*=|\bscreencapture\b""")
OUTPUT_FLAGS = {"--output", "--output-dir", "--outdir", "--out-dir", "--out", "--artifacts-path", "--results-directory",
                "--prefix", "--target", "--target-directory", "--cache", "--cache-dir", "--user-data-dir", "--install-dir",
                "--destination", "--log-file", "--json-out", "--shots-dir", "--html-out", "--md-out"}
WRITE_ALL_ARGS = {"mkdir", "touch", "rm", "rmdir", "unlink", "shred", "truncate", "tee"}
WRITE_LAST_ARG = {"cp", "mv", "rsync", "install", "ln", "ditto"}
SETUP = [  # machine set-up: the owner's, through setup-machine.sh, never a run's
    (("brew",), {"install", "upgrade", "reinstall", "tap", "link", "uninstall"}),
    (("apt", "apt-get", "dnf", "yum", "zypper", "pacman"), {"install", "upgrade", "remove", "-S"}),
    (("gem", "cargo", "go"), {"install"}),
    (("appium",), {"driver", "plugin", "setup"}),
    (("corepack", "xcode-select", "softwareupdate", "launchctl", "defaults", "chsh"), None),
]
# what only reads (AstroLyfe TF-068, 30 Nov 2026: `dotnet workload list` was refused and the agent went round the guard)
READS = {"appium": {"list"}, "launchctl": {"list", "print", "blame", "print-disabled"}, "defaults": {"read", "read-type", "domains", "find"},
         "xcode-select": {"-p", "--print-path", "-v", "--version"}, "softwareupdate": {"-l", "--list", "--history"},
         "corepack": {"--version", "-v"}, "brew": {"list", "info", "search", "--prefix", "config", "outdated", "deps", "leaves"}}
UNKNOWN = "\0unknown"   # the folder after `cd "$X"`: relative paths are then not known (AstroLyfe TF-068)
DEV_OK = re.compile(r"^/dev/(null|stdout|stderr|tty|fd/\d+)$|^/proc/self/fd/\d+$")


def say(*lines):
    print("\n".join(lines))
    sys.exit(0)


class Ctx:
    def __init__(self, root, cwd, screen, tmp_inside):
        self.root, self.cwd, self.screen, self.tmp_inside = root, cwd, screen, tmp_inside
        self.home = os.path.expanduser("~").rstrip("/")
        self.memory = os.path.join(self.home, ".claude", "projects", re.sub(r"[^A-Za-z0-9]", "-", root), "memory")
        self.found = {"git": [], "run": [], "screen": [], "secret": [], "settings": [], "windows": [], "build": [], "docs": [], "launch": [], "suite": []}
        self.rm = self.sudo = self.wipe = self.no_data = False
        self.vars, self.session = {}, ""   # NAME=value set in the command itself (owner, 1 Dec 2026); the session's id

    def resolve(self, p, cwd=None):
        """an absolute path for a word, or None when it holds a variable this cannot know"""
        p = p.strip().strip("\"'")
        if not p or p == "-":
            return None
        p = data.win_to_posix(p) or p
        if cwd == UNKNOWN or (cwd is None and self.cwd == UNKNOWN):
            if not p.startswith(("/", "~", "$")):
                return None
            cwd = self.root
        tmp = os.path.join(self.root, "tests", ".artifacts", "tmp") if self.tmp_inside else "/tmp"
        for v, val in (("HOME", self.home), ("TMPDIR", tmp), ("TMP", tmp), ("TEMP", tmp), ("PWD", cwd or self.cwd),
                       ("CLAUDE_PROJECT_DIR", self.root), ("TF_PROJECT_DIR", self.root)):
            p = re.sub(r"\$\{%s(?::-[^}]*)?\}|\$%s(?![A-Za-z0-9_])" % (v, v), lambda m, val=val: val, p)
        for _ in range(4):   # a path held in a variable the command itself set: S=/tmp/x; cp a "$S/b"
            q = re.sub(r"\$\{([A-Za-z_][A-Za-z0-9_]*)\}|\$([A-Za-z_][A-Za-z0-9_]*)", lambda m: self.vars.get(m.group(1) or m.group(2), m.group(0)), p)
            if q == p:
                break
            p = q
        if p.startswith("~"):
            p = self.home + p[1:]
        if "$" in p or "`" in p or p.startswith("<("):
            return None
        return os.path.normpath(os.path.join(cwd or self.cwd, p))

    def outside(self, p, cwd=None, write=True):
        a = self.resolve(p, cwd)
        if write and a is not None and not DEV_OK.match(a) and (a + "/").startswith(self.root + "/"):
            why = suite.refuses(self.root, self.session, a)
            if why and why not in self.found["suite"]:
                self.found["suite"].append(why)
        if a is None or DEV_OK.match(a):
            return None
        if a == self.root or a.startswith(self.root + "/") or a.startswith(self.memory + "/") or a == self.memory:
            return None
        return a


def heredocs(cmd):
    """the command with here-document bodies taken out, and the bodies with the line that opened them"""
    lines, out, bodies, i = cmd.split("\n"), [], [], 0
    while i < len(lines):
        line = lines[i]
        out.append(line)
        i += 1
        for dash, _q, tag in re.findall(r"<<(-?)\s*(['\"]?)([A-Za-z_][A-Za-z0-9_]*)\2", line):
            body = []
            while i < len(lines) and (lines[i].lstrip("\t") if dash else lines[i]) != tag:
                body.append(lines[i])
                i += 1
            i += 1
            bodies.append((line, "\n".join(body)))
    return "\n".join(out), bodies


def substitutions(word):
    """the commands inside $( ) and ` ` of one word"""
    found, i = [], 0
    while i < len(word):
        if word.startswith("$(", i) and not word.startswith("$((", i):
            depth, j = 1, i + 2
            while j < len(word) and depth:
                depth += {"(": 1, ")": -1}.get(word[j], 0)
                j += 1
            found.append(word[i + 2:j - 1])
            i = j
        elif word[i] == "`":
            j = word.find("`", i + 1)
            if j < 0:
                break
            found.append(word[i + 1:j])
            i = j + 1
        else:
            i += 1
    return found


WRITE_CALL = (r"(?:write_text|write_bytes|mkdirs?\(|makedirs\(|copy\w*\(|move\(|rename\(|writeFileSync\(|writeFile\(|"
              r"appendFileSync\(|appendFile\(|mkdirSync\(|createWriteStream\(|rmSync\(|cpSync\(|copyFileSync\(|renameSync\(|"
              r"File\.Write\w*\(|Directory\.CreateDirectory\()")


def outside_write(code):
    """an outside path a program WRITES: a literal opened for writing or handed to a write call, or a name holding one
    that a write call uses. A path that is only text (an edit's replacement string, a message, a read) is not a write
    (AstroLyfe TF-068, 30 Nov 2026)."""
    for m in OUT_LITERAL.finditer(code):
        lit = m.group(0).strip("\"'`")
        before = code[code.rfind("\n", 0, m.start()) + 1:m.start()]
        after = code[m.end():m.end() + 120]
        if re.search(r"\.replace\([^)]*$", before):
            continue
        if re.search(r"\bopen\(\s*$", before):
            if re.match(r"""[^)\n]*,\s*(mode\s*=\s*)?["'][^"']*[wax+]""", after):
                return lit
            continue
        if re.search(WRITE_CALL + r"[^\n]{0,60}$", before) or re.match(r"""[^"'`\n]*["'`]\s*\)\.(write_text|write_bytes|mkdir|touch)\(""", after):
            return lit
        name = re.search(r"([A-Za-z_][A-Za-z0-9_]*)\s*=\s*$", before)
        if name:
            n = re.escape(name.group(1))
            if re.search(r"(?:" + WRITE_CALL + r")[^\n]{0,40}\b" + n + r"\b|\bopen\(\s*" + n + r"\s*,\s*(mode\s*=\s*)?[\"'][^\"']*[wax+]|\b" + n + r"\)\.(write_text|write_bytes|mkdir|touch)\(", code):
                return lit
    return None


def code_check(ctx, code, kind):
    """program text run now (python -c, node -e, a here-document fed to an interpreter, a run-material script)"""
    if GIT_IN_CODE.search(code):
        ctx.found["git"].append("a program that starts git")
    m = outside_write(code)
    if m:
        ctx.found["run"].append(f"a program that writes to {m}…")
    why = suite.code(ctx.root, ctx.session, code)
    if why:
        ctx.found["suite"].append(why)
    if not ctx.no_data:
        data.check_code(ctx, code)
    if ctx.screen and HEADED.search(code):
        ctx.found["screen"].append("a program that opens a browser window or takes a screenshot of the screen")


def script_check(ctx, path, depth):
    """a script the command runs: read when it is run material or lives outside the project"""
    a = ctx.resolve(path)
    if not a or not os.path.isfile(a):
        return
    rel = os.path.relpath(a, ctx.root)
    if not (rel.startswith("tests/.artifacts/") or rel.startswith(".verify/") or rel.startswith("..")):
        return
    try:
        text = open(a, encoding="utf-8", errors="replace").read(400_000)
    except OSError:
        return
    # a framework script copied into a test fixture is the framework's own code: read for git, not for the data rules
    prev = ctx.no_data
    ctx.no_data = prev or "/.tfcore/" in "/" + rel
    # A copy of a whole project under tests/.artifacts carries the framework: its .tfcore/utils or .tfcore/hooks script
    # that is byte for byte this project's own is the framework's code, read for git and for nothing else (7 Dec 2026:
    # `cd tests/.artifacts/real-app/<App> && bash .tfcore/utils/tf-verify-boot.sh stop` was refused, a line of the
    # script read as a redirect to "/,"). A script there that differs is read in full, as before.
    m = re.search(r"/\.tfcore/((?:utils|hooks)/[^/]+)$", "/" + rel.replace(os.sep, "/")) if rel.startswith("tests/.artifacts/") else None
    kept = None
    try:
        if m and open(os.path.join(ctx.root, ".tfcore", m.group(1)), "rb").read() == open(a, "rb").read():
            kept = ({k: list(v) for k, v in ctx.found.items() if k != "git"}, ctx.rm, ctx.sudo, ctx.wipe, dict(ctx.vars))
    except OSError:
        pass
    if a.endswith((".sh", ".bash", ".zsh")) or text.startswith("#!/bin/") and "sh" in text.split("\n", 1)[0]:
        scan(ctx, text, depth + 1)
    else:
        code_check(ctx, text, "script")
    if kept:
        ctx.found.update(kept[0])
        ctx.rm, ctx.sudo, ctx.wipe, ctx.vars = kept[1:]
    ctx.no_data = prev


def screen_check(ctx, path, args, words):
    head = os.path.basename(path)
    h, joined = head.lower(), " ".join(args)
    why = None
    if h in ("open", "xdg-open", "wslview", "explorer.exe", "start", "screencapture", "osascript", "xdotool", "cliclick",
             "scrot", "gnome-screenshot", "nircmd", "nircmd.exe", "appium", "winappdriver", "winappdriver.exe"):
        why = f"`{head}` opens a window, drives the desktop or photographs the screen"
    elif h in ("gio",) and args[:1] == ["open"]:
        why = "`gio open` opens a window"
    elif h in ("cmd", "cmd.exe") and re.search(r"(?i)\bstart\b", joined):
        why = "`cmd /c start` opens a window"
    elif h in ("powershell", "powershell.exe", "pwsh", "pwsh.exe") and re.search(r"(?i)start-process|invoke-item|\bii\b|copyfromscreen", joined):
        why = "PowerShell opens a window or photographs the screen"
    elif h == "import" and "-window" in args:
        why = "`import -window` photographs the screen"
    elif ".app/Contents/MacOS/" in path or re.search(r"/bin/(Debug|Release)/[^ ]*\.exe$", path):
        why = "this starts the app's own window"
    elif h in ("dotnet", "dotnet.exe") and (re.search(r"(?i)[-/]t(arget)?:run\b", joined) or (args[:1] == ["run"] and re.search(r"(?i)(maccatalyst|windows|-ios|android)", joined))):
        why = "this starts the app's own window"
    elif re.match(r"(?i)(google-chrome|chromium|chrome|msedge|firefox)(\.exe)?$", h) and "--headless" not in joined:
        why = "a browser that is not headless opens a window"
    elif any(a in ("--headed", "--ui", "--debug") for a in args) and ("playwright" in h or "playwright" in joined):
        why = "Playwright with a window (--headed, --ui or --debug)"
    elif any(re.match(r"^(PWDEBUG|HEADED)=(1|true|console)$|^HEADLESS=(0|false)$", w) for w in words):
        why = "a browser that is not headless opens a window"
    if why:
        ctx.found["screen"].append(why)


def run_check(ctx, head, args, cwd):
    h = head.lower()
    flags = [a for a in args if a.startswith("-")]
    plain = [a for a in args if not a.startswith("-")]
    targets = []
    if h in WRITE_ALL_ARGS:
        targets += plain
    elif h in WRITE_LAST_ARG and plain:
        targets.append(plain[-1])
    elif h == "dd":
        targets += [a[3:] for a in args if a.startswith("of=")]
    elif h in ("sed", "perl") and any(re.match(r"^-[a-zA-Z]*i", a) for a in flags):
        targets += plain[1:]
    elif h == "mktemp":
        where = next((args[k + 1] for k, a in enumerate(args[:-1]) if a in ("-p", "--tmpdir")), None) or next(
            (a.split("=", 1)[1] for a in args if a.startswith("--tmpdir=")), None)
        tpl = next((a for a in plain if "/" in a), None)
        if where or tpl:
            targets.append(where or tpl)
        else:   # a Mac's mktemp ignores TMPDIR without a template (CI, 29 Nov 2026): the folder is always named
            ctx.found["run"].append("mktemp with no folder of its own lands in the system temp folder on a Mac; name it: mktemp -d tests/.artifacts/tmp/<name>.XXXXXX")
    elif h in ("curl", "wget"):
        for k, a in enumerate(args[:-1]):
            if a in ("-o", "--output", "-O" if h == "wget" else "--x", "-P", "--directory-prefix"):
                targets.append(args[k + 1])
    elif h in ("unzip",):
        targets += [args[k + 1] for k, a in enumerate(args[:-1]) if a == "-d"]
    elif h in ("tar", "bsdtar"):
        targets += [args[k + 1] for k, a in enumerate(args[:-1]) if a == "-C"]
    for k, a in enumerate(args):
        name, eq, val = a.partition("=")
        if name in OUTPUT_FLAGS or (h in ("dotnet", "dotnet.exe") and name == "-o"):
            v = val if eq else (args[k + 1] if k + 1 < len(args) else "")
            if v:
                targets.append(v)
    for t in targets:
        data.doc_write(ctx, t, cwd)
        if h in ("rm", "rmdir", "unlink", "shred") and (ctx.resolve(t, cwd) in ("/", ctx.home) or re.fullmatch(r"(/|~/?|\$HOME/?)\*", t)):
            ctx.wipe = True
        o = ctx.outside(t, cwd)
        if o:
            ctx.found["run"].append(f"`{head}` writes {o}")
    # installers: npm climbs to the folder above when this one has no package.json; -g and machine set-up go outside
    if h in ("npm", "pnpm", "yarn") and plain[:1] and plain[0] in ("install", "i", "ci", "add", "update", "up", "uninstall", "remove", "rm", "link"):
        pre = next((args[k + 1] for k, a in enumerate(args[:-1]) if a in ("--prefix", "-C", "--dir", "--cwd")), None)
        where = ctx.resolve(pre, cwd) if pre else cwd
        if "-g" in args or "--global" in args or "--location=global" in args:
            ctx.found["run"].append(f"`{h} {plain[0]} -g` installs outside the project")
        elif where and not os.path.isfile(os.path.join(where, "package.json")):
            ctx.found["run"].append(f"`{h} {plain[0]}` in {os.path.relpath(where, ctx.root)} climbs to a folder above it: there is no package.json there; write one first")
    if h in ("pip", "pip3") or (h.startswith("python") and args[:2] == ["-m", "pip"]):
        rest = args[2:] if args[:2] == ["-m", "pip"] else args
        inside_env = head.startswith(ctx.root + "/") or head.startswith("./") or head.startswith(".venv/")
        if rest[:1] == ["install"] and not inside_env and not any(a in ("-t", "--target", "--prefix") or a.startswith(("--target=", "--prefix=")) for a in rest):
            ctx.found["run"].append("`pip install` writes to the user's or the system's packages; use --target tests/.artifacts/<name> or a venv inside the project")
    if h in ("dotnet", "dotnet.exe"):
        if plain[:1] == ["run"] and (any(a.endswith(".cs") for a in plain[1:]) or "--file" in args):
            ctx.found["run"].append("`dotnet run <file>.cs` builds into a cache in the user's folder; make a project under tests/.artifacts and build it with --artifacts-path tests/.artifacts/<name>")
        if plain[:2] in (["tool", "install"], ["tool", "update"]) and ("-g" in args or "--global" in args) or (plain[:1] == ["workload"] and plain[1:2] not in (["list"], ["search"], ["--info"])) or plain[:2] == ["new", "install"]:
            ctx.found["run"].append(f"`dotnet {' '.join(plain[:2])}` changes this machine; machine set-up is the owner's (setup-machine.sh)")
    # only as the command being run (TrBlazeUI TF-008: `npm install --no-save @playwright/test` installs a library into
    # the project; it was refused as `playwright install`): the word playwright, then install after it
    seq = [h] + plain[:3]
    pw = next((k for k, w in enumerate(seq) if re.fullmatch(r"(?i)(.*/)?playwright(\.cmd|\.exe)?(@[\w.-]+)?|(.*/)?@?playwright/test(@[\w.-]+)?|.*playwright(/test)?/cli\.js", w)), None)
    if pw is not None and "install" in ([h] + plain)[pw + 1:]:
        ctx.found["run"].append("`playwright install` writes browsers into the user's folder; machine set-up is the owner's")
    for heads, verbs in SETUP:
        if any(a in READS.get(h, ()) for a in args[:2]):
            break
        if h in heads and (verbs is None or (plain[:1] and plain[0] in verbs)):
            ctx.found["run"].append(f"`{h} {' '.join(plain[:1])}` changes this machine; machine set-up is the owner's (setup-machine.sh)")


def simple(ctx, g, depth, cwd):
    """one simple command; returns the folder it leaves the shell in"""
    j = 0
    while j < len(g) and g[j] in KEYWORDS:
        j += 1
    words = []
    while j < len(g) and re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", g[j]):
        words.append(g[j])
        j += 1
    while j < len(g):
        b = os.path.basename(g[j].strip("\"'"))
        if b not in WRAPPERS:
            break
        if b in ("sudo", "doas"):
            ctx.sudo = True
            ctx.found["run"].append("`sudo` changes this machine; machine set-up is the owner's")
        j += 1
        if b in ("timeout", "tf_timeout", "gtimeout") and j < len(g):
            j += 1
        if b == "arch" and j < len(g) and g[j].startswith("-"):
            j += 1
        while j < len(g) and (re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", g[j]) or (b in ("env", "nice", "stdbuf", "xargs") and g[j].startswith("-"))):
            words.append(g[j])
            j += 1
    if j >= len(g):
        if any(os.path.basename(x.strip("\"'")) == "env" for x in g):
            ctx.found["secret"].append("this lists the environment, which holds the owner's keys")
        return cwd
    head, args = g[j].strip("\"'"), g[j + 1:]
    base = os.path.basename(head)
    if ctx.screen:
        screen_check(ctx, head, args, words)
    if base in GIT_HEADS:
        ctx.found["git"].append(f"`{base} {' '.join(args[:2])}`".rstrip())
        return cwd
    if base in ("cd", "pushd"):
        return (ctx.resolve(args[0], cwd) or UNKNOWN) if args and not args[0].startswith("-") else (ctx.home if not args else cwd)
    if base in ("rm", "rmdir", "unlink", "shred") or (base == "find" and ("-delete" in args or "-exec" in args and "rm" in args)):
        ctx.rm = True
    if base == "find" and "-exec" in args:
        k = args.index("-exec") + 1
        end = next((i for i in range(k, len(args)) if args[i] in (";", "\\;", "+")), len(args))
        simple(ctx, args[k:end], depth, cwd)
    run_check(ctx, base, args, cwd)
    if not ctx.no_data:
        data.check(ctx, base, args, words, cwd, head)
    if base in SHELLS:
        for k, a in enumerate(args):
            if re.match(r"^-[a-z]*c$", a) and k + 1 < len(args):
                scan(ctx, args[k + 1], depth + 1, cwd)
                break
        else:
            first = next((a for a in args if not a.startswith("-")), None)
            if first and os.path.basename(first) == "tf-secret.sh" and "--" in args:
                simple(ctx, args[args.index("--") + 1:], depth, cwd)
            elif first:
                script_check(ctx, first if first.startswith("/") else os.path.join(cwd if cwd != UNKNOWN else ctx.root, first), depth)
    elif base == "eval":
        scan(ctx, " ".join(args), depth + 1, cwd)
    elif base in ("xargs",) and args:
        simple(ctx, args, depth, cwd)
    elif re.sub(r"[\d.]+$", "", base) in INTERPRETERS:
        for k, a in enumerate(args):
            if a in CODE_FLAGS and k + 1 < len(args):
                code_check(ctx, args[k + 1], base)
                break
        else:
            first = next((a for a in args if not a.startswith("-") and a != "-"), None)
            if first and not (args[:1] == ["-m"]):
                script_check(ctx, first if first.startswith("/") else os.path.join(cwd, first), depth)
    elif head.startswith(("./", "/")) or head.startswith("tests/"):
        script_check(ctx, head if head.startswith("/") else os.path.join(cwd, head), depth)
    return cwd


def scan(ctx, cmd, depth=0, cwd=None):
    if depth > 5:
        return
    cwd = cwd or ctx.cwd
    text, bodies = heredocs(cmd)
    # every $( ) and ` ` of the command, quoted or not (single-quoted text is the command's data, not run)
    for inner in substitutions(re.sub(r"'[^']*'", " ", text)):
        scan(ctx, inner, depth + 1, cwd)
    for opener, body in bodies:
        feeds = re.search(r"(?:^|[\s;&|(])(python3?|node|bash|sh|zsh|perl|ruby|deno)\b[^|;&<>]*<<", opener)
        if feeds and feeds.group(1) in SHELLS:
            scan(ctx, body, depth + 1, cwd)
        elif feeds:
            code_check(ctx, body, feeds.group(1))
    lex = shlex.shlex(text, posix=True, punctuation_chars=";&|()<>")
    lex.whitespace_split, lex.commenters = True, ""
    toks = list(lex)
    # what the command itself puts in a variable, before any word is read: NAME=value, and `for NAME in a b`. A value
    # that is outside the project is kept over a later one, so a path cannot be laundered through a second assignment.
    for i, t in enumerate(toks):
        m = re.match(r"^([A-Za-z_][A-Za-z0-9_]*)=(.+)$", t, re.S)
        vals = [m.group(2)] if m else []
        if t == "for" and i + 2 < len(toks) and toks[i + 2] == "in":
            j = i + 3
            while j < len(toks) and toks[j] not in SEPS:
                vals.append(toks[j])
                j += 1
        name = m.group(1) if m else (toks[i + 1] if vals else "")
        for v in vals:
            if name not in ctx.vars or not ctx.outside("$" + name, cwd, write=False):
                ctx.vars[name] = v
    groups, cur, redirect = [], [], False
    isop = lambda x: ">" in x and set(x) <= set("<>&|") and not x.startswith("<")
    for i, t in enumerate(toks):
        if re.match(r"^\d+$", t) and i + 1 < len(toks) and isop(toks[i + 1]):
            continue      # the 2 of 2>&1: a descriptor, not an argument (TrStudio TF-022: `ditto … /Applications/X.app
            #               2>&1 | tail` went through, its last argument read as 1)
        if redirect:
            redirect = False
            if not re.match(r"^\d+$|^-$", t):
                data.doc_write(ctx, t, cwd)
                o = ctx.outside(t, cwd)
                if o:
                    ctx.found["run"].append(f"a redirect writes {o}")
            continue
        if isop(t):
            redirect = True      # >& and &> name a target too; a descriptor after >& is skipped below
            continue
        if set(t) <= set("<") and t:
            continue
        if t in SEPS:
            if cur:
                groups.append(cur)
            cur = []
            continue
        cur.append(t.lstrip("`$") if t.startswith(("`", "$(")) else t)
    if cur:
        groups.append(cur)
    for g in groups:
        cwd = simple(ctx, g, depth, cwd)


def owner_screen(root):
    # tf-screen.sh off wins over TF_OWNER_SCREEN=1 (owner, 5 Dec 2026)
    if os.path.isfile(os.path.join(root, ".tfcore", ".session", "owner-screen.off")):
        return False
    if os.environ.get("TF_OWNER_SCREEN") == "1":
        return True
    return os.path.isfile(os.path.join(root, ".tfcore", ".session", "owner-screen.json"))


MESSAGES = {
    "git": "BLOCKED by TechieFlow: agents never run git, not even to read it, in any mode and in any folder (test folders "
           "and fixtures included). Read what changed from the files on disk, the checklist and a fresh build; the owner runs git.",
    "run": "BLOCKED by TechieFlow: this writes outside the project folder. Everything a run writes stays inside the project; "
           "temporary files go under tests/.artifacts/tmp (mktemp -d tests/.artifacts/tmp/<name>.XXXXXX). Machine "
           "set-up is the owner's (setup-machine.sh). If the step cannot be done inside the project, leave it, say so in the "
           "closing message and carry on.",
    "secret": "BLOCKED by TechieFlow: secrets are used, never shown. An agent may pass a secret to a program; it may not print, "
              "list, copy or screenshot one, and it may not read the owner's user-secrets folder or a file that holds secrets. Which "
              "keys are set: python3 .tfcore/utils/tf-testsettings.py show (values masked). "
              "Hand a value from the test settings file to a command with: bash .tfcore/utils/tf-secret.sh --env NAME=<Key:Path> "
              "-- <command> (or {{Key:Path}} in an argument); it masks the value in the output.",
    "settings": "BLOCKED by TechieFlow: test settings come from the test settings file (tests/verify/testsettings.json; the "
                "owner's values in testsettings.Local.json), never from an environment variable or the command line, where "
                "they can be seen. Test code reads them through the file; a secret reaches a program through tf-secret.sh.",
    "windows": "BLOCKED by TechieFlow: nothing is written outside the project on the Windows side either: no install, no Start "
               "menu entry, no registry or Credential Manager change, nothing under %LOCALAPPDATA% or %APPDATA%. The one act "
               "allowed outside the project is the project's own install script, named in tests/verify/testsettings.json as "
               "Verify:InstallScript; the app's test profile keeps its data inside the project. Reading a Windows folder is fine.",
    "docs": "BLOCKED by TechieFlow: a build, a fix or a verify does not edit the BRD, the UI design or the mockups. When the "
            "owner's request asks for a document change, run the document step first and then build: bash "
            ".tfcore/utils/tf-phase.sh start amend-docs <App>, follow .tfcore/tasks/amend-docs.md with the owner's words as the "
            "change (its status gate records it), bash .tfcore/utils/tf-phase.sh end amend-docs. A gap found while building is "
            "logged as a miss, not fixed in the documents.",
    "build": "BLOCKED by TechieFlow: builds never write into the repository's bin and obj, which the owner's own copy of the app "
             "may be running from. Build with bash .tfcore/utils/tf-build.sh, or add --artifacts-path tests/.artifacts/build.",
    "launch": "BLOCKED by TechieFlow: this project's app is never started without its launch arguments (Verify:Launch in "
              "tests/verify/testsettings.json): without them it opens on the owner's own data. Start it with bash "
              ".tfcore/utils/tf-verify-boot.sh start, which passes them, or give them after --args.",
    "suite": "BLOCKED by TechieFlow: a framework script is not changed while a suite run this session started is still going: "
             "the suites' fixtures link to the live scripts, so the run's result could not be trusted. Wait for the run to end "
             "(or stop it), then make the change and run the suites again.",
    "rm": "BLOCKED by TechieFlow: an agent does not delete with rm (or rmdir, unlink, shred, find -delete). Scratch folders "
          "under tests/.artifacts are removed with: bash .tfcore/utils/tf-clean.sh <path> (literal paths, no $VARIABLE); "
          "it asks nothing. Anything else is left in place and named in the closing message.",
    "screen": "BLOCKED by TechieFlow: the owner is using this screen (bash .tfcore/utils/tf-screen.sh status). No browser window "
              "that is not headless, no app window, no desktop driver, no screenshot of the screen. Skip the check that needs "
              "one and list it as skipped, never as passed.",
}


def main(argv):
    mode = argv[1] if len(argv) > 1 else "run"
    try:
        payload = json.loads(os.environ.get("TF_HOOK_INPUT") or "")
        if not isinstance(payload, dict) or not isinstance(payload.get("tool_input"), dict) or not payload["tool_input"]:
            raise ValueError()
    except Exception as e:
        say("BLOCK run", f"this command could not be checked ({type(e).__name__}); write it so it parses, or run it in parts")
    root = os.path.normpath(argv[2] if len(argv) > 2 and argv[2] else os.environ.get("CLAUDE_PROJECT_DIR") or os.environ.get("TF_PROJECT_DIR") or payload.get("cwd") or os.getcwd())
    cwd = os.path.normpath(payload.get("cwd") or root)
    try:   # $TMPDIR is inside only when the run's environment put it there (not on WSL with a Windows-drive project)
        marker = f"TMPDIR={os.path.join(root, 'tests', '.artifacts', 'tmp')}" in open(os.path.join(root, ".tfcore", ".session", "run-env.sh")).read()
    except OSError:
        marker = False
    ctx = Ctx(root, cwd, owner_screen(root), marker)
    ctx.session = str(payload.get("session_id") or "")
    tool, ti = payload.get("tool_name") or "Bash", payload.get("tool_input") or {}
    if tool in ("Read", "Grep", "Glob", "LS", "Write", "Edit", "MultiEdit", "NotebookEdit") and mode == "run":
        why = data.check_tool(ctx, tool, ti)
        if why:
            say("BLOCK secret", MESSAGES["secret"], f" - {why}")
    if tool in ("Read", "Grep", "Glob", "LS"):
        say("ALLOW")
    if tool in ("Write", "Edit", "MultiEdit", "NotebookEdit"):
        if mode != "run":
            say("ALLOW")
        p = ti.get("file_path") or ti.get("notebook_path") or ""
        o = ctx.outside(p) if p else None
        if o:
            say("BLOCK run", MESSAGES["run"], f" - the {tool} tool writes {o}")
        if ctx.found["suite"]:
            say("BLOCK suite", MESSAGES["suite"], f" - {ctx.found['suite'][0]}")
        data.doc_write(ctx, p)
        if ctx.found["docs"]:
            say("BLOCK docs", MESSAGES["docs"], f" - {ctx.found['docs'][0]}")
        if ctx.screen and HEADED.search(str(ti.get("content") or ti.get("new_string") or "")):
            say("BLOCK screen", MESSAGES["screen"], " - this file opens a browser window or takes a screenshot of the screen")
        say("ALLOW")
    if mode == "run" and (not isinstance(ti.get("command"), str) or not ti["command"].strip()):
        say("BLOCK run", "this command could not be checked (empty command)")
    cmd = str(ti.get("command") or "")
    if mode == "run":
        suite.note(root, ctx.session, cmd)
    try:
        scan(ctx, cmd)
    except Exception as e:
        # an unreadable command (unbalanced quotes): the word git anywhere refuses it, as before
        if mode == "git" and re.search(r"(^|[^A-Za-z0-9_./@-])(git|gh)([^A-Za-z0-9_.-]|$)", cmd):
            say("BLOCK git", MESSAGES["git"])
        say("BLOCK run", f"this command could not be checked ({type(e).__name__}); write it so it parses, or run it in parts")
    if mode == "git":
        if ctx.wipe:
            say("BLOCK wipe", "BLOCKED by TechieFlow: this deletes the whole disk or the home folder. Never run it, in any mode.")
        if ctx.found["git"]:
            say("BLOCK git", MESSAGES["git"], *[f" - {x}" for x in dict.fromkeys(ctx.found["git"])][:4])
        if ctx.rm:
            say("BLOCK rm", MESSAGES["rm"])
        say("ASK_SUDO" if ctx.sudo else "ALLOW")
    for guard in ("secret", "settings", "screen", "windows", "build", "launch", "docs", "suite", "run"):
        if ctx.found[guard]:
            say(f"BLOCK {guard}", MESSAGES[guard], *[f" - {x}" for x in dict.fromkeys(ctx.found[guard])][:4])
    say("ALLOW")


if __name__ == "__main__":
    main(sys.argv)
