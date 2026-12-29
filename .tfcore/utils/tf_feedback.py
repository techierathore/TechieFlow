#!/usr/bin/env python3
"""tf_feedback.py — the one reader of a project's upstream feedback files (2026-09-11).

    bash .tfcore/utils/tf-feedback.sh <App>                       every entry and its state
    bash .tfcore/utils/tf-feedback.sh <App> --waiting             fixed upstream, not yet re-checked here
    bash .tfcore/utils/tf-feedback.sh <App> --close <ID> "<what you ran and what it showed>"
    bash .tfcore/utils/tf-feedback.sh <App> --reopen <ID> "<what you ran and what it showed>"

An entry is one of three things, and every script that reports on these files reads them here:

  open     nobody upstream has answered it
  fixed    the upstream team's reply ("## Resolution status (…, <date>)") lists it, or its own body
           says "fixed upstream" — the fix exists, and this project has not yet re-checked it
  closed   this project re-checked it and marked it closed (✅, "Closed <date>", "will not fix")

A re-check that shows the fix missing opens the entry again (Sevak TF-066, 2026-12-29): the line --reopen writes, or the
entry's own "- **Status:** open again <date>". From then on the last event decides (after_reopening): a reply that begins
"Fixed upstream", of a later day or headed "to the reopening", makes it fixed and waiting for a new re-check; --close
closes it.

Why one reader. Until 2026-09-11 three scripts read these files three ways, and the one that writes
PROJECT-STATUS counted every `###` heading as an entry and accepted only a closing format no file
used: TfLens's status read "TechieFlow: 62 open of 62" for a file of 27 entries with 16 fixed, and
the agent reported two fixed problems to the owner as open (MISS-TechieFlow-20260911-04).

--close and --reopen write one line under the entry's heading and nothing else. Python 3 standard library only.
"""
from __future__ import annotations

import datetime
import glob
import os
import re
import sys

# a heading is one line: [ \t], never \s, which runs past the line break and makes the next line
# of a bare "## TF-013" its title — its closing line included (TF-028)
ENTRY_HEAD = re.compile(r"(?m)^(#{2,3})[ \t]+`?([A-Z][A-Z0-9]*(?:-[A-Z0-9]+)*-\d+)\b[` \t—–-]*(.*)$")
REPLY_HEAD = re.compile(r"(?mi)^([ \t]*>[ \t]*)?#{2,3}[ \t]+[^\n]*\b(?:resolution status|resolved|repl(?:y|ies) from)\b[^\n]*")
ANY_ID = re.compile(r"(?<![\w-])([A-Z][A-Z0-9]*(?:-[A-Z]+)*-\d{2,})(?!\d)")
FIXED_WORDS = re.compile(r"(?i)\b(fixed|resolved|corrected|closes|closed|wired)\b")
EVERYTHING = re.compile(r"(?i)\beverything else is (?:now )?fixed\b|\ball (?:the )?others? (?:are )?(?:now )?fixed\b")
# a project's own mark that it re-checked the fix, that it will never be fixed, or that the entry
# was folded into another
CLOSED = re.compile(r"(?i)(✅|\bclosed (?:on )?\d{4}-\d{2}-\d{2}|is \*\*closed\*\*|\bwill not fix\b|\bwont-fix\b)")
MERGED = re.compile(r"(?i)^\s*merged into\b")
# what changes an entry that was opened again: marks at the start of a line, never words inside one
REOPENED = re.compile(r"(?mi)^[ \t]*(?:>[ \t]*↩[ \t]*\*\*reopened (\d{4}-\d{2}-\d{2})\*\*|[-*][ \t]*\*\*Status:?\*\*:?[ \t]*open again (\d{4}-\d{2}-\d{2}))")
CLOSED_MARK = re.compile(r"(?mi)^[ \t]*(?:>[ \t]*✅[ \t]*\*\*closed (?:on )?(\d{4}-\d{2}-\d{2})\*\*|[-*][ \t]*\*\*Status:?\*\*:?[ \t]*(?:✅[ \t]*)?closed (?:on )?(\d{4}-\d{2}-\d{2}))")
FIXED_MARK = re.compile(r"(?mi)^[ \t]*[-*][ \t]*\*\*Status:?\*\*:?[ \t]*fixed upstream (?:on )?(\d{4}-\d{2}-\d{2})")
REPLY_LINE = re.compile(r"(?m)^[ \t]*(?:[-*][ \t]*)?\*\*Reply \(([^)\n]*)\):?\*\*[ \t]*([^\n]*)")
TO_REOPENING = re.compile(r"(?i)\bto (?:the )?reopening(?: (\d+))?\b")
FENCE = re.compile(r"(?ms)^[ \t]*```.*?^[ \t]*```")
FIXED_IN_BODY = re.compile(r"(?i)\bfixed upstream\b")
STILL_OPEN = re.compile(r"(?i)\bopen\b|\bnot (?:yet )?(?:fixed|resolved)\b|\bunfixed\b")
BLOCKS = re.compile(r"(?im)^\s*[-*]\s*\*\*Blocks:?\*\*:?\s*(yes|no)\b")


