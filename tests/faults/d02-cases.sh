# tests/faults/d02-cases.sh — sourced by tests/faults/run.sh; the cases of 2 Dec 2026. Uses run.sh's ok/bad/$SCRATCH/$ROOT.

# --- the pipeline ran every suite in two time zones, clock or no clock (owner, 2 Dec 2026) ---------------------------------
# Validate ran all fourteen suites in UTC and again in Asia/Kolkata, 33 minutes on Linux. The second zone is there for
# one fault only: a script that mixes local and UTC time. Now every suite runs in Asia/Kolkata, and the UTC pass
# leaves out the suites that read no clock: install-scripts, mirror, and requirements (which only runs the other
# suites again inside itself). The rule that keeps the list honest: a suite left out of the UTC pass may not name a
# script that reads the local clock (the list at the top of tests/regression/run.sh, kept complete by its case
# clock_readers) nor the date helper tf_date_from. Control: a list that leaves out a suite which does is refused.
_zone_once() {   # <workflow file> -> "ok <the list>" or the reason it is refused
  python3 - "$ROOT" "$1" <<'PY'
import os, re, sys
root, wf = sys.argv[1], open(sys.argv[2], encoding="utf-8").read()
steps = re.split(r"\n      - name: ", wf)
utc = [s for s in steps if "TZ: UTC" in s and "tests/*/run.sh" in s]
ist = [s for s in steps if "TZ: Asia/Kolkata" in s and "tests/*/run.sh" in s]
lists = [re.search(r'once="([^"]*)"', s) for s in utc]
if len(utc) != 2 or len(ist) != 2:
    sys.exit(print(f"expected a UTC and an Asia/Kolkata step in each of the two jobs, found {len(utc)} and {len(ist)}"))
if any('once="' in s for s in ist):
    sys.exit(print("the Asia/Kolkata pass leaves a suite out; it must run every suite"))
if not all(lists) or len({m.group(1) for m in lists}) != 1:
    sys.exit(print("the UTC pass has no list of suites to leave out, or the two jobs' lists differ"))
once = lists[0].group(1).split()
head = open(os.path.join(root, "tests", "regression", "run.sh"), encoding="utf-8").read().split("\nset -u", 1)[0]
clock = {os.path.basename(p) for p in re.findall(r"\.tfcore/[\w./-]+\.(?:sh|py|mjs)", head)} - {"tf-portable.sh"} | {"tf_date_from"}
for name in once:
    d = os.path.join(root, "tests", name)
    if not os.path.isfile(os.path.join(d, "run.sh")):
        sys.exit(print(f"{name} is left out of the UTC pass but is no suite"))
    if name == "requirements":   # it names scripts only to run the other suites' cases, each of which has its own UTC run
        continue
    text = "".join(open(os.path.join(d, f), encoding="utf-8", errors="replace").read() for f in sorted(os.listdir(d)) if f.endswith((".sh", ".py", ".mjs")))
    hit = sorted(c for c in clock if c in text)
    if hit:
        sys.exit(print(f"{name} is left out of the UTC pass but names {', '.join(hit)}, which reads the local clock"))
print("ok " + " ".join(sorted(once)))
PY
}
zone_once() {
  local d="$SCRATCH/zone" out bad_
  mkdir -p "$d"
  out="$(_zone_once "$ROOT/.github/workflows/validate.yml")"
  [[ "$out" == "ok install-scripts mirror requirements" ]] \
    && ok zone_once_a "the pipeline runs every suite in Asia/Kolkata, and in UTC all but three that read no clock: install-scripts, mirror, requirements" \
    || bad zone_once_a "${out:0:260}"
  sed 's/once=" install-scripts mirror requirements "/once=" install-scripts mirror requirements goal "/' "$ROOT/.github/workflows/validate.yml" > "$d/with-goal.yml"
  bad_="$(_zone_once "$d/with-goal.yml")"
  [[ "$bad_" == "goal is left out of the UTC pass but names tf-goal.sh"* ]] \
    && ok zone_once_b "control: leaving out of the UTC pass a suite that names a clock-reading script is refused, naming the suite and the script" \
    || bad zone_once_b "${bad_:0:260}"
}

N30_CASES+=(zone_once)
