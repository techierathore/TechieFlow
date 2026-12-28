"""tf_guard_data.py — the owner's data rules, read by tf_guard.py (mode run) for every command and tool call (owner, 30 Nov 2026).

Each rule below was broken by a run in the three days before 30 Nov while it stood as a sentence:

  secret    Secrets are used, never shown. AstroLyfe's run printed the first characters of keys and passwords into the
            conversation, read the owner's user-secrets file, and a screenshot caught a password. Refused: anything that
            names the user-secrets folder (~/.microsoft/usersecrets, %APPDATA%\\Microsoft\\UserSecrets) or runs
            `dotnet user-secrets` (except init); reading a file that holds secrets (testsettings.Local.json, secrets.json,
            .env, a .pfx/.p12 key) by any command or by the Read/Grep/Edit/Write tools; printing a secret value
            (`tf-testsettings.py get` on a password, key, token or connection key; `pairs`; echo of a secret-named
            variable; listing the environment); reading or listing a credential store (cmdkey, security find-*-password,
            secret-tool, Get-StoredCredential, vaultcmd); a screenshot of the desktop, switch on or off. The one way to
            hand a secret to a program: bash .tfcore/utils/tf-secret.sh (it passes the value and masks the output).
  settings  Test settings come from the test settings file, never from an environment variable: refused is a command
            that sets a credential or a test setting in the environment (NAME=… cmd, export, env, setx, $env:NAME=) and a
            secret written on the command line (--password x, Password=x; in a connection string, user:pass@ in a URL).
  windows   The Windows side. AstroLyfe's run, through powershell.exe, installed into %LOCALAPPDATA%\\Programs and the Start
            menu, wrote to Credential Manager and under %LOCALAPPDATA%; the guard saw none of it. Refused: a write, install,
            credential or registry change made through powershell/pwsh/cmd or a Windows program outside the project. The
            one allowed act outside the project is the project's own install script, named in the test settings file
            (Verify:InstallScript); a plain read of a Windows folder passes.
  build     Builds never write into the folder the owner's own copy runs from: a `dotnet build|run|test|publish|restore`
            (or msbuild) that would write the repository's bin and obj is refused unless it builds into the project's
            own build folder (--artifacts-path tests/.artifacts/build); `--no-build` builds nothing and passes.
"""
import json
import os
import re

SECRET_NAME = re.compile(r"(?i)pass(word|wd)?\b|passwd|pwd\b|secret|token|api_?key|apikey|access_?key|private_?key|"
                         r"conn(ection)?_?str(ing)?|connectionstrings?(__|:)|database_?url|db_?url|credential|password")
TEST_NAME = re.compile(r"(?i)^(tests?|e2e|verify|uat|it)_|_(base_?url|user(name)?|email|login)$|^(base|cdp)_?url$|^(app|api)_?url$")
ENV_OK = re.compile(r"^(TF_[A-Z0-9_]*|TZ|CI|LANG|LC_[A-Z]+|PATH|HOME|TMPDIR|TMP|TEMP|DOTNET_[A-Z0-9_]+|ASPNETCORE_ENVIRONMENT|"
                    r"NODE_OPTIONS|NODE_PATH|NO_COLOR|FORCE_COLOR|DEBUG|PYTHONPATH|PYTHONDONTWRITEBYTECODE|WSLENV|DISPLAY|"
                    r"WAYLAND_DISPLAY|PWDEBUG|HEADED|HEADLESS|npm_config_[a-z_]+|PIP_[A-Z_]+|GIT_[A-Z_]+)$")
USER_SECRETS = re.compile(r"(?i)microsoft[\\/]+usersecrets|\.microsoft/usersecrets")
SECRET_FILE = re.compile(r"(?i)(^|[\\/])(testsettings\.local\.json|secrets\.json|\.env(\.(?!example|sample|template)[\w.-]+)?|"
                         r"[\w.-]+\.(pfx|p12)|id_rsa|id_ed25519)$")
