# tests/faults/d01-cases.sh — sourced by tests/faults/run.sh; the cases of 1 Dec 2026. Each fails on the scripts of
# 30 Nov and passes now, with a control half. Uses run.sh's ok/bad/$SCRATCH/$UTILS/$ROOT.

# --- Chatur TF-058: the usage guide had no place for the owner's own test ------------------------------------------------
# The owner could not find the 24 parts of the Mac owner's test among the screen entries, a section of their own was
# "not in the template", and their words counted against the guide's budget. Now "Owner's test" is the template's first
# section, optional, once per system ("Owner's test (Mac)"), with a word limit of its own that the guide's budget does
# not count; its parts keep the entry rules. Controls: a heading the template does not have still fails, and so do a
# part with no "Expected:" line, a part over the entry maximum and a section over its own limit.
ug_058() {
  local d="$SCRATCH/ug058" g out base part n
  rm -rf "$d"; TF_FIXTURE_DIR="$d" python3 "$ROOT/tests/doc-check/make-fixtures.py" >/dev/null 2>&1
  g="$d/fx-good/docs/MyDiary-UsageGuide.md"; base="$d/base.md"; cp "$g" "$base"
  _ug() {   # <python that edits text t> -> the checker's FAIL lines for the guide
    python3 -c 'import sys
t = open(sys.argv[1], encoding="utf-8").read()
part = lambda i, words=20, exp=True: f"### Part {i}: a thing the owner does\n- **Sign in as:** 1\n- **Steps:** 1) Open the app 2) " + " ".join(["word"] * words) + ("\n- **Expected:** it works\n" if exp else "\n") + "- **Covers:** REQ-UI-001\n\n"
def own(name, parts): return t.replace("## Test users", f"## {name}\n\n" + parts + "## Test users", 1)
exec(sys.argv[3])
open(sys.argv[2], "w", encoding="utf-8").write(t)' "$base" "$g" "$1"
    python3 "$UTILS/tf-doc-check.py" --root "$d/fx-good" "$g" 2>&1 | grep '^FAIL' | tr '\n' '/'
  }
  # 1,200 words of walk-through on top of a guide filled to 150 words under its Small maximum (3,500)
  n="$(( 3350 - $(python3 -c 'import re,sys; print(len(re.findall(r"\S+", re.sub(r"```.*?```|<!--.*?-->", "", open(sys.argv[1], encoding="utf-8").read(), flags=re.S))))' "$base") ))"
  out="$(_ug "
six = ''.join(part(i, 90) for i in range(1, 7))
t = own(\"Owner's test (Mac)\", six); t = own('Owner\u2019s test (Windows)', six)
t = t.replace('## Known limitations\n', '## Known limitations\n\n- ' + ' '.join(['filler'] * $n) + '\n', 1)")"
  [[ -z "$out" ]] \
    && ok ug_058a "the owner's own test stands first in the usage guide, once per system, and its 1,200 words are not counted in the guide's budget" \
    || bad ug_058a "${out:0:400}"
  out="$(_ug "t = own('Mac owner notes', part(1))")"; part="$out"
  out="$(_ug "t = own(\"Owner's test\", part(1, 20, False) + part(2, 130))")"
  n="$(_ug "t = own(\"Owner's test\", ''.join(part(i, 100) for i in range(1, 34)))")"
  [[ "$part" == *'section "Mac owner notes" is not in the template'* && "$out" == *'entry "Part 1: a thing the owner does" has no "Expected:" line'* \
     && "$out" == *'entry "Part 2: a thing the owner does" is '*'maximum 120'* && "$n" == *"section \"Owner's test\" is "*'its own maximum is 3,600'* ]] \
    && ok ug_058b "control: a heading the template does not have still fails; a part with no Expected line, a part over 120 words and a section over its own 3,600 words fail" \
    || bad ug_058b "stranger: ${part:0:120} // parts: ${out:0:260} // long: ${n:0:160}"
}

# --- the standards scan read a variable a test SETS for the app it starts, and Windows' own folder, as settings ---------------
# Found on 1 Dec 2026 while listing what Chatur must change: tests/verify/installed-app.spec.ts starts the installed app
# through PowerShell with `$env:CHATUR_TEST_DATA='…'` (the app's own test-data switch) and finds it under
# `$env:LOCALAPPDATA`. The scan of 30 Nov counted both as "reads a setting from the environment": 8 of Chatur's 71
# findings, none of which a test could change. Control: a PowerShell read of a test setting still fails.
standards_01() {
  local d="$SCRATCH/std01" out rc
  rm -rf "$d"; mkdir -p "$d/tests/verify"
  printf '%s\n' 'const folder = ps("Join-Path $env:LOCALAPPDATA '"'"'Programs\\Fx'"'"'");' \
    'spawn("powershell.exe", ["-Command", `$env:FX_TEST_DATA='"'"'${data}'"'"'; $env:WEBVIEW2_USER_DATA_FOLDER = '"'"'${data}\\webview'"'"'; Start-Process fx.exe`]);' > "$d/tests/verify/installed.spec.ts"
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  [[ $rc -eq 0 ]] && ok standards_01a "a test that sets a variable for the app it starts, and names Windows' own LOCALAPPDATA folder, passes the standards scan" \
    || bad standards_01a "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
  printf '%s\n' '$base = $env:TEST_BASE_URL' 'if ($env:FX_MODE -eq "x") { }' > "$d/tests/verify/run.ps1"
  out="$(python3 "$UTILS/tf-standards-scan.py" --root "$d" 2>&1)"; rc=$?
  [[ $rc -eq 1 ]] && grep -q 'run.ps1:1 reads TEST_BASE_URL' <<<"$out" && grep -q 'run.ps1:2 reads FX_MODE' <<<"$out" && ! grep -q 'installed.spec.ts' <<<"$out" \
    && ok standards_01b "control: a PowerShell line that reads a test setting from the environment, or compares one, still fails with file and line" \
    || bad standards_01b "exit $rc: $(tr '\n' ' ' <<<"$out" | cut -c1-300)"
}

# --- TrStudio TF-013 by hand: `open …/TrStudio.app` typed by a run opened the app on the owner's own library --------------
# TrStudio's own usage guide gives that line, and the guard of 30 Nov let it through: the boot script passes the
# project's launch arguments, a typed `open` passed none. Now, in a project whose test settings name launch arguments
# (or mark them needed), the guard refuses a command that starts the project's own app without them: `open` on its
# .app, by name or bundle id, or the program inside the .app. Controls: with the arguments after --args it runs;
# another app, a reveal in Finder, and a project with no launch settings are left alone.
launch_01() {
  local d="$SCRATCH/launch01/TrFx" H r1 r2 r3; H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$SCRATCH/launch01"; mkdir -p "$d/tests/verify" "$d/.tfcore/.session"
  _l01() {  # <command> -> exit status of guard-run.sh in the fixture project
    python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}))' "$1" "$d" \
      | env -u TF_YOLO -u TF_PROJECT_DIR CLAUDE_PROJECT_DIR="$d" bash "$H/guard-run.sh" >/dev/null 2>&1; echo $?; }
  printf '{"Verify": {"Launch": {"NeedsArguments": true, "Arguments": "--library test-verify"}}}\n' > "$d/tests/verify/testsettings.json"
  r1="$(_l01 'open tests/.artifacts/build/bin/TrFx/debug/TrFx.app')$(_l01 'open -n -a TrFx')$(_l01 'open -b com.example.trfx --args -ApplePersistenceIgnoreState YES')$(_l01 '/Applications/TrFx.app/Contents/MacOS/TrFx')"
  r2="$(_l01 'open -n /Applications/TrFx.app --args --library test-verify')$(_l01 '/Applications/TrFx.app/Contents/MacOS/TrFx --library test-verify')$(_l01 'open -a Docker')$(_l01 'open -R /Applications/TrFx.app')$(_l01 'bash .tfcore/utils/tf-verify-boot.sh start --head maccatalyst')"
  printf '{"Verify": {"BaseUrl": "http://localhost:5099"}}\n' > "$d/tests/verify/testsettings.json"
  r3="$(_l01 'open /Applications/TrFx.app')"
  [[ "$r1" == 2222 ]] && ok launch_01a "a typed command that starts the project's own app without its launch arguments is refused: open on the .app, by name, by bundle id, and the program inside it" \
    || bad launch_01a "the four commands gave $r1 (want 2222)"
  [[ "$r2" == 00000 && "$r3" == 0 ]] && ok launch_01b "control: with the arguments it runs; another app, a reveal in Finder and the boot script are left alone; a project with no launch settings is not touched" \
    || bad launch_01b "with arguments, other app, reveal, boot gave $r2 (want 00000); no launch settings gave $r3 (want 0)"
}

