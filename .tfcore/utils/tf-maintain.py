#!/usr/bin/env python3
"""tf-maintain.py — the mechanical steps of *maintain-framework (owner, 2026-12-25).

    python3 .tfcore/utils/tf-maintain.py where
    python3 .tfcore/utils/tf-maintain.py start <documents|feature> "<change>" [--folder <dir>]
    python3 .tfcore/utils/tf-maintain.py propose <folder>
    python3 .tfcore/utils/tf-maintain.py approve <folder> "<the owner's yes, in the owner's words>"
    python3 .tfcore/utils/tf-maintain.py apply <folder>
    python3 .tfcore/utils/tf-maintain.py check <folder>

where    exit 0 in the framework's own repository; in an app, exit 3 and name the app commands.
start    makes the run-output folder under tests/.artifacts/maintain/ and records the hash of every
         document the owner reviews, so a change to one can be seen at the end.
propose  needs <folder>/proposal.md, and for every reviewed document it names, the full proposed
         text at <folder>/proposed/<path>. Records the hash of each proposed text. State: waiting.
approve  records the owner's yes. Refused with no proposal, and refused in an unattended run that
         wrote the proposal itself: applying takes a second run the owner approved.
apply    refused until approved; copies each approved text into place. The one route by which a
         reviewed document changes.
check    the closing check: a reviewed document that differs from its start must be approved and
         byte-equal to its approved text. Exit 1 names each one that is not.

Python 3 standard library only. Writes only under the run-output folder, and the reviewed documents
on apply.
"""
import datetime
import fnmatch
import glob
import hashlib
import json
import os
import re
import shutil
import sys

FRAMEWORK_MARKS = ("scaffold-greenfield.sh", "update-framework.sh", "scripts/install.mjs", "tests/mirror/run.sh")
REVIEWED = ("README.md", "docs/TechieFlow-How-It-Works.md", "docs/TechieFlow-Stack-*.md",
            "docs/TechieFlow-Reset-Plan-*.md")
APP_COMMANDS = ("*amend-docs {App} {change}   a change to the app's documents",
                "*build-phase {App}           a change to the app's code",
                "*triage-and-fix {App} {evidence}   a fault in the app")
KINDS = ("documents", "feature")


def die(msg, code=1):
    print(f"tf-maintain: {msg}", file=sys.stderr)
    sys.exit(code)


def root():
    return os.getcwd()


def is_framework(r):
    return all(os.path.exists(os.path.join(r, m)) for m in FRAMEWORK_MARKS)


def reviewed_docs(r):
    out = []
    for pat in REVIEWED:
        out += [os.path.relpath(p, r) for p in sorted(glob.glob(os.path.join(r, pat)))]
    return out


def is_reviewed(rel):
    rel = rel.replace("\\", "/")
    return any(fnmatch.fnmatch(rel, p) for p in REVIEWED)


def sha(path):
    if not os.path.exists(path):
        return None
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def marker_started(r):
    try:
        with open(os.path.join(r, ".tfcore", ".session", "phase.json")) as f:
            return json.load(f).get("started")
    except (OSError, ValueError):
        return None


def unattended(r):
    if os.environ.get("TF_YOLO", "") not in ("", "0", "off"):
        return True
    try:
        with open(os.path.join(r, ".tfcore", ".session", "yolo.json")) as f:
            return bool(json.load(f).get("on"))
    except (OSError, ValueError):
        return False


def load(folder):
    p = os.path.join(folder, "state.json")
    if not os.path.exists(p):
        die(f"no run here: {p} (start one with: tf-maintain.py start <kind> \"<change>\")")
    with open(p) as f:
        return json.load(f)


def save(folder, st):
    with open(os.path.join(folder, "state.json"), "w") as f:
        json.dump(st, f, indent=1, sort_keys=True)
        f.write("\n")


def cmd_where(_args):
    if is_framework(root()):
        print("tf-maintain: this is the framework's own repository; *maintain-framework may run here.")
        return 0
    print("tf-maintain: STOP — this is an app, not the framework's own repository.")
    print("*maintain-framework changes TechieFlow itself and runs only in its repository. In an app use:")
    for line in APP_COMMANDS:
        print(f"  {line}")
    return 3


def cmd_start(args):
    if len(args) < 2:
        die("usage: start <documents|feature> \"<change>\" [--folder <dir>]", 2)
    if cmd_where([]) != 0:
        return 3
    kind, change = args[0], args[1]
    if kind not in KINDS:
        die(f"kind is documents or feature, not {kind!r}", 2)
    r = root()
    folder = None
    if "--folder" in args:
        folder = args[args.index("--folder") + 1]
    if not folder:
        slug = "-".join(re.findall(r"[a-z0-9]+", change.lower())[:5]) or "change"
        folder = os.path.join("tests", ".artifacts", "maintain", f"{now()[:10]}-{slug}")
    full = os.path.join(r, folder)
    os.makedirs(os.path.join(full, "proposed"), exist_ok=True)
    st = {"kind": kind, "change": change, "started": now(), "state": "started",
          "baseline": {d: sha(os.path.join(r, d)) for d in reviewed_docs(r)}}
    save(full, st)
    print(f"tf-maintain: run folder {folder}")
    print(f"  kind {kind}; {len(st['baseline'])} reviewed document(s) recorded")
    return 0


