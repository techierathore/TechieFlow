# tests/faults/d09c-cases.sh — sourced by tests/faults/run.sh; the maintainer's own cases of 7 Dec 2026, evening.
# Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT/N30_CASES. Each fails on the framework of that afternoon and passes now.

# --- TrBlazeUI TF-007, the run environment's half: a temporary folder that was removed is made again by the next command
# The sweep's half is sweep_09b (d09b-cases.sh). The lines the session start hands every later command set TMPDIR to
# tests/.artifacts/tmp and never made the folder again, so one removal broke every build after it. Control: the lines
# still export TMPDIR inside the project.
runenv_09() {
  local d="$SCRATCH/runenv09" out
  rm -rf "$d"; mkdir -p "$d/.tfcore/.session" "$d/tests/.artifacts/tmp"
  out="$(bash "$UTILS/tf-run-env.sh" "$d" 2>/dev/null)"
  rm -rf "$d/tests/.artifacts/tmp"
  ( eval "$out" ) >/dev/null 2>&1
  [ -d "$d/tests/.artifacts/tmp" ] && ok runenv_09a "the lines every later command starts with make the temporary folder again when it was removed" \
    || bad runenv_09a "tests/.artifacts/tmp is still missing after the run environment's lines ran"
  grep -q "^export TMPDIR=.*tests/.artifacts/tmp" <<<"$out" && ok runenv_09b "control: TMPDIR is still set inside the project" || bad runenv_09b "$(head -1 <<<"$out")"
}
N30_CASES+=(runenv_09)

# --- project A TF-081: the menu check read a mockup's decoration as part of an item's label ------------------------------
# A "phase 2" tag beside an item (<span class="later">) became part of its label ("Crate reviewphase 2"), and a sample
# count the mockup draws in brackets ("Every shed (53)") was held against the app's live count ("Every shed (55)").
# Now the tag (.later, [data-tf-phase]) is not label text and a count in brackets may differ. Control: an item the app
# lacks is still a finding, and two labels that differ in a word are still two items.
as_081() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: as_081 — needs playwright\n'; return; }
  local d="$SCRATCH/as081" out css='body{font:14px system-ui;padding:8px}[role=listbox]{display:none}[role=listbox].o{display:block}[data-testid$=-pick]{display:inline-block;vertical-align:top;margin-right:12px}[role=option]{padding:4px}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  local head='<h1 data-testid="title">Harvest log</h1><p data-testid="body">Twelve rows</p>'
  _d09_page "$d/docs/mockups/harvest.html" "$css" "$head<div data-testid=\"sheds-pick\"><button>Sheds</button><div data-tf-state=\"popup-open\" data-testid=\"sheds-pop\" role=\"listbox\"><div role=\"option\">Crate review<span class=\"later\">phase 2</span></div><div role=\"option\">Every shed (53)</div><div role=\"option\">Shed locks</div><div role=\"option\">North shed</div></div></div>"
  _d09_page "$d/site/index.html" "$css" "$head<div data-testid=\"sheds-pick\"><button onclick=\"tog('sheds-pop')\">Sheds</button><div role=\"listbox\" id=\"sheds-pop\" data-testid=\"sheds-pop\"><div role=\"option\">Crate review</div><div role=\"option\">Every shed (55)</div><div role=\"option\">South shed</div></div></div><script>function tog(id){var m=document.getElementById(id),o=m.classList.contains('o');document.querySelectorAll('[role=listbox].o').forEach(function(x){x.classList.remove('o')});if(!o)m.classList.add('o')}document.addEventListener('keydown',function(e){if(e.key==='Escape')document.querySelectorAll('[role=listbox].o').forEach(function(m){m.classList.remove('o')})})</script>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 300 node tf-verify-screens.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen harvest=/harvest \
      --widths 1280 --themes light --render-wait 1500 --wait 300 --json-out "$d/s.json" --shots-dir "$d/shots" > "$d/s.log" 2>&1 )
  _d09_down; out="$(_d09_screens "$d/s.json")"
  grep -q '^harvest|' <<<"$out" && ! grep -qE 'has no "Crate review|has no "Every shed' <<<"$out" \
    && ok as_081a "a later-phase tag beside a menu item is not part of its label, and a count in brackets may differ from the app's" \
    || bad as_081a "$(cut -c1-500 <<<"$out") $(tail -2 "$d/s.log" | cut -c1-200)"
  grep -q 'the menu "Sheds" has no "Shed locks" item, which the mockup draws' <<<"$out" && grep -q 'the menu "Sheds" has no "North shed" item' <<<"$out" \
    && ok as_081b "control: an item the app lacks is still a finding, and \"South shed\" does not stand for \"North shed\"" \
    || bad as_081b "$(cut -c1-500 <<<"$out")"
}
N30_CASES+=(as_081)

