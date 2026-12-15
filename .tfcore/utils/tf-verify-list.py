#!/usr/bin/env python3
"""tf-verify-list.py — the working list of a verify run (see tf-verify-list.sh).

    bash .tfcore/utils/tf-verify-list.sh <App> <scope> [--phase N|all] [--json-out <file>]

scope: ui (REQ-UI rows) · functional (REQ-FN, REQ-NFR, REQ-RAG) · all · a comma list of ids.
--phase N grades phase N's checklist (default appPhase); --phase all only prints the phases that have
a checklist, phase 1 first, as "PHASES 1 2 3", and writes nothing: the task runs one pass per phase.
Reads the phase's checklist, the UIDesign, the BRD screens table and the UsageGuide, and prints:
  - every row in scope with its status, acceptance line, screen, route, mockup and perf budget;
    N/A rows are skipped, every other status is graded (a Verified row is re-confirmed)
  - the screens to drive, each with its route, its mockup and the rows it owns; a dialog row
    is listed under its parent screen (Schemas §2: a dialog is verified on its page)
  - rows whose screen could not be resolved (graded by their test only)
  - the test users from the UsageGuide, as plain text (no Markdown): each user's name and role, and
    whether a password is set, never the password itself
  - for each screen, from the code: the page file that serves its route, that file's project, and
    the labels of the links or buttons to click from the app's menu to reach it (Lekhak TF-027)
Writes the same as JSON (default tests/.artifacts/verify/list.json) for the other verify scripts.
Python 3 standard library only. Exit 0 printed, 2 could not run.
"""
import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tf_nav import after_sign_in, menu_triggers, navigation  # noqa: E402

NA = {"n/a"}


def die(msg):
    print(f"tf-verify-list: {msg}", file=sys.stderr)
    sys.exit(2)


def read(p):
    with open(p, encoding="utf-8-sig", errors="replace") as f:
        return f.read()


def cfg(key, default):
    p = os.path.join(".tfcore", "core-config.yaml")
    if os.path.isfile(p):
        m = re.search(rf"(?m)^{key}:\s*(\S+)", read(p))
        if m and m.group(1) not in ("null", "~"):
            return m.group(1).strip("'\"")
    return default


def norm_status(s):
    s = s.strip().strip("`* ").lower()
    return re.sub(r"\s*\(.*$", "", s).strip()


def norm_name(s):
    s = re.sub(r"\(.*?\)", "", s or "")           # "Today (home)" -> "Today"
    s = re.sub(r"\b(screen|page|dialog)\b", "", s, flags=re.I)
    return re.sub(r"[^a-z0-9]+", " ", s.lower()).strip()


def rows_of(text):
    rows = []
    for line in text.splitlines():
        if re.match(r"^\s*\|\s*`?REQ-", line):
            c = [x.strip() for x in line.strip().strip("|").split("|")]
            if len(c) >= 3:
                rid = c[0].strip("`* ").upper()
                pct = re.sub(r"[^0-9]", "", c[3]) if len(c) > 3 else ""
                rows.append({"id": rid, "class": re.match(r"REQ-([A-Z]+)-", rid).group(1) if re.match(r"REQ-([A-Z]+)-", rid) else "FN",
                             "title": c[1].strip("`* "), "status_raw": c[2].strip(), "status": norm_status(c[2]),
                             "pct": int(pct) if pct.isdigit() else None, "remarks": c[4] if len(c) > 4 else ""})
    return rows


