"""tf_mockup_source.py — what each present page of a project draws, read from its source (for tf-mockup-check.py).

Blazor only, for now: a .razor file with `@page "<route>"` is a page. For each page, and the project's own
components it uses (followed four deep), it lists
  tabs      the label of every tab trigger (TabsTrigger, MudTab, Tab, TabPanel, RadzenTabsItem, FluentTab), and
            for each the charts drawn in it (a component whose markup or code writes <svg> or <canvas>, or a
            chart control from a package) — the tab's content is its TabsContent or its `case "<value>":`
  columns   every grid column header (DataTableColumn Header, PropertyColumn/TemplateColumn Title, MudTh, <th>)
  fields    every bound input (a tag with @bind-…), named by its Label attribute, the label just before it,
            its Placeholder, or the bound property
Other stacks need their own reader, the same three lists: Razor Pages and MVC (.cshtml with @page or a
controller's views), MAUI and WPF (XAML: TabbedPage/TabView, CollectionView/DataGrid columns, Entry/Picker
bindings), React, Vue and Angular (the router's table, then each route component's JSX or template).
Python 3 standard library only.
"""
import os
import re

CODE_DIRS = ("src", "source")
SKIP = {"bin", "obj", "node_modules", ".git", "tests", "test", "wwwroot", ".tfbuild"}
CONTAINERS = {"Tabs", "TabsList", "Dialog", "AlertDialog", "Sheet", "Popover", "Collapsible", "Accordion", "DataTable",
              "Pagination", "Drawer", "MudTabs", "MudDialog", "RadzenTabs", "FluentTabs", "EditForm", "Form", "Router"}
TAB_TAGS = re.compile(r"<(TabsTrigger|MudTabPanel|MudTab|TabPanel|Tab|RadzenTabsItem|FluentTab)\b([^>]*?)(/?)>(?:(.*?)</\1\s*>)?", re.S)
COLUMN = re.compile(r"<(?:DataTableColumn|DataGridColumn|PropertyColumn|TemplateColumn|RadzenDataGridColumn|GridColumn|SfGridColumn)\b(?:[^>]|=>)*?\b(?:Header|Title|Caption|HeaderText)\s*=\s*\"([^\"@]+)\"", re.S)
TH = re.compile(r"<(?:th|MudTh)\b[^>]*>(.*?)</(?:th|MudTh)\s*>", re.S | re.I)
BOUND = re.compile(r"<([A-Za-z][\w.]*)\b((?:[^<>]|=>)*?@bind(?:-[\w]+)?(?::\w+)?\s*=(?:[^<>]|=>)*?)(/?)>", re.S)
LABEL = re.compile(r"<(?:FieldLabel|Label|label|MudText)\b[^>]*>([^<@]{1,60})</(?:FieldLabel|Label|label|MudText)\s*>", re.S)
COMPONENT = re.compile(r"<([A-Z][A-Za-z0-9]+)\b")
CHART_PKG = re.compile(r"^(?:Apex|Mud|Radzen|Sf|Syncfusion|Blazorise|Fluent|Plotly|Chart)?\w*(?:Chart|Plot|Graph|Gauge|Sparkline)\w*$")


def _read(p):
    try:
        with open(p, encoding="utf-8-sig", errors="replace") as f:
            return f.read()
    except OSError:
        return ""


def _clean(t):
    t = re.sub(r"@\*.*?\*@", " ", t, flags=re.S)
    t = re.sub(r"<!--.*?-->", " ", t, flags=re.S)
    i = re.search(r"^\s*@code\s*\{", t, re.M)
    return t[:i.start()] if i else t


def _attr(attrs, *names):
    for n in names:
        m = re.search(r"\b" + n + r"\s*=\s*\"([^\"]*)\"", attrs)
        if m:
            return m.group(1)
    return ""


def _words(s):
    s = re.sub(r"<[^>]+>", " ", s or "")
    s = re.sub(r"&\w+;", " ", s)
    return re.sub(r"\s+", " ", s).strip()


def _humanize(prop):
    last = re.split(r"[.\s]", prop.strip("@()\" "))[-1] if prop else ""
    return re.sub(r"(?<=[a-z])(?=[A-Z])", " ", last).strip()


def components(root):
    """{component name: [file paths]} for every .razor, plus its code-behind"""
    out = {}
    for top in CODE_DIRS:
        base = os.path.join(root, top)
        for d, subs, names in os.walk(base):
            subs[:] = [x for x in subs if x not in SKIP and not x.startswith(".")]
            for n in names:
                if n.endswith(".razor"):
                    out.setdefault(n[:-6], []).append(os.path.join(d, n))
    return out


