"""tf_nav.py — how each screen is reached, read from the code (used by tf-verify-list.py).

A Blazor Hybrid head on a Mac shows mac2 no data-testid and no URL, so its screens are reached by
clicking what a person clicks. The code says what that is: a page declares its route with @page, and
a link or button anywhere names a route in href/Href with its visible text. A link in a file that is
not a page (a layout, the menu) is on every screen; a link on a page is on that page only. Only the
code of the screen's own project and the projects it references counts, so a website page is never
looked for in the desktop app's menu.

A menu built as data (TrStudio TF-006): a C# call or initializer whose first two arguments are a label
and a route, `new("Characters", "/avatar/characters", "users")`, is a link on every screen, as a
layout's link is. A page's own links are kept as well (TrStudio TF-004): the screen the app opens on
is a page, and its links are the only way to the screens next to it. `navigation` returns the whole
graph, so the Mac checker plans its clicks from the screen it finds on view, not only from the menu.
Python 3 standard library only.
"""
import html
import os
import re

CODE_DIRS = ("src", "source")
SKIP_DIRS = {"bin", "obj", "node_modules", ".git", ".tfbuild", "tests", "wwwroot"}
LINK = re.compile(r"<([A-Za-z][\w.]*)\b([^>]*?)\b[Hh]ref\s*=\s*\"([^\"]+)\"([^>]*)>(.*?)</\1\s*>", re.S)
DATA_LINK = re.compile(r"\(\s*\"([^\"\\]{1,60})\"\s*,\s*\"(/[A-Za-z0-9_/{}:@.-]*)\"")
# the same, route first: `new SecondaryNavItem("/prerequisites", "Prerequisites", ...)` (Chatur TF-063)
DATA_LINK_RF = re.compile(r"\(\s*\"(/[A-Za-z0-9_/{}:@.-]+)\"\s*,\s*\"([^\"\\/]{1,60})\"")
# a control whose click handler opens a route (Chatur TF-063): `OnClick="@(() => SecondaryWindow.Open("/licence"))"`,
# or `OnClick="ShowProjectList"` with `ShowProjectList() => Nav.NavigateTo("/start?all=1")` in the page's code
CLICK = re.compile(r"<([A-Za-z][\w.]*)\b([^<]*?\b(?:On[Cc]lick|@onclick)\s*=\s*\"(.*?)\"(?=\s|/?>)[^<]*?)>(.*?)</\1\s*>", re.S)
# an icon-only control is named by its AriaLabel, aria-label or title (Chatur's Start "Close the project list")
NAMED = re.compile(r"\b(?:AriaLabel|aria-label|title)\s*=\s*\"([^\"@]{1,60})\"")
GO = re.compile(r"\b(?:NavigateTo|Open\w*|Navigate\w*)\(\s*\"(/[^\"]*)\"")
METHOD = re.compile(r"(?m)^\s*(?:(?:private|public|protected|internal|static|async|override|virtual)\s+)+[\w<>?,\s]+?\b(\w+)\s*\([^)]*\)\s*(?:=>|\{)")


def routes_of_methods(text):
    """-> {method: [routes]}: the routes a C# method of this file opens, from its line to the next method"""
    found, ms = {}, list(METHOD.finditer(text))
    for i, m in enumerate(ms):
        body = text[m.start():ms[i + 1].start() if i + 1 < len(ms) else len(text)]
        rs = GO.findall(body)
        # only a method that does nothing but open the route: one that awaits or decides first submits a form or
        # changes data (Register's "Create account" creates an account, then opens /start)
        if rs and not re.search(r"\b(await|if|try|foreach|while)\b", body[m.end() - m.start():]):
            found.setdefault(m.group(1), []).extend(rs)
    return found


def read(p):
    with open(p, encoding="utf-8", errors="replace") as f:
        return f.read()


def route_key(r):
    """'/admin/llm-signin/{ProviderId:long}' and 'admin/llm-signin/@p.Id' -> ('admin', 'llm-signin', '*')"""
    r = re.split(r"[?#]", r.strip())[0].strip("/").lower()
    return tuple("*" if ("{" in seg or "@" in seg) else seg for seg in r.split("/")) if r else ()


def label_of(inner):
    t = re.sub(r"<[^>]+>", " ", inner)
    if "@" in t:
        return ""                                    # a label the code computes is not known here
    t = html.unescape(t)
    t = "".join(ch for ch in t if ch.isalnum() or ch in " +-'&/.,()")   # icon glyphs out
    return re.sub(r"\s+", " ", t).strip()