# --- TrBlazeUI TF-009: nothing stopped an agent writing a release number into a library's files --------------------------
# Asked for a release, an agent chose the next number and wrote it into the version property, the change log and the
# guides; every check passed. Now the gate's document check fails, on a library, a number above the last release tag.
# Controls: the numbers of releases already tagged, another package's number and a number far above pass; an app
# (not a library) is not checked; --warn reports and does not fail.
relnum_09() {
  local d="$SCRATCH/relnum09" out rc chk="$UTILS/tf-doc-check.sh" st="PROJECT-STATUS"
  rm -rf "$d"; mkdir -p "$d/.tfcore" "$d/.git/refs/tags" "$d/docs" "$d/src/Fx"
  printf 'appName: Fx\nappKind: library\n' > "$d/.tfcore/core-config.yaml"
  printf '# pack-refs with: peeled\nabc refs/tags/v1.4.1\ndef refs/tags/v1.4.2\n' > "$d/.git/packed-refs"
  printf '<Project><PropertyGroup><Version>1.4.2</Version></PropertyGroup></Project>\n' > "$d/Directory.Build.props"
  printf '# Changes\n\n## 1.4.2\n\nFixed the grid. Needs Playwright 1.61.0 and the SDK version 10.0.100.\n' > "$d/CHANGELOG.md"
  printf '# Fx guide\n\nNew in the next release: the tree. Since 1.4.1 the grid sorts.\n' > "$d/docs/Fx-UsageGuide.md"
  out="$(python3 "$UTILS/tf-release-number.py" "$d" 2>&1)"; rc=$?
  [ $rc = 0 ] && [ -z "$out" ] && ok relnum_09c "control: tagged releases, another package's number and a number far above are not findings" || bad relnum_09c "rc=$rc $(head -2 <<<"$out" | cut -c1-200)"
  printf '<Project><PropertyGroup><Version>1.5.0</Version></PropertyGroup></Project>\n' > "$d/Directory.Build.props"
  printf '\n## v1.5.0\n\nThe tree.\n' >> "$d/CHANGELOG.md"; printf '\nFx 1.5.0 adds the tree.\n' >> "$d/docs/Fx-UsageGuide.md"
  out="$(python3 "$UTILS/tf-release-number.py" "$d" 2>&1)"; rc=$?
  [ $rc = 1 ] && [ "$(grep -c '^FAIL .* 1\.5\.0 is above the last release tag (1\.4\.2)' <<<"$out")" = 3 ] && grep -q 'Directory.Build.props  the version property' <<<"$out" \
    && ok relnum_09a "on a library a release number above the last tag fails: in the version property, the change log and a guide" \
    || bad relnum_09a "rc=$rc $(head -3 <<<"$out" | cut -c1-160 | tr '\n' ' ')"
  printf '# Status\n' | tee "$d/$st.md" >/dev/null
  out="$(cd "$d" && TF_PROJECT_DIR="$d" bash "$chk" "$st.md" 2>&1)"; rc=$?
  [ $rc = 1 ] && grep -q '1\.5\.0 is above the last release tag' <<<"$out" && ok relnum_09b "the gate's document check carries it: checking the status file fails" || bad relnum_09b "rc=$rc $(tail -2 <<<"$out" | cut -c1-200)"
  out="$(python3 "$UTILS/tf-release-number.py" "$d" --warn 2>&1)"; rc=$?
  printf 'appName: Fx\nappKind: app\n' > "$d/.tfcore/core-config.yaml"
  [ $rc = 0 ] && grep -q '^WARN ' <<<"$out" && python3 "$UTILS/tf-release-number.py" "$d" >/dev/null 2>&1 \
    && ok relnum_09d "control: --warn reports and does not fail; an app is not checked" || bad relnum_09d "rc=$rc"
}
N30_CASES+=(relnum_09)