# --- a write outside the project through a path held in a variable passed the guard (owner, 1 Dec 2026) -------------------
# For two hours on 1 Dec a run kept its working files in the session's temp folder: `S=/private/tmp/x; cp -R a $S/b;
# cmd > $S/out` passed, where the Write tool on the same path was refused. The guard read a word holding a variable as
# "not known". Now it follows what the command itself sets: NAME=value (export too), one variable built from
# another, and `for NAME in …`. Controls: a variable holding a path inside the project, one the command does not
# set, a variable that is only read, and /dev/null still pass.
var_01() {
  local d="$SCRATCH/var01/proj" H r1 r2; H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$SCRATCH/var01"; mkdir -p "$d/.tfcore/.session" "$d/tests/.artifacts/tmp"
  _v01() { python3 -c 'import json,sys; print(json.dumps({"tool_name":"Bash","cwd":sys.argv[2],"tool_input":{"command":sys.argv[1]}}))' "$1" "$d" \
      | env -u TF_YOLO -u TF_PROJECT_DIR CLAUDE_PROJECT_DIR="$d" bash "$H/guard-run.sh" >/dev/null 2>&1; echo $?; }
  r1="$(_v01 'S=/private/tmp/scratch && mkdir -p $S/base')$(_v01 'S=/private/tmp/scratch; ls > "$S/out.txt"')$(_v01 'export S=/var/outside; cp -R .tfcore/utils "${S}/utils-off"')"
  r1+="$(_v01 'A=/private/tmp; B=$A/deep; touch "$B/x"')$(_v01 'for f in /private/tmp/a /private/tmp/b; do echo x > "$f"; done')$(_v01 'S=tests/x; S=/private/tmp/y; rm -rf "$S"')"
  r2="$(_v01 'F=tests/.artifacts/tmp/d01; mkdir -p $F/out && ls > "$F/out/list.txt"')$(_v01 'mkdir -p "$d/bin"')$(_v01 'S=/private/tmp/scratch; cat "$S/out.txt"; ls $S')$(_v01 'N=/dev/null; ls > $N')"
  [[ "$r1" == 222222 ]] && ok var_01a "a shell command that writes outside the project through a variable it set is refused: mkdir, a redirect, cp after export, a variable built from another, a for loop, a second assignment" \
    || bad var_01a "the six commands gave $r1 (want 222222)"
  [[ "$r2" == 0000 ]] && ok var_01b "control: a variable holding a path inside the project, one the command does not set, one that is only read, and /dev/null pass" \
    || bad var_01b "the four commands gave $r2 (want 0000)"
}

