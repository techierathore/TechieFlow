#!/usr/bin/env python3
"""tf_cause.py — did one same cause fail several screens of this run?

Used by tf-verify-verdict.py (owner, 7 Dec 2026). A screen the check could not reach, and a finding the check
repeats on screen after screen (a menu item it holds against every page, a border it reads on every button),
used to fail every row of every such screen: one cause was written into the checklist as dozens of app defects.
When SEVERAL (3 or more) screens of one run carry the same failing finding of the render, visual, asset or
mockup check, that says something about the run or the checker, not about each row:

    regrade(rows, list_rows, ledger_rows, table, today)   those rows become NOT-MEASURED and keep Status and %;
                                       no gate record and no miss. Called once, after every row is graded.
    filed(home, app, screens, rows, apply) -> the line the verdict prints; with --apply it writes ONE entry per
                                       cause into docs/<App>-TechieFlow-Feedback.md, naming the screens and the
                                       rows, for the app's agent to judge: the app's fault or the checker's
                                       (none when an entry already carries the same cause key)

"The same finding" is the row's failing detail with what differs per screen taken out: the screen's name, the
control the mockup check names, routes, addresses, widths and numbers. A row whose earlier check failed (build,
test users, acceptance) keeps that verdict; a Not Started row whose route answers 404 stays NOT-BUILT. Fewer
than 3 screens: graded as before.
"""
import datetime
import os
import re

SEVERAL = 3
MARK = "**Cause key:**"
GATES = ("render", "visual", "mockup-parity", "assets")
MAC_OWN = re.compile(r"not opened on the Mac|controls differ from the web head's")


TAIL = re.compile(r"(?:; (?:Verified on|no earlier PASS|left as it was|mockup-parity:|control names|⚠|perf |acceptance not|zoom )|…? ⚠ ).*$")


def said(row):
    """the failing detail of a graded row, from its Remark: without the date, the evidence path and the notes"""
    t = (row.get("remark") or "").split(" — ", 1)[-1]
    return re.sub(r"\s+", " ", TAIL.sub("", re.sub(r" \((?:tests/|\.verify/)[^)]*\)?", "", t))).strip()


def key_of(detail, name=""):
    t = TAIL.sub("", detail or "")
    t = re.sub(r"\((?:measured|tests/)[^)]*\)?", " ", t)
    t = re.sub(r"^([\w -]+?) on \S+(?: > \S+)* @\d+:", r"\1:", t)      # the mockup check: <kind> on <control> @<width>:
    if name:
        t = t.replace(name, " ")
    t = re.sub(r"https?://\S+", " ", t)
    t = re.sub(r"(?<![\w.<])/[\w\-./{}%?=&:]*", " ", t)
    t = re.sub(r"\s+on\s+@\d+|@\d+|\d+", " ", t)
    return re.sub(r"\s+", " ", t).strip(" .:;,").lower()[:120]


def regrade(rows, list_rows, ledger_rows, table, today):
    """rows of 3 or more screens failing on one same finding -> NOT-MEASURED, status kept; each carries 'cause'"""
    groups = {}
    for i, x in enumerate(rows):
        # a screen not opened inside the Mac app, or opened with other controls than the web head's, is the app's to
        # answer on every screen it touches (owner, 12 Dec 2026): never set aside as one shared cause
        if x.get("gate") in GATES and x.get("screen") and i < len(table) and not MAC_OWN.search(said(x)):
            groups.setdefault(key_of(said(x), x["screen"]), []).append(i)
    was = {r["id"]: r for r in list_rows}
    for k, idx in groups.items():
        names = list(dict.fromkeys(rows[i]["screen"] for i in idx))
        if not k or len(names) < SEVERAL:
            continue
        for i in idx:
            x, r = rows[i], was.get(rows[i]["id"], {})
            d = said(x).replace("|", "/")[:110]
            unreached = x["gate"] == "render" and re.search(r"unreachable|no menu click reaches|could not open|redirected to|answered HTTP", d, re.I)
            detail = (f"{len(names)} screens of this run " + ("could not be reached for one same cause" if unreached else "show one same finding")
                      + f" ({d}); its status is kept, the cause is in the framework feedback file")
            x.update(verdict="NOT-MEASURED", gate=None, failure_class=None, emit_gate=False, pct=r.get("pct", x.get("pct")),
                     status=(r.get("status_raw") or x.get("prior_verdict") or x["status"]).strip("`* "),
                     remark=f"{today} verify: not measured — {detail}",
                     cause={"key": k, "detail": d, "names": names, "unreached": bool(unreached)})
            ledger_rows[x["id"]] = "NOT-MEASURED"
            table[i] = (x["id"], "NOT-MEASURED", "-", x["status"], detail[:70])


def filed(home, app, screens, rows, apply):
    """one entry per cause that left rows NOT-MEASURED; -> text for the verdict's closing line ('' when none)"""
    hit = {}
    for x in rows:
        c = x.get("cause")
        if c and x.get("verdict") == "NOT-MEASURED":
            hit.setdefault(c["key"], {"c": c, "rows": []})["rows"].append(x["id"])
    if not hit:
        return ""
    path = os.path.join(home, "docs", f"{app}-TechieFlow-Feedback.md")
    text = open(path, encoding="utf-8").read() if os.path.isfile(path) else ""
    out, wrote = [], False
    for k, h in hit.items():
        c, ids = h["c"], h["rows"]
        n = len(c["names"])
        what = "could not be reached, for one same cause" if c["unreached"] else "show one same finding"
        said = f"{len(ids)} row(s) on {n} screens not measured for one same cause"
        if f"{MARK} `{k}`" in text:
            out.append(f"{said}; the framework feedback file already holds it (cause key `{k}`)")
            continue
        if not apply:
            out.append(f"{said} ({c['detail'][:90]}); --apply writes one framework feedback entry for it")
            continue
        num = max([int(m) for m in re.findall(r"(?m)^#{2,3}[ \t]+`?TF-(\d+)\b", text)] or [0]) + 1
        entry = (f"\n### TF-{num:03d} — {n} screens of one verify run {what}\n\n"
                 "- **Status:** open\n"
                 f"- **Filed by:** `tf-verify-verdict.sh`, in the verify run of {datetime.date.today().isoformat()}.\n"
                 f"- **Blocks:** no — the {len(ids)} row(s) keep their status and are marked not measured; the run carried on.\n"
                 "- **Severity:** major\n"
                 "- **Repro:** the verify run's screen and mockup checks; evidence `tests/.artifacts/verify/screens.json` and `parity.json`.\n"
                 "- **Expected:** each screen is graded on its own findings.\n"
                 f"- **Actual:** {', '.join(c['names'][:8])}{' …' if n > 8 else ''}: {c['detail'][:240]}\n"
                 f"- **Rows not measured:** {', '.join(ids[:40])}{' …' if len(ids) > 40 else ''}\n"
                 f"- {MARK} `{k}`\n"
                 "- **To judge:** this project's agent decides whose fault it is. The app's (one shared part is wrong on every "
                 "screen): fix it there, verify again and close this entry. The checker's: leave it open for the framework team.\n")
        if not text:
            text = (f"# TechieFlow feedback — found while building {app}\n\n"
                    f"Defects found in the TechieFlow framework itself while building {app}.\n\n## Entries\n")
        text = text.rstrip("\n") + "\n" + entry
        wrote = True
        out.append(f"{said}; written once as TF-{num:03d} in docs/{app}-TechieFlow-Feedback.md")
    if wrote:
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
    return " Shared cause: " + "; ".join(out) + "."
