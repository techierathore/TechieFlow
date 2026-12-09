"""tf_mockup_base.py — the words and helpers every rule of the mockup check shares (tf-mockup-check.py).
Python 3 standard library only.
"""
import os
import re
import sys
from collections import defaultdict
from difflib import SequenceMatcher

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import tf_mockup_dom as D        # noqa: E402


STOP = {"the", "a", "an", "of", "and", "or", "to", "in", "on", "for", "by", "your", "my", "field", "tab", "btn", "optional"}
EXTRA = {"address", "name", "number", "no", "text", "value", "id", "field", "box", "list", "select", "code"}   # "Email address" is "Email"
KV = {"field", "value", "item", "key", "metric", "#"}
SYNONYM = {"sex": "gender", "dob": "birth date", "mobile": "phone"}


class Out:
    def __init__(self, warn):
        self.warn, self.lines, self.fails, self.asks = warn, [], 0, []

    def fail(self, rule, f, msg):
        self.lines.append(f"{'WARN' if self.warn else 'FAIL'} {rule} {f}: {msg}")
        self.fails += 0 if self.warn else 1


def toks(s):
    s = re.sub(r"[^a-z0-9# ]+", " ", (s or "").lower().replace("'s", ""))
    out = []
    for w in s.split():
        w = w[:-1] if len(w) > 3 and w.endswith("s") and not w.endswith("ss") else w
        if w not in STOP:
            out += SYNONYM.get(w, w).split()
    return out


def same(a, b):
    ta, tb = toks(a), toks(b)
    if not ta or not tb:
        return (a or "").strip().lower() == (b or "").strip().lower() != ""
    sa, sb = set(ta), set(tb)
    if ta == tb or (len(sa) > 1 and sa <= sb) or (len(sb) > 1 and sb <= sa):
        return True
    if (sa < sb and sb - sa <= EXTRA) or (sb < sa and sa - sb <= EXTRA):
        return True
    if len(ta) == 1 and len(tb) > 1 and tb[0] == ta[0] and ta[0] in ("search", "filter", "find"):
        return True      # "Search" and "Search the gallery"
    return SequenceMatcher(None, " ".join(ta), " ".join(tb)).ratio() >= 0.85


def short(names, n=8):
    names = list(names)
    return ", ".join(names[:n]) + (f" and {len(names) - n} more" if len(names) > n else "")


def target_file(href):
    h = (href or "").split("?")[0]
    return os.path.basename(h.split("#")[0]) if h.split("#")[0] else ""


def buttonish(n):
    return n.tag == "button" or n.get("role") == "button" or (n.tag == "a" and any(re.search(r"\bbtn|button\b", c) for c in n.classes))


def main_region(root):
    m = root.find_all(lambda n: n.tag == "main" or n.get("role") == "main")
    return m[0] if m else root


def by_testid(root, pat):
    rx = re.compile(r"^(?:" + pat + r")$", re.I)
    return [n for n in root.find_all(lambda x: x.testid and rx.match(x.testid))]
