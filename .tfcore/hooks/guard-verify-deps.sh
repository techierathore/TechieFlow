#!/usr/bin/env bash
# TechieFlow PreToolUse hook — a verify run may START a dependency, never CREATE one,
# and never point the application at a different one.
#
# TfLens, 2026-09-01 (MISS-TfLens-20260901-02). The configured dev database was refusing
# connections. The agent ran `docker compose up -d db || docker compose up -d` — the
# service is named `postgres`, so the `||` fallback executed the BARE compose command and
# started every service, creating an application container and image the owner had to
# delete by hand. It then exported the connection-string variable to point the whole test
# suite at a different PostgreSQL and reported "689/689 pass" against it.
#
# Both halves are the same error. A verify run's entire product is trustworthy verdicts,
# and verdicts measured against a system nobody chose are not weaker evidence — they are
# evidence about a DIFFERENT system, reported under the checklist's name. The empty
# substitute database then produced RENDER-EMPTY on nine controls whose real cause was
# "no data", which is the plausible-wrong-number failure this framework exists to prevent,
# arriving inside the verifier itself.
#
# §1 was already strict about unasked-for FILES (tests/.artifacts/, guard-artifacts.sh) and
# silent about unasked-for INFRASTRUCTURE. A container, a volume and an image are exactly
# as much machine state as a stray directory. This hook is that rule, as a rule and not a
# paragraph (maintenance contract 3).
#
# REFUSES:
#   - `docker compose up` / `docker-compose up` with no service named
#   - any `|| docker compose up` fallback, which widens the command precisely when it failed
#   - `docker compose run|create`, `docker run`, `docker volume create` — creating, not starting
#   - an inline or exported connection-string variable in front of a test/run command
# ALLOWS: inside a *develop-end-to-end run only, one `docker run|create --name <app>-db …` (_develop-mode.md);
#   always: `docker start <name>`, `docker compose up <service>`, `docker compose start`,
#   `docker ps|logs|inspect`, and anything that is not one of the above.
#
# Wired in .claude/settings.json -> hooks.PreToolUse (matcher "Bash"); OpenCode via
# .opencode/plugin/techieflow.js. Exit 2 + stderr = block and feed the message back.
# Fails OPEN (exit 0) if python3 or parseable JSON is unavailable — a guard that cannot
# read its input must not stop the run.
#
# Tested by tests/regression/run.sh tf_013.

INPUT="$(cat)"
command -v python3 >/dev/null 2>&1 || exit 0

TF_HOOK_INPUT="$INPUT" python3 "$(dirname "${BASH_SOURCE[0]}")/tf_guard_deps.py"
exit $?