def entries_of(text):
    """id -> {section, acceptance, mockup, brd, perf_budget}"""
    out, current = {}, ""
    lines = text.splitlines()
    for i, line in enumerate(lines):
        # a heading one level down (`### Page: …` under `## UI / Pages`) names the section too, and any
        # other one (`### Cross-page: …`) ends the page above it
        m = re.match(r"^#{2,3}\s+(.+)$", line)
        if m:
            current = re.sub(r"^(?:page|screen)\s*:\s*", "", m.group(1).strip(), flags=re.I)
            continue
        a = re.search(r"<a id=['\"]d-(req-[a-z]+-\d+)['\"]", line, re.I)
        if a:
            rid = a.group(1).upper()
            # an anchor written above its own page heading belongs to that page, not the one before
            # (`<a id>` then `### Page:` then the row)
            nxt = next((l for l in lines[i + 1:i + 3] if l.strip()), "")
            h = re.match(r"^#{2,3}\s+(?:page|screen)\s*:\s*(.+)$", nxt, re.I)
            if h:
                current = h.group(1).strip()
            e = {"section": current, "acceptance": "", "mockup": "", "brd": "", "perf_budget": "", "zoom_check": "", "needs_boot": ""}
            for j in range(i, min(i + 14, len(lines))):
                l = lines[j]
                if re.search(r"\*Acceptance:?\*|^\s*[-*]\s*Acceptance:", l, re.I) and not e["acceptance"]:
                    e["acceptance"] = re.sub(r"^\s*[-*]\s*\*?Acceptance:?\*?:?\s*", "", l).strip()
                mm = re.search(r"((?:docs/)?mockups/[\w./-]+\.html)", l)
                if mm and not e["mockup"]:
                    e["mockup"] = mm.group(1) if mm.group(1).startswith("docs/") else "docs/" + mm.group(1)
                bm = re.search(r"BRD-\d+", l)
                if bm and not e["brd"]:
                    e["brd"] = bm.group(0)
                pb = re.search(r"perf-budget:\s*([^|`]+)", l)
                if pb and not e["perf_budget"]:
                    e["perf_budget"] = pb.group(1).strip()
                zc = re.search(r"zoom-check:\s*(keys|kept)\b", l)   # coding-standards-dotnet.md §9b
                if zc and not e["zoom_check"]:
                    e["zoom_check"] = zc.group(1)
                e.setdefault("routes", set()).update(x.lower() for x in re.findall(r"`(/[\w/{}.-]*)`", l))   # TfLens TF-060
                nb = re.search(r"needs-boot:\s*`?([A-Za-z][\w-]*)", l)   # Sevak TF-026: graded on a boot of its own
                if nb and not e["needs_boot"]:
                    e["needs_boot"] = nb.group(1).lower()
                if j > i and re.match(r"^\s*(?:[-*]\s*)?<a id=|^## ", l):
                    break   # the next entry starts: nothing below belongs to this row
            out[rid] = e
    return out


def screens_of_uidesign(path):
    """[{name, route, mockup}] from '### Screen: Name (/route)' sections."""
    out = []
    if not os.path.isfile(path):
        return out
    txt = read(path)
    parts = re.split(r"(?m)^(?=###\s+Screen:)", txt)
    for p in parts:
        m = re.match(r"###\s+Screen:\s*(.+?)\s*\(`?([^)`]+)`?\)\s*$", p.splitlines()[0] if p.strip() else "")
        if not m:
            continue
        mocks = []
        for mk in re.findall(r"((?:docs/)?mockups/[\w./-]+\.html)", p):
            mk = mk if mk.startswith("docs/") else "docs/" + mk
            if mk not in mocks:
                mocks.append(mk)
        name, route = m.group(1).strip(), m.group(2).strip()
        tabs = split_by_mockup(name, route, mocks)
        out.extend(tabs or [{"name": name, "route": route, "mockup": mocks[0] if mocks else ""}])
    return out


def split_by_mockup(name, route, mocks):
    """One screen per mockup when the route takes one value and the entry links a mockup per value:
    `/settings/{tab}` with settings-providers.html, settings-agents.html … is seven screens,
    `/settings/providers` and so on. Kept as one screen it was never driven, and its rows were
    Verified on their tests alone (Chatur TF-003). [] when the route or the mockups do not fit."""
    params = re.findall(r"\{[^}]+\}", route)
    if len(params) != 1 or len(mocks) < 2:
        return []
    stems = [os.path.basename(m)[:-5] for m in mocks]
    prefix = os.path.commonprefix(stems)
    prefix = prefix[:prefix.rfind("-") + 1] if "-" in prefix else ""
    values = [s[len(prefix):] for s in stems]
    if not prefix or not all(re.fullmatch(r"[a-z0-9][a-z0-9-]*", v) for v in values):
        return []
    return [{"name": f"{name} / {v}", "route": route.replace(params[0], v), "mockup": mk,
             "route_pattern": route, "parent": name} for v, mk in zip(values, mocks)]


