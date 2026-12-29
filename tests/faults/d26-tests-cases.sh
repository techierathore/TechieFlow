_ci26() {
  local k="$1" d="$SCRATCH/ci26$1" rc=0 verdict why
  mkdir -p "$d"; echo 'built 1.2.3 from src/lib with 1.2.3' >"$d/log"; : >"$d/check"
  [[ $k == a ]] || echo PASS >>"$d/check"
  [[ $k != b ]] || echo PASS >>"$d/check"
  [[ $k != c ]] || rc=1
  if [[ -n "${TF_OLD_PROJECT:-}" ]]; then
    # Exercise the saved judgement, with a dummy checker supplying its actual output and exit.
    why="$( (
      source "$TF_OLD_PROJECT/tests/faults/d25-fb-cases.sh"
      export CI26="$d" CI26_RC="$rc"
      mkdir -p "$d/tools"
      printf '%s\n' 'mkdir -p tests/.artifacts/ci-repro/x' 'cp "$CI26/log" tests/.artifacts/ci-repro/x/l' 'cat "$CI26/check"' 'exit "$CI26_RC"' >"$d/tools/tf-ci-repro.sh"
      UTILS="$d/tools"; tr_013
    ) )"
    echo "$why"; grep -q '^ok .*tr_013b' <<<"$why"; verdict=$?
  else
    why="$(_tr13_judge "$rc" "$d/check" "$d/log" 'built 1.2.3 from src/lib with 1.2.3')"; verdict=$?
    echo "$why"
  fi
  if [[ $k == d && $verdict == 0 || $k != d && $verdict == 1 ]]; then ok "ci_26$k" "checker decision"; else bad "ci_26$k" "wrong judgement"; fi
}
_ut26() {
  local k="$1"
  if python3 - "$SCRATCH/ut26$k" "$UTILS" "$k" <<'PY'
import os,sys,subprocess,json,time
from pathlib import Path
d,u,k=sys.argv[1:];u=Path(u);os.mkdir(d);os.chdir(d)
v=Path('tests/.artifacts/verify');v.mkdir(parents=True)
out=v/'tests.json';limits=v/'limits.txt'
Path('Fx.Tests.csproj').write_text('<Project Sdk="Microsoft.NET.Sdk"><PropertyGroup><IsTestProject>true</IsTestProject></PropertyGroup></Project>')
Path('dotnet').write_text('''#!/bin/bash
if [[ "$1" != test ]]; then echo 10.0.100; exit 0; fi
echo entered >> entered
if [[ $FX_MODE == sleep ]]; then sleep 15; fi
if [[ $FX_MODE == fail ]]; then echo "Failed REQ-FN-001 test"; echo 'Failed!'; exit 1; fi
echo "Passed Other [1 ms]"
echo "Passed!  - Failed: 0, Passed: 1, Skipped: 0, Total: 1"
''');Path('dotnet').chmod(0o700)
os.environ.update(PATH=d+':'+os.environ['PATH'],TF_LIMIT_BUILD='60',TF_LIMIT_UNITTESTS='60',TF_LIMITED='',HOME=d)
def call(*args):
 r=subprocess.run(args,text=True,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=35)
 print(r.returncode,r.stdout[:850])
 assert 'Traceback' not in r.stdout and 'No such file' not in r.stdout,'could not run'
 return r
def tests(*args):return call('bash',u/'tf-verify-tests.sh',*args,'--json-out',out)
def execute(mode):
 os.environ['FX_MODE']=mode
 r=tests('--no-browser','--target','Fx.Tests.csproj')
 assert Path('entered').exists(),'could not run: stand-in never reached'
 return r
if k=='i':
 r=call('bash','-c','source "$1"; tf_limited build -- bash -c "exit 124"; rc=$?; echo "command exit $rc"; exit $rc','timer',u/'tf-limit.sh')
 assert r.returncode==124 and 'STOPPED' not in r.stdout
 sys.exit()
if k in 'abcdef':
 out.write_text('{"run":"prior","complete":true,"reqs":{}}')
 step='unitTests' if k=='b' else 'build'
 os.environ['TF_LIMIT_'+step.upper()]='2'
 start=time.monotonic();r=execute('sleep');elapsed=time.monotonic()-start
 print('seconds',round(elapsed,2),'timer record',limits.read_text() if limits.exists() else 'none')
 assert 1.9<=elapsed<14 and limits.exists() and 'STOPPED '+step in limits.read_text(),'could not run: timer did not fire'
 assert r.returncode==124,'a step that ran out of time must exit 124'
 if k in 'ab':
  assert r.stdout.count('STOPPED')==1 and '2 s' in r.stdout
  data=json.loads(out.read_text());assert data.get('complete') is False and data['run'] in limits.read_text() and not data.get('reqs')
  sys.exit()
 if k in 'cde':
  data=json.loads(out.read_text())
  if k=='d':data.update(complete=True,reqs={'REQ-FN-001':{'result':'PASS'}})
  if k=='e':data=dict(run='prior',step='unitTests',complete=True,reqs={})
  out.write_text(json.dumps(data))
 os.environ['TF_LIMIT_BUILD']='60'
if k in 'fghj':
 r=execute('fail' if k=='h' else 'pass')
 assert r.returncode==0 and ('unit tests: FAIL' if k=='h' else 'unit tests: PASS') in r.stdout
 if k=='g':assert 'rows with a test: 0' in r.stdout
 if k=='j':
  rid=json.loads(out.read_text()).get('run','current')
  limits.write_text('time STOPPED build run=other step=unitTests\ntime STOPPED screens run='+rid+' step=screens\n')
if k in 'cdefj':
 Path('docs').mkdir();(v/'list.json').write_text(json.dumps(dict(app='Fx',phase=1,rows=[],screens=[],scope='all')))
 merge=call('bash',u/'tf-verify-tests.sh','--merge',out,'--json-out','merged.json')
 grade=call('python3',u/'tf-verify-verdict.py','Fx')
 if k in 'cde':
  assert merge.returncode and grade.returncode and not Path('merged.json').exists() and not (v/'verdicts.json').exists() and not Path('docs/.last-verify.json').exists()
  assert all(('another run' if k=='e' else 'STOPPED') in a.stdout for a in [merge,grade])
 else:assert not merge.returncode and not grade.returncode and (k=='j' or 'STOPPED' not in grade.stdout or not out.with_suffix('.json.attempt').exists())
PY
  then ok "ut_26$k" "unit step"; else bad "ut_26$k" "unit step"; fi
}
for _k in {a..d}; do eval "ci_26$_k() { _ci26 $_k; }"; N30_CASES+=("ci_26$_k"); done
for _k in {a..j}; do eval "ut_26$_k() { _ut26 $_k; }"; N30_CASES+=("ut_26$_k"); done
_rows26() {
  if python3 "$ROOT/tests/faults/real_app_cases.py" row "$1" "$SCRATCH/rows26$1"; then
    ok "rows_26$1" "named rows"
  else bad "rows_26$1" "named rows"; fi
}
for _k in {a..j}; do eval "rows_26$_k() { _rows26 $_k; }"; N30_CASES+=("rows_26$_k"); done