# Chatur TF-059 (10 Dec 2026): `head -60 tests/verify/test-settings.json` printed three passwords and a model key, because
# only the framework's own file names were matched. A data file under a tests/ folder is a secrets file by what it holds:
# a password, key, token or secret key with a real value (an empty one, or a <placeholder>, is the committed shape).
DATA_FILE = re.compile(r"(?i)\.(json|jsonc|ya?ml|ini|toml|env|config|properties|xml|runsettings)$")
# a key that ENDS in one of these words ("tokens_out" is a count); a bare "key" only with a value shaped like one (16+
# letters and digits mixed: a ComfyUI option's "key" is "h264", a screen list's "settings/measurements"); a connection string only with a Password= in it
SECRET_KEY = re.compile(r"(?i)(pass(word|wd)?|pwd|secret|api[_-]?key|token|private[_-]?key|credentials?|access[_-]?key)$")
KEY_LIKE = re.compile(r"^(?=.*\d)(?=.*[A-Za-z])[A-Za-z0-9_.+=-]{16,}$")   # not a route ("settings/measurements") or a name
CONN_KEY = re.compile(r"(?i)conn(ection)?[_-]?str(ing)?$")
CONN_PW = re.compile(r"(?i)(password|pwd)\s*=\s*([^;<\s][^;]*)")


def _secret_pair(k, v):
    k = str(k).split(".")[-1].strip()
    if PLACEHOLDER.match(v):
        return False
    if CONN_KEY.search(k):
        return bool(CONN_PW.search(v))
    return bool(SECRET_KEY.search(k)) or (k.lower() == "key" and bool(KEY_LIKE.match(v.strip())))
PLACEHOLDER = re.compile(r"(?i)^\s*$|^<[^>]*>$|^\$\{[^}]*\}$|^\{\{[^}]*\}\}$|^(x+|\*+|changeme|change-me|todo|tbd|none|null|your[ _-].*|example.*|placeholder.*)$")


def _secret_values(obj):
    if isinstance(obj, dict):
        for k, v in obj.items():
            if isinstance(v, (dict, list)):
                if _secret_values(v):
                    return True
            elif isinstance(v, str) and _secret_pair(k, v):
                return True
    elif isinstance(obj, list):
        return any(_secret_values(v) for v in obj)
    return False


def holds_secrets(path, cwd="."):
    """a data file under tests/ that holds a real secret value: refused whatever its name (Chatur TF-059)"""
    p = os.path.normpath(os.path.join(cwd, os.path.expanduser(path.strip("\"'"))))
    parts = p.replace("\\", "/").split("/")
    if "tests" not in parts:
        return False
    # the files a person keeps under tests/: not run material (tests/.artifacts: a parity result's "token" is a word it
    # measured) and not a lock file
    below = parts[len(parts) - parts[::-1].index("tests"):]
    if any(x.startswith(".") for x in below[:-1]) or below[-1:] == ["package-lock.json"] or not DATA_FILE.search(p) or not os.path.isfile(p):
        return False
    try:
        if os.path.getsize(p) > 2_000_000:
            return False
        text = open(p, encoding="utf-8", errors="replace").read()
    except OSError:
        return False
    if p.lower().endswith((".json", ".jsonc")):
        try:
            import json
            return _secret_values(json.loads(re.sub(r"(?m)^\s*//.*$", "", text.lstrip("\ufeff"))))
        except ValueError:
            pass
    for m in re.finditer(r"""(?m)["']?([\w.-]+)["']?\s*[:=]\s*["']?([^"'\n,#]*)""", text):
        if _secret_pair(m.group(1), m.group(2).strip()):
            return True
    return False


CONTENT_FREE = {"ls", "stat", "test", "[", "[[", "wc", "file", "realpath", "dirname", "basename"}
FLAG_SECRET = re.compile(r"(?i)^--?(password|passwd|pwd|secret|token|api-?key|apikey|access-?key|client-?secret|"
                         r"connection-?string|conn-?str)(=(.*))?$")