# --- a framework script was edited while a suite run of the same session was still going (owner, 1 Dec 2026) ---------------
# The first full run of 1 Dec was spoiled that way: the suites' fixtures link to the live scripts. Now a Bash command
# naming a suite's run.sh marks the session, and while such a run is alive inside the project the guard refuses a
# write under .tfcore: by the Edit and Write tools, by perl -pi, a redirect, cp, and a program fed to python. Controls: a
# file elsewhere in the project, a read, another session, and the same edit once the run has ended.
suite_01() {
  local d="$SCRATCH/suite01/proj" H r1 r2 r3 pid i=0; H="${TF_REGRESSION_HOOKS:-$(dirname "$UTILS")/hooks}"
  rm -rf "$SCRATCH/suite01"; mkdir -p "$d/.tfcore/.session" "$d/.tfcore/utils" "$d/tests/fx" "$d/docs"
  printf '#!/usr/bin/env bash\nsleep 97\n' > "$d/tests/fx/run.sh"   # not 120: tests/goal reads any `sleep 120` as its own leftover
  _s01() {  # <session> <tool> <command or path> -> exit status of guard-run.sh in the fixture project
    python3 -c 'import json,sys; s,t,x,r=sys.argv[1:5]; ti={"command":x} if t=="Bash" else {"file_path":r+"/"+x,"content":"x","old_string":"a","new_string":"b"}; print(json.dumps({"session_id":s,"tool_name":t,"cwd":r,"tool_input":ti}))' "$1" "$2" "$3" "$d" \
      | env -u TF_YOLO -u TF_PROJECT_DIR CLAUDE_PROJECT_DIR="$d" bash "$H/guard-run.sh" >/dev/null 2>&1; echo $?; }
  r1="$(_s01 s1 Bash '/bin/bash tests/fx/run.sh > tests/out.txt 2>&1')"          # the launch itself is let through, and marks the session
  ( cd "$d" && exec bash tests/fx/run.sh ) >/dev/null 2>&1 & pid=$!
  until ps -o command= -p "$pid" 2>/dev/null | grep -q 'tests/fx/run.sh' || [[ $i -ge 30 ]]; do sleep 0.1; i=$((i+1)); done
  r1+="$(_s01 s1 Edit .tfcore/utils/tf-x.sh)$(_s01 s1 Write .tfcore/hooks/g.py)$(_s01 s1 Bash "perl -pi -e 's/a/b/' .tfcore/utils/tf-x.sh")$(_s01 s1 Bash 'echo x >> .tfcore/utils/tf-x.sh')"
  r1+="$(_s01 s1 Bash 'P=.tfcore/utils; cp docs/a.sh $P/tf-x.sh')$(_s01 s1 Bash "python3 -c \"p='.tfcore/utils/tf-x.sh'; s=open(p).read(); open(p,'w').write(s)\"")"
  r2="$(_s01 s1 Edit docs/CHANGELOG.md)$(_s01 s1 Bash 'cat .tfcore/utils/tf-x.sh; grep -c x .tfcore/utils/tf-x.sh')$(_s01 s1 Write .tfcore/.session/note.json)$(_s01 s2 Edit .tfcore/utils/tf-x.sh)"
  pkill -P "$pid" 2>/dev/null; kill "$pid" 2>/dev/null; wait "$pid" 2>/dev/null   # its sleep too: nothing is left running
  python3 -c 'import os,sys,time; [os.utime(os.path.join(sys.argv[1], n), (time.time()-60,)*2) for n in os.listdir(sys.argv[1])]' "$d/.tfcore/.session/suite-run" 2>/dev/null
  r3="$(_s01 s1 Edit .tfcore/utils/tf-x.sh)$([[ -n "$(ls "$d/.tfcore/.session/suite-run" 2>/dev/null)" ]] && echo kept || echo gone)"
  [[ "$r1" == 0222222 ]] && ok suite_01a "while a suite run this session started is going, a write under .tfcore is refused: the Edit and Write tools, perl -pi, a redirect, cp through a variable, a program fed to python" \
    || bad suite_01a "the launch and the six writes gave $r1 (want 0222222)"
  [[ "$r2" == 0000 && "$r3" == 0gone ]] && ok suite_01b "control: a document, a read, the session folder and another session pass; once the run has ended the same edit passes and the mark is gone" \
    || bad suite_01b "document, read, session folder, other session gave $r2 (want 0000); after the run ended $r3 (want 0gone)"
}

N30_CASES+=(ug_058 standards_01 launch_01 var_01 suite_01)
