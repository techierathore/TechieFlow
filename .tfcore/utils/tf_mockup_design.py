"""tf_mockup_design.py — what the UI design and the owner's findings say about the mockups (for tf-mockup-check.py).

The UI design: docs/<App>-UIDesign.md and docs/<App>-P<n>-UIDesign.md. Read from it:
  screens      "### Screen: Name (`/route`)" with its mockup link and the screen it says a part was "moved from"
  fixed rows   a region row that names a count: "all nine planets", "12 rows", "twelve at most"
  calculated   a region row whose text says the region is calculated (calculat-, comput-, afresh)
  "## Mockup rules"     | Rule | Screen | Target | Value | Why |   rule: toolbar, rows, calculated
  "## Left out, and why" | Screen | Left out | Why |
The owner's findings: docs/<App>-Owner-Findings.md, one table
  | Id | Date | Source | Finding | Scope | Check |
  Scope: "every screen", or the mockup files it binds ("home.html, home-advisor.html").
  Check: no-text: <re> · no-button: <re> · has-text: <re> · has: <testid re> · has-field: <re>
         has-in: <testid re> > svg|canvas|table|img|<testid re> · rows: <testid re> = N or N-M
         toolbar-icons-only · ask: <question the analyst answers per screen> · elsewhere: <where it went>
Python 3 standard library only.
"""
import glob
import os
import re

NUM = {w: i for i, w in enumerate(
    "zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen "
    "seventeen eighteen nineteen twenty".split())}
NUM.update({"twenty-four": 24, "thirty": 30, "twenty-seven": 27})
NUMRE = r"(\d{1,3}|" + "|".join(sorted(NUM, key=len, reverse=True)) + r")"
TESTID = re.compile(r"(?<![\w/.-])([a-z][a-z0-9]*(?:-[a-z0-9]+)+)(?![\w/.-])")
CHECK_KINDS = ("no-text", "no-button", "has-text", "has", "has-field", "has-in", "rows", "toolbar-icons-only", "ask", "elsewhere")


def num(s):
    s = (s or "").strip().lower()
    return int(s) if s.isdigit() else NUM.get(s)


