# *maintain-framework (owner, 2026-12-25; MISS-TechieFlow-20261225-01): the command exists in both
# tools, stops in an app, and changes a document the owner reviews only after the owner's yes.

_mf() { (cd "$1" && shift && python3 "$UTILS/tf-maintain.py" "$@"); }

maintain_25() {
  local d="$SCRATCH/mf25" app fw f out n
  rm -rf "$d"; mkdir -p "$d"
  # a — both tools: the task, its byte copy, the persona line in both copies, the OpenCode entry
  n=0
  [[ -f "$TASKS/maintain-framework.md" ]] || { n=1; note "no .tfcore/tasks/maintain-framework.md"; }
  cmp -s "$TASKS/maintain-framework.md" "$ROOT/.claude/commands/TechieFlow/tasks/maintain-framework.md" || { n=1; note "the Claude Code copy differs or is missing"; }
  for f in "$ROOT/.tfcore/agents/flow-master.md" "$ROOT/.claude/commands/TechieFlow/agents/flow-master.md"; do
    grep -q '^| `\*maintain-framework {kind} {change}`.*`maintain-framework.md` |$' "$f" || { n=1; note "no command line in $f"; }
  done
  grep -q '"template": "{file:./.tfcore/tasks/maintain-framework.md}"' "$ROOT/opencode.jsonc" || { n=1; note "no opencode.jsonc entry"; }
  [[ $n -eq 0 ]] && ok maintain_25a "the command is in both tools: task, Claude Code copy, flow-master line in both copies, opencode.jsonc" \
                 || bad maintain_25a "the command is missing from a tool"
  # b — in an app it stops at once, names the app commands, and makes nothing
  app="$d/app"; mkdir -p "$app/.tfcore/.session" "$app/docs"
  out="$(_mf "$app" where 2>&1)"; n=$?
  local st; _mf "$app" start feature "x" >/dev/null 2>&1; st=$?
  head -12 "$TASKS/maintain-framework.md" | grep -qF '`M where`' || { n=99; note "the task does not open with the app check"; }
  [[ $n -eq 3 && $st -eq 3 ]] && grep -q '\*amend-docs' <<<"$out" && grep -q '\*build-phase' <<<"$out" && grep -q '\*triage-and-fix' <<<"$out" && [[ ! -e "$app/tests" ]] \
    && ok maintain_25b "in an app the command stops at once, names *amend-docs, *build-phase and *triage-and-fix, and writes nothing" \
    || bad maintain_25b "the app check did not stop (where $n, start $st): $out"
  # c — a reviewed document changes only after the owner's yes, and only to the approved text
  fw="$d/fw"; mkdir -p "$fw/scripts" "$fw/tests/mirror" "$fw/docs" "$fw/.tfcore/.session"
  touch "$fw/scaffold-greenfield.sh" "$fw/update-framework.sh" "$fw/scripts/install.mjs" "$fw/tests/mirror/run.sh"
  printf '# Old README\n' > "$fw/README.md"; printf 'How\n' > "$fw/docs/TechieFlow-How-It-Works.md"
  printf '{"cmd":"framework-reset","app":"TechieFlow","started":"2026-12-25T10:00:00Z"}\n' > "$fw/.tfcore/.session/phase.json"
  n=0
  _mf "$fw" start documents "rewrite the readme" --folder run >/dev/null 2>&1 || { n=1; note "start failed in the framework repo"; }
  printf 'Files: `README.md`\n' > "$fw/run/proposal.md"
  _mf "$fw" propose run >/dev/null 2>&1 && { n=1; note "a proposal without the README's full text was accepted"; }
  mkdir -p "$fw/run/proposed"; printf '# New README\n' > "$fw/run/proposed/README.md"
  _mf "$fw" propose run >/dev/null 2>&1 || { n=1; note "a complete proposal was refused"; }
  _mf "$fw" apply run >/dev/null 2>&1 && { n=1; note "apply ran before the owner's yes"; }
  grep -q 'Old README' "$fw/README.md" || { n=1; note "the README changed before the yes"; }
  printf '# Edited by hand\n' > "$fw/README.md"
  _mf "$fw" check run >/dev/null 2>&1 && { n=1; note "the closing check passed a README changed before the yes"; }
  printf '# Old README\n' > "$fw/README.md"
  (export TF_YOLO=1; _mf "$fw" approve run "yes" >/dev/null 2>&1) && { n=1; note "an unattended run approved its own proposal"; }
  _mf "$fw" approve run "" >/dev/null 2>&1 && { n=1; note "an empty yes was accepted"; }
  _mf "$fw" approve run "yes, apply it" >/dev/null 2>&1 || { n=1; note "the owner's yes was refused"; }
  _mf "$fw" apply run >/dev/null 2>&1 || { n=1; note "apply refused after the yes"; }
  cmp -s "$fw/README.md" "$fw/run/proposed/README.md" || { n=1; note "the applied README is not the approved text"; }
  _mf "$fw" check run >/dev/null 2>&1 || { n=1; note "the closing check refused the approved change"; }
  printf 'extra\n' >> "$fw/README.md"
  _mf "$fw" check run >/dev/null 2>&1 && { n=1; note "the closing check passed a README that differs from the approved text"; }
  printf 'changed\n' >> "$fw/docs/TechieFlow-How-It-Works.md"
  out="$(_mf "$fw" check run 2>&1)"; grep -q 'How-It-Works.md changed without' <<<"$out" || { n=1; note "an unproposed reviewed document passed: $out"; }
  [[ $n -eq 0 ]] && ok maintain_25c "a reviewed document changes only after the owner's yes, only to the approved text; an unattended run stops at its proposal" \
                 || bad maintain_25c "a reviewed document could change without the owner's yes"
}
N30_CASES+=(maintain_25)
