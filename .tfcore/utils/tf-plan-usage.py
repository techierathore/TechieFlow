#!/usr/bin/env python3
"""tf-plan-usage.py — how much of the weekly plan limit is used, from the session records on this machine.

    bash .tfcore/utils/tf-plan-usage.sh [--settings <file>] [--weeks 4] [--now "2026-11-28 18:00"] [--json] [--no-cache]

--now is a time in the reset's zone (for the tests); without it, now.

Owner, 2026-11-28. Code does the counting; no model reads anything. It reads the session records the harnesses
already keep on this machine and counts OUTPUT tokens of the models that draw on the plan:
  - Claude Code: every *.jsonl under ~/.claude/projects, and on WSL under C:\\Users\\<you>\\.claude\\projects
    too. Streaming writes one message several times and a resumed session copies earlier messages into its new
    file, so each message is counted once, by its id, at its largest output count.
  - OpenCode: opencode.db (and the older storage/message/**/*.json) under ~/.local/share/opencode and, on WSL,
    the Windows side's. Only messages of a model the settings name count toward the plan; the others are
    reported as "not counted".
  - Any folder the settings add under "record_folders" (records copied from another machine).
It prints the tokens used since the last weekly reset, each project's and each model's share, the pace ("at this
rate the week is used up on <day>, <time>"), and the same for the last four weeks before it.

A full week: the output tokens of a week the owner marked "ran out", counted from that week's reset to the moment
it ran out. Several marks: their mean. None: totals and shares only.

Settings (JSON, never environment variables), first found of: --settings, ~/.techieflow/plan-usage.json, this
repository's docs/plan-usage.json. The template is .tfcore/templates/plan-usage.json:
  {"reset": {"day": "Friday", "time": "10:30", "zone": "Asia/Kolkata", "utc_offset": "+05:30"},
   "ran_out": [{"at": "2026-11-23 10:28"}],            # local times, in the reset's zone
   "plan_models": ["claude"],                           # a model counts when its name starts with one of these
   "record_folders": []}                                # more folders to read records from
("default_folders": false reads only the record_folders; the self-tests use it.)
utc_offset is used where the system has no time zone data (a stock Windows Python). Times are printed in the
reset's zone, so the result is the same whatever zone the machine is set to.
Exit 0 printed, 2 no settings file or a bad one. Python 3 standard library only.
"""
import glob
import json
import os
import re
import sqlite3
import sys
from datetime import datetime, timedelta, timezone

TS_RE = re.compile(r'"timestamp":"([0-9T:-]{19})')
DAYS = ["monday", "tuesday", "wednesday", "thursday", "friday", "saturday", "sunday"]
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "..", ".."))


def die(msg):
    print(f"tf-plan-usage: {msg}", file=sys.stderr)
    sys.exit(2)


def arg(name, default=None):
    a = sys.argv[1:]
    return a[a.index(name) + 1] if name in a and a.index(name) + 1 < len(a) else default


# ------------------------------------------------------------------ settings and time
def load_settings():
    cands = [arg("--settings"), os.path.expanduser("~/.techieflow/plan-usage.json"), os.path.join(REPO, "docs", "plan-usage.json")]
    for p in cands:
        if p and os.path.isfile(p):
            try:
                s = json.load(open(p, encoding="utf-8-sig"))
            except ValueError as e:
                die(f"{p} is not valid JSON ({e})")
            return p, s
        if p and p == cands[0]:
            die(f"no settings file at {p}")
    die("no settings file. Copy .tfcore/templates/plan-usage.json to ~/.techieflow/plan-usage.json and fill in the reset "
        "day and time (see the usage guide, 'Plan usage')")


def zone_of(reset):
    try:
        from zoneinfo import ZoneInfo
        return ZoneInfo(reset.get("zone") or "UTC"), reset.get("zone") or "UTC"
    except Exception:
        m = re.match(r"^([+-])(\d\d):?(\d\d)$", reset.get("utc_offset") or "+00:00")
        if not m:
            die(f"utc_offset {reset.get('utc_offset')!r} is not like +05:30")
        sign = 1 if m.group(1) == "+" else -1
        off = timedelta(hours=int(m.group(2)), minutes=int(m.group(3))) * sign
        return timezone(off), f"UTC{reset.get('utc_offset')}"


def parse_local(s, tz):
    s = s.strip().replace("T", " ")
    for f in ("%Y-%m-%d %H:%M:%S", "%Y-%m-%d %H:%M"):
        try:
            return datetime.strptime(s[:19] if f.endswith("%S") else s[:16], f).replace(tzinfo=tz)
        except ValueError:
            pass
    die(f"time {s!r} is not like 2026-11-23 10:28")


