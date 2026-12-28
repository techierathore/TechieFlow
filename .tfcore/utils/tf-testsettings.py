#!/usr/bin/env python3
"""tf-testsettings.py — the verify harness's settings, read the way .NET reads appsettings (Sevak TF-015).

    python3 .tfcore/utils/tf-testsettings.py get <Key:Path> [--env-name OLD_VARIABLE]
    python3 .tfcore/utils/tf-testsettings.py pairs <Key:Path>       # NAME=VALUE per line, from an object
    python3 .tfcore/utils/tf-testsettings.py show                   # every key, passwords masked
    python3 .tfcore/utils/tf-testsettings.py set-local <Key:Path> <value>
    python3 .tfcore/utils/tf-testsettings.py move <From:Key> <To:Key>   # both halves in the Local file (Sevak TF-065)

Two files, laid one over the other key by key, as appsettings.json and appsettings.Development.json are:
  tests/verify/testsettings.json        committed; every key, with empty values
  tests/verify/testsettings.Local.json  git-ignored; this machine's real values (passwords included)
A key missing from the Local file keeps the committed value; nested objects merge, any other value
replaces. Keys are read with ':' (or '.') between levels, as `dotnet user-secrets` writes them:
`Verify:Runner`, `TestUsers:1:Password`. TF_TESTSETTINGS_DIR names another folder (the self-tests).

No environment variable is a setting (stack rules Q1 and Q11.2: appsettings-style files only). For one
release, `get --env-name OLD` still reads the old variable when the files leave the key empty, and prints
on stderr which key in testsettings.Local.json to move it to. The framework's keys:
  Verify:Runner           wsl | windows: the side of a WSL machine a web head runs on   (was TF_BOOT_RUNNER)
  Verify:BootWaitSeconds  seconds a web copy has to answer, default 120                  (was TF_BOOT_WAIT)
  Verify:WindowsAppData   the Windows %APPDATA% seen from WSL, for user-secrets          (was TF_WIN_APPDATA)
  Verify:AppEnv           {"NAME": "value"} handed to the app at boot, as --env NAME=VALUE
  Verify:Login:Path / User / Password   the screen and mockup checks' sign-in (--login-path/--user/--password)
  Verify:Login:TestUser   the Test users number to sign in as, when User is empty (its Email and Password); unset: the
                          usage guide's owner-role user, its password where the guide's Test users table says (TF-063)
  Verify:Screens:Sizes    more windows for the screen check, "WIDTHxHEIGHT@RATIO,…" ("950x546@1.5"; Sevak TF-046)
  Verify:Db:Engine        postgres | sqlserver | mysql | sqlite; empty = no database (tf-db-reach.py, tf-resources.py)
  Verify:Db:Server        the TEST server's maintenance-database connection; Local file only (else Db:ConnectionString)
  Verify:Db:OwnerDatabases  the owner's own databases, never reached or dropped (else Db:OwnerDatabases; none = the app's name)
  Verify:Db:TestPrefix    what every database a test makes starts with, default tft_<app lowercased>_
  Verify:Published        a published build (.exe, .app or its folder) the boot starts instead of building (--published wins)
  Verify:Launch:Arguments the app's launch arguments, one string or a JSON array; every launch carries them (--args wins)
  Verify:Launch:NeedsArguments  true: never started without them; a running copy is attached to, else NONE kind=launch-args
  Verify:InstallScript    the project's own install script: the one act a run may do outside the project (tf_guard_data.py)
  TestUsers:<n>:Email / Password / FirstName / LastName   the usage guide's Test users, by their number
  AppManager:BaseUrl / ApiKey / ApplicationId / DeviceId  for tf-register-test-users.mjs only
`get` prints the value (an empty line when unset) and exits 0; `set-local` writes only the Local file.
Python 3 standard library only.
"""
import json
import os
import re
import sys

DIR = os.environ.get("TF_TESTSETTINGS_DIR") or os.path.join("tests", "verify")
BASE = os.path.join(DIR, "testsettings.json")
LOCAL = os.path.join(DIR, "testsettings.Local.json")


def _read(path):
    try:
        with open(path, encoding="utf-8-sig") as f:
            v = json.load(f)
    except FileNotFoundError:
        return {}
    except (OSError, ValueError) as e:
        sys.stderr.write(f"tf-testsettings: {path} is not valid JSON ({e}); it is ignored\n")
        return {}
    return v if isinstance(v, dict) else {}


def _layer(base, over):
    out = dict(base)
    for k, v in over.items():
        if isinstance(v, dict) and isinstance(out.get(k), dict):
            out[k] = _layer(out[k], v)
        else:
            out[k] = v
    return out


def settings():
    return _layer(_read(BASE), _read(LOCAL))


def _path(key):
    return [p for p in re.split(r"[:.]", key) if p]


def lookup(tree, key):
    node = tree
    for part in _path(key):
        if isinstance(node, dict):
            # .NET configuration keys are case-insensitive
            hit = next((k for k in node if k.lower() == part.lower()), None)
            if hit is None:
                return None
            node = node[hit]
        elif isinstance(node, list) and part.isdigit() and int(part) < len(node):
            node = node[int(part)]
        else:
            return None
    return node


def text(v):
    if v is None:
        return ""
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (dict, list)):
        return json.dumps(v)
    return str(v)


_GUIDE = None


