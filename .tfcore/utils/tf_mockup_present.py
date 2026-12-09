"""tf_mockup_present.py — rule source of the mockup check (tf-mockup-check.py): each present page's tabs, the
charts in them, its grid columns and form fields, read from the source by tf_mockup_source.py, are in the mockup
or in the UI design's "Left out, and why". Python 3 standard library only.
"""
import os
import re
import sys
from collections import defaultdict
from difflib import SequenceMatcher

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_mockup_dom as D        # noqa: E402
import tf_mockup_design as G     # noqa: E402
import tf_mockup_source as S     # noqa: E402
from tf_mockup_base import (Out, toks, same, short, target_file, buttonish, main_region, by_testid,  # noqa: E402,F401
                             STOP, EXTRA, KV, SYNONYM)


# ---- 6. present pages from the source ----------------------------------------------------------
def mockup_labels(root):
    out = []
    for n in root.walk():
        if not isinstance(n, D.Node):
            continue
        if n.tag in ("th", "label", "dt", "button", "a", "h2", "h3", "h4", "legend", "option") or n.get("role") == "tab" or {"ch", "card-header", "chartcap"} & n.classes:
            out.append(n.text())
        for a in ("placeholder", "aria-label", "title"):
            if n.get(a):
                out.append(n.get(a))
        if n.testid:
            out.append(n.testid.replace("-", " "))
    return [x for x in out if x]


def tabs_of(root):
    found = []
    for n in root.find_all(lambda x: x.get("role") == "tab" or (x.tag in ("button", "a") and x.parent is not None and (
            x.parent.get("role") == "tablist" or "tabs" in x.parent.classes or x.parent.testid.endswith("tabs")))):
        if not D.in_shell(n):
            found.append(n)
    return found


def panel_of(root, tab):
    ids = []
    if tab.get("aria-controls"):
        ids.append(tab.get("aria-controls"))
    ids += re.findall(r"['\"]([\w-]+)['\"]", tab.get("onclick"))
    if tab.get("href", "").startswith("#"):
        ids.append(tab.get("href")[1:])
    for i in ids:
        got = root.find_all(lambda x: x.get("id") == i)
        if got:
            return got[0]
    stem = re.sub(r"^tab-", "", tab.testid)
    got = root.find_all(lambda x: stem and x.testid in (stem + "-panel", "panel-" + stem))
    return got[0] if got else None


def draws_chart(n):
    return bool(n.find_all(lambda x: x.tag in ("svg", "canvas", "img") or re.search(r"chart|graph|plot|diagram", x.testid + " " + " ".join(x.classes), re.I)))


def check_source(root_dir, screens, design, out):
    pages = S.pages(root_dir)
    if not pages:
        return 0
    by_route = {}
    for s in design.screens:
        by_route.setdefault(S.route_key(s["route"]), []).append(s)
    unmatched = []
    pages = [p for p in pages if not all(re.search(r"^/?(error|not-?found|404|dev(/|$)|_)", r, re.I) for r in p["routes"])]
    for p in pages:      # the framework's error and not-found pages, and a developer's sign-in page, are no screens
        ss = [s for r in p["routes"] for s in by_route.get(S.route_key(r), []) if s["mockup"] in screens]
        if not ss:
            if not any(same(l["screen"], p["name"]) or any(S.route_key(l["screen"]) == S.route_key(r) for r in p["routes"]) for l in design.left_out):
                unmatched.append(f"{p['routes'][0]} ({p['file']})")
            continue
        names = [s["name"] for s in ss]
        movers = [t for t in design.screens if t["mockup"] in screens and any(same(m, n) for m in t["moved_from"] for n in names)]
        left = [l["item"] for l in design.left_out_for(names + [r for r in p["routes"]])]
        entry = "\n".join(t for s in ss for t, _ids in s["regions"])

        def said_no(item):
            return re.search(r"\bno (?:the )?" + re.escape(item.lower()), entry.lower()) is not None

        own = [screens[s["mockup"]] for s in ss]
        labels = [x for r in own for x in mockup_labels(r)]
        mtabs = [(t, r) for r in own for t in tabs_of(r)]
        where = ", ".join(s["mockup"] for s in ss)
        for tab in p["tabs"]:
            hit = [(t, r) for t, r in mtabs if same(D.label_of(t), tab["label"])]
            if hit:
                t, r = hit[0]
                pn = panel_of(r, t)
                if tab["charts"] and pn is not None and not draws_chart(pn):
                    out.fail("source", where, f'tab "{tab["label"]}" draws no chart; the present page ({p["file"]}) draws one in it ({short(tab["charts"], 3)})')
                continue
            if any(same(tab["label"], x) for x in left) or any(same(tab["label"], x) for x in labels):
                continue      # drawn another way: a section, a chip or a heading of that name
            mover = next((t for t in movers if any(same(tab["label"], x) for x in mockup_labels(screens[t["mockup"]]))), None)
            if mover is None and not said_no(tab["label"]):
                out.fail("source", where, f'the present page ({p["file"]}) has the tab "{tab["label"]}"; it is not in the mockup or in the UI design\'s "Left out, and why"')
        for kind in ("columns", "fields"):
            missing = defaultdict(list)
            for item in p[kind]:
                if item.lower() in KV:
                    continue      # the header of a key-and-value table; the mockup may draw it as a list
                if any(same(item, x) for x in labels) or any(same(item, x) for x in left):
                    continue
                home = next((t for t in p["tabs"] if item in t[kind]), None)
                mover = None if home is None else next((t for t in movers if any(same(home["label"], x) for x in mockup_labels(screens[t["mockup"]]))), None)
                if mover is not None:
                    if any(same(item, x) for x in mockup_labels(screens[mover["mockup"]])):
                        continue
                    missing[mover["mockup"]].append(item)
                elif home is not None and said_no(home["label"]):
                    continue
                else:
                    missing[where].append(item)
            for w, items in missing.items():
                word = "grid column(s)" if kind == "columns" else "form field(s)"
                out.fail("source", w, f'the present page ({p["file"]}) has {len(items)} {word} not in the mockup or in "Left out, and why": {short(items)}')
    if unmatched:
        out.fail("source", "docs/mockups", f"{len(unmatched)} present page(s) have no screen in the UI design and are not in \"Left out, and why\": {short(unmatched, 6)}")
    return len(pages)