def last_reset(t, day, hh, mm, tz):
    """The most recent weekly reset at or before t (an aware time)."""
    lt = t.astimezone(tz)
    cand = lt.replace(hour=hh, minute=mm, second=0, microsecond=0) - timedelta(days=(lt.weekday() - day) % 7)
    if cand > lt:
        cand -= timedelta(days=7)
    return cand


def when(t, tz, year=False):
    lt = t.astimezone(tz)
    return f"{lt:%a} {lt.day} {lt:%b}" + (f" {lt.year}" if year else "") + f", {lt:%H:%M}"


# ------------------------------------------------------------------ the records
def roots(settings):
    home = os.path.expanduser("~")
    cc, oc = [os.path.join(home, ".claude", "projects")], [os.path.join(home, ".local", "share", "opencode")]
    if os.environ.get("APPDATA"):   # native Windows: OpenCode keeps the same layout under the profile
        oc.append(os.path.join(os.environ["APPDATA"], "opencode"))
    if os.path.isdir("/mnt/c/Users"):   # WSL: the Windows side's records too
        cc += glob.glob("/mnt/c/Users/*/.claude/projects")
        oc += glob.glob("/mnt/c/Users/*/.local/share/opencode")
    if settings.get("default_folders") is False:   # only the record_folders (the self-tests)
        cc, oc = [], []
    for f in settings.get("record_folders") or []:
        f = os.path.expanduser(f)
        cc.append(f)
        oc.append(f)
    seen, out = set(), []
    for kind, lst in (("claude-code", cc), ("opencode", oc)):
        for r in lst:
            key = (kind, os.path.realpath(r))
            if os.path.isdir(r) and key not in seen:
                seen.add(key)
                out.append((kind, r))
    return out


def project_of(path):
    path = (path or "").rstrip("/\\")
    return re.split(r"[/\\]", path)[-1] if path else "(unknown)"


def cc_file(f, floor):
    """The messages of one Claude Code file at or after `floor`: [(id, record)]."""
    got, first_cwd = [], None
    try:
        fh = open(f, encoding="utf-8", errors="replace")
    except OSError:
        return got
    with fh:
        for line in fh:
            if '"output_tokens"' not in line:
                if first_cwd is None and '"cwd"' in line:
                    try:
                        first_cwd = json.loads(line).get("cwd")
                    except ValueError:
                        pass
                continue
            t0 = TS_RE.search(line)   # older than every week counted: not parsed (most of a long file)
            if t0 and t0.group(1) < floor and first_cwd is not None:
                continue
            try:
                j = json.loads(line)
            except ValueError:
                continue
            first_cwd = first_cwd or j.get("cwd")
            m = j.get("message") or {}
            out, ts = (m.get("usage") or {}).get("output_tokens"), j.get("timestamp")
            if not isinstance(out, int) or not ts or m.get("model") in (None, "<synthetic>"):
                continue
            got.append((m.get("id") or j.get("requestId") or j.get("uuid"),
                        {"t": ts, "out": out, "model": m.get("model"), "project": project_of(first_cwd), "harness": "claude-code"}))
    return got


def claude_code(root, msgs, since, cache):
    """msgs: id -> record. A file last written before `since` (seconds) holds nothing counted: not read. A file
    whose size and time match the cache's (tests/.artifacts/plan-usage/cache.json) is not read again.
    Each message is kept once, at its largest output count. Returns the number of files used."""
    n, floor = 0, datetime.fromtimestamp(since, timezone.utc).strftime("%Y-%m-%dT%H:%M:%S")
    for f in glob.glob(os.path.join(root, "**", "*.jsonl"), recursive=True):
        try:
            st = os.stat(f)
        except OSError:
            continue
        if st.st_mtime < since:
            continue
        n += 1
        c = cache.get(f)
        if c and c[0] == st.st_size and c[1] == st.st_mtime and c[2] <= floor:
            got = c[3]
        else:
            got = cc_file(f, floor)
            cache[f] = [st.st_size, st.st_mtime, floor, got]
        for mid, rec in got:
            old = msgs.get(("cc", mid))
            if old is None or rec["out"] > old["out"]:
                msgs[("cc", mid)] = dict(rec) if old is None else {**old, "out": rec["out"]}
    return n


