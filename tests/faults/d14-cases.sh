# Drive the real release runner inside a disposable project. Only the app's checks are stand-ins.
# Positive comparison controls supply the same evidence as the runner, rather than a bare "pass".
realapp_test_proof() {
  printf '%s\n' 'ok   fixture — ran' '# full faults suite finished' '# all fault cases hold' > "$SCRATCH/proof.log"
  TEST_PROOF=(--faults-hash "$(python3 "$1" hash)" --faults-log "$SCRATCH/proof.log" --faults-exit 0)
}

realapp_named_14() {
  local out
  if out="$(python3 -B "$ROOT/tests/faults/real_app_cases.py" named "$SCRATCH/named" 2>&1)"; then
    ok realapp_named_14 "$out"
  else
    bad realapp_named_14 "$out"
  fi
}
N30_CASES+=(realapp_named_14)

realapp_skips_14() {
  local out
  if out="$(python3 -B "$ROOT/tests/faults/real_app_cases.py" skips "$SCRATCH/skips" 2>&1)"; then
    ok realapp_skips_14 "$out"
  else
    bad realapp_skips_14 "$out"
  fi
}
N30_CASES+=(realapp_skips_14)

realapp_mac_unchecked_14() {
  local out
  if out="$(python3 -B "$ROOT/tests/faults/real_app_cases.py" mac "$SCRATCH/mac" 2>&1)"; then
    ok realapp_mac_unchecked_14 "$out"
  else
    bad realapp_mac_unchecked_14 "$out"
  fi
}
N30_CASES+=(realapp_mac_unchecked_14)
