#!/usr/bin/env python3
"""tf-mockup-check.py — the mockup quality check: faults the owner found by eye, found by code.

    bash .tfcore/utils/tf-mockup-check.sh --app <App>                 every rule on docs/mockups/
    bash .tfcore/utils/tf-mockup-check.sh --app <App> --review <file> also: every point of that owner's review has a finding
    bash .tfcore/utils/tf-mockup-check.sh --app <App> --ask           the closing table: one line per screen per question
    bash .tfcore/utils/tf-mockup-check.sh --app <App> --list-source   what each present page draws, read from the source
    options: --root <project> --mockups <folder> --findings <file> --no-source --warn --quiet

Rules, each a FAIL line "FAIL <rule> <file>: <what>":
  header      the page header holds the title and the screen's action buttons only; text beside the title that
              reads as a sentence fails, unless it is marked data-tf-value (or is a badge)
  toolbar     where a shell has a menu and a toolbar: every menu option has a toolbar button, the toolbar is the
              same on every screen with the same menu, and no screen puts its own actions in it; a "toolbar" row
              in the UI design's "## Mockup rules" table says otherwise ("none", or "only: A, B")
  counts      "Showing 1-10 of 24" and rows per page against the rows drawn; a count on a tab or badge against
              the rows under it; a strip of counts against the kinds of list drawn beside it
  fixed-rows  a table the UI design gives a fixed number of rows ("all nine planets", "12 rows") draws that many
  buttons     no button opens the page it is on or a list the page already draws; Refresh only on a region the
              UI design marks as calculated
  source      for a project with source (Blazor pages for now): each present page's tabs, the charts in them, its
              grid columns and form fields are in the mockup, or in the UI design's "## Left out, and why"
  owner       every finding in docs/<App>-Owner-Findings.md, on the screens its scope names
  screen-text no talk about the design or the program's working (.tfcore/standards/screen-words.txt)
A finding whose check is "ask" prints an ASK line: the analyst answers it per screen in the closing table.
Exit 0 nothing failed, 1 something did, 2 could not run. Python 3 standard library only.
"""
import argparse
import os
import re
import sys
from collections import Counter, defaultdict
from difflib import SequenceMatcher

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_mockup_dom as D        # noqa: E402
import tf_mockup_design as G     # noqa: E402
import tf_mockup_source as S     # noqa: E402
from tf_mockup_base import (Out, toks, same, short, target_file, buttonish, main_region, by_testid,  # noqa: E402,F401
                             STOP, EXTRA, KV, SYNONYM)
from tf_mockup_counts import check_counts, check_rows   # noqa: E402
from tf_mockup_present import check_source            # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
# ---- 1. header ---------------------------------------------------------------------------------
HEADERISH = re.compile(r"(^|[-_])(ph|header|head|heading|title|titlebar|title-bar|page-head|pagehead|top)($|[-_])", re.I)


def is_value(n):
    return any(a.has("data-tf-value") or a.get("role") == "status" or {"badge", "chip", "pill", "tag", "status"} & a.classes
               for a in [n, *n.ancestors()])


def sentence(seg):
    words = re.findall(r"[A-Za-z][A-Za-z'’-]+", seg)
    lower = [w for w in words[1:] if w[0].islower()]
    return len(words) >= 4 and len(lower) >= 3      # "the eve of Diwali" and "Signed in as …" are values, not talk


def check_header(f, root, out):
    main = main_region(root)
    h1s = [h for h in main.find_all(lambda n: n.tag == "h1") if not D.in_shell(h) and not D.in_other_state(h)]
    if not h1s:
        return
    h1, box = h1s[0], h1s[0].parent
    if box is None or box.tag in ("main", "body", "#root") or not (box.tag == "header" or HEADERISH.search(box.testid)
                                                                   or any(HEADERISH.search(c) for c in box.classes)):
        nxt = [c for c in (box.children if box else []) if isinstance(c, D.Node)]
        i = nxt.index(h1) if h1 in nxt else -1
        sib = nxt[i + 1] if 0 <= i < len(nxt) - 1 else None
        under_main = box is not None and box.tag in ("main", "body", "#root")
        parts = [sib] if under_main and sib is not None and (sib.tag in ("span", "small") or (sib.tag == "p" and any(
            re.search(r"sub|lead|dim|muted|desc|hint|caption|intro", c) for c in sib.classes))) else []
    else:
        parts = [c for c in box.children if isinstance(c, D.Node) and c is not h1] + [c for c in box.children if isinstance(c, str)]
    said = []
    for p in parts:
        if isinstance(p, str):
            texts = [p]
        elif D.is_control(p) or is_value(p) or D.is_aid(p) or p.find_all(lambda x: x.tag in ("table", "form")):
            continue
        else:
            texts = [p.text(skip=lambda x: D.is_control(x) or is_value(x) or x.get("data-tf-state") in D.AIDS)]
        for t in texts:
            if any(sentence(s) for s in re.split(r"\s[·|•]\s|\n", t)):
                said.append(t.strip())
    if said:
        out.fail("header", f, f'a sentence beside the title "{h1.text()[:40]}": "{said[0][:90]}"; the header holds the title and the '
                              "screen's action buttons only (mark a data value data-tf-value)")