# --- the second real app: a pick box the mockup draws open was read as a box with no border ----------------------------
# The mockup names the wrapper around a bordered pick box and draws its list open inside it (data-tf-state="popup-open");
# the app names the bordered box itself. The border one box away is read only when the wrapper holds one box, and the
# open list counted as a second: "border style differs — mockup none, app solid" on every such field. Now a box of
# another state is not counted. Control: a wrapper that holds two boxes of the first view is still read as it is.
border_09() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: border_09 — needs playwright\n'; return; }
  local d="$SCRATCH/border09" out
  local css='body{font:14px system-ui;padding:8px;background:#fff;color:#111}.wrap{width:240px;margin:8px 0 60px;position:relative}.box{display:block;width:100%;box-sizing:border-box;height:34px;background:#fff;font:inherit;text-align:left;border:1px solid #999}.list{position:absolute;top:36px;left:0;width:100%;border:1px solid #999;background:#fff}.two{width:240px;height:34px}.two span{display:inline-block;height:32px;border:1px solid #999}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/crates.html" "$css" '<h1 data-testid="title">Crates</h1><div class="wrap" data-testid="field-size"><button class="box">Large</button><div class="list" role="listbox" data-tf-state="popup-open"><div role="option">Large</div><div role="option">Small</div></div></div><div class="two" data-testid="field-pair"><span>Ripe</span><span>Green</span></div>'
  _d09_page "$d/site/index.html" "$css" '<h1 data-testid="title">Crates</h1><div class="wrap"><button class="box" data-testid="field-size">Large</button></div><div class="two" data-testid="field-pair" style="border:1px solid #999;box-sizing:border-box"><span style="border:0">Ripe</span><span style="border:0">Green</span></div>'
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen crates=/crates \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p.json")"
  grep -q '^crates|' <<<"$out" && ! grep -q '^crates|stroke|field-size|' <<<"$out" \
    && ok border_09a "a pick box the mockup draws open is read at its bordered box: the open list is another state, not a second box" \
    || bad border_09a "$(grep 'field-size' <<<"$out" | cut -c1-300) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '^crates|stroke|field-pair|border style differs — mockup none, app solid' <<<"$out" \
    && ok border_09b "control: a wrapper holding two boxes of the first view is read as it is; a border only the app draws is a finding" \
    || bad border_09b "$(cut -c1-500 <<<"$out")"
}
N30_CASES+=(border_09)

# --- the second real app: a sort arrow the mockup draws with CSS was not seen as an icon -------------------------------
# The mockup marks a sortable column with .sortable::after{content:" \2195"}; the app draws the same arrow as an <svg>.
# The check looked for elements only: "app carries an icon the mockup does not" on every sortable column. Now an
# arrow or symbol drawn by ::before or ::after answers for an icon of the app; it never asks the app for one (the first
# try did, and the real-app comparison stopped it: a menu's CSS caret failed seven screens). Control: a column with no arrow in the mockup and an
# icon in the app is still a finding, and a required mark ("*") is not an icon.
arrow_09() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: arrow_09 — needs playwright\n'; return; }
  local d="$SCRATCH/arrow09" out ico='<svg class="i" width="14" height="14" viewBox="0 0 24 24"><path d="M7 4v16M17 20V4"/></svg>'
  local css='body{font:14px system-ui;padding:8px;background:#fff;color:#111}.cols span{display:inline-block;width:160px;padding:6px 0}'
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/crates.html" "$css.sortable::after{content:\" \\2195\"}.req::after{content:\" *\"}" '<h1 data-testid="title">Crates</h1><div class="cols"><span class="sortable" data-testid="col-crate">Crate</span><span class="req" data-testid="col-shed">Shed</span><span data-testid="col-day">Day</span><span class="sortable" data-testid="col-lot">Lot</span></div>'
  _d09_page "$d/site/index.html" "$css" "<h1 data-testid=\"title\">Crates</h1><div class=\"cols\"><span data-testid=\"col-crate\">Crate $ico</span><span data-testid=\"col-shed\">Shed $ico</span><span data-testid=\"col-day\">Day $ico</span><span data-testid=\"col-lot\">Lot</span></div>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen crates=/crates \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p.json")"
  grep -q '^crates|' <<<"$out" && ! grep -q '^crates|icon|col-crate|' <<<"$out" && ! grep -q '^crates|icon|col-lot|' <<<"$out" \
    && ok arrow_09a "a sort arrow the mockup draws with ::after may be the icon the app draws as an svg: no finding, and none where the app draws no arrow" \
    || bad arrow_09a "$(grep 'col-crate' <<<"$out" | cut -c1-300) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '^crates|icon|col-day|app carries an icon the mockup does not' <<<"$out" && grep -q '^crates|icon|col-shed|app carries an icon the mockup does not' <<<"$out" \
    && ok arrow_09b "control: an icon only the app draws is still a finding, and a required mark is not an icon" \
    || bad arrow_09b "$(cut -c1-500 <<<"$out")"
}
N30_CASES+=(arrow_09)

