"""The pids a boot record may end (12 Dec 2026, after a power cut on the Mac mini).

A boot record (tests/.artifacts/verify/boot*.json) names the pids of the server, app and Appium it started.
After the machine restarts, those numbers are handed to other programs; `tf-verify-boot.sh stop` ended them all
the same. A pid is ended only when its process started no later than the record (`started`, plus two minutes for
the record being written after the start). A process whose start cannot be read is ended as before.
"""
import calendar, subprocess, time


def ours(s):
    try:
        rec = calendar.timegm(time.strptime(s["started"], "%Y-%m-%dT%H:%M:%SZ")) + 120
    except Exception:
        return list(s.get("pids", []))
    keep = []
    for pid in s.get("pids", []):
        try:
            t = subprocess.run(["ps", "-o", "lstart=", "-p", str(pid)], capture_output=True, text=True, timeout=10).stdout.strip()
            if t and time.mktime(time.strptime(" ".join(t.split()), "%a %b %d %H:%M:%S %Y")) > rec:
                continue   # another program's now: the record is older than this process
        except Exception:
            pass
        keep.append(pid)
    return keep
