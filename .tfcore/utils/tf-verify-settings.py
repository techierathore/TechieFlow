#!/usr/bin/env python3
"""tf-verify-settings.py — hand the booted app's address to the browser tests through their settings file.

    python3 .tfcore/utils/tf-verify-settings.py put <base-url> [<cdp-url>]
    python3 .tfcore/utils/tf-verify-settings.py back
    python3 .tfcore/utils/tf-verify-settings.py open-put <file>     tf-verify-boot.sh start, a desktop head (Verify:OpenScreen file)
    python3 .tfcore/utils/tf-verify-settings.py open-back           tf-verify-boot.sh stop

open-put writes Verify:OpenScreenFile, the file a check writes a screen's address into, the same way and into the same
file; the app reads it from there, never from the environment (owner, 12 Dec 2026, late; tf-mac-open.mjs and
.tfcore/standards/open-screen.cs.txt). open-back puts it back as it was.

Run by tf-verify-tests.sh around each browser run (AstroLyfe, 2026-11-13). A project whose tests take
every setting from tests/verify/testsettings.json with testsettings.Local.json laid over it, never from
the environment, got the boot address only as BASE_URL. `put` writes Verify:BaseUrl (and Verify:CdpUrl
for a desktop head) into tests/verify/testsettings.Local.json, the machine's own git-ignored file, and
notes what those two keys held before; `back` puts them back as they were (a file `put` created is
removed). Nothing else in the file is read out or printed: it holds this machine's passwords.

BASE_URL and CDP_URL are still set for the tests as before, for now (they go in a later release), so a suite
that reads them keeps working; `--base` reaching neither is refused as before.
Prints one line. Never fails the run: a file that is not plain JSON is left alone and the line says so.
"""
import json, os, sys

LOCAL = os.path.join("tests", "verify", "testsettings.Local.json")
NOTE = os.path.join("tests", ".artifacts", "verify", "settings-handoff.json")
NOTE_OPEN = os.path.join("tests", ".artifacts", "verify", "settings-open-screen.json")
KEYS = ("BaseUrl", "CdpUrl")


def load():
    with open(LOCAL, encoding="utf-8-sig") as fh:
        d = json.load(fh)
    if not isinstance(d, dict):
        raise ValueError("not a JSON object")
    return d


def save(d):
    with open(LOCAL, "w", encoding="utf-8") as fh:
        json.dump(d, fh, indent=2, ensure_ascii=False)
        fh.write("\n")


def verify_block(d):
    k = next((k for k in d if str(k).lower() == "verify"), "Verify")
    if not isinstance(d.get(k), dict):
        d[k] = {}
    return d[k]


def put(base, cdp, note=NOTE, pairs=None):
    if not os.path.isdir(os.path.dirname(LOCAL)):
        return "settings: no tests/verify folder; the address goes as BASE_URL only"
    created = not os.path.exists(LOCAL)
    try:
        d = {} if created else load()
    except (OSError, ValueError) as e:
        return f"settings: {LOCAL} is not plain JSON ({type(e).__name__}); left alone, the address goes as BASE_URL only"
    v = verify_block(d)
    pairs = pairs or [(k, val) for k, val in (("BaseUrl", base), ("CdpUrl", cdp)) if val]
    was = {k: v[k] for k, _ in pairs if k in v}
    for k, val in pairs:
        v[k] = val
    save(d)
    os.makedirs(os.path.dirname(note), exist_ok=True)
    json.dump({"created": created, "was": was, "set": [k for k, _ in pairs]}, open(note, "w"))
    if note != NOTE:
        return f"settings: Verify:{pairs[0][0]} {pairs[0][1]} written to {LOCAL} for this run"
    return f"settings: Verify:BaseUrl {base}" + (f" and Verify:CdpUrl {cdp}" if cdp else "") + f" written to {LOCAL} for this run"


def back(path=NOTE):
    try:
        note = json.load(open(path))
    except (OSError, ValueError):
        return "settings: nothing to put back"
    os.remove(path)
    if note.get("created") and _only(note.get("set", [])):   # a key another step added since is kept
        if os.path.exists(LOCAL):
            os.remove(LOCAL)
        return f"settings: {LOCAL} removed again (this run created it)"
    try:
        d = load()
    except (OSError, ValueError):
        return f"settings: {LOCAL} changed during the run; not touched"
    v = verify_block(d)
    for k in note.get("set", []):
        if k in note.get("was", {}):
            v[k] = note["was"][k]
        else:
            v.pop(k, None)
    save(d)
    return f"settings: {LOCAL} put back as it was before the run"


def _only(keys):
    """the file holds nothing but the keys this run wrote (created by it, nothing added since)"""
    try:
        d = load()
    except (OSError, ValueError):
        return False
    return list(d) in ([], ["Verify"], ["verify"]) and set(verify_block(d)) <= set(keys)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["put"] and len(a) >= 2 and a[1]:
        print(put(a[1], a[2] if len(a) > 2 else ""))
    elif a[:1] == ["back"]:
        print(back())
    elif a[:1] == ["open-put"] and len(a) >= 2 and a[1]:
        print(put("", "", NOTE_OPEN, [("OpenScreenFile", a[1])]))
    elif a[:1] == ["open-back"]:
        print(back(NOTE_OPEN))
    else:
        print("settings: nothing to hand over")