def guide_users():
    """the usage guide's Test users table (Chatur TF-063, as tf-testsettings.mjs): n, email, role, and the
    `<key>` in `<file>` its Password source names"""
    global _GUIDE
    if _GUIDE is not None:
        return _GUIDE
    _GUIDE = []
    root = os.environ.get("TF_PROJECT_DIR") or "."
    try:
        docs = sorted(f for f in os.listdir(os.path.join(root, "docs")) if re.match(r"^[^-]+-(P\d+-)?Usage-?Guide\.md$", f, re.I))
    except OSError:
        return _GUIDE
    for f in docs:
        body = open(os.path.join(root, "docs", f), encoding="utf-8", errors="replace").read()
        h = re.search(r"(?im)^(#{2,3})\s+(?:\d+[.)]\s*)?Test users?\b[^\n]*\n", body)
        if not h:
            continue
        sec = re.split(rf"(?m)^#{{1,{len(h.group(1))}}} ", body[h.end():])[0]
        rows = [[c.strip() for c in ln.strip().strip("|").split("|")] for ln in sec.split("\n") if ln.strip().startswith("|")]
        if len(rows) < 3:
            continue
        head = [c.lower() for c in rows[0]]
        col = lambda rx: next((i for i, c in enumerate(head) if re.search(rx, c)), -1)
        cn, cu, cp, cr = col(r"^#|^no\.?$|number"), col(r"user|email|address|login"), col(r"password"), col(r"role")
        for r in rows[2:]:
            cell = lambda i: r[i] if 0 <= i < len(r) else ""
            em = re.search(r"[\w.+-]+@[\w-]+(\.[\w-]+)+", cell(cu))
            src = re.search(r"`([^`]+)`\s+in\s+`([^`]+)`", cell(cp))
            num = re.search(r"\d+", cell(cn))
            _GUIDE.append({"n": num.group(0) if num else str(len(_GUIDE) + 1), "email": em.group(0) if em else "", "role": cell(cr),
                           "key": src.group(1) if src else "", "file": src.group(2) if src else ""})
        if _GUIDE:
            break
    return _GUIDE


def _guide_value(n, field):
    u = next((x for x in guide_users() if x["n"] == str(n)), None)
    if not u:
        return ""
    if field == "email":
        return u["email"]
    if not (u["key"] and u["file"]):
        return ""
    return text(lookup(_read(os.path.join(os.environ.get("TF_PROJECT_DIR") or ".", u["file"])), u["key"]))


def login_user(s):
    n = text(lookup(s, "Verify:Login:TestUser"))
    if n:
        return n
    g = [u for u in guide_users() if u["email"]]
    return (next((u for u in g if re.search(r"owner|admin", u["role"], re.I)), None) or (g[0] if g else {})).get("n", "")


def get(key, env_name=None):
    s = settings()
    v = text(lookup(s, key))
    k = key.lower().replace(".", ":")
    tu = re.match(r"^testusers:([^:]+):(email|password)$", k)
    if not v and tu:
        v = _guide_value(tu.group(1), tu.group(2))
    if k in ("verify:login:user", "verify:login:password") and not v:
        n = login_user(s)
        f = "Email" if k.endswith("user") else "Password"
        v = (text(lookup(s, f"TestUsers:{n}:{f}")) or _guide_value(n, f.lower())) if n else ""
    if not v and env_name and os.environ.get(env_name):
        sys.stderr.write(f"tf-testsettings: {env_name} is read for one more release only; move it to "
                         f"{LOCAL} as \"{key}\" (no environment variable is a setting, stack rule Q11.2)\n")
        v = os.environ[env_name]
    return v


def set_local(key, value):
    tree = _read(LOCAL)
    node = tree
    parts = _path(key)
    for part in parts[:-1]:
        hit = next((k for k in node if k.lower() == part.lower()), part)
        if not isinstance(node.get(hit), dict):
            node[hit] = {}
        node = node[hit]
    last = next((k for k in node if k.lower() == parts[-1].lower()), parts[-1])
    node[last] = value
    os.makedirs(DIR, exist_ok=True)
    tmp = LOCAL + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(tree, f, indent=2)
        f.write("\n")
    os.replace(tmp, LOCAL)


def _mask(tree):
    if isinstance(tree, dict):
        # a connection string carries its password too (owner, 30 Nov 2026: `show` is the one view of the settings an agent gets)
        return {k: ("***" if re.search(r"(?i)pass|pwd|secret|token|key|conn|credential", k) and tree[k] else _mask(tree[k])) for k in tree}
    if isinstance(tree, list):
        return [_mask(v) for v in tree]
    # Sevak TF-064: a secret under a key that does not look secret (Verify:Db:Server holding a connection string)
    if isinstance(tree, str) and re.search(r"(?i)(^|[;\s])(password|pwd)\s*=|://[^/\s:@]+:[^/\s@]+@", tree):
        return "***"
    return tree


def main(argv):
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print(__doc__)
        return 0 if len(argv) >= 2 else 3
    cmd = argv[1]
    if cmd == "get" and len(argv) >= 3:
        env = argv[argv.index("--env-name") + 1] if "--env-name" in argv else None
        print(get(argv[2], env))
        return 0
    if cmd == "pairs" and len(argv) >= 3:
        v = lookup(settings(), argv[2])
        if isinstance(v, dict):
            for k, x in v.items():
                if x is not None and text(x) != "":
                    print(f"{k}={text(x)}")
        return 0
    if cmd == "show":
        print(json.dumps(_mask(settings()), indent=2))
        return 0
    if cmd == "set-local" and len(argv) >= 4:
        set_local(argv[2], argv[3])
        return 0
    if cmd == "move" and len(argv) >= 4:   # the value under From goes to To, From is emptied; nothing printed
        v = get(argv[2])
        if not v:
            print(f"tf-testsettings: {argv[2]} is empty; nothing to move", file=sys.stderr)
            return 1
        set_local(argv[3], v)
        set_local(argv[2], "")
        print(f"tf-testsettings: moved {argv[2]} to {argv[3]} in testsettings.Local.json")
        return 0
    print(__doc__)
    return 3


if __name__ == "__main__":
    sys.exit(main(sys.argv))
