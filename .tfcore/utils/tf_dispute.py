#!/usr/bin/env python3
"""tf_dispute.py — a row held only by a framework check that has an open entry is done (owner, 9 Dec 2026).

Used by tf-verify-verdict.py. When a row passes every check of the app's own (it booted, and its acceptance test
ran and passed) and fails only on a framework check (render, assets, visual, mockup comparison, or its screen not
driven) while the project's framework feedback file holds an entry that is not closed, names the row, and is about
that check, the row is graded "Verified, framework check disputed (TF-n)": Status Verified, 100 %, counted as done
for the phase, kept in the ledger under "disputed" for a re-grade when the entry closes. A build and a phase move
on; nothing waits on the framework. Once the entry is closed the next verify grades the row as before.

    entries(home, app)                    -> [{id, rows, checks}] the entries that can dispute a check
    disputed(rid, failed, entries)        -> the entry id that disputes every failed check of the row, or ""
    regrade_list(home)                    -> {entry id: [rows]} from docs/.last-verify.json

An entry names a row by its id, or by a range "REQ-UI-029 to REQ-UI-032". The check it is about is read from its
title: a mockup comparison, the screen check (render, reach, menus, tabs), the visual check, assets; a title that
names none of these (the verdict itself) disputes any of them. The app's own checks (build, test users, acceptance)
and the speed budget are never disputed.
"""
import glob
import json
import os
import re

import tf_feedback

FRAMEWORK = ("render", "assets", "visual", "mockup-parity", "not-driven")
KINDS = (("mockup-parity", r"mockup|parity"),
         ("render", r"screen check|render|menu check|reach|tab\b|not driven"),
         ("not-driven", r"screen check|reach|tab\b|not driven|desktop head|mac head"),
         ("visual", r"visual|overlap|clipp"),
         ("assets", r"asset|stylesheet"))
RANGE = re.compile(r"\b(REQ-[A-Z]+)-(\d+)\s+(?:to|through|–|—|-)\s+(?:\1-)?(\d+)\b")


def rows_named(text):
    out = set(re.findall(r"\bREQ-[A-Z]+-\d+\b", text))
    for m in RANGE.finditer(text):
        lo, hi, w = int(m.group(2)), int(m.group(3)), len(m.group(2))
        if lo < hi <= lo + 60:
            out.update(f"{m.group(1)}-{str(n).zfill(w)}" for n in range(lo, hi + 1))
    return out


def entries(home, app):
    out = []
    for path in sorted(glob.glob(os.path.join(home, "docs", f"{app}-TechieFlow-Feedback.md"))):
        text = open(path, encoding="utf-8", errors="replace").read()
        for e in tf_feedback.entries(path):
            body = text[e["start"]:e["end"]]
            # closed, a duplicate, or one the verdict filed for a shared cause (tf_cause.py: the app's agent has
            # still to judge whose fault it is; its rows are already NOT-MEASURED with their status kept)
            if e["state"] == "closed" or e.get("dup") or "**Cause key:**" in body:
                continue
            title = e["title"].lower()
            checks = {k for k, rx in KINDS if re.search(rx, title)} or set(FRAMEWORK)
            out.append({"id": e["id"], "rows": rows_named(body), "checks": checks})
    return out


def disputed(rid, failed, es):
    """failed: the names of the failing checks (FRAMEWORK names). One entry has to cover them all."""
    if not failed or any(c not in FRAMEWORK for c in failed):
        return ""
    return next((e["id"] for e in es if rid in e["rows"] and all(c in e["checks"] for c in failed)), "")


def regrade_list(home):
    try:
        led = json.load(open(os.path.join(home, "docs", ".last-verify.json"), encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    out = {}
    for rid, tf in sorted((led.get("disputed") or {}).items()):
        out.setdefault(tf, []).append(rid)
    return out