INLINE_SECRET = re.compile(r"(?i)(password|pwd|user id=[^;]*;\s*password)\s*=\s*[^;$'\"\s{][^;'\"]*|://[^/:@\s$]+:[^@/\s$]+@")
CRED_READ = re.compile(r"(?i)\bcmdkey(\.exe)?\b|\bsecurity\s+(find-(generic|internet)-password|dump-keychain)|"
                       r"\bsecret-tool\s+(lookup|search)|get-storedcredential|\bvaultcmd(\.exe)?\b|passwordvault|credread")
DESKTOP_SHOT = re.compile(r"(?i)\bscreencapture\b|copyfromscreen|\bnircmd(\.exe)?\b.*savescreenshot|\bscrot\b|"
                          r"\bgnome-screenshot\b|\bimport\s+-window\s+root|\bsnippingtool\b")
WIN_SHELLS = {"powershell", "powershell.exe", "pwsh", "pwsh.exe", "cmd", "cmd.exe"}
WIN_OUT = re.compile(r"(?i)%(localappdata|appdata|userprofile|programdata|programfiles(\(x86\))?|public|allusersprofile)%|"
                     r"\$\{?env:(localappdata|appdata|userprofile|programdata|programfiles|public)\}?|"
                     r"getfolderpath|specialfolder|start menu|\\programs\\|program files|programdata|\\appdata\\|"
                     r"\b[a-z]:\\users\\[^\\\s'\"]+\\(appdata|desktop|documents|start menu)")
WIN_WRITE = re.compile(r"(?i)\b(set-content|add-content|out-file|new-item|copy-item|move-item|remove-item|rename-item|"
                       r"expand-archive|compress-archive|mkdir|md|copy|xcopy|robocopy|move|del|erase|rd|rmdir|ren|"
                       r"new-shortcut|createshortcut|export-clixml|start-bitstransfer|invoke-webrequest|iwr|curl\.exe)\b|>")
WIN_ALWAYS = re.compile(r"(?i)\b(reg(\.exe)?\s+(add|delete|import|copy|load)|new-itemproperty|set-itemproperty|"
                        r"remove-itemproperty|hkcu:|hklm:|registry::|cmdkey(\.exe)?\s+/(add|generic|delete)|"
                        r"new-storedcredential|remove-storedcredential|passwordvault|msiexec|winget\s+(install|upgrade|uninstall)|"
                        r"choco\s+(install|upgrade|uninstall)|scoop\s+install|add-appxpackage|install-module|install-package|"
                        r"schtasks(\.exe)?\s+/create|register-scheduledtask|new-service|sc(\.exe)?\s+create|setx(\.exe)?\b)")
INSTALLER = re.compile(r"(?i)(setup|install(er)?)[\w.-]*\.(exe|msi)$|\.msi$")
DOTNET_BUILDS = {"build", "run", "test", "publish", "restore", "pack", "msbuild", "watch"}


def install_script(root):
    """the project's own install script (Verify:InstallScript in the committed test settings), or ''"""
    try:
        s = json.load(open(os.path.join(root, "tests", "verify", "testsettings.json"), encoding="utf-8-sig"))
        return str(((s.get("Verify") or {}).get("InstallScript")) or "").strip().replace("\\", "/")
    except (OSError, ValueError, AttributeError):
        return ""


def launch_rule(root):
    """(the app needs launch arguments, the arguments) from the project's test settings: Verify:Launch:NeedsArguments and
    Verify:Launch:Arguments, the owner's Local file over the committed one. Only those two keys are read."""
    needs, want = False, []
    for name in ("testsettings.json", "testsettings.Local.json"):
        try:
            la = (json.load(open(os.path.join(root, "tests", "verify", name), encoding="utf-8-sig")).get("Verify") or {}).get("Launch") or {}
        except (OSError, ValueError, AttributeError):
            continue
        if "NeedsArguments" in la:
            needs = str(la["NeedsArguments"]).lower() in ("true", "1", "yes")
        if "Arguments" in la:
            v = la["Arguments"]
            want = [str(x) for x in v] if isinstance(v, list) else [t.strip("\"'") for t in re.findall(r"\"[^\"]*\"|'[^']*'|\S+", str(v))]
    return needs, want


