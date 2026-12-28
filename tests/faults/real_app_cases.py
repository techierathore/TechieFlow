"""End-to-end release checker cases. No application, browser or shared stamp is used."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]


def put(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


def fixture(d):
    scripts = d / "scripts"
    put(scripts / "real-app/Fx.json", '{"phases":["1"]}')
    for name in ("tf-real-app-check.sh", "tf-real-app.py", "tf_real_app_set.py"):
        shutil.copyfile(ROOT / "scripts" / name, scripts / name)
    utils = d / ".tfcore/utils"
    utils.mkdir(parents=True)
    for name in ("tf-clean.sh", "tf-limit.sh", "tf-portable.sh"):
        shutil.copyfile(ROOT / ".tfcore/utils" / name, utils / name)
    app = d / "source"
    (app / "docs").mkdir(parents=True)
    u = app / ".tfcore/utils"
    put(u / "tf-verify-list.sh", """mkdir -p tests/.artifacts/verify
echo '{"screens":[{"name":"Board","route":"/board","rows":["R"]}]}' > tests/.artifacts/verify/list.json
""")
    put(u / "tf-verify-boot.sh", 'echo "BOOTED test url=http://localhost:5555"\n')
    put(u / "tf-verify-screens.sh", """echo '{"screens":[{"name":"Board","render":"OK"}]}' > tests/.artifacts/verify/screens.json\n""")
    for name in ("tf-verify-tests.sh", "tf-assets.sh", "tf-clean.sh"):
        put(u / name, "exit 0\n")
    put(u / "tf-verify-verdict.sh", """v=PASS
if [ -f new ] && [ -f fail ]; then v=FAIL; fi
printf '{"phase":1,"rows":[{"id":"R","verdict":"%s"}]}' "$v" > tests/.artifacts/verify/verdicts.json
""")
    put(d / "update-framework.sh", 'touch "$1/new"\n')
    return d / "tests/.artifacts/real-app", scripts / "real-app/last-check.json"


def run(d, *args):
    env = dict(os.environ, TF_REAL_APP_STAMP=str(d / "scripts/real-app/last-check.json"))
    return subprocess.run(args, cwd=d, env=env, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)


def check(d, *args):
    return run(d, "bash", "scripts/tf-real-app-check.sh", "Fx", "--from", str(d / "source"), *args)


def files(path):
    return {str(p.relative_to(path)): p.read_bytes() for p in path.rglob("*") if p.is_file()}


def named(d):
    errors = []
    for fail in (False, True):
        root = d / ("bad" if fail else "good")
        art, stamp = fixture(root)
        put(stamp, '{"framework":"previous","apps":{}}\n')
        put(art / "Fx-run/result.md", "600 earlier rows")
        put(art / "Fx-run.set.json", "earlier scope")
        if fail:
            put(root / "source/fail", "yes")
        original, evidence = stamp.read_bytes(), files(art)
        result = check(root, "--phase", "1")
        assert result.returncode == int(fail), result.stdout[-500:]
        if stamp.read_bytes() != original or any(files(art).get(k) != v for k, v in evidence.items()):
            errors.append(f"{'failing' if fail else 'passing'} run: stamp changed={stamp.read_bytes() != original}, "
                          f"old evidence changed={any(files(art).get(k) != v for k, v in evidence.items())}")
        reports = list(art.glob("named/**/result.json"))
        if len(reports) != 1 or json.loads(reports[0].read_text())["stops"] != (["R"] if fail else []):
            errors.append("no separate diagnostic result")
    assert not errors, "; ".join(errors)
    print("passing and failing named checks preserve stamp and comparison files byte for byte")


def skips(d):
    errors = []
    for mode, flags in (("full", ["--full"]), ("affected", ["--changed", "tf-assets.sh"])):
        root = d / mode
        art, stamp = fixture(root)
        suite = root / "tests/faults/run.sh"
        put(suite, """echo 'ok   ordinary — ran'
