# tests/faults/d02-cases.sh — sourced by tests/faults/run.sh; the cases of 2 Dec 2026. Uses run.sh's ok/bad/$SCRATCH/$ROOT.

# --- the pipeline ran every suite in two time zones, clock or no clock (owner, 2 Dec 2026) ---------------------------------
# Validate ran all fourteen suites in UTC and again in Asia/Kolkata, 33 minutes on Linux. The second zone is there for
# one fault only: a script that mixes local and UTC time. Now every suite runs in Asia/Kolkata, and the UTC pass
# leaves out the suites that read no clock: install-scripts, mirror, and requirements (which only runs the other
# suites again inside itself; since 29 Dec it reads their results). The list is ONCE in tests/run-all.sh, which both the
# pipeline and an agent run. The rule that keeps the list honest: a suite left out of the UTC pass may not name a
# script that reads the local clock (the list at the top of tests/regression/run.sh, kept complete by its case
# clock_readers) nor the date helper tf_date_from. Control: a list that leaves out a suite which does is refused.
_zone_once() {   # <run-all.sh> <workflow file> -> "ok <the list>" or the reason it is refused
  python3 - "$ROOT" "$1" "$2" <<'PY'
import os, re, sys
root, runner, wf = sys.argv[1], open(sys.argv[2], encoding="utf-8").read(), open(sys.argv[3], encoding="utf-8").read()
m, z = re.search(r'ONCE="([^"]*)"', runner), re.search(r'HOME_ZONE="([^"]*)"', runner)
if not m or z is None or z.group(1) != "Asia/Kolkata":
    sys.exit(print("tests/run-all.sh has no list of suites that run in one zone only, or its first zone is not Asia/Kolkata"))
for job in ("linux", "macos"):   # each system runs the one build script in both zones, and the check to require waits for all
    part = re.search(r"\n  " + job + r":\n(.*?)(?=\n  [a-z]+:\n|\Z)", wf, re.S)
    if not part or not re.search(r"zone: \[Asia/Kolkata, UTC\]", part.group(1)) or 'tests/run-all.sh --tz "$ZONE"' not in part.group(1):
        sys.exit(print(f"the {job} job does not run tests/run-all.sh in Asia/Kolkata and in UTC"))
if not re.search(r"needs: \[linux, macos, browser\]", wf) or "continue-on-error" in wf or "--need-browser" not in wf:
    sys.exit(print("no job waits for both systems and the browser cases, or the browser job may end green without a browser"))
once = [n for n in m.group(1).split() if not n.startswith("npm-")]
head = open(os.path.join(root, "tests", "regression", "run.sh"), encoding="utf-8").read().split("\nset -u", 1)[0]
clock = {os.path.basename(p) for p in re.findall(r"\.tfcore/[\w./-]+\.(?:sh|py|mjs)", head)} - {"tf-portable.sh"} | {"tf_date_from"}
for name in once:
    d = os.path.join(root, "tests", name)
    if not os.path.isfile(os.path.join(d, "run.sh")):
        sys.exit(print(f"{name} is left out of the UTC pass but is no suite"))
    if name == "requirements":   # it grades from the other suites' results; each of those has its own UTC run
        continue
    text = "".join(open(os.path.join(d, f), encoding="utf-8", errors="replace").read() for f in sorted(os.listdir(d)) if f.endswith((".sh", ".py", ".mjs")))
    hit = sorted(c for c in clock if c in text)
    if hit:
        sys.exit(print(f"{name} is left out of the UTC pass but names {', '.join(hit)}, which reads the local clock"))
print("ok " + " ".join(sorted(once)))
PY
}
zone_once() {
  local d="$SCRATCH/zone" out bad_ wf="$ROOT/.github/workflows/validate.yml"
  mkdir -p "$d"
  out="$(_zone_once "$ROOT/tests/run-all.sh" "$wf")"
  [[ "$out" == "ok install-scripts mirror requirements" ]] \
    && ok zone_once_a "the pipeline runs every suite in Asia/Kolkata on both systems, and in UTC all but three that read no clock: install-scripts, mirror, requirements" \
    || bad zone_once_a "${out:0:260}"
  sed 's/ONCE="install-scripts /ONCE="goal install-scripts /' "$ROOT/tests/run-all.sh" > "$d/with-goal.sh"
  bad_="$(_zone_once "$d/with-goal.sh" "$wf")"
  sed 's/zone: \[Asia\/Kolkata, UTC\]/zone: [UTC]/' "$wf" > "$d/one-zone.yml"
  [[ "$bad_" == "goal is left out of the UTC pass but names tf-goal.sh"* && "$(_zone_once "$ROOT/tests/run-all.sh" "$d/one-zone.yml")" == "the linux job does not run"* ]] \
    && ok zone_once_b "control: leaving out of the UTC pass a suite that names a clock-reading script is refused, naming both; so is a pipeline that runs one zone" \
    || bad zone_once_b "${bad_:0:260}"
}

N30_CASES+=(zone_once)
