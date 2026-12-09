# Orchardly — Owner findings

Every finding of the owner's mockup reviews, as a rule the mockup check re-checks on every run (tf-mockup-check.sh). Orchardly is invented: the test fixture of tests/mockup-check. Agent document; never rendered.

| Id | Date | Source | Finding | Scope | Check |
|---|---|---|---|---|---|
| OF-1 | 2026-12-04 | Orchardly-Review-One.txt 1 | terracotta orange and its lighter shades | every screen | elsewhere: UI design, Design system, Colour |
| OF-2 | 2026-12-04 | Orchardly-Review-One.txt 2.1 | sign out sits in the list under the signed-in name | every screen | has-in: user-menu(-items)? > mi-sign-out |
| OF-3 | 2026-12-04 | Orchardly-Review-One.txt 2.2 | no "what would you like to do" panel on home | home.html, home-advisor.html | no-text: what would you like to do |
| OF-4 | 2026-12-04 | Orchardly-Review-One.txt 2.2 | home shows the tree list grid | home.html, home-advisor.html | has: (home-)?trees-table |
| OF-5 | 2026-12-04 | Orchardly-Review-One.txt 2.3 | the weather card's Now button sits in its title bar | home.html, home-advisor.html, tree-view.html | has-in: weather-card > btn-weather-now |
| OF-6 | 2026-12-04 | Orchardly-Review-One.txt 3 | the toolbar is a shortcut to the menu, never the open screen's actions | every screen | elsewhere: the check's own toolbar rule |
| OF-7 | 2026-12-04 | Orchardly-Review-One.txt 4.1 | no count of trees on the toolbar | every screen | no-text: \d+\s+trees? in: toolbar |
| OF-8 | 2026-12-04 | Orchardly-Review-One.txt 4.2 | the double-click hint is the grid's tooltip, never text on the screen | every screen | no-text: double-?click (on )?a row |
| OF-9 | 2026-12-04 | Orchardly-Review-One.txt 4.3 | rows per page matches the rows drawn | every screen | elsewhere: the check's own counts rule |
| OF-10 | 2026-12-04 | Orchardly-Review-One.txt 5 | canopy and root sketches sized so their labels fit; grid text 13 to 14 px | tree-view.html | ask: Are the canopy and root sketches big enough for their labels, and is grid text 13 to 14 px? |
| OF-11 | 2026-12-04 | Orchardly-Review-One.txt 6 | no Advisor's notes tab on Tree view | tree-view.html | no-button: ^advisor'?s notes$ |
| OF-12 | 2026-12-04 | Orchardly-Review-One.txt 7 | Field desk is a button on Tree view | tree-view.html | has: (tb\|btn)-field-desk |
| OF-13 | 2026-12-04 | Orchardly-Review-One.txt 8 | Rules on this tree is a tab on Tree view and Field desk | tree-view.html, field-desk.html | has: tab-rules-on-tree |
| OF-14 | 2026-12-04 | Orchardly-Review-One.txt 9 | no paging on Varieties and Rootstocks | varieties.html, rootstocks.html | no-text: rows per page\|showing \d |
| OF-15 | 2026-12-04 | Orchardly-Review-One.txt 10 | no database connection string in Settings | settings.html | no-text: connection string |
| OF-16 | 2026-12-04 | Orchardly-Review-Two.txt 1 | toolbar buttons are icons, with the name as a tooltip | every screen | toolbar-icons-only |
| OF-17 | 2026-12-04 | Orchardly-Review-Two.txt 1 | a toolbar button for every menu option | every screen | elsewhere: the check's own toolbar rule |
| OF-18 | 2026-12-04 | Orchardly-Review-Two.txt 2.1 | light and dark is a drop-down: Light, Dark, System | every screen | has-text: \bsystem\b in: theme-.* |
| OF-19 | 2026-12-04 | Orchardly-Review-Two.txt 2.2 | no Open the tree list button where the list is drawn | home.html, home-advisor.html | no-button: open the tree list |
| OF-20 | 2026-12-04 | Orchardly-Review-Two.txt 3.1 | planting time in 12-hour form, site as farm, county, country; no latitude, longitude or offset | tree-view.html | no-text: (\b(1[3-9]\|2[0-3]):[0-5]\d\b\|°\d+'\s*[NSEW]\b\|[+-]\d\d:\d\d) in: tree-header |
| OF-21 | 2026-12-04 | Orchardly-Review-Two.txt 3.2 | no calculation stamp on Tree view | tree-view.html | no-text: calculated once\|not recalculated |
| OF-22 | 2026-12-04 | Orchardly-Review-Two.txt 3.3 | sketches medium sized; the season table under them; two columns, not three | tree-view.html | ask: Are the sketches medium sized, the season table under them, in two columns? |
| OF-23 | 2026-12-04 | Orchardly-Review-Two.txt 3.4 | the Weather tab draws the weather chart, then the frost table | tree-view.html | has-in: weather-panel > svg\|canvas\|chart |
| OF-24 | 2026-12-04 | Orchardly-Review-Two.txt 3.5 | Harvest by month and Spray links show every month | tree-view.html | rows: harvest-table\|spray-table = 12 |
| OF-25 | 2026-12-04 | Orchardly-Review-Two.txt 3.5 | Information shows everything the present page shows | tree-view.html | ask: Does Information show what the present page shows (soil, aspect, spacing and the rest)? |
| OF-26 | 2026-12-04 | Orchardly-Review-Two.txt 3.6 | no "Show rules that did not fire" box | tree-view.html, field-desk.html | no-text: show rules that did not fire |
| OF-27 | 2026-12-04 | Orchardly-Review-Two.txt 3.6 | the counts match the lists drawn | every screen | elsewhere: the check's own counts rule |
| OF-28 | 2026-12-04 | Orchardly-Review-Two.txt 4 | no text beside a title; Refresh only on a calculation | every screen | elsewhere: the check's own header and buttons rules |
| OF-29 | 2026-12-04 | Orchardly-Review-Two.txt 5 | no text beside the Varieties and Rootstocks titles | every screen | elsewhere: the check's own header rule |
| OF-30 | 2026-12-04 | Orchardly-Review-Two.txt 6 | the signed-in person's orchard details, editable, and their trees | user-profile.html | has-field: orchard |
| OF-31 | 2026-12-04 | Orchardly-Review-Two.txt 6 | open the signed-in person's own trees | user-profile.html | has-text: (my\|own) trees |
| OF-32 | 2026-12-04 | Orchardly-Review-Two.txt 7 | no banner explaining the role; that is the guide's job | every screen | no-text: you are signed in as |