# ---- 2. toolbar against the menu ---------------------------------------------------------------
USERISH = re.compile(r"user|account|profile|whoami|signed|avatar", re.I)


def shell_parts(root):
    """the menu bar and the shell's toolbar: a toolbar inside the page's content (a filter bar, a browser's
    address bar) belongs to the screen, not to the shell"""
    menus = root.find_all(lambda n: n.get("role") == "menubar" or re.search(r"(^|[-_ ])(menubar|menu-bar|mainmenu|main-menu)($|[-_ ])", n.testid + " " + " ".join(n.classes)))
    menu = menus[0] if menus else None
    bars = root.find_all(lambda n: (n.get("role") == "toolbar" or re.search(r"(^|[-_ ])(toolbar|tool-bar)($|[-_ ])", n.testid + " " + " ".join(n.classes)))
                         and not any(x.get("role") == "toolbar" or "toolbar" in x.testid for x in n.ancestors())
                         and not any(x.tag == "main" or x.get("role") == "main" for x in n.ancestors()) and not D.in_other_state(n))
    if menu is not None:
        near = set(id(a) for a in list(menu.ancestors())[:3])
        bars = [b for b in bars if any(id(a) in near for a in list(b.ancestors())[:3])]
    return menu, (bars[0] if bars else None)


def menu_items(menu):
    items = []
    for n in menu.find_all(lambda x: x.tag in ("a", "button")):
        if any(USERISH.search(a.testid + " " + " ".join(a.classes)) for a in [n, *n.ancestors()] if a is not menu):
            continue
        if n.tag == "button" and (n.get("aria-haspopup") or re.search(r"\bmenu\(|toggle", n.get("onclick"))):
            continue      # opens a sub-menu
        if n.find_all(lambda x: x.tag == "a") or any(a.has("data-tf-sample") for a in [n, *n.ancestors()]):
            continue      # a box of links, or a sample entry (a recent project) that is data, not a menu option
        t = target_file(n.get("href"))
        if t == "index.html" or (n.tag == "a" and n.get("href", "").startswith("#")) or n is menu:
            continue
        items.append((t, D.label_of(n)))
    return items


def bar_items(bar):
    return [(target_file(n.get("href")), D.label_of(n), n) for n in bar.find_all(lambda x: x.tag in ("a", "button"))
            if not x_inside_control(n, bar) and not any(a.has("data-tf-state") or a.get("role") in ("menu", "listbox") for a in n.ancestors() if a is not bar and any(x is bar for x in a.ancestors()))]


def x_inside_control(n, top):
    return any(a.tag in ("a", "button") for a in n.ancestors() if a is not top and any(x is top for x in a.ancestors()))


