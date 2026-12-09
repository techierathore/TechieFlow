#!/usr/bin/env python3
"""tf-feedback-gate.py — a run stopped by an open feedback entry says so in its closing message's first line.

    TF_HOOK_INPUT='<stop hook json>' python3 .tfcore/utils/tf-feedback-gate.py --root <project>

Owner, 4 Dec 2026: "In a project, a run that is stopped by an open entry says so in its first line, with the entry's
id." A private project's build that night verified no row because of TF-072, filed two days before as minor; the
closing message did not lead with it. Owner, 5 Dec 2026: TF-072 was marked "Blocks: no" while it stopped the verify,
so the check acts on what stopped the run, not on the mark. An open entry stopped the run when
  1. the closing message says so: the entry's id in a sentence that tells of a stop ("stopped", "blocked", "could
     not", "verified no row", …), wherever in the message; or
  2. a feedback file written in this turn holds it open, marked "Blocks: yes"; or
  3. the message tells of a stop, a feedback file written in this turn holds open entries, and the message names
     none of them: the run is asked which one stopped it.
The first non-empty line must then name the id. Called by .tfcore/hooks/guard-status-html.sh on every turn end.
Exit 2 with the line to write, else 0. Honours stop_hook_active. Reads with tf_feedback.py. Stdlib only.
"""
import glob
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_feedback as F  # noqa: E402


def turn_start(root):
    """when this turn began: the session pointer is written at the session's start and on every prompt"""
    d = os.path.join(root, ".tfcore", ".session")
    times = [os.path.getmtime(p) for p in (os.path.join(d, "claude-code.json"), os.path.join(d, "opencode.json")) if os.path.isfile(p)]
    return max(times) if times else None


STOP = re.compile(r"\b(stop(?:s|ped|ping)?|block(?:s|ed|ing)?|halt(?:s|ed)?|could ?n[o']t|cannot|can't|refus(?:ed|es|ing)|"
                  r"prevent(?:s|ed)?|verified no|no rows?\b|0 rows?\b|did not (?:run|finish|verify|build|start))", re.I)

MARK = re.compile(r"\bBlocks:?\**\s*(?:yes|no)\b", re.I)


def named(rid, text):
    return re.search(r"(?<![\w-])" + re.escape(rid) + r"(?![\w-])", text) is not None


def main(argv):
    root = os.path.abspath(argv[argv.index("--root") + 1]) if "--root" in argv else os.getcwd()
    try:
        data = json.loads(os.environ.get("TF_HOOK_INPUT", "") or "{}")
    except Exception:
        return 0
    if data.get("stop_hook_active") or os.path.isfile(os.path.join(root, "scripts", "tf-upstream-feedback.py")):
        return 0      # the TechieFlow repository holds the projects' files as copies; its own gate is that script's
    start = turn_start(root)
    message = (data.get("last_assistant_message") or "").strip()
    first = next((l for l in message.splitlines() if l.strip()), "")
    open_all, this_turn = {}, []
    for f in sorted(glob.glob(os.path.join(root, "docs", "*-*-Feedback.md"))):
        try:
            es = [e for e in F.entries(f) if e["state"] == "open"]
        except Exception:
            continue
        fresh = start is not None and os.path.getmtime(f) >= start
        for e in es:
            rec = (e["id"], e["title"], os.path.basename(f), e["blocks"])
            open_all.setdefault(e["id"], rec)
            if fresh:
                this_turn.append(rec)
    told = [s for s in re.split(r"(?<=[.!?])\s+|\n", message) if STOP.search(MARK.sub(" ", s))]   # "Blocks: no" is a mark, not a stop
    stopping = {rid: rec for rid, rec in open_all.items() if any(named(rid, s) for s in told)}        # 1
    stopping.update({r[0]: r for r in this_turn if r[3] == "yes"})                                  # 2
    missing = [r for r in stopping.values() if not named(r[0], first)]
    ask = told and this_turn and not stopping and not any(named(r[0], message) for r in this_turn)  # 3
    if not missing and not ask:
        return 0
    if missing:
        ids = ", ".join(r[0] for r in missing)
        print(f"BLOCKED by TechieFlow policy: this run was stopped by {ids}, open, and the closing message does not say so "
              f"in its first line, whatever the entry's Blocks mark (owner, 4 and 5 Dec 2026). Make the first line:", file=sys.stderr)
        for rid, title, fname, _b in missing:
            print(f"  Stopped by {rid} ({fname}): {title[:100]}", file=sys.stderr)
    else:
        print("BLOCKED by TechieFlow policy: the closing message tells of a stop, and a feedback file written this turn holds "
              "open entries the message does not name. If one of them stopped the run, make the first line "
              "\"Stopped by <id> (<file>): <title>\"; if none did, say in the message which entry is which. Open entries:", file=sys.stderr)
        for rid, title, fname, _b in this_turn[:8]:
            print(f"  {rid} ({fname}): {title[:100]}", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