def ids_in(t):
    """Every id the text names, shorthand included: "TR-RAG-028/029/030" and "TR-RAG-031..034"
    (or "031–034") name each id they cover, not only the first."""
    out = []
    for m in re.finditer(r"(?<![\w-])([A-Z][A-Z0-9]*(?:-[A-Z]+)*)-(\d{2,})(?!\d)((?:/\d{2,})+|(?:\.\.|…|–|—)\d{2,})?", t):
        pre, n, tail = m.group(1), m.group(2), m.group(3) or ""
        out.append(f"{pre}-{n}")
        w = len(n)
        if tail.startswith("/"):
            out += [f"{pre}-{x.zfill(w)}" for x in tail.strip("/").split("/")]
        elif tail:
            hi = int(re.sub(r"^\D+", "", tail))
            if int(n) < hi <= int(n) + 50:
                out += [f"{pre}-{str(x).zfill(w)}" for x in range(int(n) + 1, hi + 1)]
    return out


def unquoted(t):
    """The text without fenced code, inline code and double-quoted phrases."""
    t = re.sub(r"(?ms)^[ \t]*```.*?^[ \t]*```", "", t)
    t = re.sub(r"`[^`\n]*`", "", t)
    return re.sub(r"[\"“][^\"”\n]*[\"”]", "", t)


# An entry's own "- **Status:** open …" line. Chatur's TF-008, TF-009, TF-018, TF-019 and TF-021 kept it for
# weeks after their replies said fixed, one after Chatur had closed it: the reader went by the reply, and a
# person reading the entry went by the line and counted five problems as unfixed (2026-11-10). An entry
# that is fixed or closed and still says open is listed as stale, so whoever answers it changes the line.
STATUS_OPEN = re.compile(r"(?mi)^\s*[-*]\s*\*\*Status:?\*\*:?\s*open\b")


def stale_status(path):
    """-> the ids of entries that are fixed or closed while their own Status line still says open."""
    return [e["id"] for e in entries(path) if e["state"] != "open" and e.get("says_open")]


def unfenced(t):
    """The text with its fenced examples blanked, every character in its place."""
    return FENCE.sub(lambda m: re.sub(r"[^\n]", " ", m.group(0)), t)


def replies(body):
    """-> [(day, the reopening it names or 0, its words)]: the reply lines under an entry. One quoted inside another
    line, in an example, or with nothing after its heading is no reply."""
    out = []
    for m in REPLY_LINE.finditer(unfenced(body)):
        day, to = re.search(r"\d{4}-\d{2}-\d{2}", m.group(1)), TO_REOPENING.search(m.group(1))
        if m.group(2).strip():
            out.append((day.group(0) if day else "", int(to.group(1) or 1) if to else 0, m.group(2)))
    return out


