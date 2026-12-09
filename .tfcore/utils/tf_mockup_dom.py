"""tf_mockup_dom.py — a small element tree for mockup HTML (used by tf-mockup-check.py).

The standard library's HTMLParser, turned into nodes with a parent, children, attributes and text,
plus the few questions the mockup check asks: the visible text of a node, the nodes under it that match,
whether it sits in another state (data-tf-state) or in the shell. Python 3 standard library only.
"""
import html as _html
import re
from html.parser import HTMLParser

VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
HIDDEN = {"script", "style", "template", "head", "title", "noscript"}
WS = re.compile(r"\s+")


class Node:
    __slots__ = ("tag", "attrs", "children", "parent", "text_parts")

    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.parent = tag, attrs, parent
        self.children, self.text_parts = [], []

    def get(self, name, default=""):
        v = self.attrs.get(name)
        return default if v is None else v

    def has(self, name):
        return name in self.attrs

    @property
    def testid(self):
        return self.attrs.get("data-testid") or ""

    @property
    def classes(self):
        return set((self.attrs.get("class") or "").split())

    def walk(self):
        yield self
        for c in self.children:
            if isinstance(c, Node):
                yield from c.walk()

    def find_all(self, pred):
        return [n for n in self.walk() if n is not self and pred(n)]

    def ancestors(self):
        p = self.parent
        while p is not None:
            yield p
            p = p.parent

    def text(self, skip=None):
        """visible text: no script, style or svg; `skip(node)` leaves a subtree out"""
        out = []

        def rec(n):
            for c in n.children:
                if isinstance(c, Node):
                    if c.tag in HIDDEN or c.tag == "svg" or (skip and skip(c)):
                        continue
                    if c.tag in ("br", "hr", "td", "th", "li", "div", "p", "tr", "option"):
                        out.append(" ")
                    rec(c)
                    if c.tag in ("td", "th", "li", "div", "p", "dt", "dd", "option", "button", "a", "label"):
                        out.append(" ")
                else:
                    out.append(c)
        rec(self)
        return WS.sub(" ", "".join(out)).strip()

    def own_text(self):
        return WS.sub(" ", "".join(c for c in self.children if isinstance(c, str))).strip()

    def __repr__(self):
        return f"<{self.tag} {self.testid or ''}>"


class _Builder(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("#root", {}, None)
        self.cur = self.root

    def handle_starttag(self, tag, attrs):
        n = Node(tag, {k: (v if v is not None else "") for k, v in attrs}, self.cur)
        self.cur.children.append(n)
        if tag not in VOID:
            self.cur = n

    def handle_startendtag(self, tag, attrs):
        n = Node(tag, {k: (v if v is not None else "") for k, v in attrs}, self.cur)
        self.cur.children.append(n)

    def handle_endtag(self, tag):
        p = self.cur
        while p is not None and p.tag != tag:
            p = p.parent
        if p is not None and p.parent is not None:
            self.cur = p.parent

    def handle_data(self, data):
        self.cur.children.append(data)


def parse(text):
    b = _Builder()
    try:
        b.feed(text)
        b.close()
    except Exception:
        pass
    return b.root


def unescape(s):
    return _html.unescape(s or "")


# ---- questions about a node --------------------------------------------------------------------
SHELL_WORDS = re.compile(r"(^|[-_ ])(menu|menubar|menu-bar|nav|navbar|toolbar|tool-bar|sidebar|side-bar|topbar|top-bar|appbar|app-bar|header-bar|statusbar|status-bar|breadcrumb)s?($|[-_ ])", re.I)
CONTENT = re.compile(r"^(content|page|main|page-content|main-content)$", re.I)
AIDS = {"mockup-only", "reviewer", "mockup", "review"}   # a mockup's own aid for its reviewer: not part of the screen


def is_aid(n):
    return any(a.get("data-tf-state") in AIDS for a in [n, *n.ancestors()])


def in_other_state(n):
    """drawn only in another state (an error, a dialog, a popup): data-tf-state on it or above it"""
    return any(a.has("data-tf-state") for a in [n, *n.ancestors()])


def in_shell(n):
    """inside the menu bar, the toolbar, a side bar or a nav: the frame every screen shares"""
    for a in [n, *n.ancestors()]:
        if a.tag == "main" or a.get("role") == "main" or any(CONTENT.match(c) for c in a.classes):
            return False      # the page's own content, whatever wraps it
        if a.tag in ("nav", "aside"):
            return True
        if a.get("role") in ("menubar", "toolbar", "navigation", "menu"):
            return True
        if SHELL_WORDS.search(a.testid) or any(SHELL_WORDS.search(c) for c in a.classes):
            return True
    return False


def is_control(n):
    return n.tag in ("button", "a", "input", "select", "textarea", "option") or n.get("role") in ("button", "link", "tab", "menuitem")


def label_of(n):
    t = n.own_text() or n.text() or n.get("aria-label") or n.get("title") or n.get("value")
    return WS.sub(" ", unescape(t)).strip()


def rows_of(table):
    """the body rows a table draws in its own state: not header rows, not rows drawn in another state"""
    rows = []
    for tr in table.find_all(lambda x: x.tag == "tr"):
        if any(a.tag == "table" and a is not table for a in tr.ancestors() if a is not table and _under(a, table)):
            continue        # a table inside a cell
        if any(a.tag == "thead" for a in tr.ancestors()):
            continue
        if tr.find_all(lambda x: x.tag == "th") and not tr.find_all(lambda x: x.tag == "td"):
            continue
        if any(a.has("data-tf-state") for a in [tr, *_between(tr, table)]):
            continue
        rows.append(tr)
    return rows


def _under(a, table):
    return any(x is table for x in a.ancestors())


def _between(n, top):
    out, p = [], n.parent
    while p is not None and p is not top:
        out.append(p)
        p = p.parent
    return out


def elided(rows):
    """a row that stands for rows left out ("…", "...") makes the count a lower bound"""
    return any(re.fullmatch(r"[\s.…⋮]*", r.text()) or any(c.text() in ("…", "...", "⋮")
               for c in r.children if isinstance(c, Node) and c.tag == "td") for r in rows)
