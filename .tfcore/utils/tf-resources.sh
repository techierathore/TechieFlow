#!/usr/bin/env bash
# tf-resources.sh — what a test makes is recorded when made and removed when the run ends (owner, 30 Nov 2026).
#
#   bash .tfcore/utils/tf-resources.sh new-db [<purpose>]                     a fresh test database name, recorded
#   bash .tfcore/utils/tf-resources.sh record <db|container|credential|folder> <name>
#   bash .tfcore/utils/tf-resources.sh cleanup | left | orphans [<App>] | forget <kind> <name>
#
# AstroLyfe's run of 29 Nov left four test databases in the owner's PostgreSQL; TechieBlog and Lekhak had left
# one each for weeks. The ledger, the one-line format test code of any language may append, what is removed and
# how: tf-resources.py. Wired into tf-phase.sh start (a killed run's leftovers), tf-goal.sh (when its run ends,
# however it ends) and the Stop hook guard-status-html.sh (refuses to close while anything is left).
# --root <project> (default: the current folder) and --app <App> go before the command.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
command -v python3 >/dev/null 2>&1 || { echo "tf-resources: python3 is required" >&2; exit 2; }
exec python3 "$HERE/tf-resources.py" "$@"
