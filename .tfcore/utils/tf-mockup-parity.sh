#!/usr/bin/env bash
# TechieFlow — mockup-parity gate launcher. Feeds verify-phase §4b2.
#
#   bash .tfcore/utils/tf-mockup-parity.sh --base http://localhost:5099 \
#        --screen login=/login --screen harness=/harness --screen export=/export \
#        --cookie 'AuthCookie=<value from your Playwright login>' \
#        --json-out tests/.artifacts/mockup-parity/run.json
#   A sign-in the page keeps for itself sets no cookie (AppManager TF-011): give it
#        --login-path /login --user <u> --password <p>   (or --storage-state <file>)
#   and each screen is opened in a tab that signed in through the form, the way
#   tf-verify-screens.sh does; `widths[].reached` in the JSON says how a 401 screen was reached.
#   --list tests/.artifacts/verify/list.json takes each screen's mockup path from the list
#   tf-verify-list.sh wrote, so a mockup in a subfolder is found (Lekhak TF-022); with no --screen
#   it drives every listed screen. Without a list, a mockup in a subfolder is used when it is the only one.
#   A desktop head (Lekhak TF-006): --cdp http://<host>:9223 in place of --base attaches to the
#   running app, as tf-verify-screens.sh --cdp does, and opens each route by pushState.
#   A Mac Catalyst head (AstroLyfe TF-072): --appium <url> compares the screen the window shows now (the
#   first --screen) with its mockup, from the accessibility tree: texts, buttons, fields and their heights
#   (tf-mockup-parity-native.mjs). Any other --screen is NOT-MEASURED, never a pass.
#   The app is compared in the mockup's theme: the mockup's data-*theme/mode/scheme attributes on
#   <html> and <body>, and a light/dark mode class there (class="dark", Lekhak TF-013), are set on the
#   app page for the comparison and put back after (Lekhak TF-010);
#   Then the screen is compared again in the other theme (Lekhak TF-024), the mockup drawn in it too:
#   --themes light,dark runs both, light or dark alone only that one, and auto (the default) runs the
#   other once the app shows it has it. Colour is not compared in a theme the mockup does not draw.
#   Each finding of that pass carries "theme"; the result lists "themes" it was compared in.
#   --keep-app-theme compares the theme the app shows, and only that one. A mockup box marked data-tf-state or
#   data-state-testid (another state of the screen) is left out of the comparison (Lekhak TF-011),
#   and so are its icons, badges and text when a box around it is compared (Chatur TF-001).
#   A box marked data-tf-sample, or data-tf-state="sample-data" (Chatur TF-005), is sample data: compared
#   when the app draws something in its place,
#   otherwise listed in coverage.not_measured and taken off the boxes around it (Chatur TF-002).
#
# WHAT IT ASKS: "does the built screen carry the structure its approved mockup
# draws?" — at the same viewports, comparing STRUCTURE, never pixels. Pixel diffing
# on live data is unusable and would be ignored within a week.
#
# WHY IT EXISTS (TfLens TF-008, 2026-08-29). A checklist reading 145 `Verified` sat
# over a running app with structural drift on 13 of 14 comparable screens — 20
# findings, 15 REQs demoted in one sitting, all found by a human comparing 18
# screenshots by hand. No gate could have caught any of it, because of what the
# gates measure rather than because of a bug in them:
#
#   §4a data-render   asks "does the control show data?" A badge rendered as plain
#                     text HAS text.
#   §4b visual-truth  asks "do controls overlap, clip, or leave the viewport?" A
#                     header wrapped to two rows overlaps nothing. A 71px value
#                     column that splits `2,287,975,139` across three lines, mid
#                     number, overlaps nothing either. A missing icon is nothing to
#                     measure.
#
# Adding acceptance criteria does not help: in every one of those cases the
# acceptance existed and was met. The missing thing was a gate that could fail.
#
# THE SEVEN CLASSES it grades: badge · icon · color · wrap · clip · token ·
# **stroke** (border style — TF-009), plus a document-height assertion (TF-008 §2).
#
# COVERAGE IS PUBLISHED AND A BARE PASS HAS A FLOOR (TF-011). Every screen reports
# `{compared, content_graded, app_controls, mockup_anchors}` and a screen where no
# clause reaching INSIDE a container ever fired is **UNGRADEABLE**, never PASS. That
# closes the failure mode that is both silent and inverted — the less of a screen
# the gate can see, the cleaner its verdict looks — which caused a real false
# statement upstream: "mockup-parity 10 PASS / 2 FAIL / 0 findings" with eight UI
# rows written `Verified` on that basis, while one screen was visibly wrong.
#
# Exit codes: 0 every screen graded and clean · 3 bad arguments · 4 Playwright not
#             installed (run verify-phase §1 first) · 5 at least one screen FAILED
#             · 6 nothing failed but at least one screen was UNGRADEABLE or had no
#               mockup — exit 0 must never be readable as "everything was graded".

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/tf-limit.sh"; tf_self_limit mockup "$@"   # its time limit (owner, 12 Dec 2026)

case "${1:-}" in -h|--help) sed -n '2,56p' "$0"; exit 0 ;; esac

command -v node >/dev/null 2>&1 || {
  echo "tf-mockup-parity: node is required (verify-phase §1 installs the verify environment)." >&2
  exit 4
}

# Playwright is the verify environment's own dependency — verify-phase §1 already
# ensures it before any gate runs. Say which step to run rather than failing bare.
node -e "import('playwright').then(()=>process.exit(0)).catch(()=>process.exit(1))" 2>/dev/null || {
  echo "tf-mockup-parity: the 'playwright' package is not resolvable from this repo." >&2
  echo "  Run verify-phase §1 (npm install -D @playwright/test && npx playwright install chromium)." >&2
  exit 4
}

source "$HERE/tf-lock.sh"; tf_take_lock mockup-parity   # one browser check at a time (TF-048)
# A Mac Catalyst head (AstroLyfe TF-072): the window on view, read through mac2, against its mockup
case " $* " in *" --appium "*) node "$HERE/tf-mockup-parity-native.mjs" "$@"; exit $? ;; esac
# --words: the words at each named control, drawing against app (a report; tf-mockup-words.mjs)
case " $* " in *" --words "*) node "$HERE/tf-mockup-words.mjs" "$@"; exit $? ;; esac
node "$HERE/tf-mockup-parity.mjs" "$@"
