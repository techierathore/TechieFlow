#!/usr/bin/env python3
"""tf-mockup-gate.py — the Stop hook's mockup step: a command that drew or changed mockups ends only on a clean check.

    TF_HOOK_INPUT='<stop hook json>' python3 .tfcore/utils/tf-mockup-gate.py --root <project>

Called by .tfcore/hooks/guard-status-html.sh on every turn end. It acts only on the turn that closes a command
(PROJECT-STATUS.md written since the session began) when that command is *mockups, *amend-docs or a day-1 task,
or when a mockup, a UI design or the owner's findings changed in this session. Then, each line naming its fix:
  1. tf-mockup-check.sh --app <App> FAILs                          -> fix the mockup, the UI design or a finding
  2. *amend-docs was handed an owner's review (a file the prompt names, "review" or "issues" in its name) and a
     point of it has no finding in docs/<App>-Owner-Findings.md     -> record it, scoped, as a pattern where one fits
  3. a finding that no code can check ("ask") has no answer, per screen, in the closing message's table
     ("| <screen> | <finding id> | <question> | <answer> |")       -> answer it
Exit 0 lets the turn end, 2 refuses it (the lines on stderr). Honours stop_hook_active. Python 3 standard library only.
"""
import argparse
import glob
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CMDS = {"mockups", "amend-docs", "day1-greenfield", "day1-brownfield"}


def session_start(root):
    d = os.path.join(root, ".tfcore", ".session")
    times = [os.path.getmtime(p) for p in (os.path.join(d, "claude-code.json"), os.path.join(d, "opencode.json")) if os.path.isfile(p)]
    return max(times) if times else None


def changed_since(root, start):
    pats = ["docs/mockups/*.htm*", "docs/*UIDesign.md", "docs/*-Owner-Findings.md"]
    return [p for pat in pats for p in glob.glob(os.path.join(root, pat)) if os.path.getmtime(p) >= start]


def prompts(data, start):
    """the person's own words in this session, from the transcript"""
    out, path = [], data.get("transcript_path")
    if not path or not os.path.isfile(path):
        return out
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            try:
                r = json.loads(line)
            except Exception:
                continue
            if r.get("type") != "user" or r.get("isMeta"):
                continue
            c = (r.get("message") or {}).get("content")
            out += [c] if isinstance(c, str) else [x.get("text", "") for x in (c or []) if isinstance(x, dict) and x.get("type") == "text"]
    return out


def review_files(root, texts):
    found = set()
    for t in texts:
        for m in re.findall(r"(~?[\w./-]+\.(?:txt|md))", t):
            p = os.path.expanduser(m)
            p = p if os.path.isabs(p) else os.path.join(root, p)
            if os.path.isfile(p) and re.search(r"review|issue|finding", os.path.basename(p), re.I):
                found.add(p)
    return sorted(found)


def main(argv=None):
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.getcwd())
    a = ap.parse_args(argv)
    try:
        data = json.loads(os.environ.get("TF_HOOK_INPUT", "") or "{}")
    except Exception:
        return 0
    if data.get("stop_hook_active"):
        return 0
    root, start = os.path.abspath(a.root), None
    start = session_start(root)
    status = os.path.join(root, "PROJECT-STATUS.md")
    if start is None or not os.path.isfile(status) or os.path.getmtime(status) < start:
        return 0                     # not the turn that closes a command
    try:
        cmd = json.load(open(os.path.join(root, ".tfcore", ".session", "phase.json"))).get("cmd", "")
    except Exception:
        cmd = ""
    if cmd not in CMDS and not changed_since(root, start):
        return 0
    apps = sorted({re.match(r"^(.+?)-(?:P\d+-)?UIDesign\.md$", os.path.basename(f)).group(1)
                   for f in glob.glob(os.path.join(root, "docs", "*UIDesign.md")) if re.match(r"^(.+?)-(?:P\d+-)?UIDesign\.md$", os.path.basename(f))})
    if not apps or not os.path.isdir(os.path.join(root, "docs", "mockups")):
        return 0
    reviews = review_files(root, prompts(data, start)) if cmd == "amend-docs" else []
    message = data.get("last_assistant_message") or ""
    problems = []
    for app in apps:
        args = [sys.executable, os.path.join(HERE, "tf-mockup-check.py"), "--app", app, "--root", root, "--quiet"]
        for r in reviews:
            args += ["--review", r]
        out = subprocess.run(args, cwd=root, capture_output=True, text=True, timeout=300).stdout
        fails = [l for l in out.splitlines() if l.startswith("FAIL")]
        if fails:
            problems.append(f"{app}'s mockups fail the mockup check ({len(fails)} line(s)). Fix each, then run: "
                            f"bash .tfcore/utils/tf-mockup-check.sh --app {app}" + "".join(f" --review {r}" for r in reviews))
            problems += ["  " + l for l in fails[:12]]
        asks = [l for l in out.splitlines() if l.startswith("ASK")]
        unanswered = []
        for l in asks:
            m = re.match(r"^ASK\s+owner (\S+): (\S+): (.*)$", l)
            if not m:
                continue
            row = [x for x in message.splitlines() if m.group(1) in x and re.search(r"(?<![\w-])" + re.escape(m.group(2)) + r"(?![\w-])", x)]
            if not any(len([c for c in r.strip().strip("|").split("|") if c.strip()]) >= 4 for r in row):
                unanswered.append(f"  {m.group(1)} {m.group(2)}: {m.group(3)}")
        if unanswered:
            problems.append(f"{len(unanswered)} owner finding(s) no code can check are not answered per screen in the closing message. "
                            f"Print the table with: bash .tfcore/utils/tf-mockup-check.sh --app {app} --ask — and fill the Answer column:")
            problems += unanswered[:12]
    if not problems:
        return 0
    print("BLOCKED by TechieFlow policy: the mockups are not done (tf-mockup-check.sh).", file=sys.stderr)
    for p in problems:
        print(" - " + p, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