echo 'skipped: required — needs playwright'
echo '# 1 case(s) skipped, counted as skipped and not as passed: required'
echo '# full faults suite finished'
echo '# all fault cases hold'
""")
        result = check(root, *flags)
        status = run(root, "python3", "scripts/tf-real-app.py", "stamp-ok")
        if result.returncode != 1 or status.returncode != 1 or "1 required cases skipped" not in status.stdout:
            errors.append(f"{mode}: exit={result.returncode}, stamp-ok={status.returncode}: {status.stdout.strip()}")
    assert not errors, "; ".join(errors)
    # A second proof may complete the same comparison, but must never replace it or approve another version.
    old = json.loads(stamp.read_text())
    rec = old["apps"]["Fx"]
    rec.pop("faults_proof")
    rec["faults"] = "pass"  # legacy record: no execution counts
    rec["date"] = "2026-12-12"
    put(stamp, json.dumps(old))
    assert run(root, "python3", "scripts/tf-real-app.py", "stamp-ok").returncode == 1
    put(suite, "echo 'ok   ordinary — ran'\necho '# full faults suite finished'\necho '# all fault cases hold'\n")
    evidence = files(art / "Fx-run")
    result = check(root, "--faults-only")
    assert result.returncode == 0, result.stdout
    after = json.loads(stamp.read_text())["apps"]["Fx"]
    proof = after.pop("faults_proof")
    assert after == rec and proof["passed"] == 1 and proof["skipped"] == 0
    assert files(art / "Fx-run") == evidence
    status = run(root, "python3", "scripts/tf-real-app.py", "stamp-ok")
    assert status.returncode == 0 and "2026-12-12" in status.stdout and "1 passed" in status.stdout, status.stdout
    put(root / ".tfcore/utils/changed", "different")
    before = stamp.read_bytes()
    assert check(root, "--faults-only").returncode != 0 and stamp.read_bytes() == before
    print("full and affected refuse skips; a fresh complete suite supplements only the same comparison")


def board(d):
    art, _ = fixture(d)
    put(d / "scripts/real-app/Fx.json", json.dumps({
        "phases": ["1", "2"], "mac_boot": ["--test"], "web_fresh_save": "mkdir -p {dest}"
    }))
    # Select the Mac branch even on Linux. Boot records the exact files it sees, without an app or driver.
    put(d / "bin/uname", "#!/bin/sh\necho Darwin\n")
    (d / "bin/uname").chmod(0o755)
    os.environ["PATH"] = str(d / "bin") + os.pathsep + os.environ["PATH"]
    u = d / "source/.tfcore/utils"
    with (u / "tf-verify-list.sh").open("a") as f:
        f.write('echo "$4" > phase\n')
    put(u / "tf-verify-boot.sh", """v=tests/.artifacts/verify/fixtures
if [ "$1" = start ]; then
  phase="$(cat phase)"
  if [ "$2" = --head ]; then
    cp -R "$v" "seen-$phase"
  else
    mkdir -p "$v/project/docs"
    echo "phase $phase" > "$v/project/docs/Seed-Checklist.md"
  fi
  echo "BOOTED test url=http://localhost:5555"
fi
""")
    with (u / "tf-verify-screens.sh").open("a") as f:
        f.write("""if [ "$1" = --list ]; then
  printf 'REQ-NFR-105\\nREQ-NFR-106\\n' > tests/.artifacts/verify/fixtures/project/docs/Seed-P3-Checklist.md
