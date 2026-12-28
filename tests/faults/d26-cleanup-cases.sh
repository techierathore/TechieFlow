_res26() {
  local name="$1" key="$2" msg rc
  msg="$(python3 - "$SCRATCH" "$UTILS" "$key" <<'PY'
import sys,os,subprocess,json,shutil,tempfile
from pathlib import Path
scratch,tools,k=sys.argv[1:]
d=Path(tempfile.mkdtemp(dir=scratch)).resolve()
assert d.is_relative_to(Path(scratch).resolve()), 'could not run'
proj=d/'ProbeDemo'; art=proj/'tests/.artifacts'; art.mkdir(parents=True)
os.chdir(proj)
roots=[d/'Support',d/'Preferences']
for r in roots: r.mkdir()
stub=d/'defaults'; stub.write_text('#!/bin/sh\necho called >> "$HOME/calls"\nexit 1\n');stub.chmod(0o700)
os.environ.update(HOME=str(d),PATH=str(d)+':'+os.environ['PATH'],TF_PROFILE_ROOTS=':'.join(map(str,roots)),
 TF_INSTALLED_APPS=str(d),TF_RUN_ID='run26',TF_HOOK_INPUT='{}')
assert shutil.which('defaults')==str(stub) and all(r.resolve().parent==d for r in roots),'could not run'
watch=Path(tools)/'tf-profile-watch.py'; ledger=art/'outside-writes.json'
def call(*args):
 return subprocess.run(args,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True)
def pw(*args):
 r=call('python3',watch,*args)
 assert not r.returncode, 'could not run: '+r.stdout
def check(*args):
 r=call('bash',Path(tools)/'tf-resources.sh','--root',proj,*args)
 print(args,r.returncode,r.stdout.strip())
 assert r.returncode in (0,1,2) and 'Traceback' not in r.stdout,'could not run'
 return r
p=roots[0]/'ProbeDemo-run26'; f=p/'data'
if k=='k': p.mkdir(); f.write_text('original')
pw('snapshot')
if k in 'in':
 p=roots[1]/'ProbeDemo.plist';p.write_text('frame')
elif k=='h':
 p.symlink_to(d/'target',target_is_directory=True);(d/'target').mkdir();(p/'file').write_text('keep')
elif k not in 'op':
 if k not in 'gkm' and 'def profile(' in watch.read_text():
  pw('create','--profile',p)
  # Stand-in app and process list: the watch itself creates, binds and seals.
  ps=d/'ps';ps.write_text('#!/bin/sh\necho "42 /dummy --profile '+str(p)+'"\n');ps.chmod(0o700)
  pw('bind','42','/dummy')
  if k=='l':ps.write_text(ps.read_text()+'echo "43 /dummy"\n')
 elif k!='k': p.mkdir()
 f.write_text('abc')
pw('check')
if (d/'ps').exists():(d/'ps').write_text('#!/bin/sh\nexit 0\n')
if k in 'gho':
 w=dict(path=str(p),new_folder=True)
 if k=='o':w['why']='failed restoration'
 ledger.write_text(json.dumps([w]))
if k=='p':ledger.write_text('{')
if k=='b':os.environ['TF_RUN_ID']='later'
if k in 'cd': f.rename(d/'old');f.write_text('abc' if k=='d' else 'xyz')
if k=='e':(p/'extra').touch()
if k=='f':f.write_text('xyz')
if k=='q':p.rename(d/'old');p.mkdir();(d/'old/data').rename(f)
if k=='a' and 'def profile(' in watch.read_text():
 # Use the real startup hook with a disposable ledger. The unchanged outside
 # profile would qualify for explicit cleanup, but never for automatic cleanup.
 dest=proj/'.tfcore/utils'
 shutil.copytree(tools,dest,ignore=shutil.ignore_patterns('__pycache__'))
 inside=proj/'disposable';inside.mkdir()
 assert not check('record','folder',str(inside)).returncode
 phase=call('bash',dest/'tf-phase.sh','start','framework-reset','ProbeDemo')
 print('startup',phase.returncode,'inside removed',not inside.exists(),'outside kept',f.exists())
 assert phase.returncode==0 and not inside.exists() and f.read_text()=='abc'
 assert check('stop-gate').returncode==2 and f.exists()
r=check('stop-gate' if k in 'jnopk' else 'cleanup')
if k=='a':
 assert not p.exists() and not r.returncode and not check('stop-gate').returncode
else:
 reasons=dict(b='earlier run',c='replaced',d='replaced',e='added',f='changed in place',g='no record',h='link',
 i='shared preferences',j='confirmed leftover',k='LEFT outside',l='ownership uncertain',m='no direct evidence',
 n='shared preferences',o='failed restoration',p='watch could not be read',q='replaced')
 if k not in 'op':assert p.exists(), 'outside entry deleted'
 assert reasons[k] in r.stdout and ledger.exists(),reasons[k]
 if k in 'jkop':assert r.returncode==2
 if k=='n':assert r.returncode==0
assert not (d/'calls').exists(),'defaults called'
PY
  )"; rc=$?
  echo "$msg"
  if [[ $rc == 0 ]]; then ok "$name" "disposable profile $key"; else bad "$name" "profile $key"; fi
}
for _k in {a..p}; do
  eval "res_26$_k() { _res26 res_26$_k $_k; }"
  N30_CASES+=("res_26$_k")
done
