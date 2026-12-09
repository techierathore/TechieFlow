#!/usr/bin/env bash
# TechieFlow hook — automatic sweep of expired run material (added 2026-08-26).
#
# Wired as a SessionStart hook in .claude/settings.json (Claude Code), as
# on the first root
# `session.created` in .opencode/plugin/techieflow.js (OpenCode).
#
# WHY: verify-phase.md §1 pins every run artifact under tests/.artifacts/ and
# the guard-artifacts.sh PreToolUse hook enforces it. That fixed WHERE the
# material lands but not that it ever leaves: Playwright wipes only its own
# outputDir, so per-cluster subfolders, harness scripts and multi-hundred-MB
# host logs accumulate forever (TechieBlog: 1.1 GB under tests/.artifacts/ +
# 101 MB of .verify/*.log, most of it two weeks stale). Run material is only
# needed until its verify pass has written the checklist Remarks — after that
# it is litter. This hook deletes it once it ages out, so nobody has to.
#
# POLICY
#   Sweep roots (all gitignored, all machine-generated, never work product):
#     tests/.artifacts/        .verify/
#   Files older than the retention window are deleted; directories left empty
#   are removed. Newer files are untouched — a run in flight is never disturbed
#   (its files are minutes old), and a mixed-age dir like tests/.artifacts/harness/
#   keeps its recent scripts and loses its stale ones. A folder holding .git (a test's own
#   repository) is one thing: removed whole once its newest file is old, else untouched (Chatur TF-037).
#   So is a build's bin/ or obj/: an unpacked archive keeps its old dates, and a half-swept obj/ failed every Mac
#   build with MT7091 (TrStudio TF-021).
#   Repo-root legacy dirs (banned outright by the artifact-location rule, kept
#   only by the .gitignore for legacy trees) are removed REGARDLESS of age:
#     test-results/  test-results-*/  scripts-*/  playwright-report/
#   The project's own tracked scripts/ is never touched (needs the hyphen).
#   tests/verify/ (promoted, tracked specs) is never touched (outside the roots).
#   A file under the roots that a test names by path (tests/.artifacts/<folder>/<name>) is kept at
#   any age, with everything below it (Lekhak TF-004); the summary says how many were kept.
#
# RETENTION: default 7 days. Override per project with `artifactRetentionDays: N`
# in .tfcore/core-config.yaml, or per run with TF_ARTIFACT_RETENTION_DAYS=N.
# 0 disables the age sweep (legacy root dirs are still removed).
# TF_SWEEP_DRY_RUN=1 prints what would go and deletes nothing.
# Throttled to one sweep per hour per project via .tfcore/.session/sweep.stamp
# (TF_SWEEP_FORCE=1 bypasses) so harnesses that re-fire session-start per prompt
# do not walk the tree every turn.
#
# HARD RULES — NO VETO, NO ESCAPE. Exits 0 unconditionally (a sweep that fails
# must never block a session). Every path is resolved and checked to sit under
# the project root; symlinks are never followed; nothing outside the listed
# roots is ever considered. stdout (a one-line summary, only when something was
# removed) is surfaced into the session so the agent knows the sweep ran.
#
# THROTTLE AND KEPT PATHS (moved out of the program to keep it under its size ceiling):
# Throttle: at most one sweep per hour per project, whichever harness fires it
# (a harness may re-fire session-start on every prompt; a walk of a big tree on every
# turn is waste). TF_SWEEP_FORCE=1 bypasses. Dry runs never touch the stamp.
# A spec that reads tests/.artifacts/harness/hindi-src lost it on the eighth day, and two rows failed
# "the crawl produced no result" on a working product. Any path under the sweep roots that a file of
# the project's tests (or its Playwright config) names is kept, with everything below it, whatever its
# age. The right home for a fixture is still tests/verify/fixtures/, outside the sweep.
# Only a NAMED thing inside a folder counts (tests/.artifacts/<folder>/<name>): a folder a test writes
# into is named with a variable after it (`shots/${name}.png`), which the pattern stops at, and the
# framework's own output folders are never kept. The Playwright config is not read: it names outputs.

INPUT="$(cat 2>/dev/null)"
command -v python3 >/dev/null 2>&1 || exit 0

TF_HOOK_INPUT="$INPUT" python3 "$(dirname "${BASH_SOURCE[0]}")/tf_sweep.py" 2>/dev/null
exit 0