def role_variants(screens, users):
    """project A TF-077: `### Screen: Home (/start)`, `Home (Grower) (/start)` and `Home (Buyer) (/start)` are one
    screen drawn three ways, one per role. Read by name alone ("home") the three were one, the last, and the run's own
    user was graded against that role's mockup. Each is kept: marked variant_of and role, and given the test user of
    that role (sign_in: the name it signs in with and its TestUsers number in the test settings, never a password), or
    not_measured when the UsageGuide names no test user of that role with a password. The one with no role in
    brackets is drawn for the run's own sign-in."""
    groups = {}
    for s in screens:
        m = re.match(r"^(.*?)\s*\(([^()]+)\)\s*$", s["name"])
        groups.setdefault((s["route"].lower(), norm_name(s["name"])), []).append((s, m.group(1).strip() if m else s["name"], m.group(2).strip() if m else ""))
    flat = lambda t: re.sub(r"[^a-z0-9]+", "", re.sub(r"\(.*?\)", "", t or "").lower())
    for (_, base), members in groups.items():
        roles = [r for _, _, r in members]
        if not base or len(members) < 2 or not any(roles) or len(set(roles)) != len(roles):
            continue
        for s, shown, role in members:
            s["variant_of"], s["role"] = shown, role
            if not role:
                continue
            u = next((x for x in users if flat(x["role"]) == flat(role) and x["password_set"]), None)
            if u:
                at = re.match(r"\S+@\S+", u["user"].strip())    # "a@b.c — the second user" signs in as a@b.c
                s["sign_in"] = {"user": at.group(0) if at else re.split(r"\s+[—–-]\s+|\s+\(", u["user"].strip())[0], "test_user": u.get("test_user", "")}
            else:
                s["not_measured"] = f"the UsageGuide names no test user with the role {role} and a password"


def tab_screens(screens, others):
    """project A TF-082: `### Screen: Rules on a chart (the Rules on this chart tab of Chart view and Reading desk)` is a tab
    of another screen, with no route of its own; its brackets went to the browser as an address. The parent is found by
    name among the UIDesigns' screens (or named by its route: `(tab "Rules" of /charts/{id})`): the screen takes the first
    parent's route and the tab, which the screen check clicks after opening it. A parent no UIDesign names leaves the
    screen not measured. It has no mockup line of its own: its mockup is the parent's, drawn on another tab."""
    by = {norm_name(x["name"]): x for x in others if x["route"].startswith("/")}
    for s in screens:
        if s["route"].startswith("/"):
            continue
        m = re.match(r'(?i)^(?:the\s+)?["“]?(.+?)["”]?\s+tab\s+of\s+(.+)$', s["route"]) \
            or re.match(r'(?i)^tab\s+["“](.+?)["”]\s+of\s+(.+)$', s["route"])
        parents = [x.strip() for x in re.split(r",|\band\b", m.group(2))] if m else []
        hit = next(((x, x if x.startswith("/") else by[norm_name(x)]["route"]) for x in parents
                    if x.startswith("/") or norm_name(x) in by), None)
        if not hit:
            s["not_measured"] = f"its heading names no route (\"{s['route']}\")" + (
                f" and no UIDesign names a screen {' or '.join(parents)} it is a tab of" if m else "")
            s.update(route="", mockup="", seed_mockup=s["mockup"])
            continue
        s.update(route=hit[1], tab=m.group(1).strip(), tab_of=hit[0], mockup="", seed_mockup=s["mockup"])


def seed_of(screen):
    """tests/verify/seed/<mockup name>.sh, when the project has one: it puts the running app in the
    state the mockup draws before the screen is driven (Chatur TF-002). tf-verify-screens runs it."""
    stem = os.path.basename(screen.get("mockup") or screen.get("seed_mockup") or "")[:-5] or re.sub(r"[^a-z0-9]+", "-", screen["name"].lower()).strip("-")
    p = os.path.join("tests", "verify", "seed", f"{stem}.sh")
    return p if os.path.isfile(p) else ""


