#!/usr/bin/env bash
# tf-mockup-check.sh — the mockup quality check (header, toolbar, counts, fixed rows, buttons, present pages,
# the owner's findings, screen text). Thin wrapper over tf-mockup-check.py; its header lists the rules.
#   bash .tfcore/utils/tf-mockup-check.sh --app MyApp [--review <owner's review>] [--ask] [--list-source]
set -uo pipefail
SELF_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
command -v python3 >/dev/null 2>&1 || { echo "tf-mockup-check: python3 is required (standard library only)." >&2; exit 2; }
exec python3 "$SELF_DIR/tf-mockup-check.py" "$@"