def answers(body, reopened):
    """Whether a reply under an entry answers it. Once a project opened it again, <reopened> = (day, which one): only a
    reply headed "to the reopening" ("to reopening 2" for the second), or one of a later day naming none, answers that."""
    return any(not reopened or to == reopened[1] and day >= reopened[0] or not to and day > reopened[0] for day, to, _ in replies(body))


def after_reopening(body, fixed_on):
    """-> (state, day, which reopening) by the last thing that happened to an entry this project opened again; None when
    it never was. The order: by day; the project's own lines of one day from the lowest up, for --close and --reopen
    write on top; a reply before the project's lines of its day, unless it names the reopening it answers, which it then
    follows directly. So an old closing does not come back to life when a new fix arrives, a new fix waits for a new
    re-check, and the reply of the morning is not taken for the answer to the afternoon's reopening."""
    body = unfenced(body)
    day = lambda m: m.group(1) or m.group(2)
    opened = sorted((day(m), 1, -m.start(), 0) for m in REOPENED.finditer(body))
    if not opened:
        return None
    events = [(at, "open", at[0]) for at in opened] + [((day(m), 1, -m.start(), 0), "closed", day(m)) for m in CLOSED_MARK.finditer(body)]
    for d, to, words in replies(body):
        first = re.split(r"(?<=[.;?])\s", words)[0]
        if re.match(r"(?i)\W*fixed upstream\b", first) and "?" not in first and not STILL_OPEN.search(unquoted(first)):   # it opens with the claim
            at = opened[to - 1][:3] + (1,) if 0 < to <= len(opened) and d >= opened[to - 1][0] else (d, 0, 0, 0)
            events.append((at, "fixed", d))
    events += [((d, 0, 0, 0), "fixed", d) for d in fixed_on + [m.group(1) for m in FIXED_MARK.finditer(body)]]
    _, state, when = max(events)
    return state, when, len(opened)


def entries(path):
    """-> [{id, title, state, since, blocks, reopened, start, end}] in file order."""
    text = unfenced(open(path, encoding="utf-8", errors="replace").read())   # an example's heading or table is none
    heads = list(ENTRY_HEAD.finditer(text))
    replies_at = replies_start(text)
    out, seen = {}, {}
    for i, m in enumerate(heads):
        end = heads[i + 1].start() if i + 1 < len(heads) else len(text)
        nxt = re.search(r"(?m)^#{1,%d}\s" % len(m.group(1)), text[m.end():end])
        body = text[m.end(): m.end() + nxt.start()] if nxt else text[m.end():end]
        # quoted or code text is somebody's words, not a mark: `fixed upstream` in a repro, a test name
        head = unquoted(body[:2500])
        title = unquoted(m.group(3))
        # the mark is read in the heading as well (TechieRag TF-001: "— **fixed upstream 2026-10-03**")
        state = ("closed" if CLOSED.search(head) or CLOSED.search(title) or MERGED.search(m.group(3))
                 else "fixed" if FIXED_IN_BODY.search(head) or FIXED_IN_BODY.search(title) else "open")
        b = BLOCKS.search(body)
        # AstroLyfe TF-063: a second entry under an id already used is its own entry, counted and named, never
        # dropped; a heading under the replies (AppManager's "### TF-001 — fixed …") is a reply, not an entry
        key = m.group(2)
        if m.start() < replies_at and key in out:
            seen[key] = seen.get(key, 1) + 1
            key = f"{key}#{seen[key]}"
        out.setdefault(key, {"id": m.group(2), "dup": key != m.group(2), "title": m.group(3).strip(" `"), "state": state,
                                    "since": "", "blocks": b.group(1).lower() if b else "",
                                    "says_open": bool(STATUS_OPEN.search(body)), "reopened": None,
                                    "start": m.start(), "end": m.end() + len(body)})
    # the upstream team's replies, in the shapes they have actually been written in
    for rid, date in replied_fixed(text, [k for k in out if "#" not in k]):
        for e in [v for v in out.values() if v["id"] == rid]:
            if e["state"] == "open":
                e["state"] = "fixed"
            if not e["since"] and date:
                e["since"] = date
            e.setdefault("fixed_on", []).append(date)
    for e in out.values():
        now = after_reopening(text[e["start"]:e["end"]], [d for d in e.pop("fixed_on", []) if d])
        if now:
            e["state"], e["since"] = now[0], "" if now[0] == "open" else now[1]
            e["reopened"] = (now[1], now[2]) if now[0] == "open" else None
    return list(out.values())


