#!/usr/bin/env python3
"""tf-release-number.py — on a library, is a release number written that no release tag carries? (TrBlazeUI TF-009)

    python3 .tfcore/utils/tf-release-number.py [<root>] [--warn]

The number of a release is the owner's: the release tag sets it. An agent asked for a release chose the next
number itself and wrote it into the version property, the change log, the AI reference, the guide, the status
file and the release notes, and every check passed. This reads the project's release tags from its .git folder
(files only; no git command runs) and looks for a number above the highest tag and up to the next major one:

    the version property   <Version>, <PackageVersion>, <VersionPrefix> in *.props and *.csproj; "version" in
                           package.json; version = in pyproject.toml
    the documents          *.md in the root and docs/ (not docs/OldDocs/): a number in a heading, after the
                           library's name, or after "version", "release", "released", "since", "new in", "as of"

Each one is a FAIL line (WARN with --warn) and the exit is 1. Run by tf-doc-check.sh when it checks
PROJECT-STATUS.md or --app. Says nothing and exits 0 when the project is not a library
(metrics.project_type or appKind in core-config.yaml), or when it has no release tag to compare with.
"""
import glob
import os
import re
import sys

NUM = r"v?(\d+)\.(\d+)\.(\d+)(?![\w.]*\d)"
PROP = re.compile(r"<(?:Version|PackageVersion|VersionPrefix)>\s*" + NUM + r"|^\s*\"version\"\s*:\s*\"" + NUM + r"|^version\s*=\s*\"" + NUM, re.M)
SKIP = ("node_modules", "bin", "obj", ".git", "tests", "OldDocs", ".tfcore", ".claude", ".opencode")


def read(p):
    try:
        with open(p, encoding="utf-8", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def tags(root):
    t = read(os.path.join(root, ".git", "packed-refs"))
    names = re.findall(r"(?m) refs/tags/(\S+)$", t)
    d = os.path.join(root, ".git", "refs", "tags")
    for base, _, files in os.walk(d):
        names += [os.path.relpath(os.path.join(base, f), d).replace(os.sep, "/") for f in files]
    out = []
    for n in names:
        m = re.search(r"(?:^|[/\-_])" + NUM + "$", n)
        if m:
            out.append(tuple(int(x) for x in m.groups()))
    return max(out) if out else None


def library(root):
    t = read(os.path.join(root, ".tfcore", "core-config.yaml"))
    return bool(re.search(r"(?m)^\s+project_type:\s*['\"]?lib", t) or re.search(r"(?m)^appKind:\s*['\"]?lib", t))


def app_name(root):
    m = re.search(r"(?m)^appName:\s*['\"]?([\w.\-]+)", read(os.path.join(root, ".tfcore", "core-config.yaml")))
    return m.group(1) if m else os.path.basename(root)


def main(argv):
    warn = "--warn" in argv
    args = [a for a in argv if not a.startswith("--")]
    root = os.path.abspath(args[0] if args else os.environ.get("TF_PROJECT_DIR") or os.getcwd())
    if not library(root):
        return 0
    top = tags(root)
    if not top:
        return 0
    over = lambda v: top < v <= (top[0] + 1, 0, 0)  # noqa: E731
    tag = ".".join(map(str, top))
    found = []
    props = [p for pat in ("*.props", "*.csproj", "package.json", "pyproject.toml", "src/**/*.props", "src/**/*.csproj")
             for p in glob.glob(os.path.join(root, pat), recursive=True)]
    for p in sorted(set(props)):
        if any(s in p[len(root):].split(os.sep) for s in SKIP):
            continue
        for m in PROP.finditer(read(p)):
            v = tuple(int(x) for x in m.groups() if x is not None)
            if over(v):
                found.append((os.path.relpath(p, root), ".".join(map(str, v)), "the version property"))
    name = re.escape(app_name(root))
    said = re.compile(r"(?i)(?:^#{1,6}\s[^\n]*?|\b(?:" + name + r"|version|releases?|released|since|new in|as of)[\s:*`\[(]{1,4})" + NUM)
    for p in sorted(glob.glob(os.path.join(root, "*.md")) + glob.glob(os.path.join(root, "docs", "*.md"))):
        seen = set()
        for i, line in enumerate(read(p).splitlines(), 1):
            for m in said.finditer(line):
                v = tuple(int(x) for x in m.groups())
                if over(v) and v not in seen:
                    seen.add(v)
                    found.append((f"{os.path.relpath(p, root)}:{i}", ".".join(map(str, v)), "a release number"))
    word = "WARN" if warn else "FAIL"
    for where, v, what in found:
        print(f"{word}  {where}  {what} {v} is above the last release tag ({tag}): the tag sets a release's number, "
              "the owner names it. Write \"new in the next release\" and leave the version property as it was.")
    return 1 if found and not warn else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
