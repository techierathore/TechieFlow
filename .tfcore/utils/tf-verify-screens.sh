#!/usr/bin/env bash
# tf-verify-screens.sh — drive every screen and check render and visual truth (Sitting 4c, 2026-09-06).
#
#   bash .tfcore/utils/tf-verify-screens.sh --list tests/.artifacts/verify/list.json --base http://localhost:5099 \
#        [--login-path /login --user ravi --password '…'] [--cookie 'k=v'] [--storage-state file]
#        (a --login-path with no sign-in form: /login, /sign-in, /signin and /account/login are tried; Chatur TF-019)
#   bash .tfcore/utils/tf-verify-screens.sh --screen home=/ --screen posts=/posts --base URL   # a smoke: changed screens only
#   bash .tfcore/utils/tf-verify-screens.sh --list … --cdp http://172.18.144.1:9223               # an embedded-browser desktop head
#   … --error-selector '.my-crash-banner'   # the banner THIS stack shows when its client side falls over
#                                           # (repeatable; defaults cover one framework's id and [data-error-ui])
#   … --route-value ProviderId=21           # a sample for /x/{ProviderId:long} (repeatable; or "route_values"
#                                           # in the list); a screen whose route still needs one is SKIPped
#   bash .tfcore/utils/tf-verify-screens.sh --list … --appium http://localhost:4723   # a MAUI Mac Catalyst head
#        (tf-verify-native.mjs: AutomationId for data-testid, the app's window for the screenshot; the
#        bundle id comes from boot.json or --bundle; no Playwright needed)
#   A mockup control marked data-tf-state="<state>" (on it or a box around it) belongs to another state
#   of the screen: it is not owed on the first view.
#   … --themes light,dark | light | dark   # default auto: light, then dark once the app shows it has a
#                                           # dark theme (what it paints changes when dark is put on it)
#   … --min-contrast 3                      # the text contrast floor, ratio : 1 (Lekhak TF-024)
#
# For every screen, at 1280 and 390 px: every control the mockup anchors is present and shows
# something, no header-only table, no blank page, no Blazor or console error (render); nothing
# overlaps, nothing has zero size or sits off-screen, no sideways scroll, a stylesheet is loaded
# (visual); every text run reaches 3.0 : 1 against the colour painted behind it (disabled controls
# exempt) and, in dark mode, no box over 2% of the window paints a light panel (visual). Each theme is
# put on the page through prefers-color-scheme and the light/dark value of its data-*theme attributes
# and mode classes, and taken off again after. Overlap and off-screen are measured on the rectangle an
# element paints in, clipped by every scrolling ancestor, and the page is read only after its first render (--render-wait,
# default 5000 ms). Saves a screenshot per screen and width under tests/.artifacts/verify/screens/ and
# writes tests/.artifacts/verify/screens.json; that JSON is the evidence a smoke names before a
# row is written Implemented, and what the verdict script reads. It decides no row's status.
# Exit 0 every screen OK · 5 a screen failed · 2 the app was unreachable · 4 Playwright missing.
set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$HERE/tf-limit.sh"; tf_self_limit screens "$@"   # its time limit (owner, 12 Dec 2026)
# `--help` is a request and exits 0; no argument at all is a mistake and exits 3. (The one-line
# form this replaces computed "0--help" as its exit code and printed a bash error under the help.)
case "${1:-}" in
  -h|--help) sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  "")        sed -n '2,32p' "$0" | sed 's/^# \{0,1\}//'; exit 3 ;;
esac
command -v node >/dev/null 2>&1 || { echo "tf-verify-screens: node is required (bash .tfcore/utils/tf-verify-env.sh)" >&2; exit 4; }
case " $* " in *" --appium "*)
  source "$HERE/tf-lock.sh"; tf_take_lock verify-screens
  node "$HERE/tf-verify-native.mjs" "$@"; exit $? ;;
esac
node -e "import('playwright').then(()=>process.exit(0)).catch(()=>process.exit(1))" 2>/dev/null || {
  echo "tf-verify-screens: the 'playwright' package is not resolvable from this folder; run bash .tfcore/utils/tf-verify-env.sh" >&2; exit 4; }
source "$HERE/tf-lock.sh"; tf_take_lock verify-screens   # one browser check at a time (TF-048)
node "$HERE/tf-verify-screens.mjs" "$@"; rc=$?
# the web head's list of controls, kept for the Mac head's start check (tf-mac-start.mjs, owner 12 Dec 2026)
case " $* " in *" --json-out "*) ;; *) [ -f tests/.artifacts/verify/screens.json ] && cp tests/.artifacts/verify/screens.json tests/.artifacts/verify/screens-web.json ;; esac
exit $rc