# --- the second real app: a list whose rows the app names one by one read as a list with no icons -----------------------
# The mockup names its first sample row (data-testid="crate-row") and leaves the other sample rows unnamed; the app gives
# every row that name. The app's rows were all taken off the list's own count as sample rows; the mockup's unnamed ones
# only as far as the walk under one name goes (60 boxes), so a long sample list kept the icons of its last rows:
# "mockup carries an icon here; the app does not" on a list whose every row shows its icons. Now every sample row's
# icons come off the mockup's list, where the app names its rows as the mockup names one.
# Control: an icon of the list's own (not a row's) that the app lacks is still a finding.
rows_09() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: rows_09 — needs playwright\n'; return; }
  local d="$SCRATCH/rows09" out ico='<svg class="i" width="14" height="14" viewBox="0 0 24 24"><path d="M3 6h18"/></svg>'
  local css='body{font:14px system-ui;padding:8px;background:#fff;color:#111}.list div{padding:6px 0}.cap{margin-top:14px}'
  local cells='<span>North</span> <span>Ripe</span> <span>12 kg</span> <span>Mon</span> <span>Asha</span> <span>Lot 4</span>'
  # TrStudio, 8 Dec: a card's own sample picture beside a named sample tag is no unnamed sample row
  local mcard="<div data-testid=\"card-2\"><div data-tf-sample>$ico</div><span data-tf-sample data-testid=\"tag-2\">Ripe</span></div>"
  local acard="<div data-testid=\"card-2\"><div>$ico</div><span data-testid=\"tag-2\">Ripe</span></div>"
  local mrow="<div data-tf-sample>C-2 $cells <a href=\"#\">$ico Open</a></div>" arow="<div data-testid=\"crate-row\">C-9 <a href=\"#\">$ico Open</a></div>"
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/crates.html" "$css" "<h1 data-testid=\"title\">Crates</h1><div class=\"list\" data-testid=\"crate-list\"><div data-tf-sample data-testid=\"crate-row\">C-1 <a href=\"#\">$ico Open</a></div>$mrow$mrow$mrow$mrow$mrow$mrow$mrow$mrow$mrow$mrow$mrow$mrow</div><div class=\"list cap\" data-testid=\"lot-list\"><p>$ico Lots of the week</p><div data-tf-sample data-testid=\"lot-row\">L-1</div></div>$mcard"
  _d09_page "$d/site/index.html" "$css" "<h1 data-testid=\"title\">Crates</h1><div class=\"list\" data-testid=\"crate-list\">$arow$arow</div><div class=\"list cap\" data-testid=\"lot-list\"><p>Lots of the week</p><div data-testid=\"lot-row\">L-7</div></div>$acard"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen crates=/crates \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p.json")"
  grep -q '^crates|' <<<"$out" && ! grep -q '^crates|icon|crate-list|' <<<"$out" \
    && ok rows_09a "a list whose rows the app names one by one is not short of the icons of the mockup's unnamed sample rows" \
    || bad rows_09a "$(grep 'crate-list' <<<"$out" | cut -c1-300) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '^crates|[a-z]*|lot-list.*mockup carries an icon here' <<<"$out" \
    && ok rows_09b "control: an icon of the list's own that the app lacks is still a finding" \
    || bad rows_09b "$(grep 'lot-list' <<<"$out" | cut -c1-400)"
  ! grep -q '^crates|icon|card-2' <<<"$out" \
    && ok rows_09c "a card's own sample picture is not taken off the mockup's side when the app names a sample tag in it" \
    || bad rows_09c "$(grep 'card-2' <<<"$out" | cut -c1-300)"
}
N30_CASES+=(rows_09)

