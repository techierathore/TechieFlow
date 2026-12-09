"""tf_mockup_counts.py — rules counts and fixed-rows of the mockup check (tf-mockup-check.py): a number on a pager,
tab, badge or strip of counts against the rows drawn; a fixed set against the rows the UI design names.
Python 3 standard library only.
"""
import os
import re
import sys
from collections import defaultdict
from difflib import SequenceMatcher

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_mockup_dom as D        # noqa: E402
from tf_mockup_base import (Out, toks, same, short, target_file, buttonish, main_region, by_testid,  # noqa: E402,F401
                             STOP, EXTRA, KV, SYNONYM)


# ---- 3. counts ---------------------------------------------------------------------------------
PAGER = re.compile(r"(\d+)\s*[–—-]\s*(\d+)\s+of\s+(\d+)", re.I)


def table_near(n):
    for a in [n, *n.ancestors()]:
        ts = [t for t in a.find_all(lambda x: x.tag == "table") if not D.in_other_state(t)]
        if ts:
            return ts[-1] if a is not n else ts[0]
        if a.tag in ("main", "body"):
            return None
    return None


def per_page(scope):
    for n in scope.find_all(lambda x: re.search(r"rows per page|per page", x.own_text(), re.I) is not None):
        v = n.find_all(lambda x: x.has("data-value") or x.get("aria-selected") == "true" or x.has("selected"))
        for x in v:
            if x.text().strip().isdigit():
                return int(x.text().strip())
        m = re.search(r"per page\D{0,20}(\d+)", n.text(), re.I)
        if m:
            return int(m.group(1))
    return None


def card_of(n):
    for a in n.ancestors():
        if a.tag in ("section", "article", "main", "body") or {"card", "panel", "tabpanel", "group"} & a.classes or a.get("role") == "tabpanel":
            return a
    return None


def check_counts(f, root, out):
    for pg in root.find_all(lambda x: PAGER.search(x.own_text() or "") and not D.in_other_state(x)):
        a, b, total = (int(x) for x in PAGER.search(pg.own_text()).groups())
        t = table_near(pg)
        if t is None:
            continue
        rows = D.rows_of(t)
        if D.elided(rows) or not rows:
            continue
        name = t.testid or "the table"
        if len(rows) != b - a + 1:
            out.fail("counts", f, f'"{pg.own_text()}" but {name} draws {len(rows)} row(s)')
        box = pg.parent.parent if pg.parent is not None and pg.parent.parent is not None else pg
        rpp = per_page(box)
        if rpp and (len(rows) > rpp or (total > len(rows) and len(rows) < rpp)):
            out.fail("counts", f, f"rows per page says {rpp} but {name} draws {len(rows)} row(s) of {total}")
    for t in root.find_all(lambda x: x.tag == "table" and not D.in_other_state(x)):
        if t.find_all(lambda x: PAGER.search(x.own_text() or "")) or any(PAGER.search(x.own_text() or "") for x in (t.parent.find_all(lambda y: True) if t.parent else [])):
            continue
        rows = D.rows_of(t)
        rpp = per_page(t.parent.parent if t.parent and t.parent.parent else t)
        if rpp and not D.elided(rows) and len(rows) < rpp and root.find_all(lambda x: x.get("aria-label", "").lower().startswith("next page") and not x.has("disabled")):
            out.fail("counts", f, f"rows per page says {rpp} and a next page is offered, but {t.testid or 'the table'} draws {len(rows)} row(s)")
    for badge in root.find_all(lambda x: ({"badge", "count", "chip", "pill"} & x.classes or x.get("role") == "tab") and not D.in_other_state(x)):
        if any(a.tag in ("table", "li", "tr") for a in badge.ancestors()) or not in_heading(badge):
            continue      # a count in a row, or loose on a card, is about something else
        m = re.fullmatch(r"\(?(\d+)\)?(?:\s+[a-z]+)?", badge.text()) if badge.get("role") != "tab" else re.search(r"\((\d+)\)\s*$", badge.text())
        if not m:
            continue
        n = int(m.group(1))
        card = card_of(badge)
        tabs = card.find_all(lambda x: x.tag == "table" and not D.in_other_state(x)) if card else []
        if len(tabs) != 1:
            continue
        rows = D.rows_of(tabs[0])
        pg = [PAGER.search(x.own_text()) for x in card.find_all(lambda y: PAGER.search(y.own_text() or ""))]
        shown = int(pg[0].group(3)) if pg else len(rows)
        if rows and not D.elided(rows) and shown != n and n not in column_sums(rows):
            out.fail("counts", f, f'"{badge.text()}" on {card.testid or "a group"} but it lists {shown}')
    check_strips(f, root, out)