def check_toolbar(screens, design, out):
    rule = design.toolbar_rule()
    if rule and rule["value"].strip().lower() in ("none", "no", "off"):
        return
    only = [x.strip() for x in re.sub(r"^\s*only\s*:", "", rule["value"], flags=re.I).split(",")] if rule and re.match(r"\s*only\s*:", rule["value"], re.I) else None
    groups = defaultdict(list)
    for f, root in screens.items():
        menu, bar = shell_parts(root)
        if menu is None or bar is None:
            continue
        items = menu_items(menu)
        groups[tuple(sorted(set(items)))].append((f, bar))
    for items, members in groups.items():
        want = [i for i in items if (only is None or any(same(i[1], o) for o in only))]
        sigs = Counter()
        for f, bar in members:
            bi = bar_items(bar)
            sigs[tuple((t or l) for t, l, _n in bi)] += 1
            opens = [*(D.label_of(m) for m in menu_names(screens[f])), *(ml for _mt, ml in items)]   # a button that drops down a menu's options
            own = [l for t, l, n in bi if not any((t and t == mt) or same(l, ml) for mt, ml in items)
                   and not (n.get("aria-haspopup") and any(same(l.split(":")[0], m) for m in opens))]
            if own:
                out.fail("toolbar", f, f"the toolbar carries this screen's own action(s): {short(own)}; screen actions go beside the title")
        common = sigs.most_common(1)[0][0]
        odd = [f for f, bar in members if tuple((t or l) for t, l, _n in bar_items(bar)) != common]
        for f in odd:
            out.fail("toolbar", f, "the toolbar differs from the other screens with the same menu; it is the same on every screen of a role")
        f0, bar0 = next(((f, b) for f, b in members if f not in odd), members[0])
        bi0 = bar_items(bar0)
        missing = [l for t, l in want if not any((t and t == bt) or same(l, bl) for bt, bl, _n in bi0)]
        if missing:
            n_menus = len(menu_names(screens[f0]))
            menus = f"{n_menus} menu(s) with {len(want)} option(s)" if n_menus else f"a menu of {len(want)} option(s)"
            out.fail("toolbar", f0, f"the toolbar has {len(bi0)} button(s) against {menus}, on "
                                    f"{len(members)} screen(s) ({short([m for m, _b in members], 3)}): no button for {short(missing, 10)}")


def menu_names(root):
    menu, _bar = shell_parts(root)
    if menu is None:
        return []
    return [n for n in menu.find_all(lambda x: x.tag == "button" and (re.search(r"\bmenu\(", x.get("onclick")) or x.get("aria-haspopup")))
            if not any(USERISH.search(a.testid + " " + " ".join(a.classes)) for a in [n, *n.ancestors()] if a is not menu)]


# ---- 5. buttons --------------------------------------------------------------------------------
def headers_of(root):
    return [(t, {" ".join(toks(th.text(skip=D.is_control))) for th in t.find_all(lambda x: x.tag == "th")} - {""})
            for t in root.find_all(lambda x: x.tag == "table" and not D.in_other_state(x))]


def heading_of(t):
    for a in t.ancestors():
        hs = [h for h in a.find_all(lambda y: {"ch", "card-header", "title", "head"} & y.classes or y.tag in ("h2", "h3", "h4")) if not any(x is t for x in h.walk())]
        if hs:
            return hs[0].text(skip=D.is_control)
        if a.tag in ("main", "body"):
            return ""
    return ""


def check_buttons(f, root, screens, design, out):
    mine = headers_of(root)
    for n in root.find_all(lambda x: buttonish(x) and not D.in_shell(x) and not D.in_other_state(x)):
        label = D.label_of(n)
        href = n.get("href")
        if n.tag == "a" and href and target_file(href) == f and "#" not in href:
            out.fail("buttons", f, f'"{label}" opens the page it is on')
        tf = target_file(href) if n.tag == "a" else ""
        if tf and tf != f and tf in screens:
            theirs = headers_of(screens[tf])
            title = (main_region(screens[tf]).find_all(lambda x: x.tag == "h1") or [None])[0]
            for t1, h1 in mine:
                head = heading_of(t1)
                for _t2, h2 in theirs:
                    if len(h1 & h2) >= 3 and len(h1 & h2) >= 0.6 * max(len(h1), len(h2)) and (
                            len(theirs) == 1 or (title is not None and head and same(head, title.text()))):
                        out.fail("buttons", f, f'"{label}" opens {tf}, whose list this page already draws ({t1.testid or "a table"})')
                        break
                else:
                    continue
                break
        if re.match(r"^\s*(refresh|reload|re-?read)\b", label, re.I):
            calc = design.calculated(f)
            if not any(a.testid in calc for a in [n, *n.ancestors()]):
                out.fail("buttons", f, f'"{label}" ({n.testid or n.tag}) on a region the UI design does not mark as calculated')


# ---- 7. the owner's findings -------------------------------------------------------------------
def fields_of(root):
    out = []
    for n in root.find_all(lambda x: x.tag in ("input", "select", "textarea") or x.get("role") in ("combobox", "listbox", "spinbutton")):
        lid = n.get("id")
        lab = [l.text() for l in root.find_all(lambda x: x.tag == "label" and lid and x.get("for") == lid)]
        out += lab + [n.get("placeholder"), n.get("aria-label"), n.testid.replace("-", " ")]
        if n.parent is not None:
            out += [l.text() for l in n.parent.find_all(lambda x: x.tag == "label")]
    return [x for x in out if x]


