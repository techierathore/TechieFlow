# tests/faults/n30-ci-cases.sh — sourced by tests/faults/run.sh. The pipeline's Linux job, run here (owner, 30 Nov 2026).
#
# Run 46336645125 (commit 6887f53) failed FR-89 and FR-90 on GitHub's Linux machine in both zones while both passed on
# WSL. Two things differ between the owner's WSL and a plain Linux machine, and each hid the fault on its own:
#  1. TMPDIR. GitHub's Linux machine sets none; WSL here has one (/tmp, from tf-run-env.sh). The success message of
#     run_env_29a held "$TMPDIR/…" inside a double-quoted string, so under `set -u` the faults suite stopped dead
#     wherever TMPDIR is unset, printed no FAIL line, and FR-89/FR-90, which run that case, failed with it.
#  2. The folder. This repository sits on a Windows drive (/mnt/c), so run_env_29 took its WSL branch and never ran the
#     lines of the plain-Linux branch at all; GitHub checks out to /home/runner/work, a Linux folder.
# The case below gives FR-89 and FR-90 both conditions on this machine: it copies what they run into the system temp
# folder (a Linux folder on WSL, /var/folders on a Mac) and runs their checks there with TMPDIR unset. Against the
# suite of 6887f53 it fails as GitHub's machine did; on the fixed suite it passes. The copy is removed afterwards.
# TF_REGRESSION_FAULTS=<folder> runs it against another tests/faults folder (the proof run of 30 Nov used 6887f53's).

ci_linux_30() {
  local base tmp copy faults out rc
  base="${TMPDIR:-/tmp}"; [[ "$base" == /mnt/[a-z]/* ]] && base=/tmp   # never a Windows drive: that is the WSL branch
  tmp="$(mktemp -d "$base/tf-ci-linux.XXXXXX")" || { bad ci_linux_30 "could not make a folder in the system temp folder"; return; }
  copy="$tmp/TechieFlow"; faults="${TF_REGRESSION_FAULTS:-$ROOT/tests/faults}"
  mkdir -p "$copy/.tfcore" "$copy/tests/requirements"
  cp -R "$UTILS" "$copy/.tfcore/utils"; cp -R "$HOOKS" "$copy/.tfcore/hooks"
  cp -R "$faults" "$copy/tests/faults"; cp "$ROOT/tests/requirements/checks.sh" "$copy/tests/requirements/"; cp "$ROOT/tests/cases.sh" "$copy/tests/"
  rm -rf "$copy/.tfcore/utils/__pycache__" "$copy/.tfcore/hooks/__pycache__"
  # FR-89 and FR-90 exactly as tests/requirements/run.sh calls them: no stdin, from the copy's root, TMPDIR unset
  out="$(cd "$copy" && env -u TMPDIR -u TF_REGRESSION_UTILS -u TF_REGRESSION_HOOKS -u TF_REGRESSION_FAULTS -u TF_CASE_QUEUE -u TF_CASE_DIR -u TF_RUN_RESULTS ROOT="$copy" \
    bash -c 'source tests/requirements/checks.sh; fr_89 && echo "FR-89 holds"; fr_90 && echo "FR-90 holds"' </dev/null 2>&1)"; rc=$?
  rm -rf "$tmp"
  grep -q '^FR-89 holds' <<<"$out" && grep -q '^FR-90 holds' <<<"$out" \
    && ok ci_linux_30 "FR-89 and FR-90 hold where the pipeline's Linux job runs them: a Linux folder, not the Windows drive, and no TMPDIR" \
    || bad ci_linux_30 "with no TMPDIR in a Linux folder: $(grep -v '^[[:space:]]*$' <<<"$out" | tail -2 | tr '\n' ' ' | cut -c1-240) (exit $rc)"
}

N30_CASES+=(ci_linux_30)