def in_heading(n):
    return any(a.tag in ("h1", "h2", "h3", "h4", "h5", "legend", "summary", "caption") or a.get("role") in ("tab", "heading")
               or {"ch", "card-header", "card-title", "head", "header", "title"} & a.classes for a in [n, *n.ancestors()][:4])


def column_sums(rows):
    """the totals of each numeric column: a badge giving one is a total, not a row count"""
    sums = defaultdict(int)
    for r in rows:
        for i, c in enumerate(x for x in r.children if isinstance(x, D.Node) and x.tag == "td"):
            m = re.fullmatch(r"\s*(\d+)\s*", c.text())
            if m:
                sums[i] += int(m.group(1))
    return set(sums.values())


GENERIC = {"fired", "rule", "statement", "total", "count", "number", "item", "row", "record"}


def check_strips(f, root, out):
    for strip in root.find_all(lambda x: ({"stats", "counts", "summary", "kpis", "totals"} & x.classes
                                          or re.search(r"(count|stat|total|summary)s?$", x.testid)) and not D.in_other_state(x)):
        cells = [c for c in strip.children if isinstance(c, D.Node)]
        pairs = []
        for c in cells:
            m = re.match(r"^\s*(\d+)\s*(\D.*)$", c.text()) or re.match(r"^\s*(\D.*?)\s*(\d+)\s*$", c.text())
            if m:
                num, label = (m.group(1), m.group(2)) if m.group(1).isdigit() else (m.group(2), m.group(1))
                pairs.append((int(num), label.strip()))
        total = sum(n for n, _l in pairs)
        pairs = [(n, l) for n, l in pairs if not (len(pairs) >= 3 and 2 * n == total)]   # "Planned 9" over Done 5 and Not done 4
        if len(pairs) < 2:
            continue
        panel = card_of(strip) or main_region(root)
        groups = [g for g in panel.find_all(lambda x: x.tag in ("section", "article", "div") and ({"card", "group"} & x.classes or x.testid.startswith("fired-group"))
                                             and x.find_all(lambda y: y.tag == "table")) if not D.in_other_state(g)]
        heads = [(g, (g.find_all(lambda y: {"ch", "card-header", "title", "head"} & y.classes or y.tag in ("h2", "h3", "h4")) or [g])[0].text()) for g in groups]
        if not heads:
            continue
        drawn, missing = 0, []
        for n, label in pairs:
            lt = set(toks(label)) - GENERIC
            hit = [h for g, h in heads if lt and lt <= set(toks(h))]
            if hit:
                drawn += 1
            else:
                missing.append(f"{label} ({n})")
        if missing and drawn:
            out.fail("counts", f, f"{strip.testid or 'a strip of counts'} gives {len(pairs)} counts but lists {drawn} kind(s): nothing drawn for {short(missing)}")


# ---- 4. fixed rows -----------------------------------------------------------------------------
def check_rows(f, root, want, out, rule="fixed-rows", why="the UI design"):
    for tid, (lo, hi) in want.items():
        for n in by_testid(root, re.escape(tid) if rule == "fixed-rows" else tid):
            t = n if n.tag == "table" else (n.find_all(lambda x: x.tag == "table") or [None])[0]
            if t is None:
                continue
            rows = D.rows_of(t)
            if rows and not D.elided(rows) and not (lo <= len(rows) <= hi):
                out.fail(rule, f, f"{n.testid} draws {len(rows)} row(s); {why} gives it {lo if lo == hi else f'{lo} to {hi}'}")