def screens_of_checklist(text, ent):
    """[{name, route, mockup}] from the checklist's own '## Page: Name (`/route`, …)' headings, at ## or
    ###, for a project with no UIDesign: the first route that can be opened as typed (no `{id}`),
    the mockup from the first entry under the heading. A heading with no such route names no screen.
    Without this every UI row of such a project was graded by its test only (AppManager TF-016)."""
    out, seen = [], set()
    for line in text.splitlines():
        m = re.match(r"^#{2,3}\s+(?:page|screen)\s*:\s*(.+?)\s*\((.*)\)\s*$", line, re.I)
        if not m or norm_name(m.group(1)) in seen:
            continue
        inner = m.group(2)
        cands = re.findall(r"`([^`]+)`", inner) or re.split(r"\s*,\s*", inner)
        route = next((c.strip() for c in cands if c.strip().startswith("/") and "{" not in c and " " not in c.strip()), "")
        if not route:
            continue
        section = re.sub(r"^#+\s+(?:page|screen)\s*:\s*", "", line.strip(), flags=re.I)
        mock = next((e["mockup"] for e in ent.values() if e["section"] == section and e["mockup"]), "")
        seen.add(norm_name(m.group(1)))
        out.append({"name": m.group(1).strip(), "route": route, "mockup": mock, "section": section})
    return out


def dialogs_of_brd(path):
    """name -> parent route, from the BRD screens table rows whose Route cell reads 'on /route'."""
    out = {}
    if not os.path.isfile(path):
        return out
    for line in read(path).splitlines():
        if not line.startswith("|"):
            continue
        c = [x.strip().strip("`* ") for x in line.strip().strip("|").split("|")]
        if len(c) >= 2 and re.match(r"(?i)^on\s+/", c[1]):
            out[norm_name(c[0])] = re.sub(r"(?i)^on\s+", "", c[1]).strip()
    return out


def usage_guide(app):
    """docs/{App}-UsageGuide.md, or docs/{App}-Usage-Guide.md: the two spellings tf-doc-check.py
    accepts. Only the first was looked for, so AppManager's guide read as having no test users
    (AppManager TF-009)."""
    for name in (f"{app}-UsageGuide.md", f"{app}-Usage-Guide.md"):
        p = os.path.join("docs", name)
        if os.path.isfile(p):
            return p
    return os.path.join("docs", f"{app}-UsageGuide.md")


def plain(cell):
    """A Markdown table cell as plain text: code spans, emphasis and links unwrapped."""
    t = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", cell)
    t = re.sub(r"`([^`]*)`", r"\1", t).replace("`", "")
    return re.sub(r"(\*\*|__|\*)", "", t).strip()


# --- how each screen is reached, read from the code: tf_nav.py (Lekhak TF-027, TrStudio TF-004 and TF-006)