def check_owner(f, root, findings, out):
    def text_in(arg):
        pat, _, where = arg.partition(" in: ")
        boxes = by_testid(root, where.strip()) if where.strip() else [root]
        return pat.strip(), " ".join(b.text() for b in boxes)

    for fd in findings:
        k, arg, who = fd["kind"], fd["arg"], f'{fd["id"]} ({fd["source"] or "owner"})'
        if k == "no-text":
            pat, text = text_in(arg)
            m = re.search(pat, text, re.I)
            if m:
                out.fail("owner", f, f'{who}: "{m.group(0)[:80]}" is on the screen; the owner ruled it out: {fd["finding"][:90]}')
        elif k == "no-button":
            hits = [D.label_of(n) for n in root.find_all(lambda x: D.is_control(x) and not D.in_shell(x) and re.search(arg, D.label_of(x), re.I))]
            if hits:
                out.fail("owner", f, f'{who}: the button "{hits[0]}" is back; the owner ruled it out: {fd["finding"][:90]}')
        elif k == "has-text":
            pat, text = text_in(arg)
            if not re.search(pat, text, re.I):
                out.fail("owner", f, f"{who}: missing what the owner asked for: {fd['finding'][:120]}")
        elif k == "has":
            if not by_testid(root, arg):
                out.fail("owner", f, f"{who}: nothing anchored {arg}; the owner asked for: {fd['finding'][:120]}")
        elif k == "has-field":
            if not any(re.search(arg, x, re.I) for x in fields_of(root)):
                out.fail("owner", f, f"{who}: no field for {arg}; the owner asked for: {fd['finding'][:120]}")
        elif k == "has-in":
            outer, _, inner = arg.partition(">")
            boxes = by_testid(root, outer.strip())
            want = inner.strip() or "svg"
            for b in boxes:
                if not b.find_all(lambda x: x.tag in want.split("|") or (x.testid and re.search(want, x.testid, re.I))):
                    out.fail("owner", f, f"{who}: {b.testid} has no {want}; the owner asked for: {fd['finding'][:120]}")
        elif k == "rows":
            m = re.match(r"(.+?)\s*=\s*(\d+)(?:\s*[-–]\s*(\d+))?\s*$", arg)
            if m:
                check_rows(f, root, {m.group(1).strip(): (int(m.group(2)), int(m.group(3) or m.group(2)))}, out, "owner", who)
        elif k == "toolbar-icons-only":
            _menu, bar = shell_parts(root)
            if bar is not None:
                worded = [D.label_of(n) for _t, _l, n in bar_items(bar) if n.text()]
                if worded:
                    out.fail("owner", f, f"{who}: toolbar buttons show words ({short(worded, 4)}); the owner asked for icons with a tooltip")
        elif k == "ask":
            out.asks.append((f, fd["id"], arg))


# ---- 8. screen text ----------------------------------------------------------------------------
def screen_words():
    p = os.path.join(os.path.dirname(HERE), "standards", "screen-words.txt")
    try:
        return [re.compile(l.strip(), re.I) for l in open(p, encoding="utf-8") if l.strip() and not l.startswith("#")]
    except OSError:
        return []


def check_text(f, root, words, out):
    def skip(x):
        return x.tag in ("td", "th", "option", "table") or target_file(x.get("href")) == "index.html" or x.get("data-tf-state") in D.AIDS
    hits = []
    for n in root.find_all(lambda x: x.tag in ("p", "span", "div", "li", "small", "label", "dd", "h2", "h3", "h4", "em", "strong", "a", "button")):
        if any(skip(a) for a in [n, *n.ancestors()]):
            continue
        t = n.text(skip=lambda x: skip(x) or (x.tag in ("a", "button", "h1") and n.tag not in ("a", "button")))
        m = next((w.search(t + " ") for w in words if w.search(t + " ")), None)
        if m:
            hits.append((n, t, m))
    inner = [h for h in hits if not any(o[0] is not h[0] and any(a is h[0] for a in o[0].ancestors()) for o in hits)]
    for _n, t, m in inner:
        out.fail("screen-text", f, f'"{t[:100]}" talks about the design or the program ("{m.group(0).strip()}"); it belongs in the guide, not on the screen')


# ---- main --------------------------------------------------------------------------------------
def screens_of(mock_dir, design):
    """every mockup but the mockup index (index.html), unless the UI design gives the index a screen"""
    linked = {s["mockup"] for s in design.screens}
    return sorted(f for f in os.listdir(mock_dir) if f.lower().endswith((".html", ".htm")) and (f.lower() != "index.html" or f in linked))