def replies_start(text):
    """Where the upstream team's replies begin: the first level-2 reply heading, or the end of the file."""
    m = re.search(r"(?mi)^##[ \t]+[^\n]*\b(?:resolution status|repl(?:y|ies) from)\b", text)
    return m.start() if m else len(text)


def duplicates(path):
    """Ids that head more than one entry (AstroLyfe TF-063), each with how many times."""
    es = entries(path)
    return {e["id"]: 1 + sum(1 for x in es if x["id"] == e["id"] and x["dup"]) for e in es if e["dup"]}


def reply_blocks(text):
    """-> [(date, block text)]. A reply is a heading naming a resolution or a reply —
    "## Resolution status (TechieFlow team, 2026-09-09)", "## Replies from …", or a quoted
    "> ## ✅ RESOLVED LIBRARY-SIDE 2026-08-31" — and runs to the next heading of its level,
    or, when quoted, to the end of the quote."""
    out, seen = [], set()
    date_of = lambda h: (re.search(r"\d{4}-\d{2}-\d{2}", h) or [""])[0]
    for m in REPLY_HEAD.finditer(text):
        if m.start() in seen:
            continue
        rest = text[m.end():]
        if m.group(1):   # quoted: the block is the run of '>' lines after the heading's own line
            rest = rest[1:] if rest.startswith("\n") else rest
            q = re.match(r"(?:[ \t]*>[^\n]*\n?)*", rest)
            out.append((date_of(m.group(0)), re.sub(r"(?m)^[ \t]*>[ \t]?", "", q.group(0))))
            continue
        level = len(re.match(r"[ \t]*(#+)", m.group(0)).group(1))
        nxt = re.search(r"(?m)^#{1,%d}\s" % level, rest)
        section = rest[: nxt.start()] if nxt else rest
        if level == 2:
            # A "## Replies from …" section holds dated "### " blocks, written months apart. Each is its
            # own reply: an "all others fixed" kept in an old one must not reach entries a newer block
            # merely names (TechieRag TF-001: Sevak's TR-RAG-047 read fixed when TR-RAG-048 was replied to).
            subs = list(re.finditer(r"(?m)^###[ \t]+[^\n]*", section))
            out.append((date_of(m.group(0)), section[: subs[0].start()] if subs else section))
            for j, sm in enumerate(subs):
                end = subs[j + 1].start() if j + 1 < len(subs) else len(section)
                seen.add(m.end() + sm.start())
                # the heading line stays in: "### TF-025 — fixed 2026-09-19" names the entry it answers
                out.append((date_of(sm.group(0)) or date_of(m.group(0)), section[sm.start(): end]))
        else:
            out.append((date_of(m.group(0)), section))
    return out