def proposal_files(folder):
    """Every path the proposal names in backticks that looks like a file of the repository."""
    with open(os.path.join(folder, "proposal.md"), encoding="utf-8") as f:
        text = f.read()
    return sorted(set(m for m in re.findall(r"`([A-Za-z0-9_./*-]+\.[A-Za-z0-9]+)`", text) if "/" in m or "." in m))


def cmd_propose(args):
    if not args:
        die("usage: propose <folder>", 2)
    folder = args[0]
    st = load(folder)
    if not os.path.exists(os.path.join(folder, "proposal.md")):
        die(f"write {folder}/proposal.md first: every file that changes, every new requirement line and its script")
    named = [p for p in proposal_files(folder) if is_reviewed(p)]
    missing = [p for p in named if not os.path.exists(os.path.join(folder, "proposed", p))]
    if missing:
        die("the proposal changes a document the owner reviews without its full text: "
            + ", ".join(f"{folder}/proposed/{p}" for p in missing))
    st["proposed"] = {p: sha(os.path.join(folder, "proposed", p)) for p in named}
    st["proposed_in"] = marker_started(root())
    st["proposed_unattended"] = unattended(root())
    st["state"] = "waiting"
    st.pop("approved", None)
    save(folder, st)
    print(f"tf-maintain: proposal recorded; {len(named)} reviewed document(s) with full text")
    print("  WAITING for the owner's yes. Nothing is changed until then.")
    if st["proposed_unattended"]:
        print("  This run is unattended: it ends here. Applying takes a second run the owner approved.")
    return 0


def cmd_approve(args):
    if len(args) < 2 or not args[1].strip():
        die("usage: approve <folder> \"<the owner's yes, in the owner's words>\"", 2)
    folder, words = args[0], args[1]
    st = load(folder)
    if st.get("state") not in ("waiting", "approved"):
        die("no proposal to approve: run propose first")
    if unattended(root()) and st.get("proposed_in") and st.get("proposed_in") == marker_started(root()):
        die("an unattended run cannot approve its own proposal; it ends with the proposal. "
            "Applying takes a second run the owner approved.")
    for p, h in st.get("proposed", {}).items():
        if sha(os.path.join(folder, "proposed", p)) != h:
            die(f"{folder}/proposed/{p} changed after it was proposed; propose again")
    st["approved"] = {"at": now(), "words": words, "run": marker_started(root())}
    st["state"] = "approved"
    save(folder, st)
    print(f"tf-maintain: owner's yes recorded: {words!r}")
    return 0


def cmd_apply(args):
    if not args:
        die("usage: apply <folder>", 2)
    folder = args[0]
    st = load(folder)
    if st.get("state") != "approved":
        die("not approved: the owner's yes comes first (tf-maintain.py approve)")
    r = root()
    for p, h in st.get("proposed", {}).items():
        src = os.path.join(folder, "proposed", p)
        if sha(src) != h:
            die(f"{src} changed after approval; propose again")
        os.makedirs(os.path.dirname(os.path.join(r, p)) or r, exist_ok=True)
        shutil.copyfile(src, os.path.join(r, p))
        print(f"  applied {p}")
    print(f"tf-maintain: {len(st.get('proposed', {}))} approved document(s) in place")
    return 0


def cmd_check(args):
    if not args:
        die("usage: check <folder>", 2)
    folder = args[0]
    st = load(folder)
    r = root()
    approved = st.get("proposed", {}) if st.get("state") == "approved" else {}
    bad = []
    for d in sorted(set(st.get("baseline", {})) | set(reviewed_docs(r))):
        now_h = sha(os.path.join(r, d))
        if now_h == st.get("baseline", {}).get(d):
            continue
        if d not in approved:
            bad.append(f"{d} changed without the owner's yes")
        elif now_h != approved[d]:
            bad.append(f"{d} differs from the text the owner approved")
    if bad:
        for b in bad:
            print(f"FAIL  {b}")
        return 1
    print(f"tf-maintain: check passed; reviewed documents changed only as approved ({len(approved)} approved)")
    return 0


def main(argv):
    cmds = {"where": cmd_where, "start": cmd_start, "propose": cmd_propose, "approve": cmd_approve,
            "apply": cmd_apply, "check": cmd_check}
    if not argv or argv[0] not in cmds:
        print(__doc__.strip().split("\n\n")[1])
        return 2
    return cmds[argv[0]](argv[1:])


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
