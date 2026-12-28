_guard26() {
  local n="guard_26$1" d="$SCRATCH/guard26$1" rc
  if [[ "$1" = k ]]; then
    if _compile_guard_patterns; then ok "$n" "patterns compiled"; else bad "$n" "pattern rejected"; fi
    return
  fi
  python3 - "$d" "$HOOKS" "$1" <<'PY'
import sys,subprocess,os,json,shutil,pathlib
d,h,k=sys.argv[1:];os.makedirs(d);os.chdir(d)
hook=pathlib.Path(h)/'guard-run.sh'
cmd='python3 .tfcore/utils/tf-testsettings.py set-local '
cases={'a':'Verify:Login:Path "{{Placeholder:Name}}"','b':'Verify:Login:Path "Host=dummy;Pass'+'word=dummy"',
'c':'Verify:BootWaitSeconds 200','d':'Verify:Db:Server dummy'}
def check(body,want,why=''):
 r=subprocess.run(['bash',hook],input=body,capture_output=True,text=True,env=dict(os.environ,CLAUDE_PROJECT_DIR=d))
 print('exit',r.returncode,why)
 assert r.returncode==want and why in r.stderr
def payload(s):return json.dumps(dict(tool_input=dict(command=s)))
if k in cases:check(payload(cmd+cases[k]),0 if k=='c' else 2)
elif k=='e':
 check(payload("cat <<'EOF'\nit's fine\nEOF"),0)
 check(payload("python3 -c 'print(2)'"),0)
elif k in 'fg':check('' if k=='f' else '{',2,'could not be checked')
else:
 shutil.copy(hook,'.');hook=pathlib.Path(d)/hook.name
 for body in {'h':[None],'i':['raise SystemExit(1)'],'j':['','print(\"odd\")']}[k]:
  if body is not None:pathlib.Path('tf_guard.py').write_text(body)
  check(payload('echo ok'),2,dict(h='checker missing',i='checker crashed',j='no clear answer')[k])
PY
  rc=$?
  if [[ $rc == 0 ]]; then ok "$n" "hook result"; else bad "$n" "unexpected guard result"; fi
}
for _k in {a..k}; do
  eval "guard_26$_k() { _guard26 $_k; }"
  N30_CASES+=("guard_26$_k")
done
