#!/usr/bin/env bash
# tf-plan-usage.sh — how much of the weekly plan limit is used: this week, each project's and model's share,
# the pace, and the four weeks before. Reads the session records already on this machine; no model counts.
#
#   bash .tfcore/utils/tf-plan-usage.sh [--settings <file>] [--weeks 4] [--json]
#
# Settings: ~/.techieflow/plan-usage.json or this repository's docs/plan-usage.json (template:
# .tfcore/templates/plan-usage.json). Everything else is in tf-plan-usage.py's header.
command -v python3 >/dev/null 2>&1 || { echo "tf-plan-usage: python3 is needed" >&2; exit 2; }
exec python3 "$(dirname "${BASH_SOURCE[0]}")/tf-plan-usage.py" "$@"
