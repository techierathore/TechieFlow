#!/usr/bin/env python3
"""tf-standards-scan.py — the standards a project's TEST code must meet, checked before every verify (owner, 30 Nov 2026).

    python3 .tfcore/utils/tf-standards-scan.py [--root <project>]

Rule 1: test settings come from the test settings file, never from an environment variable. Test code (tests/, any
*Tests* or *.Tests project, *.spec.* and *.test.* files) that reads a setting from the environment fails, with file
and line: process.env.X / process.env['X'] / Deno.env.get (TypeScript, JavaScript), Environment.GetEnvironmentVariable
and AddEnvironmentVariables (C#), os.environ / os.getenv (Python), $env:X (PowerShell), System.getenv (Java). Settings
are read from tests/verify/testsettings.json with the owner's testsettings.Local.json over it (the stack's own
appsettings-style reader in C#; a small reader in TypeScript, as a project's tests/verify/_settings.ts may).
Not settings, and so allowed: the framework's own hand-over to a seed or a test run that has no settings key (TF_*, and
APPIUM_URL for a Mac head), what a shell or runner itself sets (CI, PATH, HOME, TMPDIR, TEMP, TMP, TZ, PWD, and Windows'
own folders: USERPROFILE, LOCALAPPDATA, APPDATA, PROGRAMDATA, PROGRAMFILES), and a PowerShell line that gives a variable
a value for the program the test starts (`$env:NAME = …` sets, it does not read). BASE_URL and
CDP_URL are not allowed: tf-verify-tests.sh writes the same address into the settings file as Verify:BaseUrl and
Verify:CdpUrl (tf-verify-settings.py) and still sets the two variables for now; they go in a later release.
Exit 0 every rule holds, 1 a rule fails (each problem printed), 2 no such folder. Prints no value. Standard library only.
"""
import os
import re
import sys

SKIP = {"node_modules", "bin", "obj", ".artifacts", ".git", ".tfcore", ".claude", ".opencode", "dist", "build", ".verify", "playwright-report", "test-results"}
CODE = (".ts", ".tsx", ".js", ".mjs", ".cjs", ".cs", ".py", ".ps1", ".java", ".kt")
# NUGET_PACKAGES and DOTNET_ROOT are the toolchain's own folders, set by the machine for dotnet as PATH is: a test that
# builds a fixture project must find the same packages dotnet uses (Chatur TF-060).
ALLOWED = re.compile(r"^(TF_[A-Z0-9_]*|APPIUM_URL|CI|PATH|HOME|TMPDIR|TEMP|TMP|TZ|PWD|USERPROFILE|LOCALAPPDATA|APPDATA|PROGRAMDATA|PROGRAMFILES|NUGET_PACKAGES|DOTNET_ROOT)$")
READS = [
    re.compile(r"process\.env\.([A-Za-z_][A-Za-z0-9_]*)"),
    re.compile(r"process\.env\[\s*['\"`]([^'\"`]+)['\"`]\s*\]"),
    re.compile(r"Deno\.env\.get\(\s*['\"]([^'\"]+)['\"]"),
    re.compile(r"Environment\.GetEnvironmentVariable\(\s*(?:@?\"([^\"]*)\"|([A-Za-z_][A-Za-z0-9_.]*))"),
    re.compile(r"\.AddEnvironmentVariables\(()"),
    re.compile(r"os\.environ(?:\.get)?\s*[\[(]\s*['\"]([^'\"]+)['\"]"),
    re.compile(r"os\.getenv\(\s*['\"]([^'\"]+)['\"]"),
    re.compile(r"\$env:([A-Za-z_][A-Za-z0-9_]*)"),
    re.compile(r"System\.getenv\(\s*\"([^\"]*)\""),
]


def is_test(rel):
    parts = rel.replace("\\", "/").split("/")
    name = parts[-1]
    return parts[0] == "tests" or any(re.search(r"(?i)(^|[.\-_])tests?($|[.\-_])", p) for p in parts[:-1]) \
        or re.search(r"\.(spec|test)\.[a-z]+$", name) or re.search(r"(?i)tests?\.cs$", name)


def main(argv):
    root = argv[argv.index("--root") + 1] if "--root" in argv else os.getcwd()
    if not os.path.isdir(root):
        print(f"tf-standards-scan: no folder {root}")
        return 2
    problems, files = [], 0
    for cur, dirs, names in os.walk(root):
        # a Python environment holds other people's packages and their tests (TrStudio TF-017: sympy, mpmath and numpy
        # tests inside data/local-voice/venv read as the project's 1,450 test files)
        if os.path.isfile(os.path.join(cur, "pyvenv.cfg")):
            dirs[:] = []
            continue
        dirs[:] = [d for d in dirs if d not in SKIP and d not in ("site-packages", "dist-packages", "__pycache__")]
        for n in names:
            if not n.endswith(CODE):
                continue
            path = os.path.join(cur, n)
            rel = os.path.relpath(path, root)
            if not is_test(rel):
                continue
            files += 1
            try:
                lines = open(path, encoding="utf-8", errors="replace").read().split("\n")
            except OSError:
                continue
            for no, line in enumerate(lines, 1):
                s = line.strip()
                if s.startswith(("//", "#", "*", "/*")):
                    continue
                for rx in READS:
                    for m in rx.finditer(line):
                        name = next((g for g in m.groups() if g), "") if m.groups() else ""
                        if name and ALLOWED.match(name):
                            continue
                        # `$env:NAME = …` gives a value to the program the test starts (the app's own test-data
                        # switch); it reads nothing. Chatur's installed-app tests were failed for it (1 Dec 2026).
                        if rx.pattern.startswith(r"\$env:") and re.match(r"\s*=(?!=)", line[m.end():]):
                            continue
                        problems.append(f"        {rel}:{no} reads {name or 'the environment'} from the environment")
    print(("PASS" if not problems else "FAIL") + f"  test code reads its settings from the test settings file, never from the environment ({files} test files read)")
    for p in problems[:60]:
        print(p)
    if len(problems) > 60:
        print(f"        … and {len(problems) - 60} more")
    if problems:
        print("        Read each setting from tests/verify/testsettings.json (the owner's values in testsettings.Local.json); "
              "a secret reaches a program through bash .tfcore/utils/tf-secret.sh.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