def replied_fixed(text, known):
    """-> [(id, date)] for every entry a reply says is fixed. Inside a reply, an item — a table
    row, a bullet, or a paragraph — fixes the ids it names when it is a table row or says fixed,
    resolved, corrected or closes; "everything else is fixed" covers every entry up to the highest
    number the reply mentions (entries filed after it stay open)."""
    out = []
    for date, body in reply_blocks(text):
        items = re.split(r"\n\s*\n|\n(?=\s*[-*]\s)|\n(?=\s*\|)", body)
        mentioned = []
        for it in items:
            ids = ids_in(it)
            mentioned += ids
            if not ids:
                continue
            if it.lstrip().startswith("|"):
                first = ids_in(it.split("|")[1] if it.count("|") > 1 else "")
                out += [(i, date) for i in first]
            elif FIXED_WORDS.search(unquoted(it)) and not EVERYTHING.search(unquoted(it)):
                # "Open: TR-RAG-001, TR-RAG-002. All others fixed": the ids are the exceptions.
                # Read clause by clause: "1 OPEN: TR-RAG-001 …; 2 FIXED: TR-RAG-005 …" fixes 005 only,
                # and "TR-RAG-035 (minor, OPEN)" beside "TR-RAG-034 (minor, FIXED)" stays open.
                # A "fixed" clause naming no id answers the clause before it: "TR-RAG-010: every
                # assembly carries its version. Fixed in 1.1.2." And "TR-RAG-017/019 → BRD-126 (fixed);
                # TR-RAG-020…022 → BRD-127" fixes 017 and 019 only.
                prev = []
                for cl in re.split(r"(?<=[.;])\s+|\s+·\s+", it):
                    own_ids = ids_in(cl)
                    bare = unquoted(cl)
                    if FIXED_WORDS.search(bare) and not STILL_OPEN.search(bare):
                        out += [(i, date) for i in (own_ids or prev)]
                    if own_ids:
                        prev = [] if STILL_OPEN.search(bare) else own_ids
        for it in items:
            # a quoted or code "all others fixed" is somebody's words being cited, not this reply's
            # claim: "…only because of the July "All others fixed app-side" line" fixed 13 entries the
            # same block listed as still open (TechieRag TF-002)
            if EVERYTHING.search(unquoted(it)) and mentioned:
                # bounded by the ids of its own item, which it never covers ("all others"); an item
                # naming none takes the block's. A running log in one block once let a July "all
                # others fixed" reach every entry its later lines named (TechieRag TF-001).
                own = ids_in(it)
                top = {}
                for i in own or mentioned:
                    p, n = i.rsplit("-", 1)
                    top[p] = max(top.get(p, 0), int(n))
                for k in known:
                    p, n = k.rsplit("-", 1)
                    if p in top and int(n) <= top[p] and k not in own:
                        out.append((k, date))
    return out


def files(root, app=None):
    pat = f"{app}-*-Feedback.md" if app else "*-Feedback.md"
    return sorted(glob.glob(os.path.join(root, "docs", pat)))


def upstream_of(path, app=None):
    base = os.path.basename(path)
    m = re.match(rf"^{re.escape(app)}-(.+)-Feedback\.md$", base) if app else re.match(r"^[^-]+-(.+)-Feedback\.md$", base)
    return m.group(1) if m else base


def state_map(root):
    """Every entry id across the project's feedback files -> [(state, "<file>, <date>", names)], one
    item per file holding it. Every consumer numbers its own entries from 1, so a library with nine
    consumer files can hold nine TR-002s (TrBlazeUI TF-006); `names` are the two project names in the
    file's name (Lekhak and TrBlazeUI in Lekhak-TrBlazeUI-Feedback.md), which a line names to say whose."""
    out = {}
    for f in files(root):
        rel = os.path.relpath(f, root).replace(os.sep, "/")
        names = tuple(os.path.basename(f)[: -len("-Feedback.md")].split("-"))
        for e in entries(f):
            out.setdefault(e["id"], []).append(
                (e["state"], f"{rel}" + (f", Resolution status {e['since']}" if e["since"] else ""), names))
    return out