# --- the second real app: an unnamed wrapper charged with the icons of a named box inside it ----------------------------
# The mockup wraps its tab strip and the open panel (data-testid="day-panel") in one unnamed box; the app draws the
# panel beside the strip. The panel is compared under its own name on both sides, yet the wrapper was read as
# "mockup carries an icon here; the app does not", and every row of the screen failed on it. Now an unnamed box does
# not carry the icons of a named box inside it that the other side has too.
# Control: an icon of the wrapper's own that the app lacks is still a finding, and so is an icon the app adds in a
# wrapper beside a named box (the first try hid the mockup's icons there and said the app had one too many: the
# real-app comparison stopped it on 13 rows of TrStudio).
wrap_09() {
  [[ -n "$(_pw_dir)" ]] || { printf 'skipped: wrap_09 — needs playwright\n'; return; }
  local d="$SCRATCH/wrap09" out ico='<svg class="i" width="14" height="14" viewBox="0 0 24 24"><path d="M3 6h18"/></svg>'
  local css='body{font:14px system-ui;padding:8px;background:#fff;color:#111}.strip span{display:inline-block;padding:6px 10px}.panel{padding:10px 0}'
  local strip='<div class="strip"><span>Day</span><span>Week</span></div>' panel="<div class=\"panel\" data-testid=\"day-panel\"><button data-testid=\"btn-weigh\">$ico Weigh</button> Twelve crates today</div>"
  # two screens: on one page an icon the mockup lost and one the app added balance, and the moved-icon rule rightly drops both (8 Dec)
  local c1="<div><p>$ico Sorted by shed</p></div>" a1='<div><p>Sorted by shed</p></div>' c2="<section><button data-testid=\"btn-add\">$ico Add</button> <span>Sheds</span></section>" a2="<section><button data-testid=\"btn-add\">$ico Add</button> <span>$ico Sheds</span></section>"
  rm -rf "$d"; mkdir -p "$d/docs/mockups" "$d/site"
  _d09_page "$d/docs/mockups/crates.html" "$css" "<main data-testid=\"page-crates\"><h1>Crates</h1><div>$strip$panel</div>$c1</main>"
  _d09_page "$d/docs/mockups/sheds.html" "$css" "<main data-testid=\"page-crates\"><h1>Sheds</h1><div>$strip$panel</div>$c2</main>"
  _d09_page "$d/site/index.html" "$css" "<div id=\"app\"></div><script>document.getElementById('app').innerHTML=location.pathname==='/sheds'?'<main data-testid=\"page-crates\"><h1>Sheds</h1><div>$strip</div>$panel$a2</main>':'<main data-testid=\"page-crates\"><h1>Crates</h1><div>$strip</div>$a1$panel</main>'</script>"
  _d09_up "$d"
  ( cd "$d" && tf_timeout 200 node tf-mockup-parity.mjs --base "http://127.0.0.1:$D09_PORT" --mockups docs/mockups --screen crates=/crates --screen sheds=/sheds \
      --widths 1280 --themes light --no-menus --json-out "$d/p.json" > "$d/p.log" 2>&1 )
  _d09_down; out="$(_d09_parity "$d/p.json")"
  grep -q '^crates|' <<<"$out" && ! grep -q '^[a-z]*|icon|page-crates > div\[0\]|' <<<"$out" \
    && ok wrap_09a "an unnamed wrapper does not carry the icons of a named box inside it that the app draws beside it" \
    || bad wrap_09a "$(grep 'div\[0\]' <<<"$out" | cut -c1-300) $(tail -2 "$d/p.log" | cut -c1-200)"
  grep -q '^crates|[a-z]*|page-crates > div\[1\].*mockup carries an icon here' <<<"$out" \
    && grep -q '^sheds|icon|page-crates > section\[0\].*app carries an icon the mockup does not' <<<"$out" \
    && ok wrap_09b "control: an icon of the wrapper's own that the app lacks, and one only the app adds beside a named box, are still findings" \
    || bad wrap_09b "$(cut -c1-500 <<<"$out")"
}
N30_CASES+=(wrap_09)
