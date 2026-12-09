#!/usr/bin/env python3
"""tf-upstream-feedback.py — the entries the projects filed against TechieFlow that this repository has not answered.

    python3 scripts/tf-upstream-feedback.py [--projects ~/MyCode] [--repo .]     the list; exit 1 while one is open
    python3 scripts/tf-upstream-feedback.py --session-start                      the list for a session's start; exit 0
    TF_HOOK_INPUT='<stop json>' python3 scripts/tf-upstream-feedback.py --stop-gate    exit 2 while one is open

Owner, 4 Dec 2026: "Entries must reach this repository without me carrying them. At the start of any run in this
repository, a script reads the feedback file of every project under ~/MyCode and lists the open entries this
repository has not answered; a run here may not report done while one is unanswered."

Read: every <projects>/<P>/docs/<P>-TechieFlow-Feedback.md (P not this repository), through tf_feedback.py, the one
reader of feedback files. An entry is answered when it is not open there (fixed upstream or closed), or its own body
holds a "**Reply (TechieFlow team, <date>):**" line, or this repository's copy, docs/<P>-TechieFlow-Feedback.md,
answers it: the entry there is fixed or closed, carries a Reply line, or a "Resolution status (TechieFlow team, …)"
section names the id in a table row. Where to answer: under the entry, in this repository's copy (WorkFlow-Context
§7, 5b); the owner copies the file across. Wired by .tfcore/hooks/session-pointer.sh (start) and guard-status-html.sh
(stop), which call this file only where it exists: in this repository, never in a project. Python 3 stdlib only.
"""
import glob
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", ".tfcore", "utils"))
import tf_feedback as F  # noqa: E402

REPLY = re.compile(r"\*\*Reply \(TechieFlow team")


def answered_in_copy(copy, rid):
    if not os.path.isfile(copy):
        return False
    text = open(copy, encoding="utf-8", errors="replace").read()
    for e in F.entries(copy):
        if e["id"] == rid and (e["state"] != "open" or REPLY.search(text[e["start"]:e["end"]])):
            return True
    for _date, body in F.reply_blocks(text):
        for row in body.splitlines():
            if row.lstrip().startswith("|") and re.search(r"(?<![\w-])" + re.escape(rid) + r"(?![\w-])", row.split("|")[1] if row.count("|") > 1 else ""):
                return True
    return False


def unanswered(projects, repo):
    repo = os.path.realpath(repo)
    out = []
    for f in sorted(glob.glob(os.path.join(os.path.expanduser(projects), "*", "docs", "*-TechieFlow-Feedback.md"))):
        proj_dir = os.path.dirname(os.path.dirname(f))
        if os.path.realpath(proj_dir) == repo:
            continue
        name = os.path.basename(f)[: -len("-TechieFlow-Feedback.md")]
        try:
            text = open(f, encoding="utf-8", errors="replace").read()
            es = F.entries(f)
        except Exception as ex:
            out.append({"project": name, "id": "?", "title": f"the file could not be read: {ex}", "blocks": "", "file": f})
            continue
        copy = os.path.join(repo, "docs", os.path.basename(f))
        for e in es:
            if e["state"] != "open" or REPLY.search(text[e["start"]:e["end"]]) or answered_in_copy(copy, e["id"]):
                continue
            out.append({"project": name, "id": e["id"], "title": e["title"][:110], "blocks": e["blocks"], "file": f})
    return out


def lines(items):
    return [f"  {i['project']} {i['id']}{' (BLOCKS)' if i['blocks'] == 'yes' else ''}: {i['title']}" for i in items]


def main(argv):
    arg = lambda k, d: argv[argv.index(k) + 1] if k in argv and argv.index(k) + 1 < len(argv) else d
    projects = arg("--projects", os.environ.get("TF_PROJECTS_ROOT") or os.path.join(os.path.dirname(os.path.realpath(os.path.join(HERE, ".."))), ""))
    repo = arg("--repo", os.path.join(HERE, ".."))
    if "--stop-gate" in argv:
        try:
            data = json.loads(os.environ.get("TF_HOOK_INPUT", "") or "{}")
        except Exception:
            data = {}
        if data.get("stop_hook_active"):
            return 0
    items = unanswered(projects, repo)
    head = (f"{len(items)} entr{'y' if len(items) == 1 else 'ies'} the projects filed against TechieFlow "
            f"{'is' if len(items) == 1 else 'are'} open and not answered here")
    how = ("Fix or answer each, with a case, and write the reply under the entry in docs/<App>-TechieFlow-Feedback.md "
           "here (\"- **Reply (TechieFlow team, <date>):** …\"); the list: python3 scripts/tf-upstream-feedback.py")
    if "--session-start" in argv:
        if items:
            print(f"TechieFlow upstream feedback: {head}:")
            print("\n".join(lines(items)))
            print(how)
        return 0
    if "--stop-gate" in argv:
        if not items:
            return 0
        print(f"BLOCKED by TechieFlow policy: {head}; a run here does not report done while one is unanswered "
              f"(owner, 4 Dec 2026).", file=sys.stderr)
        print("\n".join(lines(items)), file=sys.stderr)
        print(how, file=sys.stderr)
        return 2
    print(f"{head}." if items else "every entry the projects filed against TechieFlow is answered here or there.")
    if items:
        print("\n".join(lines(items)))
    return 1 if items else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