def test_users(path):
    """The rows of the guide's Test users table. The heading may sit at ## or ### (a guide that
    numbers its chapters nests it one level down), and the table may be the template's
    `| # | User | Password source | Role |` or any table whose header names a user or email column
    and a role column, read by those names (AppManager TF-009)."""
    users = []
    if not os.path.isfile(path):
        return users
    m = re.search(r"(?ms)^#{2,3}\s+(?:\d+[.)]\s*)?Test users[^\n]*\n(.*?)(?=^#{1,3} |\Z)", read(path))
    if not m:
        return users
    cols = None
    for line in m.group(1).splitlines():
        if not line.strip().startswith("|"):
            continue
        c = [x.strip() for x in line.strip().strip("|").split("|")]
        if cols is None:
            low = [x.lower() for x in c]
            def col(*names):
                return next((i for i, h in enumerate(low) if any(n in h for n in names)), None)
            cols = {"user": col("user", "email", "login", "account"), "pw": col("password", "secret"), "role": col("role")}
            if cols["user"] is None or cols["role"] is None:
                cols = {"user": 1, "pw": 2, "role": 3}      # the template's numbered shape
            continue
        if set("".join(c)) <= set("-: "):
            continue                                        # the header rule
        if len(c) > max(cols["user"], cols["role"]) and plain(c[cols["user"]]) and not plain(c[cols["user"]]).isdigit():
            # The cell is Markdown. The user is its first code span when it has one ("`a@b.c` (username
            # `a`)" is a@b.c); every field is plain text, never with a stray backtick.
            u = re.match(r"\s*`([^`]+)`", c[cols["user"]])
            users.append({"user": u.group(1).strip() if u else plain(c[cols["user"]]),
                          "password_source": plain(c[cols["pw"]]) if cols["pw"] is not None and len(c) > cols["pw"] else "",
                          "role": plain(c[cols["role"]])})
            # its number in the test settings: the key its password cell names (TestUsers:3:Password), else its # cell
            n = re.search(r"TestUsers:(\w+)", users[-1]["password_source"])
            users[-1]["test_user"] = n.group(1) if n else (plain(c[0]) if plain(c[0]).isdigit() else "")
    return users


def in_scope(rid, scope):
    s = scope.strip().lower()
    if s == "all":
        return True
    if s == "ui":
        return rid.startswith("REQ-UI-")
    if s == "functional":
        return rid.startswith(("REQ-FN-", "REQ-NFR-", "REQ-RAG-"))
    ids = {x.strip().upper() for x in re.split(r"[,\s]+", scope) if x.strip()}
    return rid in ids


def screen_from_acceptance(acc):
    """'When the user taps Save on Entry Editor, then ...' -> 'Entry Editor'."""
    if not acc:
        return ""
    head = re.split(r",\s*then\b|\bthen\b", acc, maxsplit=1)[0]
    hits = re.findall(r"\bon\s+(?:the\s+)?([A-Z][\w'()/&-]*(?:\s+[\w'()/&-]+){0,4}?)(?=\s*(?:,|$|\s+(?:and|with|for|then)\b))", head)
    return hits[-1].strip() if hits else ""


def checklist_of(app, phase):
    return os.path.join("docs", f"{app}-Checklist.md" if phase <= 1 else f"{app}-P{phase}-Checklist.md")


def phases_of(app):
    """The phase numbers that have a checklist, phase 1 first."""
    found = [1] if os.path.isfile(checklist_of(app, 1)) else []
    for f in os.listdir("docs") if os.path.isdir("docs") else []:
        m = re.fullmatch(re.escape(app) + r"-P(\d+)-Checklist\.md", f)
        if m and int(m.group(1)) > 1:
            found.append(int(m.group(1)))
    return sorted(set(found))


def boot_parts(work, out_path, app, phase, have):
    """Sevak TF-026: a row whose entry says `needs-boot: <kind>` (relaunch: the app started again on the
    same data, as a language chosen for the next launch; install: a second fresh install) cannot be
    graded on the main boot. Its tests skip there; each kind gets its own list, list-<kind>.json, for a
    test run on that boot, merged into the main run afterwards (a later run of a test stands for it)."""
    kinds = {}
    for r in work:
        if r.get("needs_boot"):
            kinds.setdefault(r["needs_boot"], []).append(r)
    if not kinds:
        return {}
    print()
    print(f"## Rows on another boot ({sum(len(v) for v in kinds.values())}): graded on a boot of their own, then merged")
    out = {}
    for kind, rows in sorted(kinds.items()):
        p = os.path.join(os.path.dirname(out_path) or ".", f"list-{kind}.json")
        os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "w", encoding="utf-8") as f:
            json.dump({"app": app, "scope": ",".join(r["id"] for r in rows), "phase": phase, "phases": have,
                       "kind": cfg("appKind", "app"), "needs_boot": kind, "rows": rows, "screens": []}, f, indent=1)
        out[kind] = p
        print(f"- needs-boot {kind} ({len(rows)}): {', '.join(r['id'] for r in rows)}")
        print(f"    after the main run, on that boot (a test tagged @boot:{kind} runs only there): bash .tfcore/utils/tf-verify-tests.sh --no-unit --list {p} "
              f"--json-out tests/.artifacts/verify/tests-{kind}.json, then --merge tests/.artifacts/verify/tests.json "
              f"tests/.artifacts/verify/tests-{kind}.json")
    return out


