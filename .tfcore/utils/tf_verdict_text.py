#!/usr/bin/env python3
"""tf_verdict_text.py — the route matching and the quoting tf-verify-verdict.py uses (moved out 9 Dec 2026 for its size cap)."""
import os
import re


def norm_route(r):
    r = (r or "").strip().lower().rstrip("/")
    return r or "/"


def route_matches(pattern, route):
    """A filled-in route against its pattern: /processes/6/run matches /processes/{id}/run, one path
    segment per {…} (Chatur TF-008). A pattern with no {…} matches only itself. A query string on the
    opened route (/start?all=1) is not part of the screen."""
    p, r = norm_route(pattern), norm_route((route or "").split("?")[0].split("#")[0])
    if "{" not in p:
        return p == r
    rx = "".join("[^/]+" if part.startswith("{") else re.escape(part) for part in re.split(r"(\{[^}]*\})", p))
    return re.fullmatch(rx, r) is not None


def stem(path):
    return os.path.basename(path or "")[:-5].lower() if (path or "").lower().endswith(".html") else ""


def parity_for(r, mockup, comparisons):
    """The mockup comparison that graded a row's screen: named for the screen, for its mockup file
    (the Mockup parity: line names each screen by its mockup's stem), or opened at the screen's route,
    a {value} in it standing for any one segment. The worst one when several match: one per value
    (Chatur TF-008)."""
    screen, route = (r.get("screen") or "").lower(), r.get("route") or ""
    hits = [s for s in comparisons
            if (s.get("screen") or "").lower() in (screen, stem(mockup))
            or (route and s.get("route") and route_matches(route, s.get("route")))]
    order = {"FAIL": 0, "ERROR": 1, "UNGRADEABLE": 2, "NO-MOCKUP": 3, "PASS": 4}
    return min(hits, key=lambda s: order.get(s.get("verdict"), 5)) if hits else None


def quoted(s, n=None):
    """A test's own words — its title or its failure message — in backticks, so the Remark shows them as
    quoted and tf-doc-check reads them as quoted: a title saying "Found/Not found" failed the checker's
    not-present rule on every verify (Lekhak TF-012)."""
    s = re.sub(r"\s+", " ", (s or "").replace("`", "'").replace("|", "/")).strip()
    return f"`{s[:n] if n else s}`" if s else ""


def words(s, n=60):
    w = s.split()
    return s if len(w) <= n else " ".join(w[:n]) + "…"   # the ellipsis rides on the last word: the checker counts words, and a bare "…" is one more


def limit_secs(step, mins):
    """a step's time limit in seconds (owner, 12 Dec 2026): TF_LIMIT_<STEP> (seconds), else timeLimits.<step> (minutes)
    in .tfcore/core-config.yaml, else <mins>; the same reading as tf-limit.sh"""
    v = os.environ.get("TF_LIMIT_" + step.upper(), "")
    if v.isdigit():
        return int(v)
    try:
        m = re.search(r"(?m)^timeLimits:[ \t]*\n((?:[ \t]+.*\n?)*)", open(".tfcore/core-config.yaml", encoding="utf-8").read())
        k = m and re.search(r"(?m)^[ \t]+%s:[ \t]*([0-9.]+)" % step, m.group(1))
        return int(float(k.group(1)) * 60) if k else mins * 60
    except OSError:
        return mins * 60


def limit_said(step, secs, what, d):
    """the one line a step that reached its limit prints, kept in <d>/limits.txt for the verdict"""
    line = (f"STOPPED {step} at its time limit ({secs // 60} min; timeLimits.{step} in .tfcore/core-config.yaml): {what}. "
            "It was ended, with what it started; it did not hang.")
    print(line)
    try:
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "limits.txt"), "a", encoding="utf-8") as fh:
            fh.write(line + "\n")
    except OSError:
        pass
    return line


def remark_form():
    """Chatur TF-066: the machines a remark names, in order, from .tfcore/core-config.yaml; [] keeps the remark as it was
        verifyRemark:
          form: machine            # "<date> verify: [<id>] Mac: PASS (web head); Windows: … — …"
          machines: [Mac, Windows] # the default; another machine's part is carried from the row's earlier remark"""
    try:
        t = open(os.path.join(".tfcore", "core-config.yaml"), encoding="utf-8").read()
    except OSError:
        return []
    m = re.search(r"(?m)^verifyRemark:[ \t]*(?:#.*)?\n((?:[ \t]+.*\n?)*)", t)
    if not m or not re.search(r"(?m)^[ \t]+form:[ \t]*machine\b", m.group(1)):
        return []
    ms = re.search(r"(?m)^[ \t]+machines:[ \t]*\[([^\]]*)\]", m.group(1))
    got = [x.strip().strip("'\"") for x in ms.group(1).split(",")] if ms else ["Mac", "Windows"]
    return [x for x in got if x in ("Mac", "Windows", "Linux")] or ["Mac", "Windows"]


def machine_label(remark, rid, machine, head, form, old, today):
    """'<today> verify: PASS — d' -> '<today> verify: [<id>] Mac: PASS (web head); Windows: <old part> — d', the machines
    in the configured order; a machine this run did not check keeps what the row's earlier remark said of it"""
    at = remark.find(f"{today} verify: ")
    if at < 0:
        return remark
    start = at + len(f"{today} verify: ")
    cut = remark.find(" — ", start)
    said, rest = (remark[start:cut], remark[cut:]) if cut >= 0 else (remark[start:], "")
    parts = []
    for m in form if machine in form else form + [machine]:
        if m == machine:
            parts.append(f"{m}: {said}" + (f" ({head} head)" if head else ""))
        else:
            was = re.search(rf"\b{m}: (.+?)(?=;| — |$)", old)
            parts.append(f"{m}: {was.group(1).strip() if was else 'not checked here'}")
    return remark[:start] + f"[{rid}] " + "; ".join(parts) + rest


def label_rows(rows_out, rows, machine, head, form, today):
    """with the form set, every remark of this run names the row and the machines, in the configured order"""
    if not form:
        return
    head = {"web": "web", "maccatalyst": "Mac", "windows": "Windows"}.get(head or "", head or "")
    old = {r["id"]: r.get("remarks") or "" for r in rows}
    for x in rows_out:
        x["remark"] = machine_label(x["remark"], x["id"], machine, head, form, old.get(x["id"], ""), today)
