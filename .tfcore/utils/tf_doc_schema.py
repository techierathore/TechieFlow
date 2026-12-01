#!/usr/bin/env python3
"""tf_doc_schema.py — the reader of a template's tf-schema block, for tf-doc-check.py (moved out of it on
1 Dec 2026, when the "Owner's test" section would have taken that file past its size ceiling).

A template's first HTML comment `<!-- tf-schema ... -->` declares the document's shape; the keys are listed in
tf-doc-check.py's own header. One key is read only here:

    section: Name | optional | own 3600

A section with a word limit of its own. Its words are not counted in the document's budget; the section may hold
at most that many; it may stand more than once under one name with a qualifier ("Owner's test (Mac)", "Owner's
test (Windows)": a trailing "(…)" or "— …" is not part of a heading's name); each of its `###` parts keeps the
template's per-entry maximum and entry rules. The UsageGuide's "Owner's test" is the first (Chatur TF-058: the owner
could not find their own walk-through among the screen entries, and its words counted against the guide's budget).
"""
from __future__ import annotations

import re


def norm_heading(text: str) -> str:
    """'## 3. Users and roles (all)' -> 'users and roles'."""
    h = text.strip().rstrip(":")
    h = re.sub(r"^[#\s]*", "", h)
    h = re.sub(r"^(?:§\s*)?\d+(?:\.\d+)*[.)]?\s+", "", h)  # leading numbering
    h = re.sub(r"[\U0001F300-\U0001FAFF☀-➿]", "", h)  # emoji
    h = re.sub(r"\s*[—(].*$", "", h)  # trailing qualifiers: "— …" or "(…)"
    h = re.sub(r"\s+", " ", h).strip().lower()
    return h.replace("\u2019", "'")  # a typed and a typeset apostrophe are one heading ("Owner's test")


def key_matches(declared_key: str, present_key: str) -> bool:
    if declared_key.endswith("*"):
        return present_key.startswith(declared_key[:-1].rstrip())
    return declared_key == present_key


# ----------------------------------------------------------------------------
# schema loading
# ----------------------------------------------------------------------------
class Schema:
    def __init__(self, text: str):
        self.doc = self.file = None
        self.header = []
        self.sections = []  # (name, flag, max_words)
        self.own = {}  # normalised section name -> its own word maximum (kept out of the document budget)
        self.budget = {}  # size -> (target, max)
        self.entries = None  # (section name, h3 prefix)
        self.per_entry = None  # (target, max)
        self.max_lines = self.target_lines = None
        self.rules = []
        m = re.search(r"<!--\s*tf-schema\s*\n(.*?)-->", text, re.S)
        if not m:
            raise ValueError("no tf-schema block")
        for raw in m.group(1).splitlines():
            line = raw.strip()
            if not line or line.startswith("#") or ":" not in line:
                continue
            key, val = line.split(":", 1)
            key, val = key.strip().lower(), val.strip()
            if key == "doc":
                self.doc = val
            elif key == "file":
                self.file = val
            elif key == "header":
                self.header = [h.strip() for h in val.split(",") if h.strip()]
            elif key == "section":
                parts = [p.strip() for p in val.split("|")]
                flag = parts[1].lower() if len(parts) > 1 and parts[1] else "required"
                mx = None
                for p in parts[2:]:
                    mm = re.match(r"max\s+(\d+)", p, re.I)
                    if mm:
                        mx = int(mm.group(1))
                    mm = re.match(r"own\s+(\d+)", p, re.I)
                    if mm:
                        self.own[norm_heading(parts[0])] = int(mm.group(1))
                self.sections.append((parts[0], flag, mx))
            elif key == "budget":
                for part in val.split("|"):
                    bits = part.split()
                    if len(bits) == 3:
                        self.budget[bits[0].upper()] = (int(bits[1]), int(bits[2]))
            elif key == "entries":
                parts = [p.strip() for p in val.split("|")]
                self.entries = (parts[0], parts[1] if len(parts) > 1 else "")
            elif key == "per-entry":
                bits = val.split()
                self.per_entry = (int(bits[0]), int(bits[1]))
            elif key == "max-lines":
                self.max_lines = int(val)
            elif key == "target-lines":
                self.target_lines = int(val)
            elif key == "rule":
                self.rules.append(val.lower())

    def declared(self, present_key: str):
        for name, flag, mx in self.sections:
            if key_matches(norm_heading(name), present_key):
                return name, flag, mx
        return None


def check_own(schema, present, rel, rep, word_count, split_sections, entry_rule) -> int:
    """Check every section that has a word limit of its own; return the words to leave out of the document's
    budget. `present` is tf-doc-check's [(key, heading, text)]; `entry_rule(rule, name, text)` runs one entry rule."""
    out = 0
    for key, h, txt in present:
        if key not in schema.own:
            continue
        n = word_count(txt)
        out += n
        if n > schema.own[key]:
            rep.fail(rel, f'section "{h}" is {n:,} words; its own maximum is {schema.own[key]:,} '
                          f"(it is not counted in the document's budget)")
        parts = [(h3, t) for h3, t in split_sections(txt, 3) if h3 is not None]
        if not parts:
            rep.fail(rel, f'section "{h}" has no "###" parts; one per part of the walk-through, or leave the section out')
        for h3, t in parts:
            if schema.per_entry:
                w = word_count(re.split(r"(?m)^####\s", t)[0])
                if w > schema.per_entry[1]:
                    rep.fail(rel, f'entry "{h3}" is {w} words; maximum {schema.per_entry[1]} (target {schema.per_entry[0]})')
            for rule in schema.rules:
                if rule.startswith("entry-"):
                    entry_rule(rule, h3, t)
    return out
