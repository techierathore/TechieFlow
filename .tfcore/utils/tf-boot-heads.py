#!/usr/bin/env python3
"""tf-boot-heads.py — the Windows heads this folder's boot records say are up, checked against the running
processes. Moved out of tf-verify-boot.sh unchanged (30 Nov 2026), which is at its size ceiling.

    python3 .tfcore/utils/tf-boot-heads.py <verify-folder> [<this boot's port, left out>]

A boot record counts as a head that is up only while one of the Windows processes it names is still
running under the same program name (one tasklist.exe call): an app closed by hand, crashed or killed
with its window never passes through `stop`. A record whose processes are all gone is marked stopped,
with the reason, and the line names the ports it counted. When tasklist.exe does not answer, every
record not marked stopped is counted and the line says they were not checked. A record of a copy the
boot attached to, or one started by hand (adopted), is counted while it is not stopped.
Prints "<count>|<what was counted>". Python 3 standard library only.
"""
import glob, json, os, re, subprocess, sys
d, mine = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
live = None
try:
    out = subprocess.run(["tasklist.exe", "/FO", "CSV", "/NH"], capture_output=True, text=True, timeout=20)
    if out.returncode == 0:
        live = {int(n): img.lower() for img, n in re.findall(r'^"([^"]*)","(\d+)"', out.stdout, re.M)}
except Exception:
    live = None
up, gone = [], 0
for f in sorted(glob.glob(os.path.join(d, "boot-*.json"))):
    port = os.path.basename(f)[5:-5]
    if port == mine:
        continue
    try:
        s = json.load(open(f))
    except Exception:
        continue
    if not (s.get("head") == "windows" and s.get("mode") == "cdp" and not s.get("stopped")):
        continue
    wp = [int(x) for x in s.get("win_pids") or [] if str(x).isdigit()]
    # a process id is handed out again, so the id counts only while it still belongs to the program the
    # record names
    img = (s.get("win_image") or "").lower()
    if live is not None and wp and not any(x in live and (not img or live[x] == img) for x in wp):
        s["stopped"], s["stopped_why"] = True, "its Windows process was no longer running when another head booted"
        try:
            json.dump(s, open(f, "w"), indent=1)
        except OSError:
            pass
        gone += 1
        continue
    up.append("port %s (%s%s)" % (port, s.get("win_image") or "app", ", pid " + "/".join(map(str, wp)) if wp else ""))
what = ", ".join(up)
if live is None and up:
    what += "; not checked against the running processes, tasklist.exe did not answer"
if gone:
    what += ("; " if what else "") + "%d older boot record(s) whose app was no longer running were marked stopped" % gone
print("%d|%s" % (len(up), what))
