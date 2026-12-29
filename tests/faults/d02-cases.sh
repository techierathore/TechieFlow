# tests/faults/d02-cases.sh — sourced by tests/faults/run.sh; the cases of 2 Dec 2026. Uses run.sh's ok/bad/$SCRATCH/$ROOT.

# --- one job for each system, one time zone (owner, 29 Dec 2026) ------------------------------------------------------------
# The pipeline had grown to five jobs on two systems, each suite in two time zones, and waited for three Macs GitHub did not
# have. Two jobs now: Linux and a stock Mac, each the same one command. Held here: neither job runs anything else or a part
# only, the Mac uses Apple's bash and is not started without a browser, "build" waits for both, and there is one zone.
_two_jobs() {   # <run-all.sh> <workflow file> -> "ok" or the reason it is refused
  python3 - "$1" "$2" <<'PY'
import re, sys
runner, wf = (open(p, encoding="utf-8").read() for p in sys.argv[1:3])
jobs = re.findall(r"^  ([a-z]+):$", wf.split("\njobs:\n", 1)[1], re.M)
if jobs != ["linux", "macos", "build"]:
    sys.exit(print("the jobs are " + ", ".join(jobs) + ", not linux, macos and build"))
for job, line in (("linux", "bash tests/run-all.sh"), ("macos", "/bin/bash tests/run-all.sh --need-browser")):
    part = re.search(r"\n  " + job + r":\n(.*?)(?=\n  [a-z]+:\n|\Z)", wf, re.S).group(1)
    if re.findall(r"run: (.*run-all\.sh.*)", part) != [line]:
        sys.exit(print(f"the {job} job does not run exactly: {line}"))
if "needs: [linux, macos]" not in wf or "continue-on-error" in wf or "matrix" in wf:
    sys.exit(print("build does not wait for both, or a job may fail unseen or run more than once"))
if re.findall(r"\bTZ=\S+", re.sub(r"(?m)^#.*$", "", runner)) != ['TZ="Asia/Kolkata"']:
    sys.exit(print("the build does not run in Asia/Kolkata alone"))
print("ok")
PY
}
two_jobs() {
  local d="$SCRATCH/two_jobs" out wf="$ROOT/.github/workflows/validate.yml" run="$ROOT/tests/run-all.sh" said=""
  mkdir -p "$d"; out="$(_two_jobs "$run" "$wf")"
  [[ "$out" == ok ]] && ok two_jobs_a "the pipeline is one job on Linux and one on a stock Mac with a browser, the same command as here, in one time zone; build waits for both" || bad two_jobs_a "${out:0:260}"
  sed 's/run-all.sh --need-browser/run-all.sh/' "$wf" > "$d/w.yml"; [[ "$(_two_jobs "$run" "$d/w.yml")" == "the macos job does not run exactly"* ]] || said="$said a Mac that may skip the browser cases passes;"
  sed 's/needs: \[linux, macos\]/needs: [linux]/' "$wf" > "$d/w.yml"; [[ "$(_two_jobs "$run" "$d/w.yml")" == "build does not wait"* ]] || said="$said a build that waits for Linux only passes;"
  sed 's/^export TZ=.*/&; TZ=UTC/' "$run" > "$d/r.sh"; [[ "$(_two_jobs "$d/r.sh" "$wf")" == "the build does not run in Asia/Kolkata alone" ]] || said="$said a second zone passes;"
  [[ -z "$said" ]] && ok two_jobs_b "control: a Mac without a browser, a build that waits for one system only and a second zone are each refused" || bad two_jobs_b "$said"
}

N30_CASES+=(two_jobs)