def code_map():
    """-> projects {dir: [referenced dirs]}, pages {route_key: (file, project dir)}, links [(file, own keys, project, key, label)]"""
    projects, pages, links, files, data = {}, {}, [], [], []
    for top in CODE_DIRS:
        for d, subs, names in os.walk(top):
            subs[:] = [x for x in subs if x not in SKIP_DIRS and not x.startswith(".")]
            for n in names:
                p = os.path.join(d, n)
                if n.endswith(".csproj"):
                    refs = re.findall(r'<ProjectReference\s+Include="([^"]+)"', read(p))
                    projects[d] = [os.path.normpath(os.path.join(d, os.path.dirname(x.replace("\\", "/")))) for x in refs]
                elif n.endswith(".razor") or n.endswith(".cshtml"):
                    files.append(p)
                elif n.endswith(".cs"):
                    data.append(p)
    def project_of(f):
        d = os.path.dirname(f)
        while d and d not in projects:
            nd = os.path.dirname(d)
            if nd == d:
                return ""
            d = nd
        return d
    for f in files:
        t = read(f)
        own = [route_key(r) for r in re.findall(r'(?m)^\s*@page\s+"([^"]+)"', t)]
        for k in own:
            pages.setdefault(k, (f, project_of(f)))
        for m in LINK.finditer(t):
            lab = label_of(m.group(5))
            # a route wholly computed ("@url") names no screen: it would match any route of its length
            if lab and not m.group(3).startswith(("http:", "https:", "mailto:", "#")) and any(g != "*" for g in route_key(m.group(3))):
                links.append((f, own, project_of(f), route_key(m.group(3)), lab))
    # a route tested, then a method called: `if (vPath == "/auto/report") WorkbenchTabs.OpenRunReport();` (Chatur's
    # ToolTabLink opens a tab for a route): a control whose handler calls that method opens the route
    by_call = {}
    for f in files + data:
        for r, n in re.findall(r'==\s*"(/[^"]*)"[^;{}]{0,40}\)\s*\{?\s*(?:[\w.]+\.)?([A-Z]\w*)\(', read(f)):
            by_call.setdefault(n, set()).add(r)
    for f in files:
        t = read(f)
        own = [route_key(r) for r in re.findall(r'(?m)^\s*@page\s+"([^"]+)"', t)]
        code = t + (read(f + ".cs") if os.path.exists(f + ".cs") else "")
        meth, local = routes_of_methods(code), {m.group(1) for m in METHOD.finditer(code)}
        for m in CLICK.finditer(t):
            h = m.group(3)
            lab = label_of(m.group(4)) or label_of((NAMED.findall(m.group(2).replace(h, "")) or [""])[0])
            rs = GO.findall(h) or [r for n in re.findall(r"\b([A-Z]\w*)\b", h) for r in meth.get(n, [])]
            # no route in the handler: `OpenRunReport` opens the page of Pages/RunReport.razor (Chatur's Project > Run record)
            for n in ([] if rs else re.findall(r"\b([A-Z]\w*)\b", h)):
                if len(by_call.get(n, ())) == 1:
                    rs = list(by_call[n])
            for n in ([] if rs else re.findall(r"\b(?:Open|Show|GoTo)([A-Z]\w*?)(?:Async)?\b", h)):
                hit = {k for k, (pf, _) in pages.items() if os.path.basename(pf) == n + ".razor" and "*" not in k}
                if len(hit) == 1:
                    rs = ["/" + "/".join(next(iter(hit)))]
            # else (it opens a tab: Chatur's Project > Board): the one page whose route is the label
            if not rs and lab and not local & set(re.findall(r"\b([A-Z]\w*)\b", h)):   # a method of this file was judged above
                w = re.sub(r"\s+", "-", lab.lower())
                hit = [k for k in pages if k and k[-1] == w and "*" not in k]
                rs = ["/" + "/".join(hit[0])] if len(hit) == 1 else []
            # "/" is the root screen (Workbench), a key of no segments
            if lab and len({route_key(r) for r in rs}) == 1 and (route_key(rs[0]) == () or any(g != "*" for g in route_key(rs[0]))):
                links.append((f, own, project_of(f), route_key(rs[0]), lab))
    for f in data:
        for to, lab in DATA_LINK_RF.findall(read(f)):
            if label_of(lab) and route_key(to)[0] != "api":
                links.append((f, [], project_of(f), route_key(to), label_of(lab)))
        for lab, to in DATA_LINK.findall(read(f)):
            lab = label_of(lab)
            if lab and route_key(to) and route_key(to)[0] != "api":
                links.append((f, [], project_of(f), route_key(to), lab))
    return projects, pages, links