def win_to_posix(p):
    m = re.match(r"^([A-Za-z]):[\\/](.*)$", p.strip("\"'"))
    return f"/mnt/{m.group(1).lower()}/" + m.group(2).replace("\\", "/") if m else None


def _secret_key(key):
    last = re.split(r"[:.]", key)[-1]
    # Verify:Db:Server holds the test server's connection, a secret (Sevak TF-065)
    return bool(re.search(r"(?i)pass|secret|token|key|conn|credential", last) or re.fullmatch(r"(?i)verify[:.]db[:.]server", key))


def _secret_value(v):   # a value that is or names a secret, whatever its key (Sevak TF-064, TF-065)
    return bool(re.search(r"(?i)\{\{[^}]+\}\}|(^|[;\s])(password|pwd)\s*=|://[^/\s:@]+:[^/\s@]+@", v or ""))


SEARCHES = {"grep", "egrep", "fgrep", "rg", "ag", "ack", "ggrep", "zgrep"}
SEARCH_VALUE = {"-A", "-B", "-C", "-m", "-d", "-D", "-g", "-t", "-T", "-j", "--max-count", "--context", "--after-context",
                "--before-context", "--glob", "--type", "--type-not", "--max-depth", "--threads", "--color", "--colour"}


def _files_of(h, args):
    """the arguments a command may open as files. For a search command the text it searches FOR is not one: `grep -r
    "process\\.env" tests` was refused as reading .env, a file that holds secrets (TrBlazeUI TF-008). The text is the
    value of -e/--regexp, or else the first plain word; every other word (a file or folder, -f's file) is still read."""
    if h not in SEARCHES:
        return args
    out, k, has_e = [], 0, any(re.match(r"^(-[A-Za-z]*e|--regexp(=.*)?)$", a) for a in args)
    first = not has_e and not any(a in ("-f", "--file") or a.startswith("--file=") for a in args)
    while k < len(args):
        a = args[k]
        if a == "--":
            rest = args[k + 1:]
            return out + (rest[1:] if first else rest)
        if re.match(r"^(-[A-Za-z]*e|--regexp)$", a):
            k += 2
            continue
        if a in SEARCH_VALUE or a in ("-f", "--file"):   # a flag's value is not the text searched for; it is still read (rg -g .env)
            out += args[k:k + 2]
            k += 2
            continue
        if a.startswith("--regexp="):
            pass
        elif a.startswith("-") or not first:
            out.append(a)
        else:
            first = False
        k += 1
    return out


