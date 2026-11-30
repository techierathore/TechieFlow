#!/usr/bin/env python3
"""tf-secret.py — hand a value from the test settings file to a program without showing it (owner, 30 Nov 2026).

    bash .tfcore/utils/tf-secret.sh [--env NAME=<Key:Path>]… [--stdin <Key:Path>] -- <command> [args, {{Key:Path}} in any]

WHY. AstroLyfe's run of 29-30 Nov printed the first characters of keys and passwords into the conversation and read the
owner's user-secrets file to get them. The rule is now: secrets are used, never shown. An agent names the KEY
(`Db:Password`, `Verify:Login:Password`, `TestUsers:1:Password`); this helper reads the value from the test settings
file (tests/verify/testsettings.json with the owner's tests/verify/testsettings.Local.json over it, the way
tf-testsettings.py reads them) and gives it to the program three ways:
  --env NAME=Key      in the program's environment only (PGPASSWORD, SQLCMDPASSWORD, …)
  --stdin Key         on the program's standard input, then end of input (docker login --password-stdin, …)
  {{Key}}             in place of that text inside an argument
Everything the program prints, out and error, passes through a mask: every value this command used, and every other
password, key, token or connection value in the settings, is replaced by ****, so a tool that echoes its input still
shows nothing. A key the owner has not filled stops the command (exit 3) with the key and the file named, never a
value. The program's own exit status is returned. The guard (tf_guard.py) reads the command after `--` like any other.
Python 3 standard library only.
"""
import importlib.util
import os
import re
import subprocess
import sys
import threading

HERE = os.path.dirname(os.path.abspath(__file__))
SECRET_KEY = re.compile(r"(?i)pass|secret|token|key|conn|credential")


def settings():
    spec = importlib.util.spec_from_file_location("tf_testsettings", os.path.join(HERE, "tf-testsettings.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.settings()


def lookup(tree, key):
    cur = tree
    for part in re.split(r"[:.]", key):
        if isinstance(cur, dict) and part in cur:
            cur = cur[part]
        elif isinstance(cur, list) and part.isdigit() and int(part) < len(cur):
            cur = cur[int(part)]
        else:
            return ""
    return "" if isinstance(cur, (dict, list)) or cur is None else str(cur)


def all_secrets(tree, path=""):
    out = []
    if isinstance(tree, dict):
        for k, v in tree.items():
            out += all_secrets(v, f"{path}:{k}" if path else k) if isinstance(v, (dict, list)) else (
                [str(v)] if v not in (None, "") and SECRET_KEY.search(k) else [])
    elif isinstance(tree, list):
        for i, v in enumerate(tree):
            out += all_secrets(v, f"{path}:{i}")
    return out


def usage(msg):
    sys.stderr.write(f"tf-secret: {msg}\nusage: tf-secret.sh [--env NAME=<Key:Path>]… [--stdin <Key:Path>] -- <command> [args with {{{{Key:Path}}}}]\n")
    sys.exit(2)


def main(argv):
    envs, stdin_key, i = [], None, 0
    while i < len(argv) and argv[i] != "--":
        a = argv[i]
        if a == "--env" and i + 1 < len(argv) and "=" in argv[i + 1]:
            envs.append(argv[i + 1].split("=", 1))
            i += 2
        elif a == "--stdin" and i + 1 < len(argv):
            stdin_key = argv[i + 1]
            i += 2
        else:
            usage(f"unknown option {a}")
    cmd = argv[i + 1:]
    if not cmd:
        usage("no command after --")
    tree = settings()
    used, missing = {}, []
    keys = [k for _, k in envs] + ([stdin_key] if stdin_key else []) + [m for a in cmd for m in re.findall(r"\{\{([^}]+)\}\}", a)]
    for k in keys:
        v = lookup(tree, k)
        (used.__setitem__(k, v) if v else missing.append(k))
    if missing:
        sys.stderr.write("tf-secret: not set in the test settings: " + ", ".join(dict.fromkeys(missing)) +
                         ". The owner fills it in tests/verify/testsettings.Local.json; the command was not run.\n")
        return 3
    env = dict(os.environ)
    for name, k in envs:
        env[name] = used[k]
    args = [re.sub(r"\{\{([^}]+)\}\}", lambda m: used[m.group(1)], a) for a in cmd]
    masks = sorted({v for v in list(used.values()) + all_secrets(tree) if len(v) >= 3}, key=len, reverse=True)

    def mask(text):
        for v in masks:
            text = text.replace(v, "****")
        return text

    try:
        p = subprocess.Popen(args, env=env, stdin=subprocess.PIPE if stdin_key else None,
                             stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    except OSError as e:
        sys.stderr.write(mask(f"tf-secret: could not start {cmd[0]}: {e.strerror}\n"))
        return 127

    def pump(src, dst):
        for line in iter(src.readline, b""):
            dst.write(mask(line.decode("utf-8", "replace")))
            dst.flush()

    threads = [threading.Thread(target=pump, args=(p.stdout, sys.stdout)), threading.Thread(target=pump, args=(p.stderr, sys.stderr))]
    for t in threads:
        t.start()
    if stdin_key:
        try:
            p.stdin.write((used[stdin_key] + "\n").encode())
            p.stdin.close()
        except OSError:
            pass
    rc = p.wait()
    for t in threads:
        t.join()
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