def closure(projects, d):
    seen, todo = [], [d]
    while todo:
        x = todo.pop()
        if x in seen:
            continue
        seen.append(x)
        todo.extend(projects.get(x, []))
    return seen


def matches(a, b):
    return len(a) == len(b) and all(x == y or "*" in (x, y) for x, y in zip(a, b))


def _paths(mine, seeds):
    """breadth first over the links, from the seed links; -> {key: [labels]}"""
    paths, todo = {}, []
    for f, own, _, to, lab in seeds:
        if to not in paths:
            paths[to] = [lab]; todo.append(to)
    while todo:
        cur = todo.pop(0)
        for f, own, _, to, lab in mine:
            if any(matches(o, cur) for o in own) and to not in paths:
                paths[to] = paths[cur] + [lab]; todo.append(to)
    return paths


TRIGGER = re.compile(r"<(\w*Menu\w*Trigger|Menubar\w*Trigger)\b[^>]*>(.*?)</\1\s*>", re.S)   # MenubarSubTrigger too


def menu_triggers():
    """-> the labels of the code's menu triggers (MenubarTrigger, DropdownMenuTrigger): a web view shows them on a Mac
    as plain buttons, and the Mac check opens them to look inside (Chatur TF-063: Project > Processes)"""
    found = set()
    for top in CODE_DIRS:
        for d, subs, names in os.walk(top):
            subs[:] = [x for x in subs if x not in SKIP_DIRS and not x.startswith(".")]
            for n in names:
                if n.endswith(".razor"):
                    found.update(x for x in (label_of(m.group(2)) for m in TRIGGER.finditer(read(os.path.join(d, n)))) if x)
    return sorted(found)


def after_sign_in():
    """-> the route a sign-in page opens once its form succeeds (Chatur TF-063: SignIn opens /start), or '': the one
    route the code of a page holding a password field sends the window to, other than itself and Register"""
    for top in CODE_DIRS:
        for d, subs, names in os.walk(top):
            subs[:] = [x for x in subs if x not in SKIP_DIRS and not x.startswith(".")]
            for n in names:
                p = os.path.join(d, n)
                if not n.endswith(".razor"):
                    continue
                t = read(p)
                own = [route_key(r) for r in re.findall(r'(?m)^\s*@page\s+"([^"]+)"', t)]
                if not own or not re.search(r'type\s*=\s*"password"|InputType\.Password|InputType="password"', t, re.I):
                    continue
                code = t + (read(p + ".cs") if os.path.exists(p + ".cs") else "")
                to = {route_key(r) for r in GO.findall(code)} - set(own)
                if len(to) == 1 and "register" not in "/".join(next(iter(to))):
                    return "/" + "/".join(next(iter(to)))
    return ""


def navigation(screens):
    """Adds page, project, key and nav (labels to click, in order, from any screen) to each screen the
    code serves; a screen no menu reaches gets nav_from (the page whose own links reach it) and that
    path. Returns the link graph [{from, to, label, project}], from '' for a link on every screen."""
    projects, pages, links = code_map()
    for s in screens:
        k = route_key(s["route"])
        s["key"] = "/".join(k)
        hit = next(((f, pr) for pk, (f, pr) in pages.items() if matches(pk, k)), None)
        if not hit:
            continue
        s["page"], s["project"] = hit[0], hit[1]
        scope = set(closure(projects, hit[1]))
        mine = [l for l in links if l[2] in scope]
        # from the links on every screen (a layout, the menu, a menu built as data)
        nav = next((p for to, p in _paths(mine, [l for l in mine if not l[1]]).items() if matches(to, k)), None)
        if nav is not None:
            s["nav"] = nav
            continue
        # else from a page's own links: the screen the app opens on is such a page (TF-004)
        best = None
        for pk in sorted({o for l in mine for o in l[1]}):
            p = next((p for to, p in _paths(mine, [l for l in mine if pk in l[1]]).items() if matches(to, k)), None)
            if p is not None and not matches(pk, k) and (best is None or len(p) < len(best[1])):
                best = ("/" + "/".join(pk), p)
        if best:
            s["nav_from"], s["nav"] = best
    seen, graph = set(), []
    for f, own, pr, to, lab in links:
        for frm in (own or [None]):
            row = ("" if frm is None else "/".join(frm), "/".join(to), lab, pr)
            if row not in seen:
                seen.add(row); graph.append(dict(zip(("from", "to", "label", "project"), row)))
    return graph