def main(argv):
    if len(argv) < 3 or argv[1] in ("-h", "--help"):
        print(__doc__)
        return 0
    app, scope = argv[1], argv[2]
    # --phase N grades that phase's checklist (appPhase when not given); --phase all prints the phases to
    # grade, in order, and the task runs one pass per phase. Every later script reads the checklist from list.json.
    have = phases_of(app)
    phase = int(cfg("appPhase", "1"))
    if "--phase" in argv:
        val = argv[argv.index("--phase") + 1] if argv.index("--phase") + 1 < len(argv) else ""
        if val == "all":
            if not have:
                die(f"no checklist for {app} under docs/")
            print(f"# tf-verify-list — {app} — phase all — scope {scope}")
            print("PHASES " + " ".join(str(p) for p in have))
            print("Grade them one at a time, in this order, each on its own boot: steps 1 and 3 to 7 of verify-phase.md with "
                  + ", then ".join(f"--phase {p} ({checklist_of(app, p)})" for p in have) + ". Nothing was written.")
            return 0
        if not val.isdigit() or int(val) < 1:
            die(f"--phase takes a phase number or all, not {val or 'nothing'}")
        phase = int(val)
    out_path = os.path.join("tests", ".artifacts", "verify", "list.json")
    if "--json-out" in argv:
        out_path = argv[argv.index("--json-out") + 1]
    try:   # a new verify: the last one's time-limit lines are not this one's (owner, 12 Dec 2026)
        os.remove(os.path.join(os.path.dirname(out_path) or ".", "limits.txt"))
    except OSError:
        pass
    pfx = f"{app}-" if phase <= 1 else f"{app}-P{phase}-"
    cl = checklist_of(app, phase)
    if not os.path.isfile(cl):
        die(f"{cl} does not exist" + (f"; the phases with a checklist are {', '.join(map(str, have))}" if have else ""))
    text = read(cl)
    rows = rows_of(text)
    if not rows:
        die(f"{cl} has no REQ rows")
    ent = entries_of(text)
    screens, source = screens_of_uidesign(os.path.join("docs", f"{pfx}UIDesign.md")), "UIDesign"
    if not screens:
        screens, source = screens_of_checklist(text, ent), "checklist's Page headings"
    dialogs = dialogs_of_brd(os.path.join("docs", f"{pfx}BRD.md"))
    # AppManager, 2026-11-13: a guide's Password column can hold the password itself. No script prints a
    # password, a key, a token or a connection string: the user, the role, and whether a password is set.
    users = [{"user": u["user"], "role": u["role"], "password_set": bool(u["password_source"]) and not
              re.match(r"(?i)\s*(none|no sign-in|-|n/?a)\b", u["password_source"]), "test_user": u.get("test_user", "")} for u in test_users(usage_guide(app))]
    role_variants(screens, users)
    tab_screens(screens, screens + [x for p in range(1, phase + 1) for x in
                                    screens_of_uidesign(os.path.join("docs", f"{app}-UIDesign.md" if p == 1 else f"{app}-P{p}-UIDesign.md"))])
    # by name, mockup and route the variants of one screen are one entry: the one with no role, else the first
    # (any other screens that share a key: the last, as before); by_full knows a variant by its whole name
    by_name, by_mock, by_route = {}, {}, {}
    by_full = {re.sub(r"[^a-z0-9]+", " ", s["name"].lower()).strip(): s for s in screens if s.get("role")}
    for s in screens:
        for d, k in ((by_name, norm_name(s["name"])), (by_mock, s["mockup"]), (by_route, s["route"].lower())):
            if (k or d is not by_mock) and not (d is by_route and s.get("tab")) and (k not in d or not s.get("variant_of") or not s.get("role")):
                d[k] = s
    for s in screens:                   # a split screen's own name reaches its first tab
        if s.get("parent"):
            by_name.setdefault(norm_name(s["parent"]), s)
    by_section = {s["section"]: s for s in screens if s.get("section")}

    # TfLens TF-060: a later phase can change an earlier phase's screen. A row no screen of its own phase owns is
    # resolved against the earlier phases' UIDesigns: by its mockup, its screen's name, or a route its entry names.
    earlier = [dict(s, phase=p) for p in range(phase - 1, 0, -1)
               for s in screens_of_uidesign(os.path.join("docs", f"{app}-UIDesign.md" if p == 1 else f"{app}-P{p}-UIDesign.md"))]
    work, skipped, unresolved = [], 0, []
    for r in rows:
        if not in_scope(r["id"], scope):
            continue
        if r["status"] in NA:
            skipped += 1
            continue
        e = ent.get(r["id"], {"section": "", "acceptance": "", "mockup": "", "brd": "", "perf_budget": "", "zoom_check": ""})
        row = dict(r, acceptance=e["acceptance"], mockup=e["mockup"], brd=e["brd"], perf_budget=e["perf_budget"],
                   zoom_check=e.get("zoom_check", ""), needs_boot=e.get("needs_boot", ""),
                   section=e["section"], screen="", route="", dialog="")
        cand = [screen_from_acceptance(e["acceptance"]), e["section"], r["title"]]
        if e["section"] in by_section:     # a screen read from the checklist: the heading the row sits under
            s = by_section[e["section"]]
            row["screen"], row["route"] = s["name"], s["route"]
            cand = []
        for c in cand:
            n = norm_name(c)
            if not n:
                continue
            full = by_full.get(re.sub(r"[^a-z0-9]+", " ", c.lower()).strip())   # "Home (Grower)" names that role's variant
            if full or n in by_name:
                s = full or by_name[n]
                # a row on a screen drawn per role belongs to the variant whose mockup it names
                v = by_mock.get(e["mockup"])
                if not full and v and v.get("variant_of") and v.get("variant_of") == s.get("variant_of") and v["route"] == s["route"]:
                    s = v
                row["screen"], row["route"] = s["name"], s["route"]
                break
            if n in dialogs and dialogs[n].lower() in by_route:
                s = by_route[dialogs[n].lower()]
                row["screen"], row["route"], row["dialog"] = s["name"], s["route"], c.strip()
                break
        if not row["screen"] and e["mockup"] in by_mock:
            s = by_mock[e["mockup"]]
            row["screen"], row["route"] = s["name"], s["route"]
        # a row on a split screen belongs to the tab whose mockup it names
        tab = by_mock.get(e["mockup"])
        if row["screen"] and tab and tab.get("parent") and by_name.get(norm_name(row["screen"]), {}).get("parent") == tab["parent"]:
            row["screen"], row["route"] = tab["name"], tab["route"]
        if not row["screen"] and earlier and row["class"] != "NFR":
            names = {norm_name(c) for c in cand if norm_name(c)}
            s = next((x for x in earlier if e["mockup"] and x["mockup"] == e["mockup"]), None) \
                or next((x for x in earlier if norm_name(x["name"]) in names), None) \
                or next((x for x in earlier if x["route"].lower() in e.get("routes", ())), None)
            if s:
                row["screen"], row["route"], row["screen_phase"] = s["name"], s["route"], s["phase"]
                if s["name"] not in {x["name"] for x in screens}:
                    screens.append(s)
        if not row["screen"] and row["class"] != "NFR":
            unresolved.append(row["id"])
        work.append(row)

    screen_list = []
    # every variant of a screen drawn per role is driven once a row is on any of them (project A TF-077)
    live = {(s["variant_of"], s["route"]) for s in screens if s.get("variant_of") and any(r["screen"] == s["name"] for r in work)}
    for s in screens:
        owned = [r["id"] for r in work if r["screen"] == s["name"]]
        if owned or (s.get("variant_of"), s["route"]) in live:
            screen_list.append(dict(s, rows=owned, seed=seed_of(s)))
    graph = navigation(screen_list)

    print(f"# tf-verify-list — {app} — {cl} — phase {phase} — scope {scope}")
    counts = {}
    for r in work:
        counts[r["status_raw"] or "?"] = counts.get(r["status_raw"] or "?", 0) + 1
    print(f"Rows to grade: {len(work)} ({', '.join(f'{v} {k}' for k, v in sorted(counts.items()))}); {skipped} N/A skipped; {len(rows)} in the checklist")
    if not work:
        print("NOTHING: no row in scope. Run the status gate and stop.")
    print()
    print(f"## Screens to drive ({len(screen_list)} of {len(screens)} in the {source})")
    for s in screen_list:
        print(f"- {s['name']} ({s['route']}) — mockup {s['mockup'] or 'none'}"
              + (f" — seed {s['seed']}" if s["seed"] else "")
              + (f" — served by {s['project']}" if s.get("project") else "")
              + (f" — reached{' from ' + s['nav_from'] if s.get('nav_from') else ''} by clicking {' > '.join(repr(x) for x in s['nav'])}" if s.get("nav") else "")
              + (f" — the {s['role']} role's variant of {s['variant_of']}: " + (f"graded signed in as {s['sign_in']['user']}" if s.get("sign_in")
                 else f"NOT MEASURED, {s['not_measured']}") if s.get("role") else "")
              + (f" — the tab {s['tab']!r} of {s['tab_of']}" if s.get("tab") else f" — NOT MEASURED, {s['not_measured']}" if s.get("not_measured") and not s.get("role") else "")
              + f" — rows {', '.join(s['rows']) or 'none of its own'}")
    par = [f"--screen {os.path.basename(s['mockup'])[:-5]}={s['route']}" for s in screen_list
           if s["mockup"] and "{" not in s["route"] and not s.get("role")]
    if par:
        # --list carries each screen's mockup path: the --screen name is the file's stem only, so
        # a mockup in a subfolder is not found by it
        print(f"Mockup parity: {' '.join(par)} --list {out_path}")
    print()
    print("## Rows")
    for r in work:
        where = f"{r['screen']} {r['route']}" + (f" — dialog {r['dialog']}" if r["dialog"] else "") \
            + (f" (phase {r['screen_phase']}'s screen)" if r.get("screen_phase") else "") if r["screen"] else "no screen resolved"
        extra = (f" — perf-budget: {r['perf_budget']}" if r["perf_budget"] else "") \
            + (f" — zoom-check: {r['zoom_check']} (bash .tfcore/utils/tf-verify-zoom.sh --appium|--cdp <url>"
               + (" --expect-restored 1.3, after a run with --leave 3 and a restart" if r.get("zoom_check") == "kept" else "")
               + f" --json-out tests/.artifacts/verify/zoom/{r['id']}.json)" if r.get("zoom_check") else "")
        print(f"- {r['id']} [{r['status_raw']}] {r['title']} — {where}{extra}")
        print(f"    acceptance: {r['acceptance'] or 'MISSING — the row cannot be graded; fix the checklist'}")
    parts = boot_parts(work, out_path, app, phase, have)
    if unresolved:
        print()
        print(f"## No screen resolved ({len(unresolved)}): graded by their test only — " + ", ".join(unresolved))
    print()
    print("## Test users (UsageGuide)")
    for u in users:
        print(f"- {u['user']} — {u['role']} — password: {'set' if u['password_set'] else 'not set'}")
    if not users:
        print("- none in the UsageGuide: the smoke policy says what to do")

    os.makedirs(os.path.dirname(out_path) or ".", exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as f:
        # "phases": every phase with a checklist, so the test run can tell a project with several
        json.dump({"app": app, "scope": scope, "phase": phase, "phases": have, "kind": cfg("appKind", "app"), "checklist": cl,
                   "rows": work, "screens": screen_list, "screens_source": source, "unresolved": unresolved, "test_users": users,
                   "skipped_na": skipped, "total": len(rows), "boot_parts": parts, "links": graph,
                   "after_sign_in": after_sign_in(), "menu_triggers": menu_triggers()}, f, indent=1)
    print()
    print(f"JSON: {out_path}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