def collapse(lines):
    """one line for a finding that holds on more than three screens"""
    groups = defaultdict(list)
    for l in lines:
        head, msg = l.split(": ", 1)
        lvl, rule, f = head.split(" ", 2)
        groups[(lvl, rule, msg)].append(f)
    out = []
    for (lvl, rule, msg), fs in groups.items():
        out += [f"{lvl} {rule} {fs[0]}: {msg}"] if len(fs) == 1 else (
            [f"{lvl} {rule} {f}: {msg}" for f in fs] if len(fs) <= 3 else [f"{lvl} {rule} {len(fs)} screens ({', '.join(fs)}): {msg}"])
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description="The mockup quality check.")
    ap.add_argument("--app")
    ap.add_argument("--root", default=".")
    ap.add_argument("--mockups")
    ap.add_argument("--findings")
    ap.add_argument("--review", action="append", default=[])
    ap.add_argument("--no-source", action="store_true")
    ap.add_argument("--list-source", action="store_true")
    ap.add_argument("--ask", action="store_true")
    ap.add_argument("--warn", action="store_true")
    ap.add_argument("--quiet", action="store_true")
    a = ap.parse_args(argv)
    root_dir = os.path.abspath(a.root)
    if a.list_source:
        for p in S.pages(root_dir):
            print(f"{', '.join(p['routes'])}  ({p['file']})")
            for t in p["tabs"]:
                print(f"   tab {t['label']}" + (f"  [chart: {', '.join(t['charts'])}]" if t["charts"] else ""))
            print(f"   columns: {', '.join(p['columns']) or '-'}\n   fields: {', '.join(p['fields']) or '-'}")
        return 0
    mock_dir = os.path.abspath(a.mockups) if a.mockups else os.path.join(root_dir, "docs", "mockups")
    if not os.path.isdir(mock_dir):
        print(f"tf-mockup-check: no mockup folder at {mock_dir}", file=sys.stderr)
        return 2
    design = G.load_design(root_dir, a.app)
    ffile = a.findings or G.findings_file(root_dir, a.app)
    findings, problems = G.load_findings(ffile)
    out = Out(a.warn)
    for p in problems:
        out.fail("owner", os.path.relpath(ffile, root_dir), p)
    for r in a.review:
        if not os.path.isfile(r):
            out.fail("owner", r, "the review file does not exist")
            continue
        gaps = G.review_gaps(r, findings)
        if gaps:
            out.fail("owner", os.path.relpath(ffile, root_dir) if ffile else "docs", f"{len(gaps)} point(s) of {os.path.basename(r)} have no finding "
                     f"(a row whose Source names the file and the point): {short(gaps, 12)}")
    names = screens_of(mock_dir, design)
    screens = {}
    for f in names:
        try:
            screens[f] = D.parse(open(os.path.join(mock_dir, f), encoding="utf-8", errors="replace").read())
        except OSError:
            pass
    words = screen_words()
    for f, root in screens.items():
        check_header(f, root, out)
        check_counts(f, root, out)
        check_rows(f, root, design.fixed_rows(f), out)
        check_buttons(f, root, screens, design, out)
        check_owner(f, root, [x for x in findings if f in G.scope_files(x["scope"], screens)], out)
        check_text(f, root, words, out)
    check_toolbar(screens, design, out)
    n_pages = 0 if a.no_source else check_source(root_dir, screens, design, out)
    if a.ask:
        print("| Screen | Finding | Question | Answer |\n|---|---|---|---|")
        for f, fid, q in out.asks:
            print(f"| {f} | {fid} | {q} |  |")
        return 0
    for l in collapse(out.lines):
        print(l)
    for f, fid, q in out.asks:
        print(f"ASK  owner {f}: {fid}: {q}")
    by_rule = Counter(l.split()[1] for l in out.lines)
    if not a.quiet or out.lines:
        print(f"tf-mockup-check: {out.fails} FAIL on {len(screens)} screen(s)" + (f", {n_pages} present page(s) read" if n_pages else "")
              + (f", {len(findings)} owner finding(s)" if findings else "") + (f", {len(out.asks)} question(s) to answer per screen" if out.asks else "")
              + (" (" + ", ".join(f"{k} {v}" for k, v in sorted(by_rule.items())) + ")" if by_rule else ""))
    return 1 if out.fails else 0


if __name__ == "__main__":
    sys.exit(main())