def check(ctx, head, args, words, cwd, raw_head):
    """one simple command; adds to ctx.found['secret'|'settings'|'windows'|'build']"""
    h = head.lower()
    joined = " ".join(args)
    full = raw_head + " " + joined
    f = ctx.found
    # --- secret ---------------------------------------------------------------------------------------------------
    if USER_SECRETS.search(full) and h not in ("grep", "rg", "egrep", "fgrep") or (h in ("dotnet", "dotnet.exe") and args[:1] == ["user-secrets"] and args[1:2] != ["init"]):
        f["secret"].append("this reads or changes the user-secrets folder; it is the owner's, never an agent's")
    if h not in CONTENT_FREE and not h.startswith(("tf-testsettings", "-")):   # `[[ -f x ]]` tests a file, it reads nothing
        for a in _files_of(h, args):
            if SECRET_FILE.search(a.strip("\"'")) or (not a.startswith("-") and holds_secrets(a, cwd)):
                f["secret"].append(f"`{head}` reads {os.path.basename(a.strip(chr(34) + chr(39)))}, a file that holds secrets")
                break
    if h.startswith("python") and args and os.path.basename(args[0]) == "tf-testsettings.py" or h == "tf-testsettings.py":
        rest = args[1:] if h.startswith("python") else args
        if rest[:1] == ["move"] and len(rest) > 2:   # Sevak TF-065: both halves of a move are the owner's, or neither
            f["secret"].append(f"moving a test setting is the owner's: say in the closing message that the owner types, once: "
                               f"! python3 .tfcore/utils/tf-testsettings.py move {rest[1]} {rest[2]}")
        elif rest[:1] == ["pairs"] or (rest[:1] in (["get"], ["set-local"]) and len(rest) > 1 and _secret_key(rest[1])) \
                or (rest[:1] == ["set-local"] and len(rest) > 2 and _secret_value(rest[2])):
            f["secret"].append(
                f"setting {rest[1]} is the owner's, even a fake-mode value (a run cannot tell it from a real one): say "
                f"in the closing message that the owner types, once: ! python3 .tfcore/utils/tf-testsettings.py set-local "
                f"{rest[1]} <value>   (TrStudio TF-018)" if rest[:1] == ["set-local"] else
                "this prints or types a secret from the test settings; hand it to the program with tf-secret.sh")
    if h in ("env", "printenv") and not [a for a in args if not a.startswith("-")] or h == "printenv" and args and SECRET_NAME.search(args[0]) \
            or (h in ("export", "declare", "typeset") and any(a in ("-p", "-x", "-px") for a in args) and len(args) <= 1) \
            or (h == "set" and not args) or (h in WIN_SHELLS and re.search(r"(?i)(get-childitem|gci|dir|ls)\s+env:|/c\s+set\s*($|[&|])", joined)):
        f["secret"].append("this lists the environment, which holds the owner's keys")
    if h in ("echo", "printf", "print", "write-host", "write-output") and re.search(r"\$\{?#?([A-Za-z_][A-Za-z0-9_]*)", joined):
        for name in re.findall(r"\$\{?#?([A-Za-z_][A-Za-z0-9_]*)", joined):
            if SECRET_NAME.search(name):
                f["secret"].append(f"this prints ${name}, a secret")
                break
    if CRED_READ.search(full) and not re.search(r"(?i)cmdkey(\.exe)?\s+/(add|generic|delete)", full):
        f["secret"].append("this reads or lists a credential store")
    if DESKTOP_SHOT.search(full) or (h in WIN_SHELLS and re.search(r"(?i)copyfromscreen", joined)):
        f["secret"].append("a screenshot of the desktop can catch a password; the framework's screen tools photograph the app only, with secrets blanked")
    # --- settings -------------------------------------------------------------------------------------------------
    assigns = list(words)
    if h in ("export", "setx", "setx.exe"):
        assigns += [a if "=" in a else f"{a}=" for a in args if not a.startswith("-")]
    if h in ("env",):
        assigns += [a for a in args if re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", a)]
    if h in WIN_SHELLS:
        assigns += [f"{n}=" for n in re.findall(r"(?i)\$env:([A-Za-z_][A-Za-z0-9_]*)\s*=", joined)]
        assigns += [f"{n}=" for n in re.findall(r"(?i)\bset\s+\"?([A-Za-z_][A-Za-z0-9_]*)=", joined)]
    for w in assigns:
        name = w.split("=", 1)[0]
        if not name or ENV_OK.match(name) and not SECRET_NAME.search(name):
            continue
        if SECRET_NAME.search(name) or TEST_NAME.search(name):
            f["settings"].append(f"{name} is set in the environment: test settings come from tests/verify/testsettings.json "
                                 "(the owner's values in testsettings.Local.json), and a secret reaches a program through tf-secret.sh")
            break
    code_head = re.sub(r"[\d.]+$", "", h) in ("python", "node", "perl", "ruby", "deno", "bun", "bash", "sh", "zsh") or h in WIN_SHELLS
    for k, a in enumerate(args):
        m = FLAG_SECRET.match(a)
        val = (m.group(3) if m and m.group(2) else (args[k + 1] if m and k + 1 < len(args) else "")) if m else ""
        if m and val and not val.startswith("$") and not val.startswith("{{"):
            f["settings"].append(f"a secret is written on the command line ({a.split('=')[0]} …); use tf-secret.sh with its key")
            break
        if INLINE_SECRET.search(a) and "$" not in a and not code_head:
            f["settings"].append("a connection string or address with its password is written on the command line; use tf-secret.sh")
            break
    # --- windows --------------------------------------------------------------------------------------------------
    inst = install_script(ctx.root)
    is_inst = bool(inst) and any(a.strip("\"'").replace("\\", "/").endswith(inst) for a in [raw_head] + args)
    if not is_inst:
        if h in WIN_SHELLS or h.endswith(".exe"):
            if WIN_ALWAYS.search(full):
                f["windows"].append("this installs, changes the registry or a credential store, or sets a machine variable on the Windows side")
            elif WIN_WRITE.search(joined) and (WIN_OUT.search(joined) or _win_outside(ctx, joined)):
                f["windows"].append("this writes outside the project on the Windows side")
        if INSTALLER.search(raw_head) or any(INSTALLER.search(a) for a in args[:1]) and h in WIN_SHELLS:
            f["windows"].append("this runs an installer")
    # --- launch (TrStudio TF-013, owner 1 Dec 2026) ---------------------------------------------------------------
    # The project's own app, opened by hand with `open` or by the program inside its .app, without the launch
    # arguments the project names: it would open on the owner's own data. Another app (Docker, Simulator) is not ours.
    if h == "open" or ".app/Contents/MacOS/" in raw_head:
        needs, want = launch_rule(ctx.root)
        mine = os.path.basename(ctx.root).lower()
        words_ = [a.strip("\"'") for a in args]
        if h == "open":
            cut = words_.index("--args") if "--args" in words_ else len(words_)
            target, given = " ".join(words_[:cut]), words_[cut + 1:]
            starts = (".app" in target or " -a " in f" {target} " or " -b " in f" {target} ") and " -R " not in f" {target} "
        else:
            target, given, starts = raw_head, words_, True
        has = bool(want) and any(given[i:i + len(want)] == want for i in range(len(given)))
        if (needs or want) and starts and mine and mine in target.lower() and not has:
            f["launch"].append(f"`{head}` starts the app without {' '.join(want) if want else 'the launch arguments the project marks as needed'}")
    # --- build ----------------------------------------------------------------------------------------------------
    if h in ("dotnet", "dotnet.exe", "msbuild", "msbuild.exe") or (h in WIN_SHELLS and re.search(r"(?i)\bdotnet(\.exe)?\s+(build|run|test|publish|restore|pack|msbuild|watch)\b", joined)):
        sub = (args[:1] or [""])[0].lower() if h.startswith("dotnet") else "msbuild"
        if h in WIN_SHELLS:
            sub = re.search(r"(?i)\bdotnet(\.exe)?\s+(\w+)", joined).group(2).lower()
        text, art = joined, os.path.join(ctx.root, "tests", ".artifacts") + "/"
        projs = [ctx.resolve(win_to_posix(a) or a, cwd) for a in args[1:] if re.search(r"(?i)\.(csproj|sln|slnx|fsproj)$", a)]
        inside_art = lambda w: bool(w) and (w + "/").startswith(art)
        fixture = all(inside_art(w) for w in projs) if projs else inside_art(cwd)   # a test fixture under tests/.artifacts
        if sub in DOTNET_BUILDS and "--no-build" not in text and not fixture:
            ap = re.search(r"(?i)(?:--artifacts-path[ =]|[-/]p(?:roperty)?:ArtifactsPath=)\s*\"?([^\s\"]+)", text)
            inside = False
            if ap:
                p = win_to_posix(ap.group(1)) or ap.group(1)
                a = ctx.resolve(p, cwd)
                inside = bool(a) and (a + "/").startswith(art)
            if not inside and not (sub == "run" and ".cs" in text):
                f["build"].append(f"`dotnet {sub}` would write the repository's bin and obj, which the owner's own copy of the app "
                                  "may be running from; build with --artifacts-path tests/.artifacts/build, or use tf-build.sh")


def _win_outside(ctx, text):
    """a Windows path in the text that is not under the project (C:\\x\\y or C:/x)"""
    for p in re.findall(r"(?i)\b[a-z]:[\\/][^\s'\";|&<>]*", text):
        a = win_to_posix(p)
        if a and not (os.path.normpath(a) + "/").startswith(ctx.root + "/"):
            return True
    return False


READ_CALL = re.compile(r"open\(|read_text|read_bytes|readFileSync|readFile\(|json\.load|Get-Content|\bcat\b|\bhead\b|\btail\b|"
                       r"glob|listdir|scandir|os\.walk|readdir|File\.Read|\bls\b|Get-ChildItem|\bdir\b")


def check_code(ctx, code):
    """program text an interpreter runs: a line that READS the user-secrets folder or a secrets file, a credential store, a
    desktop screenshot. A line that only names one (a test fixture's text, a message) reads nothing (AstroLyfe TF-068)."""
    for line in code.split("\n"):
        if not READ_CALL.search(line):
            continue
        if USER_SECRETS.search(line):
            ctx.found["secret"].append("a program that reads the user-secrets folder")
            break
        m = next((m for m in re.finditer(r"""["'`]([^"'`\n]*)["'`]""", line) if SECRET_FILE.search(m.group(1)) or holds_secrets(m.group(1), ctx.cwd)), None)
        if m:
            ctx.found["secret"].append(f"a program that opens {os.path.basename(m.group(1))}, a file that holds secrets")
            break
    if CRED_READ.search(code) or DESKTOP_SHOT.search(code):
        ctx.found["secret"].append("a program that reads a credential store or photographs the desktop")
    if re.search(r"\.screenshot\(", code) and "guardScreenshots" not in code:   # an agent's own picture of a page (30 Nov 2026)
        ctx.found["secret"].append("a program that photographs a page without the secret mask: call guardScreenshots(page) "
                                   "from .tfcore/utils/tf-secret-mask.mjs first")


def check_tool(ctx, tool, ti):
    """the Read, Grep, Glob, Write and Edit tools: a secrets file or the user-secrets folder is never opened"""
    p = str(ti.get("file_path") or ti.get("notebook_path") or ti.get("path") or "")
    pat = str(ti.get("pattern") or "") if tool in ("Glob",) else ""
    glob = str(ti.get("glob") or "")
    for x in (p, pat, glob):
        if x and (USER_SECRETS.search(x) or SECRET_FILE.search(x.rstrip("/")) or holds_secrets(x, ctx.cwd)):
            return f"the {tool} tool opens {x}: the user-secrets folder and files that hold secrets (testsettings.Local.json, " \
                   "secrets.json, .env) are never read, listed or written by an agent; a value reaches a program through tf-secret.sh"
    return None


# --- documents inside a build (owner, 30 Nov 2026) -------------------------------------------------------------------------
# A build, a fix and a verify never edit the BRD, the UI design or the mockups; the one lawful way is the document step the
# build runs first when the owner's request asks for a document change: `tf-phase.sh start amend-docs <App>` (it nests inside
# the build and gets its own run record), the edits, `tf-phase.sh end amend-docs`, then the build.
DOC = re.compile(r"^docs/(?:[^/]+-(?:P\d+-)?(?:BRD|UIDesign)\.md|mockups/.+)$")
NO_DOCS = {"build-phase", "fix-issues", "verify-phase"}


def running(root):
    try:
        p = os.path.join(root, ".tfcore", ".session", "phase.json")
        import time
        if time.time() - os.path.getmtime(p) > 24 * 3600:
            return ""
        return (json.load(open(p, encoding="utf-8")) or {}).get("cmd") or ""
    except (OSError, ValueError, AttributeError):
        return ""


def doc_write(ctx, path, cwd=None):
    a = ctx.resolve(path, cwd) if path else None
    if not a or not (a + "/").startswith(ctx.root + "/"):
        return
    rel = os.path.relpath(a, ctx.root).replace(os.sep, "/")
    cmd = running(ctx.root) if DOC.match(rel) else ""
    if cmd in NO_DOCS:
        ctx.found["docs"].append(f"{rel} is a document; {cmd} does not edit it outside the document step")
