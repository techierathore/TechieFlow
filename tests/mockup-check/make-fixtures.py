#!/usr/bin/env python3
"""tests/mockup-check/make-fixtures.py <out folder> — the corrected twin of as-reviewed/.

as-reviewed/ is Orchardly, an invented app: its mockups carry every fault of two invented owner's reviews
(reviews/), with its UI design, the reviews written as findings, and two present pages of its source (Tree
view and Profile). This writes <out>/corrected: the same set with every fault of both reviews put right, the
way an analyst would, so the check must pass on it. Standard library only.
"""
import os
import re
import shutil
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ICON = '<svg class="i" viewBox="0 0 24 24" aria-hidden="true"><path d="M4 4h16v16H4z"/></svg>'


def slug(label):
    return re.sub(r"[^a-z0-9]+", "-", label.lower()).strip("-")


def toolbar_from_menu(h):
    """every menu option, as an icon with its name as the tooltip"""
    bar = h.find('data-testid="menubar"')
    end = h.find('data-testid="toolbar"')
    if bar < 0 or end < 0:
        return h
    menu = h[bar:end]
    menu = re.sub(r'<div class="whoami".*', "", menu, flags=re.S)
    items = []
    for m in re.finditer(r'<a\b([^>]*)\bhref="([^"]+)"([^>]*)>(.*?)</a>', menu, re.S):
        if m.group(2) == "index.html":
            continue
        label = re.sub(r"<span.*?</span>|<svg.*?</svg>|<[^>]+>", "", m.group(4), flags=re.S).strip() or "Home"
        items.append(f'<a class="tb" href="{m.group(2)}" title="{label}" aria-label="{label}" data-testid="tb-{slug(label)}">{ICON}</a>')
    for m in re.finditer(r'<button type="button" data-testid="mi-([\w-]+)" onclick="([^"]*)">([^<]+)</button>', menu):
        items.append(f'<button type="button" class="tb" title="{m.group(3)}" aria-label="{m.group(3)}" data-testid="tb-{m.group(1)}" onclick="{m.group(2)}">{ICON}</button>')
    return re.sub(r'(<div class="toolbar" data-testid="toolbar"[^>]*>).*?(</div>)', lambda m: m.group(1) + "".join(items) + m.group(2), h, count=1, flags=re.S)


THEME = ('<div class="menu" data-testid="theme-menu"><button type="button" class="theme" onclick="menu(this,event)" aria-haspopup="menu">Light</button>'
         '<div class="drop" data-tf-state="popup-open"><button type="button" onclick="say(\'Light\')">Light</button>'
         '<button type="button" onclick="say(\'Dark\')">Dark</button><button type="button" onclick="say(\'System\')">System</button></div></div>')


def rows(n, cells):
    return "".join(f"<tr data-tf-sample>{''.join(f'<td>{c}</td>' for c in cells(i))}</tr>" for i in range(1, n + 1))


def fix(name, h):
    h = toolbar_from_menu(h)
    h = re.sub(r'<button type="button" class="theme"[^>]*>.*?<span class="knob"></span></button>', THEME, h, flags=re.S)
    h = re.sub(r'<span class="xs dim" data-testid="(?:calc-stamp|page-note)">[^<]*</span>', "", h)
    h = re.sub(r'<(button|a)\b[^>]*data-testid="tb-refresh"[^>]*>.*?</\1>', "", h, flags=re.S)
    h = re.sub(r'<a class="btn sm" href="tree-list.html" data-testid="btn-open-tree-list">.*?</a>', "", h, flags=re.S)
    h = re.sub(r'<div class="alert info" data-testid="role-note">.*?</div>', "", h, flags=re.S)
    h = re.sub(r'<label class="check"><input type="checkbox" data-testid="toggle-not-fired"> Show rules that did not fire</label>', "", h)
    h = re.sub(r'<div class="stat"><b>\d+</b>(?:Feeding|Pest) rules</div>', "", h)
    if name == "home-grower.html":
        h = re.sub(r"<p>You are signed in as a grower\..*?</p>", "<p>Your trees and visits are in the Orchardly phone app.</p>", h, flags=re.S)
    if name == "tree-view.html":
        h = re.sub(r'(<h1 class="title">Tree C-14 )<span class="dim"[^>]*>.*?</span>',
                   r'\1<span class="dim" data-tf-value>· planted 14 Mar 2019, 4:30 pm · Hollow Farm, Brackenshire, England</span>', h, flags=re.S)
        months = "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec".split()
        h = re.sub(r'(<table class="grid" data-testid="harvest-table"><thead>.*?</thead><tbody>).*?(</tbody>)',
                   lambda m: m.group(1) + rows(12, lambda i: [months[i - 1], "low", 0]) + m.group(2), h, flags=re.S)
        h = re.sub(r'(<table class="grid" data-testid="spray-table"><thead>.*?</thead><tbody>).*?(</tbody>)',
                   lambda m: m.group(1) + rows(12, lambda i: [months[i - 1], "none", "-"]) + m.group(2), h, flags=re.S)
        h = h.replace('data-testid="weather-panel">', 'data-testid="weather-panel"><div class="card" data-testid="weather-chart">'
                      '<svg viewBox="0 0 300 300" aria-label="Weather chart"><rect width="300" height="300"/></svg></div>', 1)
    if name == "user-profile.html":
        h = h.replace('<div class="alert err" data-testid="profile-error"',
                      '<div class="field"><label for="po">Orchard name</label><input id="po" class="box" data-testid="field-orchard-name"></div>'
                      '<div class="field"><label for="pr">Orchard region</label><input id="pr" class="box" data-testid="field-orchard-region"></div>'
                      '<div class="field"><label for="ps">Orchard size</label><input id="ps" class="box" data-testid="field-orchard-size"></div>'
                      '<a class="btn" href="tree-list.html" data-testid="btn-my-trees">Open my trees</a>'
                      '<div class="alert err" data-testid="profile-error"', 1)
    return h


def main(out):
    src, dst = os.path.join(HERE, "as-reviewed"), os.path.join(out, "corrected")
    shutil.rmtree(dst, ignore_errors=True)
    shutil.copytree(src, dst)
    mock = os.path.join(dst, "docs", "mockups")
    for f in sorted(os.listdir(mock)):
        p = os.path.join(mock, f)
        with open(p, encoding="utf-8") as fh:
            h = fh.read()
        with open(p, "w", encoding="utf-8") as fh:
            fh.write(fix(f, h))
    ui = os.path.join(dst, "docs", "Orchardly-UIDesign.md")
    with open(ui, encoding="utf-8") as fh:
        t = fh.read()
    # the present pages the redesign drops on purpose, with the reason (rule source)
    t = t.replace("\n## Click-through flow", "\n## Left out, and why\n\n| Screen | Left out | Why |\n|---|---|---|\n"
                  "| Tree view | Advisor's notes | first review, point 6: its own screen, admin only |\n\n## Click-through flow", 1)
    with open(ui, "w", encoding="utf-8") as fh:
        fh.write(t)
    print(dst)


if __name__ == "__main__":
    main(sys.argv[1])