def _is_visual(name, comps, cache):
    if name in cache:
        return cache[name]
    cache[name] = False
    files = comps.get(name)
    if not files:
        cache[name] = bool(CHART_PKG.match(name))
        return cache[name]
    for f in files:
        for p in (f, f + ".cs"):
            t = _read(p)
            if re.search(r"<svg\b|<canvas\b", t, re.I):
                cache[name] = True
                return True
    return False


def _fields(text):
    out = []
    last = 0
    for m in BOUND.finditer(text):
        tag, attrs = m.group(1), m.group(2)
        if tag in CONTAINERS or tag.startswith("Tabs") or re.search(r"@bind-(?:Open|IsOpen|Visible|IsVisible|Show|Expanded|Collapsed|Active)\b", attrs):
            continue      # a dialog's or a panel's state, not a field
        name = _attr(attrs, "Label", "label", "aria-label", "Title")
        if not name or "@" in name:
            before = text[max(last, m.start() - 600):m.start()]
            labels = LABEL.findall(before)
            name = labels[-1].strip() if labels else ""
        if not name:
            name = _attr(attrs, "Placeholder", "placeholder")
            # a format or a range ("yyyy", "0 to 15", "dd/mm") says how to type, not what the field is
            # and a sentence ("Paste the workflow here…") is an example, which the mockup words its own way
            name = "" if ("@" in name or re.search(r"\d", name) or re.fullmatch(r"[ydmhsa/:.\- ]+", name.lower() or "x")
                          or len(name.split()) > 4 or name.rstrip().endswith(("…", "...", "?"))) else name
        if not name:
            name = _humanize(_attr(attrs, r"@bind-Value", r"@bind", r"@bind-[\w]+"))
        last = m.end()
        if name:
            out.append(_words(name))
    return out


def _segments(text):
    """{tab value: its content text} from TabsContent blocks and `case "v":` arms"""
    seg = {}
    for m in re.finditer(r"<(TabsContent|MudTabPanel|TabPanel)\b[^>]*?\bValue\s*=\s*\"([^\"]+)\"[^>]*>(.*?)</\1\s*>", text, re.S):
        seg[m.group(2)] = seg.get(m.group(2), "") + m.group(3)
    cases = list(re.finditer(r"\bcase\s+\"([^\"]+)\"\s*:", text))
    for i, m in enumerate(cases):
        end = cases[i + 1].start() if i + 1 < len(cases) else len(text)
        body = text[m.end():end]
        stop = re.search(r"\bbreak\s*;", body)
        seg[m.group(1)] = seg.get(m.group(1), "") + (body[:stop.start()] if stop else body)
    return seg


def _collect(text, comps, depth, seen, vcache):
    """columns, fields, charts of a piece of markup and the project components it uses"""
    cols = [_words(c) for c in COLUMN.findall(text)] + [w for w in (_words(t) for t in TH.findall(text)) if w and "@" not in w]
    fields = _fields(text)
    charts = []
    if re.search(r"<svg\b|<canvas\b", text, re.I):
        charts.append("svg")
    for name in dict.fromkeys(COMPONENT.findall(text)):
        if _is_visual(name, comps, vcache):
            charts.append(name)
        if depth < 4 and name in comps and name not in seen:
            for f in comps[name]:
                c2, f2, ch2 = _collect(_clean(_read(f)), comps, depth + 1, seen | {name}, vcache)
                cols += c2
                fields += f2
                charts += ch2
    return list(dict.fromkeys(cols)), list(dict.fromkeys(fields)), list(dict.fromkeys(charts))


def pages(root):
    """[{file, routes, tabs: [{label, charts, columns, fields}], columns, fields, charts}] for every Blazor page"""
    comps = components(root)
    out, vcache = [], {}
    for name, files in sorted(comps.items()):
        for f in files:
            raw = _read(f)
            routes = re.findall(r"^\s*@page\s+\"([^\"]+)\"", raw, re.M)
            if not routes:
                continue
            text = _clean(raw)
            seg = _segments(text)
            tabs = []
            for m in TAB_TAGS.finditer(text):
                attrs, inner = m.group(2), m.group(4) or ""
                label = _attr(attrs, "Text", "Title", "Label", "Header") or _words(inner)
                if not label or "@" in label:
                    continue
                value = _attr(attrs, "Value", "Id", "Key") or label
                body = seg.get(value, "")
                c, fl, ch = _collect(body, comps, 1, {name}, vcache) if body else ([], [], [])
                tabs.append({"label": label, "value": value, "charts": ch, "columns": c, "fields": fl})
            cols, flds, charts = _collect(text, comps, 0, {name}, vcache)
            out.append({"file": os.path.relpath(f, root), "name": name, "routes": routes, "tabs": tabs,
                        "columns": cols, "fields": flds, "charts": charts})
    return out


def route_key(r):
    r = re.split(r"[?#]", (r or "").strip())[0].strip("/").lower()
    return tuple("*" if ("{" in s or "@" in s) else s for s in r.split("/")) if r else ()