def opencode(root, msgs):
    n = 0
    db = os.path.join(root, "opencode.db")
    if os.path.isfile(db):
        try:
            c = sqlite3.connect(f"file:{db}?mode=ro", uri=True)
            dirs = dict(c.execute("select id, directory from session").fetchall())
            for mid, sid, created, data in c.execute("select id, session_id, time_created, data from message"):
                n += 1
                oc_record(msgs, mid, data, created, dirs.get(sid))
            c.close()
        except sqlite3.Error as e:
            print(f"tf-plan-usage: {db} not read ({e})", file=sys.stderr)
    for f in glob.glob(os.path.join(root, "storage", "message", "**", "*.json"), recursive=True):
        n += 1
        try:
            data = open(f, encoding="utf-8").read()
        except OSError:
            continue
        oc_record(msgs, os.path.basename(f)[:-5], data, None, None)
    return n


def oc_record(msgs, mid, data, created, directory):
    try:
        j = json.loads(data) if isinstance(data, str) else {}
    except ValueError:
        return
    if j.get("role") != "assistant":
        return
    out = ((j.get("tokens") or {}).get("output")) or 0
    ms = ((j.get("time") or {}).get("created")) or created
    if not ms:
        return
    t = datetime.fromtimestamp(ms / 1000, timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")
    where = directory or ((j.get("path") or {}).get("root"))
    msgs[("oc", mid)] = {"t": t, "out": int(out), "model": j.get("modelID") or "(unknown)",
                         "provider": j.get("providerID") or "", "project": project_of(where), "harness": "opencode"}


def ts(s):
    return datetime.strptime(s[:19], "%Y-%m-%dT%H:%M:%S").replace(tzinfo=timezone.utc)


# ------------------------------------------------------------------ counting
def sums(recs, key):
    out = {}
    for r in recs:
        out[r[key]] = out.get(r[key], 0) + r["out"]
    return sorted(out.items(), key=lambda kv: -kv[1])


def week_of(recs, start, end):
    return [r for r in recs if start <= r["at"] < end]


def used_up_at(recs, start, full):
    """The moment the week's running total reached a full week, or None."""
    run = 0
    for r in sorted(recs, key=lambda r: r["at"]):
        run += r["out"]
        if run >= full:
            return r["at"]
    return None


def fmt(n):
    return f"{n:,}"


def shares(pairs, total, top=6):
    if not total:
        return "none"
    parts = [f"{k} {v * 100 / total:.0f}% ({fmt(v)})" for k, v in pairs[:top]]
    if len(pairs) > top:
        rest = sum(v for _, v in pairs[top:])
        parts.append(f"{len(pairs) - top} more {rest * 100 / total:.0f}%")
    return " · ".join(parts)


def main():
    path, s = load_settings()
    reset = s.get("reset") or {}
    day = (reset.get("day") or "").strip().lower()
    if day not in DAYS:
        die(f"reset.day {reset.get('day')!r} is not a day of the week")
    m = re.match(r"^(\d{1,2}):(\d\d)$", (reset.get("time") or "").strip())
    if not m:
        die(f"reset.time {reset.get('time')!r} is not like 10:30")
    hh, mm, dnum = int(m.group(1)), int(m.group(2)), DAYS.index(day)
    tz, zname = zone_of(reset)
    plan = [p.lower() for p in (s.get("plan_models") or ["claude"])]
    weeks = int(arg("--weeks", "4"))
    now = parse_local(arg("--now"), tz) if arg("--now") else datetime.now(timezone.utc)

    cur = last_reset(now, dnum, hh, mm, tz)
    marked = [parse_local(x.get("at") if isinstance(x, dict) else str(x), tz) for x in s.get("ran_out") or []]
    since = min([cur - timedelta(days=7 * weeks)] + [last_reset(a, dnum, hh, mm, tz) for a in marked]).timestamp()
    msgs, read = {}, []
    cfile = None if "--no-cache" in sys.argv else os.path.join(REPO, "tests", ".artifacts", "plan-usage", "cache.json")
    try:
        cache = json.load(open(cfile)) if cfile else {}
    except (OSError, ValueError):
        cache = {}
    for kind, root in roots(s):
        n = claude_code(root, msgs, since, cache) if kind == "claude-code" else opencode(root, msgs)
        read.append((kind, root, n))
    if cfile:
        try:
            os.makedirs(os.path.dirname(cfile), exist_ok=True)
            json.dump({k: v for k, v in cache.items() if v[1] >= since}, open(cfile, "w"))
        except OSError as e:
            print(f"tf-plan-usage: cache not saved ({e})", file=sys.stderr)
    allrecs = []
    for r in msgs.values():
        r["at"] = ts(r["t"])
        if r["at"] <= now:
            allrecs.append(r)
    inplan = lambda r: (r["model"] or "").lower().startswith(tuple(plan))
    counted, other = [r for r in allrecs if inplan(r)], [r for r in allrecs if not inplan(r)]

    # a full week, from the marked weeks
    marks = []
    for at in marked:
        st = last_reset(at, dnum, hh, mm, tz)
        marks.append((st, at, sum(r["out"] for r in week_of(counted, st, at))))
    full = round(sum(v for _, _, v in marks) / len(marks)) if marks and any(v for _, _, v in marks) else 0

    rows = []
    for k in range(weeks + 1):
        st = cur - timedelta(days=7 * k)
        en = st + timedelta(days=7)
        rs = week_of(counted, st, min(en, now))
        tot = sum(r["out"] for r in rs)
        rows.append({"start": st, "end": en, "used": tot, "by_project": sums(rs, "project"), "by_model": sums(rs, "model"),
                     "share": (tot / full) if full else None, "used_up": used_up_at(rs, st, full) if full else None, "recs": rs})

    pace = None
    w = rows[0]
    if full and w["used"]:
        if w["used_up"]:
            pace = ("used", w["used_up"])
        else:
            gone = (now - w["start"]).total_seconds()
            rate = w["used"] / gone if gone > 0 else 0
            t_full = now + timedelta(seconds=(full - w["used"]) / rate) if rate else None
            pace = ("on", t_full) if t_full and t_full < w["end"] else ("not", w["used"] / full * (w["end"] - w["start"]).total_seconds() / gone)

    if "--json" in sys.argv:
        js = lambda d: d.isoformat() if d else None
        print(json.dumps({"settings": path, "zone": zname, "full_week": full, "marks": [[js(a), js(b), v] for a, b, v in marks],
                          "read": read, "now": js(now), "pace": [pace[0], js(pace[1]) if pace[0] != "not" else round(pace[1], 3)] if pace else None,
                          "weeks": [{k: (js(v) if isinstance(v, datetime) else v) for k, v in r.items() if k != "recs"} for r in rows],
                          "not_counted": sums(other, "model")}, indent=1))
        return 0

    print(f"Plan usage — output tokens of {', '.join(plan)} models, from the session records on this machine")
    print(f"Settings: {path} · week resets {day.title()} {hh:02d}:{mm:02d} ({zname}); times below are in that zone")
    if full:
        print(f"A full week: {fmt(full)} output tokens (" + "; ".join(
            f"the week of {when(a, tz)} ran out on {when(b, tz, True)} at {fmt(v)}" for a, b, v in marks) + ")")
    else:
        print("A full week: not known yet — mark a week that ran out under \"ran_out\" in the settings")
    print("Records read: " + "; ".join(f"{k} {r} ({n} file(s)/message(s))" for k, r, n in read) if read else "Records read: none found")
    print()
    print(f"This week: {when(w['start'], tz)} to {when(w['end'], tz, True)}")
    print(f"  Used: {fmt(w['used'])} output tokens" + (f" — {w['share'] * 100:.0f}% of a full week" if full else ""))
    if not full:
        print("  Pace: not known without a full week")
    elif not pace:
        print("  Pace: nothing used yet this week")
    elif pace[0] == "used":
        print(f"  Pace: the week was used up on {when(pace[1], tz)}")
    elif pace[0] == "on":
        print(f"  Pace: at this rate the week is used up on {when(pace[1], tz)}")
    else:
        print(f"  Pace: at this rate the week is not used up; about {pace[1] * 100:.0f}% by the reset on {when(w['end'], tz)}")
    print(f"  By project: {shares(w['by_project'], w['used'])}")
    print(f"  By model: {shares(w['by_model'], w['used'])}")
    print()
    print(f"The {weeks} weeks before")
    print("| Week from | Output tokens | Of a full week | Used up on | Projects | Models |")
    print("|---|---|---|---|---|---|")
    for r in rows[1:]:
        pct = f"{r['share'] * 100:.0f}%" if full else "—"
        print(f"| {when(r['start'], tz, True)} | {fmt(r['used'])} | {pct} | "
              f"{when(r['used_up'], tz) if r['used_up'] else ('not used up' if full else '—')} | {shares(r['by_project'], r['used'], 3)} | {shares(r['by_model'], r['used'], 3)} |")
    if other:
        o = sums(other, "model")
        print()
        print(f"Not counted (models outside the plan): {fmt(sum(v for _, v in o))} output tokens — {shares(o, sum(v for _, v in o), 4)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