def read(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read()


def table_rows(block):
    """the body rows of every markdown table in a block, each a list of cells"""
    out, header = [], None
    for line in block.splitlines():
        s = line.strip()
        if not (s.startswith("|") and s.endswith("|")):
            header = None
            continue
        cells = [c.strip().replace("\\|", "|") for c in re.split(r"(?<!\\)\|", s[1:-1])]
        if all(re.fullmatch(r":?-{2,}:?", c) for c in cells if c):
            continue
        if header is None:
            header = [c.lower() for c in cells]
            continue
        out.append((header, cells))
    return out


def sections(text, level=2):
    parts, name, buf = {}, None, []
    for line in text.splitlines():
        m = re.match(r"^(#{%d})\s+(.+?)\s*$" % level, line)
        if m:
            if name is not None:
                parts[name] = "\n".join(buf)
            name, buf = m.group(2).strip(), []
        elif name is not None:
            buf.append(line)
    if name is not None:
        parts[name] = "\n".join(buf)
    return parts


def design_files(root, app):
    docs = os.path.join(root, "docs")
    pats = [f"{app}-UIDesign.md", f"{app}-P*-UIDesign.md"] if app else ["*-UIDesign.md"]
    out = []
    for p in pats:
        out += sorted(glob.glob(os.path.join(docs, p)))
    return list(dict.fromkeys(out))


def row_count_claim(text):
    """(low, high) when a region's text names a fixed number of rows, else None"""
    t = text.lower()
    lo = hi = None
    # "all nine planets", "always 12 rows", "exactly twelve rows"; not "five rows: the id, the title, …",
    # which names the columns of each row (Chatur's UI design)
    m = (re.search(r"\ball (?:the |of the )?" + NUMRE + r"\b(?! at most)(?!\s+rows?\s*:)", t)
         or re.search(r"\b(?:always|exactly|fixed at) " + NUMRE + r" rows\b", t)
         or re.search(r"\bevery one of the " + NUMRE + r"\b", t) or re.search(r"\bfixed (?:set|list) of " + NUMRE + r"\b", t))
    m2 = re.search(r"\b" + NUMRE + r" at most\b", t) or re.search(r"\bat most " + NUMRE + r"\b", t) or re.search(r"\bup to " + NUMRE + r"\b", t)
    if m2 and lo is not None:
        hi = num(m2.group(1))
    if lo is None:
        return None
    return (lo, hi if hi and hi >= lo else lo)


CALC = re.compile(r"\b(calculat\w*|recalculat\w*|comput\w*|afresh|re-?calculat\w*)\b", re.I)


class Design:
    def __init__(self):
        self.screens = []          # dicts: name, route, mockup, moved_from [names], regions [(cells text, testids)]
        self.rules = []            # dicts: rule, screen, target, value, why
        self.left_out = []         # dicts: screen, item, why
        self.files = []

    def screen_for_mockup(self, mockup):
        return next((s for s in self.screens if s["mockup"] == mockup), None)

    def screen_named(self, name):
        k = _key(name)
        return [s for s in self.screens if _key(s["name"]) == k or _key(s["name"]).startswith(k + " (")]

    def fixed_rows(self, mockup):
        """{testid: (lo, hi)} the UI design names for this mockup's tables"""
        out = {}
        s = self.screen_for_mockup(mockup)
        if s:
            for text, ids in s["regions"]:
                claim = row_count_claim(text)
                if claim:
                    for i in ids:
                        out[i] = claim
        for r in self.rules:
            if r["rule"] == "rows" and _applies(r["screen"], mockup, s):
                rng = re.match(r"\s*(\d+)\s*(?:[-–to ]+\s*(\d+))?", r["value"])
                if rng:
                    out[r["target"]] = (int(rng.group(1)), int(rng.group(2) or rng.group(1)))
        return out

    def calculated(self, mockup):
        out = set()
        s = self.screen_for_mockup(mockup)
        if s:
            for text, ids in s["regions"]:
                if CALC.search(text):
                    out |= set(ids)
        out |= {r["target"] for r in self.rules if r["rule"] == "calculated" and _applies(r["screen"], mockup, s)}
        return out

    def toolbar_rule(self):
        return next((r for r in self.rules if r["rule"] == "toolbar"), None)

    def left_out_for(self, screen_names):
        keys = {_key(n) for n in screen_names}
        return [l for l in self.left_out if _key(l["screen"]) in keys or l["screen"].lower() in ("every screen", "all")]


def _key(name):
    return re.sub(r"\s+", " ", re.sub(r"[`*_]", "", name or "")).strip().lower()


def _applies(scope, mockup, screen):
    sc = (scope or "").strip().lower()
    if sc in ("", "every screen", "all", "all screens"):
        return True
    names = [x.strip() for x in re.split(r"[,;]", sc)]
    return mockup.lower() in names or (screen is not None and _key(screen["name"]) in names)


def load_design(root, app):
    d = Design()
    for f in design_files(root, app):
        d.files.append(f)
        text = read(f)
        secs = sections(text, 2)
        for name, body in secs.items():
            low = name.lower()
            if low == "mockup rules":
                for header, cells in table_rows(body):
                    get = dict(zip(header, cells + [""] * len(header)))
                    d.rules.append({"rule": get.get("rule", "").lower(), "screen": get.get("screen", ""), "target": get.get("target", "").strip("` "),
                                    "value": get.get("value", ""), "why": get.get("why", "")})
            elif low.startswith("left out"):
                for header, cells in table_rows(body):
                    get = dict(zip(header, cells + [""] * len(header)))
                    d.left_out.append({"screen": get.get("screen", ""), "item": get.get("left out", get.get("item", "")), "why": get.get("why", "")})
        for name, body in sections(text, 3).items():
            m = re.match(r"Screen:\s*(.+?)\s*(?:\(`?([^`)]*)`?\))?\s*$", name)
            if not m:
                continue
            link = re.search(r"\]\((?:\.{1,2}/)?(?:docs/)?mockups/([^)#\s]+)", body)
            regions = []
            for header, cells in table_rows(body):
                if header and header[0] in ("region", "regions"):
                    regions.append((" | ".join(cells), set(TESTID.findall(" ".join(cells)))))
            moved = re.findall(r"\bmoved from (?:the )?([A-Z][\w' ]+?)(?:[),.;]|\s+on\b|\s+screen\b|$)", body)
            d.screens.append({"name": m.group(1).strip(), "route": (m.group(2) or "").strip(), "mockup": link.group(1) if link else "",
                              "moved_from": [x.strip() for x in moved], "regions": regions, "file": f})
    return d


# ---- the owner's findings ----------------------------------------------------------------------
def findings_file(root, app):
    if app:
        return os.path.join(root, "docs", f"{app}-Owner-Findings.md")
    got = sorted(glob.glob(os.path.join(root, "docs", "*-Owner-Findings.md")))
    return got[0] if got else ""


def load_findings(path):
    """-> (findings, problems): each finding a dict id, source, finding, scope, kind, arg"""
    out, problems = [], []
    if not path or not os.path.isfile(path):
        return out, problems
    for header, cells in table_rows(read(path)):
        if "check" not in header or "scope" not in header:
            continue
        get = dict(zip(header, cells + [""] * len(header)))
        fid = get.get("id", "").strip() or f"row {len(out) + 1}"
        check = get.get("check", "").strip().strip("`").strip()
        m = re.match(r"^([a-z-]+)\s*(?::\s*(.*))?$", check)
        kind, arg = (m.group(1), (m.group(2) or "").strip().strip("`")) if m else ("", "")
        if kind not in CHECK_KINDS:
            problems.append(f'{fid}: check "{check}" is not one of: {", ".join(CHECK_KINDS)}')
            continue
        if kind not in ("toolbar-icons-only",) and not arg:
            problems.append(f'{fid}: check "{kind}" needs what to look for after the colon')
            continue
        scope = get.get("scope", "").strip()
        if not scope:
            problems.append(f"{fid}: no scope; write \"every screen\" or the mockup files it binds")
            continue
        if kind != "elsewhere" and kind != "ask":
            try:
                for part in re.split(r"\s*>\s*|\s*=\s*", arg)[:1]:
                    re.compile(part, re.I)
            except re.error as e:
                problems.append(f'{fid}: "{arg}" is not a pattern the check can read ({e})')
                continue
        out.append({"id": fid, "source": get.get("source", ""), "finding": get.get("finding", ""), "scope": scope, "kind": kind, "arg": arg})
    return out, problems


def scope_files(scope, files):
    sc = scope.strip().lower()
    if sc in ("every screen", "all", "all screens", "every page"):
        return list(files)
    want = [x.strip().lower() for x in re.split(r"[,;]", sc) if x.strip()]
    return [f for f in files if f.lower() in want or f.lower().rsplit(".", 1)[0] in want]


def review_items(path):
    """the numbered points of an owner's review: '1.', '2.1', '3.4.' at a line start; a point with sub-points
    is a heading and needs no finding of its own"""
    items = []
    for line in read(path).splitlines():
        m = re.match(r"^\s*(\d+(?:\.\d+)*)\.?\s+\S", line)
        if m:
            items.append(m.group(1))
    return [i for i in items if not any(o.startswith(i + ".") for o in items)]


def review_gaps(path, findings):
    """the review's points that no finding cites in its Source column ("<file name> 3.5")"""
    base = os.path.basename(path).lower()
    stem = base.rsplit(".", 1)[0]
    cited = set()
    for f in findings:
        src = f["source"].lower()
        if base in src or stem in src:
            cited |= set(re.findall(r"(?<![\d.])(\d+(?:\.\d+)*)(?![\d])", src.replace(base, " ").replace(stem, " ")))
    return [i for i in review_items(path) if i not in cited]