def summary_line(path, app):
    es = entries(path)
    n = {s: [e["id"] for e in es if e["state"] == s] for s in ("open", "fixed", "closed")}
    rel = "docs/" + os.path.basename(path)
    parts = [f"{len(n['open'])} open"]
    if n["fixed"]:
        ids = ", ".join(n["fixed"][:3]) + (" …" if len(n["fixed"]) > 3 else "")
        parts.append(f"{len(n['fixed'])} fixed upstream, not yet re-checked ({ids})")
    parts.append(f"{len(n['closed'])} closed")
    dup = duplicates(path)
    if dup:
        parts.append("duplicate id: " + ", ".join(f"{k} ×{v}" for k, v in dup.items()))
    return f"- {upstream_of(path, app)}: " + " · ".join(parts) + f" — {rel}"


def close(path, rid, evidence):
    text = open(path, encoding="utf-8").read()
    e = next((x for x in entries(path) if x["id"] == rid), None)
    if not e:
        return f"tf-feedback: no entry {rid} in {os.path.basename(path)}", 2
    if e["state"] == "closed":
        return f"tf-feedback: {rid} is already closed; nothing written", 0
    if not evidence.strip():
        return "tf-feedback: say what you ran and what it showed; a close with no evidence is refused", 2
    line_end = text.index("\n", e["start"]) + 1
    today = datetime.date.today().isoformat()
    mark = f"\n> ✅ **Closed {today}** — re-checked here: {evidence.strip()}\n"
    open(path, "w", encoding="utf-8").write(text[:line_end] + mark + text[line_end:])
    return f"tf-feedback: {rid} closed in {os.path.basename(path)}", 0


def reopen(path, rid, evidence):
    """The other answer of a re-check: the fix is not here, or does not work."""
    text = open(path, encoding="utf-8").read()
    e = next(x for x in entries(path) if x["id"] == rid)
    if e["state"] == "open":
        return f"tf-feedback: {rid} is already open; nothing written", 0
    if not evidence.strip():
        return "tf-feedback: say what you ran and what it showed; a reopening with no evidence is refused", 2
    line_end = text.index("\n", e["start"]) + 1
    mark = f"\n> ↩ **Reopened {datetime.date.today().isoformat()}** — re-checked here: {evidence.strip()}\n"
    open(path, "w", encoding="utf-8").write(text[:line_end] + mark + text[line_end:])
    return f"tf-feedback: {rid} opened again in {os.path.basename(path)}", 0


def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return 0 if argv else 2
    app, rest = argv[0], argv[1:]
    root = os.getcwd()
    fs = files(root, app)
    if not fs:
        print(f"tf-feedback: no docs/{app}-*-Feedback.md here")
        return 0
    if rest[:1] in (["--close"], ["--reopen"]):
        if len(rest) < 3:
            print(f'usage: tf-feedback.sh <App> {rest[0]} <ID> "<what you ran and what it showed>"')
            return 2
        for f in fs:
            if any(e["id"] == rest[1] for e in entries(f)):
                msg, rc = (close if rest[0] == "--close" else reopen)(f, rest[1], rest[2])
                print(msg)
                return rc
        print(f"tf-feedback: no entry {rest[1]} in any docs/{app}-*-Feedback.md")
        return 2
    waiting = rest[:1] == ["--waiting"]
    bad_ids = False
    for f in fs:
        es = entries(f)
        if waiting:
            for e in es:
                if e["state"] == "fixed":
                    print(f"{e['id']}  fixed upstream{' ' + e['since'] if e['since'] else ''}, waiting to be "
                          f"re-checked here — {os.path.basename(f)}")
            continue
        print(summary_line(f, app))
        for e in es:
            print(f"  {e['id']:<12} {e['state']:<7} {e['since'] or '':<10} {e['title'][:80]}")
        for k, v in duplicates(f).items():
            print(f"  WARN duplicate id: {k} heads {v} entries in {os.path.basename(f)}; give each later one the next "
                  f"free number, so a reply and a close reach the right entry")
            bad_ids = True
        stale = stale_status(f)
        if stale:
            print(f"  note: {', '.join(stale)} — answered above, but the entry's own Status line still says "
                  f"open; change that line to what the reply says ({os.path.basename(f)})")
    return 1 if bad_ids else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
