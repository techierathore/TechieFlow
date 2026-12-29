# Drive the real release runner inside a disposable project. Only the app's checks are stand-ins.
# Positive comparison controls supply the same evidence as the runner, rather than a bare "pass".
realapp_test_proof() {
  printf '%s\n' 'ok   fixture — ran' '# full faults suite finished' '# all fault cases hold' > "$SCRATCH/proof.log"
  local h; h="$(python3 "$1" hash)"
  TEST_PROOF=(--faults-hash "$h" --faults-log "$SCRATCH/proof.log" --faults-exit 0 --framework "$h" "$h")
}
realapp_proved() {   # <file>: a record that this very framework was proved, so the set is only what a case names or changes
  python3 -B -c "import json,sys; sys.path.insert(0,sys.argv[1]+'/scripts'); import tf_real_app_set as s; json.dump({'framework':'x','apps':{},'base_date':'2026-12-12','base_rules':2,'base_files':s.files(sys.argv[1])}, open(sys.argv[2],'w'))" "$ROOT" "$1"
}
realapp_parts() {   # <folder> <old verdict files> -- <new verdict files>: TEST_PARTS, the lists and coverage reports two such runs leave
  TEST_PARTS=(); local x; while IFS= read -r x; do TEST_PARTS+=("$x"); done < <(cd "$1" && python3 -B "$ROOT/tests/faults/real_app_cases.py" parts "$@")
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