fi
""")
    result = check(d, "--phase", "1", "--phase", "2", "--only-old")
    assert result.returncode == 0, result.stdout[-600:]
    failures = []
    for phase in (1, 2):
        seen, = art.rglob(f"seen-{phase}")
        got = files(seen)
        if got != {"project/docs/Seed-Checklist.md": f"phase {phase}\n".encode()}:
            failures.append(f"cycle {phase}: files={list(got)}, extra rows={got.get('project/docs/Seed-P3-Checklist.md')}")
    assert not failures, "; ".join(failures)
    print("two real save/restore cycles: Mac boot sees exactly the original board; no nesting or workspace rows")


def mac(d):
    # The failed Chatur run wrote ERROR for every screen on both versions. No
    # passing row regressed. Replay the JSON contract without driving a device.
    _, stamp = fixture(d)
    py = ("python3", "-B", "scripts/tf-real-app.py")
    put(stamp, "previous approval")
    put(d / "set.json", json.dumps({"mode": "named", "heads": {"mac": ["2"]}}))
    put(d / "list.json", '{"screens":[{"name":"Board"}]}')
    verdict = '{"phase":2,"rows":[{"id":"R","verdict":"RENDER-FAIL","gate":"render"}]}'
    for side in ("old", "new"):
        put(d / f"{side}-mac-p2-verdicts.json", verdict)
    screen, cov = "new-mac-p2-screens.json", "new-mac-p2-coverage.json"
    compare = (*py, "compare", "Fx", "--old", "old-mac-p2-verdicts.json", "--new",
               "new-mac-p2-verdicts.json", "--set", "set.json", "--write")
    failed = {"login": {"driven": False}, "start_check": {"open_screen": True, "opened": 0},
              "screens": [{"name": "Board", "graded_on": "mac", "render": "ERROR"}]}
    put(d / screen, json.dumps(failed))
    assert run(d, *py, "coverage", "list.json", screen, "--head", "mac", "--out", cov).returncode == 0
    result = run(d, *compare, "--coverage", cov, "--mac-login", screen)
    assert result.returncode == 1 and "CLEAN:" not in result.stdout and "Mac side was not checked" in result.stdout, result.stdout
    assert json.loads((d / cov).read_text())["ungraded"][0]["screen"] == "Board"
    assert json.loads((d / "result.json").read_text())["ungraded"] == 1

    # An old coverage file can say there are no gaps. Check the actual Mac
    # evidence in compare too.
    put(d / cov, '{"head":"mac","ungraded":[]}')
    signed = {"driven": True}
    reached = {"name": "Board", "graded_on": "mac", "mac_opened": True, "render": "ERROR"}
    measured = {"login": signed, "start_check": {"open_screen": True, "passed": False, "opened": 1},
                "screens": [reached]}
    fallback = {"login": {"driven": True, "already": True},
                "start_check": {"open_screen": False, "passed": True, "screen": "Setup", "info": "one web grade"},
                "screens": [{"name": "Setup", "start_check": True, "render": "OK"},
                            {"name": "Board", "graded_on": "web", "render": "OK"}]}
    for evidence in (failed, dict(failed, login=signed), dict(measured, login={"driven": False}),
                     dict(fallback, screens=fallback["screens"][1:], start_check={"open_screen": False, "passed": False}),
                     {"login": signed, "screens": []}, None):
        if evidence:
            put(d / screen, json.dumps(evidence))
        result = run(d, *compare, "--coverage", cov, *(("--mac-login", screen) if evidence else ()))
        assert result.returncode == 1 and "Mac side was not checked" in result.stdout and "CLEAN:" not in result.stdout, result.stdout
    for evidence in (measured, fallback):
        put(d / screen, json.dumps(evidence))
        assert run(d, *py, "coverage", "list.json", screen, "--head", "mac", "--out", cov).returncode == 0
        result = run(d, *compare, "--coverage", cov, "--mac-login", screen)
        assert result.returncode == 0 and "CLEAN:" in result.stdout, result.stdout
    assert stamp.read_text() == "previous approval"
    # A good phase cannot certify another phase, even with passing faults
    # evidence and a check that would previously have stamped the release.
    put(d / "set.json", '{"mode":"full","heads":{"mac":["1","2"]}}')
    put(d / "new-mac-p1-screens.json", json.dumps(measured))
    put(d / "proof.log", "ok   control\n# full faults suite finished\n# all fault cases hold\n")
    proof = ("--faults-log", "proof.log", "--faults-exit", "0", "--faults-hash", run(d, *py, "hash").stdout.strip())
    for evidence in (None, failed, fallback):
        if evidence:
            put(d / screen, json.dumps(evidence))
        result = run(d, *compare, *proof, "--mac-login", "new-mac-p1-screens.json", *([screen] if evidence else []))
        expected = 0 if evidence == fallback else 1
        assert result.returncode == run(d, *py, "stamp-ok").returncode == expected, result.stdout
        assert ("Mac side was not checked in phase 2" in result.stdout) == bool(expected), result.stdout
    print("failed login, zero openings and missing results stop CLEAN; measured differences and a real first screen count")


def planned(d):
    cases=[("ProjectA",4,["REQ-FN-116","REQ-FN-121","REQ-RAG-022","REQ-UI-177"]),
           ("Chatur",3,["REQ-UI-079"]),("TrStudio",6,["REQ-FN-171"])]
    for app,phase,ids in cases:
        root=d/app
        art,stamp=fixture(root)
        mac=app=="TrStudio"
        put(root/f"scripts/real-app/{app}.json",json.dumps({"mac_boot":["dummy"]} if mac else {}))
        tools=root/"source/.tfcore/utils"
        listing=dict(rows=[dict(id=i) for i in ids],screens=[dict(name="Board",rows=ids,route="/board")])
        put(tools/"tf-verify-list.sh","mkdir -p tests/.artifacts/verify\necho '"+json.dumps(listing)+"' > tests/.artifacts/verify/list.json\n")
        put(tools/"tf-verify-verdict.sh","echo '"+json.dumps(dict(phase=phase,rows=[dict(id=i,verdict="PASS") for i in ids]))+"' > tests/.artifacts/verify/verdicts.json\n")
        put(tools/"tf-verify-screens.sh",'''while [[ $# -gt 0 && $1 != --shots-dir ]]; do shift; done
mkdir -p "$2"; echo image > "$2/board.png"
printf '{"screens":[{"name":"Board","render":"OK","widths":[{"screenshot":"%s/board.png"}]}]}' "$2" > tests/.artifacts/verify/screens.json
''')
        args=["bash","scripts/tf-real-app-check.sh",app,"--phase",str(phase),*(["--head","mac"] if mac else []),"--rows",*ids]
        print("fixture:"," ".join(args))
        r=run(root,*args,"--from",str(root/"source"))
        print(r.stdout[-500:])
        assert r.returncode==(4 if mac else 0) and not stamp.exists()
        data=json.loads(next(art.rglob("rows.json")).read_text())
        assert [x["id"] for x in data]==ids and all(x["screenshot"] and x["app"]==app for x in data)


def row_case(k,d):
    # Use the old fixture and both old project scripts for the existing-option control.
    import runpy
    old=os.getenv("TF_OLD_PROJECT")
    if k=="j":
        base=Path(old) if old else ROOT
        api=runpy.run_path(str(base/"tests/faults/real_app_cases.py"))
        api["fixture"].__globals__["ROOT"]=ROOT
        api["fixture"](d)
        for file in ("tf-real-app-check.sh","tf-real-app.py"):
            shutil.copyfile(base/"scripts"/file,d/"scripts"/file)
        put(d/"tests/faults/run.sh","echo 'skipped: dummy — needs fixture'\necho '# full faults suite finished'\n")
        # A controlled stop before any release decision.
        put(d/"source/.tfcore/utils/tf-verify-list.sh","exit 2\n")
        put(d/"source/.tfcore/utils/tf-assets.sh","exit 0\n")
        r=api["check"](d,"--affected")
        print(r.stdout[-600:])
        assert "The set this proof covers" in r.stdout and not (d/"scripts/real-app/last-check.json").exists()
        return
    art,stamp=fixture(d)
    if k=="a":
        for opt in ("--affected","--full"):
            r=check(d,"--phase","1","--rows","R",opt)
            assert r.returncode==2 and len(r.stdout.splitlines())==1,r.stdout
        return
    if k in "bi":
        if k=="b":
            planned(d/"planned")
        put(d/"source/.tfcore/utils/tf-verify-list.sh",'''mkdir -p tests/.artifacts/verify
echo '{"rows":[{"id":"R"}],"screens":[{"name":"Board","route":"/board","rows":["R"]}]}' > tests/.artifacts/verify/list.json
''')
        put(d/"source/.tfcore/utils/tf-verify-screens.sh",'''while [[ $# -gt 0 && $1 != --shots-dir ]]; do shift; done
mkdir -p "$2"; echo image > "$2/board.png"
printf '{"screens":[{"name":"Board","render":"OK","widths":[{"screenshot":"%s/board.png"}]}]}' "$2" > tests/.artifacts/verify/screens.json
''')
        r=check(d,"--phase","1","--rows","R" if k=="b" else "MISSING")
        print(r.stdout[-800:])
        assert r.returncode==(0 if k=="b" else 2) and ("passed" if k=="b" else "MISSING") in r.stdout
        assert not stamp.exists()
        return
    for exact in ([False,True] if k=="h" else [False]):
        head,rid,app=("mac","REQ-FN-171","TrStudio") if k=="h" else ("web","R","Fx")
        out=d/"named"/"current"/"output"
        prefix="new-"+("mac-" if head=="mac" else "")+"p1"
        shot=out/head/"board.png" if k!="f" else d/"other"/head/"board.png"
        put(shot,"fixture")
        if k=="e":os.utime(shot,(1,1))
        put(out/"selection.json",json.dumps(dict(screens=[dict(name="Board",rows=[rid])])))
        screen=dict(name="Board",render="OK",widths=[dict(screenshot=str(shot))])
        if exact:screen["prompt"]=dict(ok=True,why="read back exact")
        put(out/(prefix+"-screens.json"),json.dumps(dict(screens=[] if k=="d" else [screen])))
        verdict=dict(id=rid,verdict="FAIL" if k=="c" else "PASS")
        put(out/(prefix+"-verdicts.json"),json.dumps(dict(phase=1,rows=[] if k=="g" else [verdict])))
        r=run(d,"python3","scripts/tf-real-app.py","rows",str(out),app,"1",head,"2",rid)
        print(r.stdout)
        why=dict(c="measured failure",d="never reached",e="no screenshot from this run",f="screenshot from another run",
                 g="a screenshot alone is no pass",h="passed" if exact else "no exact long-text record")[k]
        assert r.returncode==(1 if k=="c" else 0 if exact else 4) and why in r.stdout
        assert not stamp.exists()


if __name__ == "__main__" and sys.argv[1]=="row":
    row_case(sys.argv[2],Path(sys.argv[3]).resolve())
elif __name__ == "__main__":
    {"named": named, "skips": skips, "board": board, "mac": mac}[sys.argv[1]](Path(sys.argv[2]).resolve())
