#!/usr/bin/env bash
# TechieFlow telemetry — owner-run reporting & backfill tool.
#
#   ⚠ THIS IS THE ONLY FILE IN THE FRAMEWORK ALLOWED TO CONTAIN GIT COMMANDS.
#
#     --backfill-commits   OWNER-RUN ONLY. Invokes git. An agent must NEVER run it.
#     --backfill-gates     OWNER-RUN ONLY. Writes reconstructed history; only the
#                          owner decides that a repo's past gets synthesised.
#     --report / --rollup  READ-ONLY. No git, no writes. The *metrics task
#                          (.tfcore/tasks/metrics-report.md) invokes these, and
#                          should — the provenance separations of SCHEMA.md §6 are
#                          enforced HERE, in code, so no agent has to be trusted
#                          to resist producing the combined figure by hand.
#
# USAGE
#   tf-metrics.sh --report            [<repo>] [--json]
#   tf-metrics.sh --backfill-commits  [<repo>] [--dry-run]
#   tf-metrics.sh --backfill-gates    [<repo>] [--dry-run]
#   tf-metrics.sh --rollup <repo> [<repo> ...] [--json]
#   tf-metrics.sh --estimates [<repo> ...] [--json]   each phase's estimate beside its actual (§2.8)
#
# PROVENANCE RULE (SCHEMA.md §6) — enforced here, not just documented:
#   live and backfilled records NEVER pool, and app/library/docs NEVER pool, for
#   first-pass rate, gate catch distribution, or escape rate. There is no flag to
#   turn that off. Commit-derived metrics are exempt (git log is a real log).
set -uo pipefail

command -v python3 >/dev/null 2>&1 || { echo "tf-metrics: python3 is required." >&2; exit 1; }

TF_METRICS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)" exec python3 - "$@" <<'PYEOF'
import glob
import json
import os
import re
import subprocess
import sys
from collections import Counter, defaultdict, OrderedDict
from datetime import datetime

STREAMS = ("runs", "gates", "sessions", "commits", "misses", "estimates")
VERDICTS = ("Verified", "Needs re-verify", "FAIL", "Blocked", "Implemented", "Done (pre-existing)")
GATE_ORDER = ("build", "test-users", "acceptance", "render", "assets", "visual", "mockup-parity",
              "perf", "standards", "escaped")

# Gates that entered the enum after gates.jsonl started collecting. Their share of a raw
# distribution is structurally understated — records written before the date never had the
# chance to record them, and (for `perf`) most records after it still do not run the gate.
# The honest denominator is "records that actually ran it", i.e. gates_run membership.
# SCHEMA.md §3.5. Keep this table in sync when a gate is added.
LATE_GATES = {"perf": "2026-08-10", "assets": "2026-08-31", "mockup-parity": "2026-08-31", "test-users": "2026-11-01"}

# The same hazard as LATE_GATES, one stream over: an OPTIONAL FIELD added after a
# stream started collecting. A record written before the date had no such field to
# fill, so counting it as "not assessed" understates the practice being measured.
# It leaves that field's denominator and is reported separately. SCHEMA.md §5.5.6 /
# §3.5. Keep this table in sync when an optional field is added to any stream.
FIELD_SINCE = {"why_missed": "2026-08-28", "sort": "2026-09-07", "what": "2026-09-07"}


def _span(r):
    """Seconds between a run's own `started` and `ended`, or None if they cannot be read."""
    a, b = r.get("started"), r.get("ended")
    if not isinstance(a, str) or not isinstance(b, str):
        return None
    try:
        fmt = "%Y-%m-%dT%H:%M:%SZ"
        return int((datetime.strptime(b, fmt) - datetime.strptime(a, fmt)).total_seconds())
    except Exception:
        return None


def _dur(r):
    """A run's duration in seconds, or None when the record does not carry a real one.

    THE TIMESTAMPS WIN. A record stores a start, an end and a duration, and on a stream
    written before the emitter checked them the third can contradict the first two:
    TechieBlog holds 14 such records, one storing -166 and thirteen storing a plausible
    round number (3600, 2700, 1800, 900, 600) that bears no relation to their own clocks
    -- `refresh-status` started 20:05:00, ended 17:59:39, stored 600. Only the one that
    stored the negative was ever detectable by reading the number alone.

    So the duration is taken from the timestamps whenever they can be read, and a record
    whose timestamps are themselves impossible carries NO duration rather than a
    plausible one. The count of both is published (`duration_excluded_n`,
    `duration_recomputed_n`) and printed, because "32 records, correct" is only honest
    when the reader is also told that 14 were dropped. Every consumer goes through this
    one function, so the two readers of a stream cannot disagree about the same record.
    tests/regression/run.sh tf_015."""
    span = _span(r)
    if span is not None:
        return span if span > 0 else None
    d = r.get("duration_s")
    return d if isinstance(d, (int, float)) and d > 0 else None


def _dur_quality(records):
    """(impossible, absent, recomputed) -- what _dur changed, split so the report can be
    accurate rather than merely alarming.

    "Its start is after its end" and "it never carried a duration" are different facts and
    were briefly reported as one, which made this repo look like it held 30 corrupt records
    when it holds 30 records that simply record no elapsed time (`started` == `ended`, no
    `duration_s`). Neither reached a figure before or after -- but a reader told the wrong
    reason chases the wrong thing."""
    impossible = absent = recomputed = 0
    for r in records:
        span, stored = _span(r), r.get("duration_s")
        has_stored = isinstance(stored, (int, float)) and stored > 0
        if span is not None and span < 0:
            impossible += 1
        elif span is not None and span == 0:
            absent += 1
        elif span is None and not has_stored:
            absent += 1
        elif span is not None and has_stored and abs(span - stored) > 1:
            recomputed += 1
    return impossible, absent, recomputed

# Fields a `miss-amend` record may complete, and their closed vocabularies.
# Kept identical to tf-emit.sh's `_AMENDABLE`; the emitter enforces it on write and
# this enforces it again on read, because a merged stream can carry records this
# machine's emitter never saw. SCHEMA.md §5.5.7 states the rule for extending it.
# `what` is the miss's own sentence: free text, not a vocabulary. Kept amendable
# because the never-overwrite rule -- not the vocabulary -- is what stops an amend
# altering a fact. MISS-TechieFlow-20260909-02; tests/regression/run.sh tf_018.
AMENDABLE_TEXT_FIELDS = ("what",)

AMENDABLE_FIELDS = {
    "why_missed": ("missing-checklist-item", "insufficient-verify-method",
                   "code-audit-limitation", "ambiguous-acceptance",
                   "dependency-not-declared", "instruction-ignored", "other"),
    "sort": ("spec", "unsaid", "weak-check", "ignored"),
}
# miss_class: never filled by an amend, only replaced by a correction with a reason (Sevak TF-036)
MISS_CLASSES = ("missed-requirement", "partial-implementation", "wrong-behaviour", "regression", "unspecified-gap",
                "spec-contradiction", "scope-creep", "hallucinated-api", "standards-violation", "other")
# The four-question sort in words, for the report (SCHEMA.md §5.5.10).
SORT_WORDS = {"spec": "the app's spec did not say it", "unsaid": "the framework never said it",
              "weak-check": "the check was too weak", "ignored": "said and ignored"}
MIN_N = 3  # fewer supporting records than this -> "insufficient data", never a number


# --------------------------------------------------- list price (report time)
# WHERE PRICING BELONGS (owner, 2026-09-10). The framework's job is to record what it MEASURED:
# tokens, per model, and whatever cost the provider itself reported. Turning tokens into money is
# a reporting job — this file's, and TfLens's — so it happens HERE, at report time, from the
# fields already on the stream. Nothing priced is ever written to a record. That is SCHEMA.md §8's
# existing rule ("derived metrics are computed, never stored") applied to money, and it is why a
# rate card can change, or a reader disagree with this one, without a single record being wrong.
#
# The rate itself comes from `tf-model-pick.sh rate`, so the rate card is defined once and the
# project's own `.tfcore/rate-card.json` wins where it exists.
_RATE_CACHE = {}
REPO_OF = {}          # id(record) -> the repo it was read from; never written into a record


def rate_for(repo, model):
    key = (repo, model)
    if key not in _RATE_CACHE:
        got = None
        for base in (os.path.join(repo, ".tfcore", "utils"),
                     os.path.join(os.environ.get("TF_METRICS_DIR", ""), "..", "utils")):
            script = os.path.join(base, "tf-model-pick.sh")
            if not os.path.isfile(script):
                continue
            try:
                out = subprocess.run(["bash", script, "rate", model],
                                     capture_output=True, text=True, timeout=20,
                                     env=dict(os.environ, TF_PROJECT_DIR=repo))
                if out.returncode == 0:
                    parts = (out.stdout or "").strip().split("\t")
                    if len(parts) >= 4:
                        got = tuple(float(x) for x in parts[:4])
                        break
            except Exception:
                pass
        _RATE_CACHE[key] = got
    return _RATE_CACHE[key]


def list_price(repo, rec):
    """What one run's measured tokens cost at list price, or None when nothing prices its model.

    Output tokens are exact per model (`model_tokens_out`). Input and cache tokens are counted for
    the window as a whole, so where a window ran several models they are shared out by each
    model's output share — arithmetic, and the caller is told."""
    split = rec.get("model_tokens_out")
    if not isinstance(split, dict) or not split:
        m = rec.get("model")
        if not m or rec.get("tokens_out") is None:
            return None
        split = {m: rec.get("tokens_out") or 0}
    total_out = sum(v or 0 for v in split.values())
    ti = rec.get("tokens_in") or 0
    tcr = rec.get("tokens_cache_read") or 0
    tcw = rec.get("tokens_cache_write") or 0
    usd, priced = 0.0, 0
    for m, out in split.items():
        r = rate_for(repo, m)
        if not r:
            continue
        share = (float(out or 0) / total_out) if total_out else 0.0
        usd += (ti * share * r[0] + (out or 0) * r[1]
                + tcr * share * r[2] + tcw * share * r[3]) / 1_000_000.0
        priced += 1
    return round(usd, 6) if priced else None


# ---------------------------------------------------------------- utilities
def die(msg):
    sys.stderr.write("tf-metrics: %s\n" % msg)
    raise SystemExit(1)


def metrics_dir(repo):
    return os.path.join(repo, "docs", "metrics")


def read_stream(repo, stream):
    path = os.path.join(metrics_dir(repo), stream + ".jsonl")
    out = []
    try:
        with open(path, encoding="utf-8") as fh:
            for n, line in enumerate(fh, 1):
                line = line.strip()
                if not line:
                    continue
                try:
                    out.append(json.loads(line))
                except Exception:
                    sys.stderr.write("  ! %s:%d is not valid JSON — skipped\n" % (path, n))
    except FileNotFoundError:
        pass
    return out


def apply_voids(runs, app=None):
    """Drop the run records a `run-void` names, and hand back what was dropped.

    A stream is append-only, so a run record written with a wrong figure can be
    neither edited nor deleted — and nothing inside the record says it is wrong, so
    every figure over it is quietly polluted. The correction is therefore another
    record: `run-void` names a run by the pair every run carries (`cmd` + `started`)
    and says why (SCHEMA.md §2.7, written by `tf-emit.sh --void-run`).

    Two rules, both the same one this file applies everywhere else. The voided record
    leaves every figure — it is not clamped, guessed at or half-counted. And the count
    of what left travels with the figures, because a total offered without its
    exclusions is just a different wrong number. A void naming no run on this stream
    is an orphan: it is counted and reported, never silently dropped, exactly as an
    orphaned miss-amend is. tests/regression/run.sh tf_void."""
    key = lambda r: (r.get("cmd"), r.get("started"))
    voids = {}   # a void names the matching records above it on the stream, never a corrected one written after it
    for n, v in enumerate(runs):
        if v.get("kind") == "run-void" and v.get("started"):
            voids[key(v)] = (n, v)
    kept, dropped, reasons = [], 0, []
    matched = set()
    for n, r in enumerate(runs):
        if r.get("kind") == "run-void":
            continue
        if key(r) in voids and n < voids[key(r)][0]:   # (MISS-TechieFlow-20261130-17)
            matched.add(key(r))
            dropped += 1
            v = voids[key(r)][1]
            reasons.append("%s %s %s — %s" % (app or r.get("app") or "?", r.get("cmd"),
                                              r.get("started"), v.get("reason") or "no reason recorded"))
            continue
        kept.append(r)
    return kept, dropped, reasons, len(set(voids) - matched)


def emit(repo, stream, records, dry_run, quiet=False):
    """Append via tf-emit.sh — the single append primitive. Never write JSONL directly.

    The whole batch goes down ONE pipe as JSONL. The pre-commit hook reconciles
    on every commit, so the per-record process spawn this used to do turned a
    first-run catch-up of a few hundred commits into a visible stall inside the
    owner's `git commit`."""
    if not records:
        return
    emitter = os.path.join(repo, ".tfcore", "utils", "tf-emit.sh")
    if dry_run:
        for r in records[:3]:
            print("  WOULD append: " + json.dumps(r, separators=(",", ":")))
        if len(records) > 3:
            print("  WOULD append: ... and %d more" % (len(records) - 3))
        return
    if not os.path.isfile(emitter):
        if quiet:
            return
        die("no %s — run update-framework.sh on this repo first" % emitter)
    env = dict(os.environ, TF_METRICS_ROOT=os.path.abspath(repo))
    payload = "".join(json.dumps(r, separators=(",", ":")) + "\n" for r in records)
    p = subprocess.Popen(["bash", emitter, stream], stdin=subprocess.PIPE, env=env)
    p.communicate(payload.encode("utf-8"))


def dedupe_commits(records):
    """Collapse commit records that share a sha, keeping the first.

    Duplicates are EXPECTED, not corruption. A commit made on machine A is
    recorded there by the hook; if that record has not been pushed when machine B
    pulls the commit itself, B's reconcile reconstructs the same record from the
    log. Both are then real lines in two branches of the same file, and
    `merge=union` — which exists so that no record is ever lost to a hand-resolved
    conflict — keeps both. De-duplicating on read is the other half of that trade:
    union merge guarantees nothing is dropped, this guarantees nothing is counted
    twice. `sha` is the natural key; a commit happens once.

    Scope note (corrected 2026-08-27, TfLens TF-001): this reasoning is about
    UNION-MERGE duplicates specifically. runs/gates record events that happen on
    ONE machine and are never independently reconstructible, so union merge
    cannot manufacture a second copy of them. Sessions are NOT in that set —
    they have their own, unrelated duplication source (the OpenCode plugin's
    cumulative snapshots, SCHEMA.md §4) and are handled by dedupe_sessions
    below. The original wording reasoned about one source of duplication and
    concluded there were none at all, which silently overstated every session
    and token figure."""
    seen, out, dupes = set(), [], 0
    for r in records:
        sha = r.get("sha")
        if sha is None:
            out.append(r)
            continue
        if sha in seen:
            dupes += 1
            continue
        seen.add(sha)
        out.append(r)
    return out, dupes


def dedupe_sessions(records):
    """Collapse session records that share a session_id, keeping the completest.

    Duplicates are EXPECTED here too, but for a different reason than commits.
    The OpenCode plugin appends a CUMULATIVE snapshot at every root-session idle
    (SCHEMA.md §4 — a TUI session idles after each turn), so one session
    legitimately produces several records and only the largest is complete. The
    documented consumer rule is to take the record with the highest
    output_tokens per session_id, ties broken on the latest ts.

    Claude Code records stay one-per-session via SessionEnd, so they are
    unaffected: a session_id seen once keeps its single record untouched.

    Call this PER REPO, exactly as commits are — two repos may legitimately
    carry the same session_id and collapsing across them would under-count."""
    rank = lambda r: ((r.get("output_tokens") or 0), r.get("ts") or "")
    best, order, dupes = {}, [], 0
    for r in records:
        sid = r.get("session_id")
        if sid is None:          # no natural key: pass through, as commits does
            order.append(r)
            continue
        if sid in best:
            dupes += 1
            if rank(r) > rank(best[sid]):
                best[sid] = r
        else:
            best[sid] = r
            order.append(sid)    # placeholder, resolved on the way out
    return [x if isinstance(x, dict) else best[x] for x in order], dupes


def analyse_misses(misses):
    """The §5.5 stream, with the THIRD provenance separation enforced here in code.

    Two exclusions, both APPLIED AND DISPLAYED (SCHEMA.md §6):

      origin_confidence != "linked"  -> excluded from every per-phase / per-model /
          per-agent miss rate. A routing decision made on guessed attributions is a
          decision made on invented evidence, and nothing in the output would show it.

      cost_attribution != "sole"     -> excluded from the headline cost figures. A run
          that fixed three misses has ONE token window; dividing it three ways is
          arithmetic, not measurement. The apportioned total is carried separately so
          it can be shown in a labelled column, never summed into the headline.

    Raw counts and the miss-class distribution ARE poolable: a miss counts as a miss
    whoever missed it; only its attribution is confidence-bounded."""
    # a miss withdrawn by a miss-void leaves every figure, with its fixes and amends (§5.5.11)
    voids = {m.get("miss_id"): m for m in misses if m.get("kind") == "miss-void"}
    ids = {m.get("miss_id") for m in misses if m.get("kind") == "miss"}
    voided = ["%s — %s" % (k, v.get("reason") or "no reason recorded") for k, v in voids.items() if k in ids]
    misses = [m for m in misses if m.get("miss_id") not in voids or m.get("kind") == "review"]
    opened = [m for m in misses if m.get("kind") == "miss" and not m.get("backfilled")]
    fixes = [m for m in misses if m.get("kind") == "miss-fix" and not m.get("backfilled")]
    amends = [m for m in misses if m.get("kind") == "miss-amend"]
    reviews = [m for m in misses if m.get("kind") == "review"]

    # ---- fold amendments into their parents BEFORE anything is counted (§5.5.7).
    # An amend completes a field the miss left null; it can never overwrite one, so
    # folding cannot change a value that was already recorded. The null-check is
    # repeated here rather than trusted from the emitter: this reader also sees
    # streams merged from another machine, where an amend and a later-written value
    # could arrive in either order.
    opened_by_id = {}
    for m in opened:
        if m.get("miss_id"):
            opened_by_id.setdefault(m["miss_id"], m)
    amended, orphan_amends = 0, 0
    for a in sorted(amends, key=lambda r: r.get("ts") or ""):
        parent = opened_by_id.get(a.get("miss_id"))
        fld = a.get("field")
        val = a.get("value")
        # miss_class is replaced only by a correction (a reason), to a value of its vocabulary (Sevak TF-036)
        if parent is not None and fld == "miss_class":
            if (a.get("reason") or "").strip() and val in MISS_CLASSES:
                parent[fld] = val
                amended += 1
            continue
        # a finding time recorded wrongly is marked by a correction and counted as not measured from then on
        # (Chatur TF-036, Sevak TF-039): the wrong figure stays on the stream and leaves every average
        if parent is not None and fld == "discovery_scope":
            if (a.get("reason") or "").strip() and val == "not-measured":
                parent["discovery_scope"], parent["discovery_why"] = val, "marked wrong: " + a["reason"].strip()
                amended += 1
            continue
        if parent is None or (fld not in AMENDABLE_FIELDS and fld not in AMENDABLE_TEXT_FIELDS):
            orphan_amends += 1
            continue
        ok = (isinstance(val, str) and val.strip()) if fld in AMENDABLE_TEXT_FIELDS \
             else (val in AMENDABLE_FIELDS.get(fld, ()))
        # a correction names why the value set was wrong, and replaces it (or clears it: value null)
        fix = bool((a.get("reason") or "").strip()) and (ok or val is None)
        if (parent.get(fld) is None and ok) or fix:
            parent[fld] = val
            amended += 1

    # ---- eligibility floor for optional fields added mid-stream (SCHEMA.md §3.5,
    # the same rule the `perf` gate established, arriving on a different stream).
    # A record written before a field existed had ZERO chance of carrying it, so it
    # is not evidence that the field was skipped. It leaves the denominator and is
    # reported separately — never silently, and never backfilled with a value
    # nobody assessed at the time.
    def _eligible(rec, field):
        # A record written after the field existed, or one that carries it anyway (an older
        # record completed by an amend is sorted, whatever its date; Session 5, 2026-09-07).
        since = FIELD_SINCE.get(field)
        return not since or (rec.get("ts") or "") >= since or bool(rec.get(field))

    # Latest fix per miss decides open/closed; a fix naming no known miss is an orphan.
    known = {m.get("miss_id") for m in opened}
    latest = {}
    orphans = 0
    for f in fixes:
        mid = f.get("miss_id")
        if mid not in known:
            orphans += 1
            continue
        prev = latest.get(mid)
        if prev is None or (f.get("ts") or "") >= (prev.get("ts") or ""):
            latest[mid] = f
    # ONE PREDICATE SINCE 2026-11-05 (TechieBlog TF-003, owner's decision).
    #
    #   "is this defect still live?"      -> the COLLAPSE check in tf-emit.sh --open-miss.
    #   "how much work is outstanding?"   -> THIS count, which the owner reads as a backlog.
    #
    # Until 2026-11-05 the collapse check kept a wont-fix miss live, so the next verify failure
    # on that REQ joined it. That also swallowed a second, different defect on the same row
    # (TechieBlog REQ-UI-016), so both now read `wont-fix` as closed, and the collapse check
    # compares the miss class as well as the row. The cost, accepted: a wont-fix row that fails
    # verify again opens one new miss, which then collapses the failures after it.
    # `deferred` IS outstanding — postponed work is still work — so it stays open in both.
    def _verdict(m):
        return (latest.get(m.get("miss_id")) or {}).get("verdict_after")

    open_misses = [m for m in opened if _verdict(m) not in ("Verified", "wont-fix")]
    wont_fix = [m for m in opened if _verdict(m) == "wont-fix"]
    resolved = [m for m in opened if _verdict(m) == "Verified"]

    linked = [m for m in opened if m.get("origin_confidence") == "linked"]
    excluded = len(opened) - len(linked)

    # RECOMPUTE the share per fix run before bucketing (SCHEMA §8: derived metrics
    # are computed at report time, never trusted from storage). Two reasons this is
    # not merely defensive. (1) The stored value is written one record at a time, so
    # a run that closed four misses stamped shared:1, shared:2, shared:3, shared:4 —
    # only the last is right, and the stream is append-only so none can be edited.
    # (2) Records written before 2026-08-28 carry cost_attribution:"none" from the
    # empty-reqs_touched bug: a `framework` or `docs` repo has no REQs, so the old
    # divisor collapsed and every measured window in those repos was discarded as
    # unattributable. Counting the miss_ids actually closed against each fix_run_id
    # recovers both cases from data already on the stream.
    closed_per_run = {}
    for f in fixes:
        if f.get("fix_run_id") and f.get("miss_id"):
            closed_per_run.setdefault(f["fix_run_id"], set()).add(f["miss_id"])

    def _attribution(f):
        # `none` is only honest where there is genuinely nothing to divide: no run
        # matched, or the window itself could not be computed. Anything else with a
        # real window is a share, and how many ways it splits is countable.
        if not f.get("tokens_scope") or f.get("tokens_scope") == "none":
            return "none"
        if not f.get("fix_run_id"):
            return "none"
        # THE RECOUNT WINS OVER THE STORED VALUE — INCLUDING OVER A STORED `sole`.
        #
        # This was the bug (found 2026-08-31, on this repo's own live data). The
        # emitter stamps attribution one record at a time, so a run that closed nine
        # misses wrote sole, shared:2, shared:3 … shared:9 — the FIRST record is
        # stamped `sole` because at that instant it was the only miss the run had
        # closed. Short-circuiting on a stored `sole` therefore preserved exactly the
        # value the recompute exists to correct, and it did so in the worst possible
        # column: `sole` is the HEADLINE cost figure, the one §5.5.3 reserves for
        # actual measurements. One whole multi-miss window was being reported as the
        # measured cost of a single repair, once per multi-miss run, silently and
        # upward.
        #
        # `sole` now means what §5.5.3 says it means — the run closed exactly one
        # miss — and that is a fact about the finished stream, not about the order
        # records happened to be written in.
        n = len(closed_per_run.get(f["fix_run_id"]) or {f.get("miss_id")})
        return "sole" if n <= 1 else "shared:%d" % n

    for f in fixes:
        f["cost_attribution_computed"] = _attribution(f)

    sole = [f for f in fixes if f["cost_attribution_computed"] == "sole"]
    shared = [f for f in fixes if f["cost_attribution_computed"].startswith("shared:")]
    unattributable = sum(1 for f in fixes if f["cost_attribution_computed"] == "none")
    recovered = sum(1 for f in fixes
                    if f.get("cost_attribution") == "none"
                    and f["cost_attribution_computed"] != "none")

    def tok(fs):
        """Sum tokens_out over the records that ACTUALLY CARRY IT, and say how many.

        `or 0` cannot distinguish an absent field from a recorded zero, so the
        obvious one-liner averages an unmeasured repair in as a FREE repair and
        understates rework — in the direction that flatters the framework. That is
        the same defect class the miss stream exists to expose, appearing in the
        tool that measures it: SCHEMA.md §2.5 says an absent optional stays null and
        is never coerced to zero, and cost_usd already honours that (it is not pooled
        across harnesses for exactly this reason). The token mean had the identical
        hazard and no guard.

        Fixed 2026-08-31 from TfLens TF-005. cost_sole_n still carries the record
        count separately, so excluding unpriced records from the divisor loses no
        information — and returning the denominator alongside the sum is what lets a
        consumer agree with this reference AND be correct, which is the position the
        old behaviour made impossible."""
        priced = [f for f in fs if f.get("tokens_out") is not None]
        return sum(f["tokens_out"] for f in priced), len(priced)

    sole_tokens, sole_priced_n = tok(sole)
    shared_priced = [f for f in shared if f.get("tokens_out") is not None]

    # Dollars exist ONLY where a harness measured them. Claude Code carries
    # cost_usd:null permanently (SCHEMA.md §4) and are never priced from a rate card
    # here — a pooled sum over mixed harnesses would silently under-report.
    #
    # A null was never the only way to have no money figure, though. An OpenCode run on a
    # subscription records cost_usd 0.0 — a real, measured zero, because the plan was already
    # paid for — and averaging that in as a FREE repair is the TF-005 defect again, in the
    # column right beside the one TF-005 was found in. Only a `metered` record is money
    # (SCHEMA.md §2.5b). A record written before billing_mode existed is admitted on its old
    # terms, and counted, so the change does not silently rewrite the past.
    paid = [f for f in sole if f.get("cost_usd") is not None
            and (f.get("billing_mode") in (None, "metered"))]
    unpriced_subscription_n = len([f for f in sole if f.get("cost_usd") is not None
                                   and f.get("billing_mode") not in (None, "metered")])
    # And the figure that works on every harness: what the repair's tokens cost at list price,
    # worked out here from the tokens the record carries. It is the only money-shaped number a
    # Claude Code repair can have, because a Max subscription bills nothing per token.
    listed = [p for p in (list_price(REPO_OF.get(id(f), ""), f) for f in sole) if p is not None]
    escaped = [m for m in opened if m.get("found_by") in ("owner", "production")]
    design = [m for m in opened if m.get("miss_class") == "unspecified-gap"]

    # Discovery cost beside fix cost, per miss (SCHEMA.md §5.5.12; TechieBlog TF-004). A miss written
    # before 2026-11-05 carries no discovery field: it is "not recorded", outside every divisor, never a
    # zero. "not-measured" is a record that says why it has no window of its own.
    disc_measured = [m for m in opened if m.get("discovery_scope") not in (None, "not-measured")
                     and m.get("discovery_tokens_out") is not None]
    disc_not = [m for m in opened if m.get("discovery_scope") == "not-measured"]
    fixes_of = defaultdict(list)
    for f in fixes:
        if f.get("miss_id") in known:
            fixes_of[f["miss_id"]].append(f)
    def _fix_cost(mid):
        """the latest fix's tokens out: whole when it was the run's only fix, its share (labelled) when shared"""
        fs = sorted(fixes_of.get(mid) or [], key=lambda r: r.get("ts") or "")
        if not fs:
            return {"fix": "no fix yet"}
        f = fs[-1]; att = f.get("cost_attribution_computed") or f.get("cost_attribution") or "none"
        if f.get("tokens_out") is None or att == "none":
            return {"fix": "not measured"}
        if att == "sole":
            return {"fix": "measured", "fix_tokens_out": f["tokens_out"]}
        n = int(att.split(":")[1]) if ":" in att else 1
        return {"fix": "apportioned 1/%d" % n, "fix_tokens_out": round(float(f["tokens_out"]) / n, 1)}
    per_miss = []
    for m in sorted(disc_measured + disc_not, key=lambda r: r.get("ts") or ""):
        row = {"miss_id": m.get("miss_id"), "req_id": m.get("req_id"), "found_phase": m.get("found_phase")}
        if m in disc_measured:
            row.update({"discovery": "measured", "discovery_tokens_out": m["discovery_tokens_out"],
                        "discovery_s": m.get("discovery_s")})
        else:
            row.update({"discovery": "not measured", "discovery_why": m.get("discovery_why")})
        row.update(_fix_cost(m.get("miss_id")))
        per_miss.append(row)

    # Owner reviews (§5.5.9): how many corrections each phase's output needed, and what
    # producing it and correcting it cost. Token means divide by the records that carry the
    # figure (§5.5.8), never by all of them.
    def _mean(key):
        xs = [r[key] for r in reviews if isinstance(r.get(key), (int, float))]
        return (round(float(sum(xs)) / len(xs), 1) if len(xs) >= MIN_N else None), len(xs)
    tp, tp_n = _mean("tokens_produce")
    tc, tc_n = _mean("tokens_correct")

    return {
        "misses_total": len(opened),
        "miss_fixes_total": len(fixes),
        "orphan_fixes": orphans,
        "open_misses": len(open_misses),
        "wont_fix": len(wont_fix),
        "resolved_misses": len(resolved),
        "amendments_applied": amended,
        "orphan_amends": orphan_amends,
        "misses_voided_n": len(voided),
        "misses_voided": voided,
        "miss_voids_orphaned_n": len(voids) - len(voided),
        # Denominator is records that CARRY the field — why_missed is optional (§5.5.6)
        # and a missing value means "not assessed", never a zero for some category —
        # AND records that COULD have carried it: one written before 2026-08-28 had no
        # such field to fill, so counting it as unassessed understates the practice.
        "why_missed_n": sum(1 for m in opened if m.get("why_missed")),
        "why_missed_eligible": sum(1 for m in opened if _eligible(m, "why_missed")),
        "why_missed_predates_field": sum(1 for m in opened if not _eligible(m, "why_missed")),
        "why_missed": OrderedDict(
            sorted(Counter(m["why_missed"] for m in opened if m.get("why_missed")).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        # An escape with no why_missed wastes the most valuable record in the stream:
        # something got past every gate and nobody recorded why nothing caught it.
        "escapes_missing_why": sum(1 for m in opened
                                   if m.get("found_by") in ("owner", "production")
                                   and not m.get("why_missed")
                                   and _eligible(m, "why_missed")),
        # Whose gap (§5.5.10, FR-32): the four-question sort. Same denominator rule as
        # why_missed — records that carry it, out of records that could have.
        "sort_n": sum(1 for m in opened if m.get("sort")),
        "sort_eligible": sum(1 for m in opened if _eligible(m, "sort")),
        "sort_predates_field": sum(1 for m in opened if not _eligible(m, "sort")),
        "sort": OrderedDict(
            sorted(Counter(m["sort"] for m in opened if m.get("sort")).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        # Owner reviews (§5.5.9)
        "reviews_n": len(reviews),
        "review_corrections": sum(r["corrections"] for r in reviews if isinstance(r.get("corrections"), int)),
        "reviews_by_phase": OrderedDict(
            sorted(Counter(r.get("phase") or "?" for r in reviews).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        "review_tokens_produce_mean": tp, "review_tokens_produce_n": tp_n,
        "review_tokens_correct_mean": tc, "review_tokens_correct_n": tc_n,
        "class_distribution": OrderedDict(
            sorted(Counter(m.get("miss_class") or "?" for m in opened).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        "found_by": OrderedDict(
            sorted(Counter(m.get("found_by") or "?" for m in opened).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        "design_miss_share": pct(len(design), len(opened)) if len(opened) >= MIN_N
                             else "insufficient data (n=%d)" % len(opened),
        "escape_share": pct(len(escaped), len(opened)) if len(opened) >= MIN_N
                        else "insufficient data (n=%d)" % len(opened),
        # Attribution-bounded. The denominator is `linked` records ONLY.
        "attributed_n": len(linked),
        "attribution_excluded": excluded,
        "by_origin_phase": OrderedDict(
            sorted(Counter(m.get("origin_phase") or "?" for m in linked).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        "by_origin_model": OrderedDict(
            sorted(Counter(m.get("origin_model") or "?" for m in linked).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        "by_origin_agent": OrderedDict(
            sorted(Counter(m.get("origin_agent") or "?" for m in linked).items(),
                   key=lambda kv: (-kv[1], kv[0]))),
        # Cost-attribution-bounded. Measured and apportioned NEVER combine.
        "cost_sole_n": len(sole),
        "cost_shared_n": len(shared),
        "cost_unattributable_n": unattributable,
        # Windows the stream had written off as unattributable that the recomputed
        # divisor recovers. Reported so a jump in the cost figures is explained by
        # a fixed derivation rather than looking like the work got more expensive.
        "cost_recovered_n": recovered,
        # The divisor is the records that CARRY a token count, never all of them —
        # and it is published beside the figure (`_n`) so a consumer can reproduce
        # it exactly rather than choosing between agreeing and being right.
        # TfLens TF-005, fixed 2026-08-31.
        "tokens_per_miss_measured": round(float(sole_tokens) / sole_priced_n, 1)
                                    if sole_priced_n >= MIN_N else None,
        "tokens_per_miss_measured_n": sole_priced_n,
        "tokens_unrecorded_sole_n": len(sole) - sole_priced_n,
        "tokens_per_miss_apportioned": round(
            sum(float(f["tokens_out"])
                / int(f["cost_attribution_computed"].split(":")[1])
                for f in shared_priced) / len(shared_priced), 1)
            if len(shared_priced) >= MIN_N else None,
        "tokens_per_miss_apportioned_n": len(shared_priced),
        "tokens_unrecorded_shared_n": len(shared) - len(shared_priced),
        "cost_usd_per_miss_measured": round(
            sum(f["cost_usd"] for f in paid) / len(paid), 4) if len(paid) >= MIN_N else None,
        "cost_usd_records": len(paid),
        # Repairs whose dollars were measured and are NOT money: a subscription's zero, a local
        # model's absent bill. Printed beside the figure, never inside it.
        "cost_usd_excluded_not_money_n": unpriced_subscription_n,
        "cost_list_usd_per_miss": round(
            sum(listed) / len(listed), 4) if len(listed) >= MIN_N else None,
        "cost_list_usd_records": len(listed),
        "discovery_tokens_per_miss": round(float(sum(m["discovery_tokens_out"] for m in disc_measured)) / len(disc_measured), 1)
                                     if len(disc_measured) >= MIN_N else None,
        "discovery_minutes_per_miss": round(sum((m.get("discovery_s") or 0) for m in disc_measured) / 60.0 / len(disc_measured), 1)
                                      if len(disc_measured) >= MIN_N else None,
        "discovery_measured_n": len(disc_measured),
        "discovery_not_measured_n": len(disc_not),
        "discovery_not_recorded_n": len(opened) - len(disc_measured) - len(disc_not),
        "per_miss_cost": per_miss,
    }


def analyse_phases(runs):
    """PER-PHASE EFFORT — what each `cmd` actually cost: time, tokens, which model,
    how much fan-out. SCHEMA.md §2 / §2.5 / §2.6.

    The unit is the RUN, aggregated by `cmd`. It is NOT per-feature cycle time —
    §0's non-goal is unchanged, and nothing here is keyed on a REQ or a ticket.

    THREE SEPARATIONS ARE ENFORCED HERE, not merely documented, because each one is
    a way this block could quietly lie:

      1. TOKENS.  A run whose window could not be computed carries
         tokens_scope:"none" (or no scope at all) and has NO token numbers. It is
         excluded from every token figure and counted in `tokens_unmeasured_n`.
         Averaging it in as zero is exactly the TF-005 defect one stream over —
         `or 0` cannot tell an absent field from a measured zero, and the error
         always flatters the framework.

      2. FAN-OUT.  `subagent_runs` is only meaningful on a tokens_scope:"tree"
         record. A "main"-scope window never LOOKED at the subagent transcripts, so
         its 0 means "not observed", not "none ran". Pooling the two would report
         confident fan-out figures largely composed of runs that could not have
         seen a subagent. Tree-scope only, with the exclusion printed.

      3. DOLLARS.  Never pooled across harness (SCHEMA.md §4). Claude
         carry cost_usd:null permanently; a sum over mixed records under-reports
         silently. Reported per harness or not at all.

    Backfilled runs are excluded outright: a reconstructed duration is a guess, and
    an effort report built on guesses is the kind of number that cannot be defended
    when someone asks how it was measured."""
    live = [r for r in runs if r.get("kind", "run") == "run" and not r.get("backfilled")]

    # A run that carries both ends but no `duration_s` was silently worth ZERO TIME here,
    # while its tokens still counted — so a phase's total time was a sum over some of its
    # runs and its tokens a sum over others (found 2026-09-07: the reset's own 13 runs
    # reported 16h49m, because 6 of them predate the field and the true figure is ~55h).
    # Deriving it is arithmetic on two recorded facts, not a guess, so it is done — and
    # counted, so the report can say how many of its minutes were derived rather than read.
    # `ended` itself may be absent on an older record; SCHEMA.md's own rule is that `ended`
    # IS the moment the record was written, which is exactly what `ts` holds.
    def _secs(a, b):
        try:
            fmt = "%Y-%m-%dT%H:%M:%SZ"
            return int((datetime.strptime(b, fmt) - datetime.strptime(a, fmt)).total_seconds())
        except Exception:
            return None

    # A stored duration of zero or less is not a measurement: it is an impossible record
    # (`ended` before `started`) that reached the stream before the emitter refused those.
    # Treat it as absent so it is re-derived here, and -- when the timestamps are just as
    # impossible -- excluded from every figure below rather than admitted by a truthiness
    # test. tests/regression/run.sh tf_015.
    derived_n = 0
    negative_durations = sum(1 for r in live
                             if isinstance(r.get("duration_s"), (int, float)) and r["duration_s"] < 0)
    for r in live:
        if _dur(r) is not None or not r.get("started"):
            continue
        end = r.get("ended") or r.get("ts")
        if not end:
            continue
        d = _secs(r["started"], end)
        if d is not None and d >= 0:
            r["duration_s"] = d
            r["duration_derived"] = "ended" if r.get("ended") else "ts"
            derived_n += 1

    def scope_of(r):
        return r.get("tokens_scope") or "absent"

    scope_cov = Counter(scope_of(r) for r in live)

    def has_tokens(r):
        return scope_of(r) not in ("none", "absent") and r.get("tokens_out") is not None

    def sees_subagents(r):
        # ONLY a tree-scope window observed the subagent transcripts at all — AND
        # only a record written after the field existed could carry the count. Both
        # exclusions are real and they are DIFFERENT, so they are reported apart:
        # "we did not look" and "we could not have looked" are separate facts, and
        # the §3.5 rule for a late-added field says say which.
        return scope_of(r) == "tree" and r.get("subagent_runs") is not None

    grand_out = sum(r.get("tokens_out") or 0 for r in live if has_tokens(r))
    grand_dur = sum(_dur(r) or 0 for r in live if _dur(r) is not None)

    phases = OrderedDict()
    for cmd in sorted({r.get("cmd") or "?" for r in live}):
        rs = [r for r in live if (r.get("cmd") or "?") == cmd]
        priced = [r for r in rs if has_tokens(r)]
        durs = [_dur(r) for r in rs if _dur(r) is not None]
        fan = [r for r in rs if sees_subagents(r)]

        models = defaultdict(lambda: {"runs": 0, "tokens_out": 0})
        # List price, COMPUTED HERE from the tokens the record carries (see list_price above —
        # pricing is a reporting job, and nothing priced is ever stored). Per model, attributed
        # only where the window ran ONE model, the same rule the measured dollars follow below.
        list_of = {}
        for r in priced:
            lp = list_price(REPO_OF.get(id(r), ""), r)
            if lp is None:
                continue
            list_of[id(r)] = lp
            ms = r.get("models") or ([r["model"]] if r.get("model") else [])
            if len(ms) == 1:
                models[ms[0]]["list_usd"] = round(models[ms[0]].get("list_usd", 0.0) + lp, 6)
        for r in priced:
            split = r.get("model_tokens_out")
            if isinstance(split, dict) and split:
                # The per-model SPLIT when the record carries it: a run that spent
                # 90% of its output on one model and 10% on another is a different
                # fact from an even split, and attributing the whole window to the
                # dominant model is how a per-model cost figure goes wrong.
                for m, t in split.items():
                    models[m]["tokens_out"] += t or 0
                for m in split:
                    models[m]["runs"] += 1
            elif r.get("model"):
                models[r["model"]]["runs"] += 1
                models[r["model"]]["tokens_out"] += r.get("tokens_out") or 0

        # Declared fan-out (what an agent typed) is kept BESIDE measured fan-out,
        # never merged with it — SCHEMA.md §2.6.
        declared = Counter()
        for r in rs:
            for a in (r.get("subagents") or []):
                declared[a] += 1

        spawns = [r.get("subagent_runs") or 0 for r in fan]
        sub_out = sum(r.get("tokens_out_subagents") or 0 for r in fan)
        fan_out_total = sum(r.get("tokens_out") or 0 for r in fan if has_tokens(r))

        # DOLLARS, and what each one means. A harness split was never enough: one OpenCode
        # machine mixes a flat-fee subscription (whose marginal cost is a true zero), a metered
        # API key (whose dollars are real money) and a local model (which has no bill at all),
        # and pooling those three produces a money figure that is neither the money spent nor
        # the effort used. `billing_mode` is the separation; only `metered` is money.
        cost_by_harness = defaultdict(float)
        cost_n = Counter()
        cost_by_mode = defaultdict(float)
        mode_n = Counter()
        model_usd = defaultdict(float)
        model_usd_n = Counter()
        plan_by_model = defaultdict(float)
        usd_unattributed, usd_unattributed_n = 0.0, 0
        for r in priced:
            mode = r.get("billing_mode") or "unrecorded"
            mode_n[mode] += 1
            if r.get("cost_usd") is not None:
                cost_by_harness[r.get("harness") or "?"] += r["cost_usd"]
                cost_n[r.get("harness") or "?"] += 1
                cost_by_mode[mode] += r["cost_usd"]
                if mode == "plan":
                    ms = r.get("models") or ([r["model"]] if r.get("model") else [])
                    if len(ms) == 1:
                        plan_by_model[ms[0]] += r["cost_usd"]
                if mode == "metered":
                    # Per-model spend is attributed ONLY where the window ran one model.
                    # Splitting one window's dollars across several models by their token
                    # share is arithmetic, not measurement — the same line §5.5.3 draws
                    # between `sole` and `shared`, one stream over.
                    ms = r.get("models") or ([r["model"]] if r.get("model") else [])
                    if len(ms) == 1:
                        model_usd[ms[0]] += r["cost_usd"]
                        model_usd_n[ms[0]] += 1
                    else:
                        usd_unattributed += r["cost_usd"]
                        usd_unattributed_n += 1

        tok = lambda k: sum(r.get(k) or 0 for r in priced)
        phases[cmd] = {
            "runs": len(rs),
            "duration_s": {
                "total": sum(durs),
                "median": median(durs),
                "max": max(durs) if durs else None,
                "n": len(durs),
                # how many of those minutes were computed from the record's own two
                # timestamps because the record predates `duration_s` — arithmetic on
                # recorded facts, but the reader is told rather than left to assume.
                "derived_n": sum(1 for r in rs if r.get("duration_derived")),
            },
            "share_of_duration": pct(sum(durs), grand_dur),
            "tokens_measured_n": len(priced),
            "tokens_unmeasured_n": len(rs) - len(priced),
            "tokens": {
                "in": tok("tokens_in"), "out": tok("tokens_out"),
                "cache_read": tok("tokens_cache_read"), "cache_write": tok("tokens_cache_write"),
            },
            "tokens_out_median": median([r.get("tokens_out") or 0 for r in priced]),
            "share_of_tokens_out": pct(tok("tokens_out"), grand_out),
            "tokens_out_per_run": (round(float(tok("tokens_out")) / len(priced), 1)
                                   if len(priced) >= MIN_N else None),
            "models": OrderedDict(sorted(
                ((m, dict(v)) for m, v in models.items()),
                key=lambda kv: (-kv[1]["tokens_out"], kv[0]))),
            "harnesses": OrderedDict(sorted(Counter(r.get("harness") or "?" for r in rs).items())),
            "modes": OrderedDict(sorted(Counter(r.get("mode") or "—" for r in rs).items())),
            # A phase run in named modes (a reset's sessions, a build's fresh/fix passes)
            # is several different jobs under one `cmd`. The per-mode split says which,
            # in the order they happened. Same denominators as the phase above: a run
            # with no computable window contributes no tokens, never a zero.
            "by_mode": OrderedDict(
                (mode, {
                    "runs": len([r for r in rs if (r.get("mode") or "—") == mode]),
                    "duration_s": sum(_dur(r) or 0
                                      for r in rs if (r.get("mode") or "—") == mode),
                    "tokens_out": sum(r.get("tokens_out") or 0
                                      for r in rs if (r.get("mode") or "—") == mode and has_tokens(r)),
                    "tokens_unmeasured_n": len([r for r in rs
                                                if (r.get("mode") or "—") == mode and not has_tokens(r)]),
                    "files_written": sum(r.get("files_written") or 0
                                         for r in rs if (r.get("mode") or "—") == mode),
                    "first_started": min((r.get("started") or "" for r in rs
                                          if (r.get("mode") or "—") == mode), default=""),
                })
                for mode in sorted({(r.get("mode") or "—") for r in rs},
                                   key=lambda m: min((r.get("started") or "" for r in rs
                                                      if (r.get("mode") or "—") == m), default=""))),
            "build_result": OrderedDict(sorted(Counter(r.get("build_result") or "—" for r in rs).items())),
            "reqs_touched_total": sum(r.get("reqs_count") or 0 for r in rs),
            "files_written_total": sum(r.get("files_written") or 0 for r in rs),
            "subagents_declared": OrderedDict(sorted(declared.items(), key=lambda kv: (-kv[1], kv[0]))),
            # Tree-scope ONLY. `observed_n` is the denominator for every figure in
            # this block and is printed with it — an exclusion the reader cannot see
            # is indistinguishable from a bug (SCHEMA.md §6).
            "fanout": {
                "observed_n": len(fan),
                "unobserved_n": len(rs) - len(fan),
                # Two different reasons, never merged into one number.
                "unobserved_not_tree": sum(1 for r in rs if scope_of(r) != "tree"),
                "unobserved_predates_field": sum(
                    1 for r in rs
                    if scope_of(r) == "tree" and r.get("subagent_runs") is None),
                "spawns_total": sum(spawns),
                "spawns_median": median(spawns),
                "spawns_max": max(spawns) if spawns else None,
                "runs_with_fanout": sum(1 for s in spawns if s > 0),
                "tokens_out_subagents": sub_out,
                "subagent_share_of_tokens_out": pct(sub_out, fan_out_total),
            },
            "routing": {
                "routed": sum(1 for r in rs if r.get("routed") is True),
                "drifted": sum(1 for r in rs if r.get("routed") is False),
                "unknown": sum(1 for r in rs if r.get("routed") is None),
            },
            # Dollars per harness, never pooled (SCHEMA.md §4).
            "cost_usd_by_harness": OrderedDict(
                (h, {"usd": round(v, 6), "records": cost_n[h]})
                for h, v in sorted(cost_by_harness.items())),
            # …and per billing mode, which is the separation that decides whether a number
            # is money at all (SCHEMA.md §2.5b).
            "billing_modes": OrderedDict(sorted(mode_n.items())),
            "cost_usd_by_billing_mode": OrderedDict(
                (mode, round(v, 6)) for mode, v in sorted(cost_by_mode.items())),
            "money_usd": round(cost_by_mode.get("metered", 0.0), 6),
            "money_records": mode_n.get("metered", 0),
            # A window that mixed a metered model with a subscription one really was billed, but
            # the bill cannot be separated from the part that was already paid for. Real money,
            # reported on its own line rather than folded into the headline or dropped.
            "money_mixed_usd": round(cost_by_mode.get("mixed", 0.0), 6),
            "money_mixed_records": mode_n.get("mixed", 0),
            "spend_by_model": OrderedDict(
                (m, {"usd": round(v, 6), "records": model_usd_n[m]})
                for m, v in sorted(model_usd.items(), key=lambda kv: (-kv[1], kv[0]))),
            "spend_unattributed": {"usd": round(usd_unattributed, 6), "records": usd_unattributed_n},
            # LIST PRICE — what these tokens would cost bought at the published rate. It is the
            # only figure that compares a subscription phase with a metered one, and it is a
            # price list applied to a measurement, never a bill. Reported apart from `money_usd`
            # for exactly that reason, with the unpriced count beside it.
            "list_usd": round(sum(list_of.values()), 6),
            "list_usd_records": len(list_of),
            "list_usd_unpriced_n": len(priced) - len(list_of),
            # A monthly plan reports dollars too, but they are ALLOWANCE CONSUMED against a
            # per-model limit, not an invoice — and they are the numbers that produce the limit
            # the fallback chain exists for, so they are worth their own line.
            "plan_allowance_usd": round(cost_by_mode.get("plan", 0.0), 6),
            "plan_allowance_records": mode_n.get("plan", 0),
            "plan_allowance_by_model": OrderedDict(
                (m, round(v, 6)) for m, v in sorted(plan_by_model.items(), key=lambda kv: -kv[1])),
        }

    return {
        "runs_live": len(live),
        "scope_coverage": OrderedDict(sorted(scope_cov.items())),
        "tokens_out_total": grand_out,
        "duration_s_total": grand_dur,
        # What the duration figures are actually built on. A total is only honest when the
        # reader is told what it left out: TechieBlog's 46 run records yield 32 usable ones.
        "duration_measured_n": len([r for r in live if _dur(r) is not None]),
        "duration_impossible_n": _dur_quality(live)[0],
        "duration_absent_n": _dur_quality(live)[1],
        "duration_recomputed_n": _dur_quality(live)[2],
        "phases": phases,
        "note": ("Per-phase effort over LIVE run records, aggregated by `cmd`. Token "
                 "figures exclude runs whose window could not be computed; fan-out "
                 "figures use tokens_scope='tree' records ONLY, because a 'main' "
                 "window never looked at the subagent transcripts and its 0 means "
                 "'not observed', not 'none ran'. The unit is the RUN, never the "
                 "feature — SCHEMA.md §0 non-goal, §2.6."),
    }


def app_name(repo):
    hits = glob.glob(os.path.join(repo, "docs", "*-Checklist.md"))
    if len(hits) == 1:
        return os.path.basename(hits[0])[: -len("-Checklist.md")]
    return os.path.basename(os.path.abspath(repo))


def project_type(repo):
    # Structural signal first and authoritative — see tf-emit.sh _project_type()
    # for why the framework repo is detected from its tree shape rather than from
    # core-config.yaml (that file is rsynced into every new app, so a value written
    # there would misclassify all of them). Not inferred: this is a fact about the
    # tree, so it never carries project_type_inferred.
    if (os.path.isfile(os.path.join(repo, "scaffold-brownfield.sh"))
            and os.path.isdir(os.path.join(repo, ".tfcore", "tasks"))):
        return "framework", False
    cfg = os.path.join(repo, ".tfcore", "core-config.yaml")
    try:
        text = open(cfg, encoding="utf-8").read()
    except Exception:
        return "app", True
    m = re.search(
        r"^metrics:[ \t]*$(?:\n(?:[ \t]+.*|[ \t]*))*?\n[ \t]+project_type:[ \t]*"
        r"[\"']?(app|library|docs|framework)[\"']?[ \t]*$",
        text, re.M,
    )
    return (m.group(1), False) if m else ("app", True)


def has_commit_hook(repo):
    """Is the commit-telemetry hook installed in THIS clone? A filesystem read,
    never a git call, so --report stays agent-safe. The hook lives in .git/, which
    is not part of the repository, so every clone needs its own — a machine that
    never ran update-framework.sh records nothing until it does."""
    git = os.path.join(repo, ".git")
    hooks = None
    if os.path.isdir(git):
        hooks = os.path.join(git, "hooks")
    elif os.path.isfile(git):
        try:
            for line in open(git, encoding="utf-8"):
                if line.startswith("gitdir:"):
                    gd = line.split(":", 1)[1].strip()
                    if not os.path.isabs(gd):
                        gd = os.path.join(repo, gd)
                    hooks = os.path.join(gd, "hooks")
                    break
        except Exception:
            return None
    if not hooks:
        return None          # not a work tree — say nothing rather than warn
    # pre-commit since 2026-08-11; post-commit is the retired form, still counted
    # so a clone that has not been refreshed does not read as "no telemetry".
    return any(os.path.isfile(os.path.join(hooks, h))
               for h in ("pre-commit", "post-commit"))


def run_git(repo, args, soft=False):
    try:
        out = subprocess.run(["git"] + args, cwd=repo, stdout=subprocess.PIPE,
                             stderr=subprocess.PIPE, check=True)
        return out.stdout.decode("utf-8", "replace")
    except Exception as e:
        if soft:
            return None      # the hook path: a commit must never fail over telemetry
        die("git failed in %s: %s" % (repo, e))


# ------------------------------------------------------- backfill: commits
PREFIX_RE = re.compile(r"^(feat|fix|docs|chore|refactor|test|build)([(!: ]|$)")
SHORTSTAT_RE = re.compile(r"(\d+) files? changed(?:, (\d+) insertions?\(\+\))?(?:, (\d+) deletions?\(-\))?")


def backfill_commits(repo, dry_run, limit=None, quiet=False):
    """Reconcile commits.jsonl against `git log` — the ONE source that is already
    replicated to every machine by push/pull.

    git log is itself an append-only log, so these records are as trustworthy as
    live ones. They are NOT flagged backfilled and need no separation in reporting.

    Idempotent and gap-filling: every sha already in the stream is skipped, so
    running this repeatedly is free, and a commit made on another machine (or on
    this one before the hook existed) is picked up the next time it runs. That is
    what makes the post-commit hook a reconciler rather than a lossy appender."""
    app = app_name(repo)
    existing = {r.get("sha") for r in read_stream(repo, "commits")}
    branch = run_git(repo, ["rev-parse", "--abbrev-ref", "HEAD"], soft=quiet)
    if branch is None:
        return 0
    branch = branch.strip() or "detached"
    log_args = ["log", "--reverse", "--shortstat", "--date=format-local:%Y-%m-%dT%H:%M:%SZ",
                "--format=\x01%h\x02%cd\x02%s"]
    if limit:
        log_args.insert(1, "-n%d" % limit)
    raw = run_git(repo, log_args, soft=quiet)
    if raw is None:
        return 0
    records, skipped = [], 0
    for chunk in raw.split("\x01"):
        if not chunk.strip():
            continue
        head, _, rest = chunk.partition("\n")
        parts = head.split("\x02")
        if len(parts) < 3:
            continue
        sha, when, subject = parts[0], parts[1], parts[2]
        if sha in existing:
            skipped += 1
            continue
        m = SHORTSTAT_RE.search(rest)
        files = int(m.group(1)) if m else 0
        ins = int(m.group(2) or 0) if m else 0
        dele = int(m.group(3) or 0) if m else 0
        pm = PREFIX_RE.match(subject.strip())
        records.append(OrderedDict([
            ("v", 1), ("ts", when), ("kind", "commit"), ("app", app),
            ("sha", sha), ("files", files), ("insertions", ins), ("deletions", dele),
            ("subject_prefix", pm.group(1) if pm else None),  # subject itself is DISCARDED
            ("branch", branch),
        ]))
    if not quiet:
        print("→ backfill-commits %s: %d new, %d already recorded" % (repo, len(records), skipped))
    emit(repo, "commits", records, dry_run, quiet=quiet)
    return len(records)


# --------------------------------------------------------- backfill: gates
ROW_RE = re.compile(r"^\|\s*(REQ-(UI|FN|RAG|NFR)-\d+)\s*\|(.*)$")
DATE_RE = re.compile(r"(20\d\d-\d\d-\d\d)")

# Remark markers -> (gate, failure_class). Matched against the Remarks cell ONLY to
# CLASSIFY it. The remark text itself is never stored — it is requirement prose.
REMARK_MARKERS = [
    (re.compile(r"⚠\s*visual", re.I), "visual", None),
    (re.compile(r"visual[- ]fail|overlap|off-?viewport|clipped|mockup[- ]drift", re.I), "visual", None),
    (re.compile(r"⚠\s*render gate|render-?empty|render-?error|renders empty", re.I), "render", "blank-data"),
    (re.compile(r"⚠\s*UAT bug", re.I), "escaped", None),
    (re.compile(r"build (error|failed)|NETSDK|compile error", re.I), "build", "build-error"),
    (re.compile(r"naming|prefix violation|coding[- ]standard", re.I), "standards", "naming"),
    (re.compile(r"assert|expected .* got|spec failed|test failed", re.I), "acceptance", "assert-fail"),
]
CLASS_MARKERS = [
    (re.compile(r"overlap", re.I), "overlap"),
    (re.compile(r"clip", re.I), "clipped"),
    (re.compile(r"off-?viewport|off-?screen", re.I), "offscreen"),
    (re.compile(r"zero rows|no rows|0 rows", re.I), "zero-rows"),
    (re.compile(r"blank|empty", re.I), "blank-data"),
    (re.compile(r"exception|unhandled", re.I), "exception"),
]

STATUS_TO_VERDICT = {
    "verified": "Verified",
    "done (pre-existing)": "Done (pre-existing)",
    "needs re-verify": "Needs re-verify",
    "fail": "FAIL",
    "blocked": "Blocked",
    "implemented": "Implemented",
}


def classify(remark):
    gate, fclass = None, None
    for rx, g, fc in REMARK_MARKERS:
        if rx.search(remark):
            gate, fclass = g, fc
            break
    if gate and not fclass:
        for rx, fc in CLASS_MARKERS:
            if rx.search(remark):
                fclass = fc
                break
        fclass = fclass or "other"
    return gate, fclass


def backfill_gates(repo, dry_run):
    """The Requirements Status table is a mutated-in-place SNAPSHOT, not a log.
    A REQ that failed three times then passed is indistinguishable from one that
    passed first try. `attempt` is NOT recoverable — it is assumed, always, and
    always listed in `inferred`. This data is context and volume, never evidence
    for a published rate."""
    app = app_name(repo)
    ptype, ptype_inf = project_type(repo)
    checklists = glob.glob(os.path.join(repo, "docs", "*-Checklist.md"))
    if not checklists:
        die("no docs/*-Checklist.md in %s" % repo)

    already = {r.get("req_id") for r in read_stream(repo, "gates") if r.get("backfilled")}
    records, skipped_status, skipped_dup = [], Counter(), 0

    for path in checklists:
        for line in open(path, encoding="utf-8"):
            m = ROW_RE.match(line.rstrip("\n"))
            if not m:
                continue
            req_id, req_class = m.group(1), m.group(2)
            cells = [c.strip() for c in m.group(3).split("|")]
            if len(cells) < 3:
                continue
            status = re.sub(r"[*`_]", "", cells[1]).strip()
            remark = cells[3] if len(cells) > 3 else ""
            verdict = STATUS_TO_VERDICT.get(status.lower())
            if not verdict:
                skipped_status[status or "(blank)"] += 1
                continue
            if req_id in already:
                skipped_dup += 1
                continue

            date = DATE_RE.search(remark)
            ts = (date.group(1) if date else "1970-01-01") + "T00:00:00Z"
            inferred = ["attempt"]

            # A remark that names a failure is evidence of a PRIOR attempt that the
            # snapshot no longer shows. It is the only extra history recoverable.
            gate, fclass = classify(remark)
            attempt = 1
            if gate and verdict in ("Verified", "Done (pre-existing)"):
                records.append(OrderedDict([
                    ("v", 1), ("ts", ts), ("kind", "gate"), ("app", app),
                    ("project_type", ptype), ("run_id", "backfill"),
                    ("req_id", req_id), ("req_class", req_class), ("attempt", 1),
                    ("verdict", "Needs re-verify"), ("gate", gate),
                    ("gates_run", []), ("failure_class", fclass), ("prior_verdict", None),
                    ("backfilled", True),
                    ("inferred", ["attempt", "gate", "failure_class", "gates_run", "verdict"]),
                ]))
                attempt = 2

            rec = OrderedDict([
                ("v", 1), ("ts", ts), ("kind", "gate"), ("app", app),
                ("project_type", ptype), ("run_id", "backfill"),
                ("req_id", req_id), ("req_class", req_class), ("attempt", attempt),
                ("verdict", verdict),
                ("gate", gate if verdict not in ("Verified", "Done (pre-existing)") else None),
                ("gates_run", []),           # unknown — the snapshot never recorded which gates ran
                ("failure_class", fclass if verdict not in ("Verified", "Done (pre-existing)") else None),
                ("prior_verdict", None),
                ("backfilled", True),
            ])
            if rec["gate"]:
                inferred += ["gate", "failure_class"]
            inferred += ["gates_run", "prior_verdict"]
            if not date:
                inferred.append("ts")
            rec["inferred"] = inferred
            if ptype_inf:
                rec["project_type_inferred"] = True
            records.append(rec)

    print("→ backfill-gates %s (project_type=%s%s)" % (repo, ptype, ", INFERRED" if ptype_inf else ""))
    print("   %d records to write, %d REQs already backfilled (skipped)" % (len(records), skipped_dup))
    if skipped_status:
        print("   rows skipped — status is not a verify verdict: " +
              ", ".join("%s×%d" % (k, v) for k, v in sorted(skipped_status.items())))
    print("   EVERY record is flagged backfilled:true. `attempt` is INFERRED on all of them.")
    print("   This set CANNOT support a published first-pass rate. See SCHEMA.md §7.")
    emit(repo, "gates", records, dry_run)
    return len(records)


# ------------------------------------------------------------------ report
def pct(num, den):
    return "—" if not den else "%.0f%%" % (100.0 * num / den)


def median(xs):
    xs = sorted(xs)
    if not xs:
        return None
    n = len(xs)
    return xs[n // 2] if n % 2 else (xs[n // 2 - 1] + xs[n // 2]) / 2.0


# ------------------------------------------------- estimates against actuals (SCHEMA.md §2.8)
EST_CMDS = ("build-phase", "verify-phase", "fix-issues", "triage")
# "triage" is the after-handoff step: *triage-and-fix and *triage-issues runs, pooled. Bugs a person found
# after the checks passed are never counted inside machine QA's fix-issues (owner, 2026-11-08).
EST_STEP_OF = {"build-phase": "build-phase", "verify-phase": "verify-phase", "fix-issues": "fix-issues",
               "triage-and-fix": "triage", "triage-issues": "triage"}
EST_LABEL = {"build-phase": "build-phase", "verify-phase": "verify-phase", "fix-issues": "fix-issues",
             "triage": "after handoff"}


def analyse_estimates(repos):
    """The reconciliation: each phase's latest estimate beside what the runs measured.

    TWO COLUMNS, NEVER ONE NUMBER. An estimate is a forecast and a run record is a measurement, and
    the fourth provenance separation (SCHEMA.md §6) keeps them apart: the estimate's mid and range sit
    beside the actual, and nothing here divides one by the other or writes either back.

    Per repo, per phase, per estimating model, the LATEST estimate batch (one `ts`) is read. Its rows
    give the phase's requirement set; per cmd, the rows that HAD a figure are the ones the actual is
    measured over, so like is compared with like when some rows had no precedent. The actual is the
    live (never backfilled, never voided) runs of that cmd whose reqs_touched meet those rows; a run
    that also touched other rows contributes the share of its tokens and time that its rows in the
    phase make up (rows in phase / reqs_count) and is counted as APPORTIONED — an inference, labelled
    as one (§6, third separation, applied to runs). Fewer than MIN_N runs: insufficient data."""
    out = {"phases": [], "repos_with_estimates": 0}
    for repo in repos:
        est = [e for e in read_stream(repo, "estimates") if e.get("kind") == "estimate"]
        if not est:
            continue
        out["repos_with_estimates"] += 1
        runs, _vn, _vr, _vo = apply_voids(read_stream(repo, "runs"), app_name(repo))
        runs = [r for r in runs if r.get("kind") == "run" and not r.get("backfilled")]
        # The latest FORECAST per phase and estimating model; a phase estimated only after the fact shows its
        # latest retro batch, labelled. A later hindsight estimate never replaces the forecast it would flatter.
        latest, latest_retro = {}, {}
        for e in est:
            key = (e.get("app") or app_name(repo), e.get("phase"), e.get("model"))
            pick = latest_retro if e.get("basis_note") == "retro" else latest
            if e.get("ts") and e["ts"] > pick.get(key, ""):
                pick[key] = e["ts"]
        for key, ts in latest_retro.items():
            latest.setdefault(key, ts)
        for (app, phase, model), ts in sorted(latest.items(), key=lambda kv: (str(kv[0][0]), kv[0][1] or 0, str(kv[0][2]))):
            batch = [e for e in est if (e.get("app") or app_name(repo)) == app and e.get("phase") == phase
                     and e.get("model") == model and e.get("ts") == ts]
            phase_rows = sorted({e["req_id"] for e in batch if e.get("req_id")})
            entry = {"app": app, "phase": phase, "model": model, "ts": ts, "rows_n": len(phase_rows), "cmds": {},
                     "retro": any(e.get("basis_note") == "retro" for e in batch)}
            # Runs that recorded no rows cannot be placed in ANY phase: their cost is real and is in no
            # actual. Counted per cmd over the whole repo and printed, never guessed into a phase.
            rowless = {c: sum(1 for r in runs if EST_STEP_OF.get(r.get("cmd")) == c and not (r.get("reqs_touched") or []))
                       for c in EST_CMDS}
            def _actual(steps, covered):
                """The live runs of these steps that touched the covered rows, each counting the share of its
                tokens and time its covered rows make up of its reqs_count (apportioned when below one)."""
                act = {"runs_n": 0, "apportioned_n": 0, "rowless_runs_in_repo_n": sum(rowless[c] for c in steps),
                       "tokens_out": 0.0, "tokens_n": 0, "tokens_unrecorded_n": 0, "tokens_main_scope_n": 0,
                       "duration_s": 0.0, "duration_n": 0}
                for r in runs:
                    if EST_STEP_OF.get(r.get("cmd")) not in steps:
                        continue
                    reqs = [q for q in (r.get("reqs_touched") or []) if isinstance(q, str)]
                    n = r.get("reqs_count") if isinstance(r.get("reqs_count"), int) and r.get("reqs_count") > 0 else len(reqs)
                    hit = covered.intersection(reqs)
                    if not hit or n <= 0:
                        continue
                    share = min(1.0, float(len(hit)) / n)
                    act["runs_n"] += 1
                    if share < 1.0:
                        act["apportioned_n"] += 1
                    tok = r.get("tokens_out")
                    if isinstance(tok, (int, float)) and r.get("tokens_scope") not in (None, "none"):
                        act["tokens_out"] += tok * share
                        act["tokens_n"] += 1
                        if r.get("tokens_scope") == "main":
                            act["tokens_main_scope_n"] += 1
                    else:
                        act["tokens_unrecorded_n"] += 1
                    d = _dur(r)
                    if d:
                        act["duration_s"] += d * share
                        act["duration_n"] += 1
                for f, nf in (("tokens_out", "tokens_n"), ("duration_s", "duration_n")):
                    act[f] = int(round(act[f])) if act[nf] >= MIN_N else "insufficient data (n=%d)" % act[nf]
                return act

            row_rec = {(e.get("cmd"), e["req_id"]): e for e in batch if e.get("req_id")}
            covered_of = {c: {q for (cc, q), e in row_rec.items() if cc == c and e.get("basis") != "none"} for c in EST_CMDS}
            for cmd in EST_CMDS:
                total = next((e for e in batch if e.get("cmd") == cmd and e.get("req_id") is None), None)
                covered = covered_of[cmd]
                act = _actual({cmd}, covered)
                position = {}
                for f in ("tokens_out", "duration_s"):
                    e_f = (total or {}).get(f)
                    a_f = act[f]
                    if isinstance(e_f, dict) and isinstance(a_f, int):
                        position[f] = "below" if a_f < e_f["low"] else ("above" if a_f > e_f["high"] else "within")
                    else:
                        position[f] = None
                entry["cmds"][cmd] = {
                    "estimate": {"tokens_out": (total or {}).get("tokens_out"), "duration_s": (total or {}).get("duration_s"),
                                 "basis": (total or {}).get("basis"), "basis_runs": (total or {}).get("basis_runs"),
                                 "rows_covered": len(covered)},
                    "actual": act, "actual_in_range": position}
            # The phase in three parts, each estimate beside actual: build, machine QA (verify + fix) and after
            # handoff (triage). Verify and fix are added only when their estimates cover the same rows, and
            # their actuals only when both are numbers: a sum over different rows is not one figure.
            def _part(cmds):
                """Estimate and actual over the SAME rows: those every step of the part had a figure for. The
                estimate is the sum of those rows' figures; the actual is the part's runs on those rows."""
                covered = set.intersection(*[covered_of[c] for c in cmds])
                part = {"rows_covered": len(covered), "estimate": {}, "actual": _actual(set(cmds), covered)}
                for f in ("tokens_out", "duration_s"):
                    figs = [row_rec[(c, q)].get(f) for c in cmds for q in covered]
                    part["estimate"][f] = ({k: sum(x[k] for x in figs) for k in ("low", "mid", "high")}
                                           if figs and all(isinstance(x, dict) for x in figs) else None)
                return part
            entry["parts"] = {"build": _part(["build-phase"]), "machine_qa": _part(["verify-phase", "fix-issues"]),
                              "after_handoff": _part(["triage"])}
            out["phases"].append(entry)
    return out


def print_estimates(e, W):
    """ESTIMATE AGAINST ACTUAL. Two columns, never one number (SCHEMA.md §6, fourth separation)."""
    print("-" * W)
    print("ESTIMATE AGAINST ACTUAL (SCHEMA.md §2.8) — an estimate never pools with a measurement")
    if not e["phases"]:
        print("  no estimates yet: run *estimate-phase {App} before *build-phase (docs/metrics/estimates.jsonl)")
        return
    def fig(d, fmt):
        return "%s (%s–%s)" % (fmt(d["mid"]), fmt(d["low"]), fmt(d["high"])) if isinstance(d, dict) else "no precedent"
    def actual(v, fmt, unit=""):
        return fmt(v) + unit if isinstance(v, int) else str(v)
    for p in e["phases"]:
        print("  %s phase %s — estimated by %s at %s, %d row(s)%s" % (
            p["app"], p["phase"], p["model"] or "unknown model", p["ts"], p["rows_n"],
            " — estimated after the fact: hindsight, not a forecast" if p.get("retro") else ""))
        print("    %-20s %-30s %-24s %-8s %s" % ("cmd", "estimate mid (low–high)", "actual", "range", "actual runs"))
        for cmd in EST_CMDS:
            c = p["cmds"][cmd]
            a = c["actual"]
            runs_note = "%d run(s), %d apportioned" % (a["runs_n"], a["apportioned_n"])
            if a["tokens_unrecorded_n"]:
                runs_note += ", %d with no tokens" % a["tokens_unrecorded_n"]
            if a["tokens_main_scope_n"]:
                runs_note += ", %d main-thread only" % a["tokens_main_scope_n"]
            if a.get("rowless_runs_in_repo_n"):
                runs_note += "; %d run(s) in the repo named no row" % a["rowless_runs_in_repo_n"]
            cov = c["estimate"]["rows_covered"]
            lab = EST_LABEL[cmd]
            label = lab if cov == p["rows_n"] else "%s [%d/%d]" % (lab, cov, p["rows_n"])
            print("    %-20s %-30s %-24s %-8s %s" % (label, fig(c["estimate"]["tokens_out"], _k) + " tok",
                                                  actual(a["tokens_out"], _k, " tok"), c["actual_in_range"]["tokens_out"] or "—",
                                                  runs_note))
            print("    %-20s %-30s %-24s %-8s" % ("", fig(c["estimate"]["duration_s"], _hms),
                                               actual(a["duration_s"], _hms), c["actual_in_range"]["duration_s"] or "—"))
        print("    PHASE %s in three parts — estimate beside actual:" % p["phase"])
        for key, lab in (("build", "build"), ("machine_qa", "machine QA"), ("after_handoff", "after handoff")):
            pt = p["parts"][key]
            cov = pt["rows_covered"]
            tag = "" if cov == p["rows_n"] else " [%d/%d]" % (cov, p["rows_n"])
            print("    %-20s %-30s %-24s" % (lab + tag, fig(pt["estimate"]["tokens_out"], _k) + " tok",
                                          actual(pt["actual"]["tokens_out"], _k, " tok")))
            print("    %-20s %-30s %-24s" % ("", fig(pt["estimate"]["duration_s"], _hms), actual(pt["actual"]["duration_s"], _hms)))
    print("  After handoff = *triage-and-fix + *triage-issues runs, the bugs a person found after the checks passed;")
    print("  never counted inside machine QA.")
    print("  Actual = the live runs of that cmd that touched the rows the estimate covered; a run that also")
    print("  touched other rows counts its share only (apportioned). [n/m] = rows that had a figure. A run that")
    print("  named no row cannot be placed in any phase, so it is in no actual: its count is shown, never")
    print("  shared out. Owner UAT time is not measured. Fewer than %d runs: insufficient data, never a number." % MIN_N)


def analyse(repos):
    """Returns a dict of segmented figures. Segmentation is structural: the
    live-only metrics are computed PER (project_type) over LIVE records only,
    and there is no code path that produces a combined figure."""
    gates, runs, sessions, commits, misses = [], [], [], [], []
    per_repo = []
    commit_dupes = 0
    session_dupes = 0
    voided_runs = 0
    void_reasons = []
    void_orphans = 0
    gates_malformed = []
    for repo in repos:
        g = read_stream(repo, "gates")
        # A gate record is one REQ verdict (SCHEMA.md §3). A suite-level note with no req_id or no
        # verdict ({"gate":"verify-suite","result":"pass"}) was counted as a failure, passes
        # included (Lekhak TF-020). It is scored nowhere and listed as malformed instead.
        bad_g = [x for x in g if not x.get("req_id") or not x.get("verdict")]
        if bad_g:
            g = [x for x in g if x.get("req_id") and x.get("verdict")]
            gates_malformed += [{"app": app_name(repo), "ts": x.get("ts"), "gate": x.get("gate"),
                                 "result": x.get("result")} for x in bad_g]
        r, vn, vr, vo = apply_voids(read_stream(repo, "runs"), app_name(repo))
        voided_runs += vn; void_reasons += vr; void_orphans += vo
        repo_misses = read_stream(repo, "misses")
        misses += repo_misses
        # Per repo, not across them (SCHEMA.md §4): the OpenCode plugin
        # appends a cumulative snapshot at every root-session idle.
        s, sd = dedupe_sessions(read_stream(repo, "sessions"))
        session_dupes += sd
        # Per repo, not across them: two repos may legitimately share a short sha.
        c, d = dedupe_commits(read_stream(repo, "commits"))
        commit_dupes += d
        # Which repo each record came from, so the report can price it with THAT project's rate
        # card and routing. Kept beside the records rather than written into them: nothing here
        # may add a field a record did not have.
        for _x in r + repo_misses:
            REPO_OF[id(_x)] = repo
        gates += g; runs += r; sessions += s; commits += c
        per_repo.append({"repo": repo, "app": app_name(repo),
                         "project_type": project_type(repo)[0],
                         "gates": len(g), "gates_backfilled": sum(1 for x in g if x.get("backfilled")),
                         "gates_malformed": len(bad_g),
                         "runs": len(r), "sessions": len(s), "commits": len(c),
                         "misses": sum(1 for x in repo_misses if x.get("kind") == "miss" and x.get("miss_id") not in
                                       {v.get("miss_id") for v in repo_misses if v.get("kind") == "miss-void"}),
                         # A repo reclassified after records were written (most often a
                         # greenfield project born `docs` and upgraded once it grew a head)
                         # keeps the OLD value on every existing record — append-only means
                         # corrections happen at read time, never by rewriting history. Say
                         # so: otherwise one project silently occupies two segments that,
                         # by §6, are never allowed to pool, and neither is the whole story.
                         "stale_types": sorted(
                             {x.get("project_type") for x in (g + r)
                              if x.get("project_type")
                              and x.get("project_type") != project_type(repo)[0]}),
                         "commit_hook": has_commit_hook(repo)})

    def seg(records):
        # An `FR` verdict grades a framework requirement line, not an application's
        # screen: it is written by a runner over a document the framework controls, so
        # it passes far more often than a REQ verified against a running app. Pooled
        # into an application segment it raises that segment's first-pass rate and
        # dilutes its escape rate, with nothing on the output to show it happened.
        # SCHEMA.md §3 states the rule -- "it never pools with the others" -- and this
        # is where it is applied. Tested by tests/regression/run.sh tf_020.
        d = defaultdict(list)
        for r in records:
            if r.get("req_class") == "FR":
                key = "framework-requirement"
            else:
                key = "unclassified" if r.get("project_type_inferred") else r.get("project_type", "app")
            d[key].append(r)
        return d

    live = [g for g in gates if not g.get("backfilled")]
    back = [g for g in gates if g.get("backfilled")]

    # `attempt` is DEFINED by §3.1 as 1 + the number of prior live gate records for the same
    # requirement in the same app — a count over this very stream, not a judgement. A record
    # that omits it was therefore being read as "no attempt", which drops it out of the
    # first-pass rate and reports 0% for a set of records that all passed on their first and
    # only verdict (found 2026-09-07 on the framework's own requirement lines). Derived here,
    # in stream order, for records that lack it. A record that carries one is never touched.
    _seen = {}
    for g in sorted(live, key=lambda r: (r.get("ts") or "", r.get("run_id") or "")):
        key = (g.get("app"), g.get("req_id"))
        _seen[key] = _seen.get(key, 0) + 1
        if g.get("attempt") is None:
            g["attempt"] = _seen[key]
            g["attempt_derived"] = True

    # REQs with ANY backfilled record are excluded from the live first-pass rate:
    # their live `attempt` numbering restarts at 1 (SCHEMA.md §3.1).
    # A requirement is keyed by (app, req_id): REQ-UI-001 exists in every project, so a rollup that
    # keyed on req_id alone counted TfLens's and TechieBlog's as one requirement and its first-pass
    # rate was wrong (MISS-TechieFlow-20260907-03, Session 5).
    def rk(r):
        return (r.get("app"), r.get("req_id"))

    tainted = {rk(g) for g in back}

    out = {"per_repo": per_repo, "tainted_reqs": sorted("%s:%s" % x for x in tainted if x[1]),
           "live": {}, "backfilled": {}, "pooled": {},
           # what a `run-void` took out of every figure above, and why (SCHEMA.md §2.7)
           "runs_voided_n": voided_runs,
           "runs_voided": void_reasons,
           "run_voids_orphaned_n": void_orphans,
           "gates_malformed_n": len(gates_malformed),
           "gates_malformed": gates_malformed,
           "misses": analyse_misses(misses),
           "phases": analyse_phases(runs),
           # Forecasts beside measurements, never pooled with them (SCHEMA.md §2.8, §6 fourth separation).
           "estimates": analyse_estimates(repos)}

    for label, bucket in (("live", live), ("backfilled", back)):
        for ptype, recs in sorted(seg(bucket).items()):
            # Chatur TF-054: a person's own right-or-wrong mark on a run is not a gate; it is counted on its own
            # line and never in the first-pass rate, the catch distribution or the escape rate (SCHEMA.md §3.2)
            marks = [r for r in recs if r.get("gate") == "owner-mark" or (r.get("gates_run") or []) == ["owner-mark"]]
            recs = [r for r in recs if r not in marks]
            eligible = [r for r in recs if label == "backfilled" or rk(r) not in tainted]
            reqs = {rk(r) for r in eligible}
            first_pass = {rk(r) for r in eligible
                          if r.get("attempt") == 1 and r.get("verdict") == "Verified"}
            failures = [r for r in recs if r.get("verdict") not in ("Verified", "Done (pre-existing)")]
            dist = Counter(r.get("gate") or "unattributed" for r in failures)
            escaped_reqs = {rk(r) for r in recs if r.get("gate") == "escaped"}
            failed_reqs = {rk(r) for r in failures}
            out[label][ptype] = {
                "records": len(recs),
                "reqs_scored": len(reqs),
                "reqs_excluded_backfill_taint":
                    len({rk(r) for r in recs if rk(r) in tainted})
                    if label == "live" else 0,
                "first_pass_n": len(first_pass),
                "first_pass_rate": pct(len(first_pass), len(reqs)) if len(reqs) >= MIN_N else "insufficient data (n=%d)" % len(reqs),
                "gate_distribution": OrderedDict(
                    (g, dist.get(g, 0)) for g in GATE_ORDER + ("unattributed",) if dist.get(g)),
                "gate_distribution_n": len(failures),
                "gate_distribution_note": None if len(failures) >= MIN_N else "insufficient data (n=%d)" % len(failures),
                # Coverage for late-added gates: how many records actually RAN each one.
                # Reported beside the count so nobody reads a share off the wrong denominator.
                "late_gate_coverage": OrderedDict(
                    (g, {"ran": sum(1 for r in recs if g in (r.get("gates_run") or [])),
                         "caught": dist.get(g, 0), "since": since})
                    for g, since in LATE_GATES.items()),
                "escape_rate": pct(len(escaped_reqs), len(failed_reqs)) if len(failed_reqs) >= MIN_N
                               else "insufficient data (n=%d)" % len(failed_reqs),
                "owner_marks": {"n": len(marks), "wrong": sum(1 for r in marks if r.get("gate") == "owner-mark")},
            }

    # ---- poolable metrics: runs, cadence, tokens. Exempt from both separations.
    build_runs = [r for r in runs if r.get("cmd") == "build-phase"]
    fix_runs = [r for r in runs if r.get("mode") == "fix"]
    throughput = [float(r["reqs_count"]) / _dur(r)
                  for r in runs if _dur(r) is not None and r.get("reqs_count")]
    batch = [r["reqs_count"] for r in build_runs if r.get("reqs_count") is not None]
    verified_transitions = sum(1 for g in gates if g.get("verdict") == "Verified")
    pooled_list = [p for p in (list_price(REPO_OF.get(id(r), ""), r) for r in runs)
                   if p is not None]
    tok = sum((s.get("input_tokens") or 0) + (s.get("output_tokens") or 0) for s in sessions)
    days = {c.get("ts", "")[:10] for c in commits if c.get("ts")}
    out["pooled"] = {
        "runs_total": len(runs),
        "runs_by_cmd": OrderedDict(sorted(Counter(r.get("cmd") or "?" for r in runs).items())),
        "rework_ratio": pct(len(fix_runs), len(build_runs)) if len(build_runs) >= MIN_N
                        else "insufficient data (n=%d build-phase runs)" % len(build_runs),
        "throughput_median_reqs_per_hour": round(median(throughput) * 3600, 2) if len(throughput) >= MIN_N else None,
        "batch_size_median": median(batch) if len(batch) >= MIN_N else None,
        "sessions": len(sessions),
        "tokens_total": tok,
        "tokens_per_verified_req": round(float(tok) / verified_transitions, 1)
                                   if verified_transitions >= MIN_N and tok else None,
        "cost_usd": None,  # what was BILLED is never estimated — see SCHEMA.md §4
        # What the same work costs at list price. A price, not a bill (SCHEMA.md §2.5b), and the
        # only money-shaped headline that works on a subscription — which is most of this
        # framework's runs. Summed over the runs that carry it, with that count published, so a
        # figure built on half the runs cannot be read as if it covered all of them.
        "list_usd_total": round(sum(pooled_list), 4),
        "list_usd_records": len(pooled_list),
        "list_usd_per_verified_req": (
            round(sum(pooled_list) / verified_transitions, 4)
            if verified_transitions >= MIN_N and len(pooled_list) >= MIN_N else None),
        "commits": len(commits),
        "commit_duplicates_collapsed": commit_dupes,
        "session_duplicates_collapsed": session_dupes,
        "active_days": len(days),
        "commits_per_active_day": round(float(len(commits)) / len(days), 2) if days else None,
    }
    return out


def print_report(a, repos):
    W = 78
    print("=" * W)
    print("TechieFlow development telemetry")
    print("=" * W)
    for r in a["per_repo"]:
        print("  %-16s %-10s gates %4d (%d backfilled)  runs %3d  sessions %3d  commits %4d  misses %3d"
              % (r["app"], r["project_type"], r["gates"], r["gates_backfilled"],
                 r["runs"], r["sessions"], r["commits"], r.get("misses", 0)))
    # The hook is per-CLONE (.git/ is not part of the repository), so a machine
    # that has never been refreshed silently records no commits at all. Say so —
    # this is the one telemetry gap the owner cannot see by reading the files.
    stale = [r for r in a["per_repo"] if r.get("stale_types")]
    if stale:
        print("")
        for r in stale:
            print("  ⚠ %s is classified '%s' now, but %s record(s) already written carry %s."
                  % (r["app"], r["project_type"], "some",
                     " / ".join("'%s'" % t for t in r["stale_types"])))
        print("    Those records keep the old value — the streams are append-only and a")
        print("    correction is applied at READ time, never by rewriting history. So this")
        print("    project appears under BOTH project_type segments below, and §6 forbids")
        print("    pooling them: read each as a period of the project, not as the whole of it.")
        print("    New records carry the corrected value from here on.")

    missing = [r["app"] for r in a["per_repo"] if r["commit_hook"] is False]
    if missing:
        print("")
        print("  ⚠ no commit-telemetry hook in THIS clone of: %s" % ", ".join(missing))
        print("    Commit telemetry is not being written here. Fix it for good with")
        print("    update-framework.sh <repo>, or reconcile what is already in the log:")
        print("      .tfcore/telemetry/tf-metrics.sh --backfill-commits <repo>")
    if a.get("gates_malformed"):
        print("")
        print("  ⚠ %d gate record(s) carry no req_id or no verdict, so they are not one REQ's"
              % a["gates_malformed_n"])
        print("    verdict and are left out of every figure below (SCHEMA.md §3):")
        for x in a["gates_malformed"]:
            print("      %s %s gate=%s result=%s" % (x["app"], x["ts"], x["gate"], x["result"]))
    print("")

    for label in ("live", "backfilled"):
        if not a[label]:
            continue
        print("-" * W)
        if label == "live":
            print("LIVE records — written at the moment of the event")
        else:
            print("BACKFILLED records — RECONSTRUCTED. Context and volume only.")
            print("  `attempt` is inferred on every one of these. They CANNOT support a")
            print("  published first-pass rate. They are never summed with live figures.")
        print("-" * W)
        for ptype, m in a[label].items():
            print("  [%s]  %d records, %d REQs scored" % (ptype, m["records"], m["reqs_scored"]))
            print("     first-pass rate     : %s" % m["first_pass_rate"])
            print("     escape rate         : %s" % m["escape_rate"])
            if (m.get("owner_marks") or {}).get("n"):
                print("     owner's own marks   : %d, %d wrong (not a gate; in no figure above)" % (m["owner_marks"]["n"], m["owner_marks"]["wrong"]))
            if m["gate_distribution_note"]:
                print("     gate catch dist.    : %s" % m["gate_distribution_note"])
            else:
                total = m["gate_distribution_n"]
                print("     gate catch dist.    : (%d failures)" % total)
                for g, n in m["gate_distribution"].items():
                    tag = "  <- escaped: NO gate caught it" if g == "escaped" else ""
                    if g in LATE_GATES:
                        tag = "  <- see coverage below (added %s)" % LATE_GATES[g]
                    print("         %-14s %4d  %s%s" % (g, n, pct(n, total), tag))
            # A late-added gate's share of the total above is NOT its catch rate. Print the
            # real denominator, or say plainly that the gate has not run yet. SCHEMA.md §3.5.
            for g, cov in m.get("late_gate_coverage", {}).items():
                if cov["ran"] == 0 and cov["caught"] == 0:
                    print("     %-19s: not yet run on this data (gate added %s)" % (g + " gate", cov["since"]))
                else:
                    rate = (pct(cov["caught"], cov["ran"]) if cov["ran"] >= MIN_N
                            else "insufficient data (n=%d)" % cov["ran"])
                    print("     %-19s: ran on %d records, caught %d -> %s"
                          % (g + " gate", cov["ran"], cov["caught"], rate))
                    print("                          (share of the distribution above is NOT this rate)")
            print("")

    if len(a["live"]) > 1 or (a["live"] and a["backfilled"]):
        print("  NOTE: the figures above are deliberately NOT combined. Merging them")
        print("        across project_type or across live/backfilled would produce a")
        print("        number that cannot be defended. See SCHEMA.md §6.")
        print("")
    if a.get("runs_voided_n"):
        print("  %d run record(s) VOIDED — named by a run-void record as wrong, so they are"
              % a["runs_voided_n"])
        print("  in no figure above. Both records stay on the stream; nothing was deleted:")
        for line in a.get("runs_voided", [])[:6]:
            print("    " + line)
        if len(a.get("runs_voided", [])) > 6:
            print("    ... and %d more" % (len(a["runs_voided"]) - 6))
        print("")
    if a.get("run_voids_orphaned_n"):
        print("  %d run-void record(s) name a run that is not on this stream — the void was"
              % a["run_voids_orphaned_n"])
        print("  written against a record that never arrived. Nothing was excluded for them.")
        print("")
    if a["tainted_reqs"]:
        print("  %d REQ(s) excluded from the LIVE first-pass rate because they carry"
              % len(a["tainted_reqs"]))
        print("  backfilled history, so their live attempt numbering restarts at 1:")
        print("    " + ", ".join(a["tainted_reqs"][:12]) +
              (" ..." if len(a["tainted_reqs"]) > 12 else ""))
        print("")

    p = a["pooled"]
    print("-" * W)
    print("POOLABLE — comparable across project_type and provenance")
    print("-" * W)
    print("  runs total          : %d   %s" % (p["runs_total"],
          " ".join("%s=%d" % kv for kv in p["runs_by_cmd"].items())))
    print("  rework ratio        : %s   (fix-mode runs / build-phase runs)" % p["rework_ratio"])
    print("  batch size (median) : %s REQs per build-phase run" %
          (p["batch_size_median"] if p["batch_size_median"] is not None else "insufficient data"))
    print("  REQ throughput      : %s REQs/hour (median across runs)" %
          (p["throughput_median_reqs_per_hour"] if p["throughput_median_reqs_per_hour"] is not None else "insufficient data"))
    print("  sessions / tokens   : %d sessions, %s total tokens" % (p["sessions"], "{:,}".format(p["tokens_total"])))
    print("  tokens per Verified : %s   (what you were BILLED is never estimated — SCHEMA.md §4)" %
          (p["tokens_per_verified_req"] if p["tokens_per_verified_req"] is not None else "insufficient data"))
    if p.get("list_usd_records"):
        print("  list price          : $%s over %d priced run(s) — the published rate applied to"
              % (p["list_usd_total"], p["list_usd_records"]))
        print("                        the tokens actually measured. A price, not a bill.")
        if p.get("list_usd_per_verified_req") is not None:
            print("  list $ per Verified : $%s" % p["list_usd_per_verified_req"])
    print("  commit cadence      : %s commits/active day (%d commits over %d days)" %
          (p["commits_per_active_day"] if p["commits_per_active_day"] is not None else "—",
           p["commits"], p["active_days"]))
    if p.get("session_duplicates_collapsed"):
        print("                        (%d duplicate session_id(s) collapsed — normal for"
              % p["session_duplicates_collapsed"])
        print("                         OpenCode, which snapshots cumulatively; SCHEMA.md §4)")
    if p["commit_duplicates_collapsed"]:
        print("                        (%d duplicate sha(s) collapsed — normal after a union"
              % p["commit_duplicates_collapsed"])
        print("                         merge; the same commit was recorded on two machines)")

    print_phases(a["phases"], W)
    print_misses(a["misses"], W)
    print_estimates(a["estimates"], W)
    print("=" * W)


def _hms(s):
    if not s:
        return "—"
    s = int(s)
    h, rem = divmod(s, 3600)
    m, sec = divmod(rem, 60)
    return ("%dh%02dm" % (h, m)) if h else ("%dm%02ds" % (m, sec))


def _k(n):
    if n is None:
        return "—"
    n = float(n)
    for unit, div in (("M", 1e6), ("k", 1e3)):
        if abs(n) >= div:
            return "%.1f%s" % (n / div, unit)
    return "%d" % n


def print_phases(p, W):
    """PER-PHASE EFFORT (SCHEMA.md §2.6). Every denominator this block uses is
    printed with the figure it bounds — the same discipline the misses block
    applies, for the same reason."""
    if not p or not p["phases"]:
        return
    print("")
    print("-" * W)
    print("EFFORT PER PHASE — time, tokens, model, fan-out (SCHEMA.md §2 / §2.5 / §2.6)")
    print("-" * W)
    print("  %d live run record(s). Token-window coverage: %s"
          % (p["runs_live"], "  ".join("%s=%d" % kv for kv in p["scope_coverage"].items())))
    if any(p.get(k) for k in ("duration_impossible_n", "duration_absent_n", "duration_recomputed_n")):
        print("  duration: %d of %d record(s) usable"
              % (p.get("duration_measured_n", 0), p["runs_live"])
              + (", %d impossible (start after end, discarded)" % p["duration_impossible_n"]
                 if p.get("duration_impossible_n") else "")
              + (", %d record no elapsed time" % p["duration_absent_n"]
                 if p.get("duration_absent_n") else "")
              + (", %d taken from the timestamps over a stored figure that disagreed"
                 % p["duration_recomputed_n"] if p.get("duration_recomputed_n") else ""))
    print("  A window is only as good as its scope: 'tree' saw the subagents, 'main'")
    print("  did not look, 'none'/absent measured nothing at all and is excluded from")
    print("  every token figure below rather than averaged in as a zero.")
    print("")
    hdr = "  %-16s %5s %8s %8s %9s %7s %7s" % (
        "phase", "runs", "time", "tok-out", "tok-in", "%out", "%time")
    print(hdr)
    print("  " + "-" * (len(hdr) - 2))
    for cmd, m in p["phases"].items():
        print("  %-16s %5d %8s %8s %9s %7s %7s" % (
            cmd[:16], m["runs"], _hms(m["duration_s"]["total"]),
            _k(m["tokens"]["out"]), _k(m["tokens"]["in"]),
            m["share_of_tokens_out"], m["share_of_duration"]))
    print("")
    for cmd, m in p["phases"].items():
        print("  [%s]  %d run(s)" % (cmd, m["runs"]))
        d = m["duration_s"]
        print("     wall clock       : total %s · median %s · max %s   (n=%d timed%s)"
              % (_hms(d["total"]), _hms(d["median"]), _hms(d["max"]), d["n"],
                 ", %d derived from the record's own timestamps" % d["derived_n"] if d.get("derived_n") else ""))
        t = m["tokens"]
        print("     tokens           : out %s · in %s · cache-read %s · cache-write %s"
              % (_k(t["out"]), _k(t["in"]), _k(t["cache_read"]), _k(t["cache_write"])))
        print("                        measured on %d of %d run(s)%s"
              % (m["tokens_measured_n"], m["runs"],
                 ("; %d unmeasured and EXCLUDED, never counted as zero"
                  % m["tokens_unmeasured_n"]) if m["tokens_unmeasured_n"] else ""))
        if m["tokens_out_per_run"] is not None:
            print("     tokens out / run : %s   (median %s)"
                  % (_k(m["tokens_out_per_run"]), _k(m["tokens_out_median"])))
        else:
            print("     tokens out / run : insufficient data (n=%d)" % m["tokens_measured_n"])
        if m["models"]:
            print("     by model         :")
            for mod, v in m["models"].items():
                print("         %-28s %8s out over %d run(s)  %s"
                      % (mod[:28], _k(v["tokens_out"]), v["runs"],
                         pct(v["tokens_out"], t["out"])))
        if m["harnesses"]:
            print("     harness          : " + "  ".join("%s=%d" % kv for kv in m["harnesses"].items()))
        # --- fan-out, on its own denominator and nobody else's.
        f = m["fanout"]
        if f["observed_n"]:
            print("     subagents        : %d spawn(s) over %d observed run(s) "
                  "(median %s, max %s; %d run(s) fanned out)"
                  % (f["spawns_total"], f["observed_n"],
                     f["spawns_median"] if f["spawns_median"] is not None else "—",
                     f["spawns_max"] if f["spawns_max"] is not None else "—",
                     f["runs_with_fanout"]))
            print("                        %s output tokens in subagents = %s of this "
                  "phase's observed output"
                  % (_k(f["tokens_out_subagents"]), f["subagent_share_of_tokens_out"]))
        if f["unobserved_n"]:
            print("     ⚠ fan-out NOT observed on %d of %d run(s), and they are outside"
                  % (f["unobserved_n"], m["runs"]))
            print("       every fan-out figure above — 0 there means NOT LOOKED, not none:")
            if f["unobserved_not_tree"]:
                print("         %d — window was not 'tree' scope, so no subagent transcript"
                      % f["unobserved_not_tree"])
                print("             was ever read (SCHEMA.md §2.5)")
            if f["unobserved_predates_field"]:
                print("         %d — written before subagent_runs existed (2026-08-31); the"
                      % f["unobserved_predates_field"])
                print("             field had no chance to be filled, which is not the same")
                print("             as being left empty (SCHEMA.md §3.5)")
        if m["subagents_declared"]:
            print("     declared by agent: " +
                  "  ".join("%s=%d" % kv for kv in m["subagents_declared"].items()))
            if f["observed_n"] and sum(m["subagents_declared"].values()) != f["spawns_total"]:
                print("       (declared %d vs measured %d — `subagents` is typed by the agent,"
                      % (sum(m["subagents_declared"].values()), f["spawns_total"]))
                print("        `subagent_runs` is counted from the harness store; SCHEMA §2.6.")
                print("        Where they disagree the MEASURED one is right.)")
        r = m["routing"]
        if r["routed"] or r["drifted"]:
            print("     routing          : on-tier %d · drifted %d · unknown %d "
                  "(observed, never enforced)" % (r["routed"], r["drifted"], r["unknown"]))
        for h, c in m["cost_usd_by_harness"].items():
            print("     cost (%s)  : $%s over %d record(s) — MEASURED, never pooled "
                  "across harness" % (h, c["usd"], c["records"]))
        bmodes = m.get("billing_modes") or {}
        if bmodes:
            print("     paid for by      : " +
                  " · ".join("%s %d" % (k, v) for k, v in bmodes.items()))
            if m.get("list_usd_records"):
                print("     list price       : $%s over %d run(s) — the published rate applied to"
                      % (m["list_usd"], m["list_usd_records"]))
                print("                        the tokens on the record, worked out HERE and never")
                print("                        stored. A price, not a bill: it is what makes a")
                print("                        subscription run comparable with a metered one.")
                if m.get("list_usd_unpriced_n"):
                    print("                        %d run(s) had no rate for their model and are"
                          % m["list_usd_unpriced_n"])
                    print("                        outside it — never priced at zero.")
            if m.get("money_records"):
                print("     money billed     : $%s over %d metered run(s). Only a metered run is"
                      % (m["money_usd"], m["money_records"]))
                print("                        money billed; a subscription's zero is a flat fee")
                print("                        already paid, a local model has no bill (§2.5b).")
            if m.get("plan_allowance_records"):
                print("     plan allowance   : $%s used over %d run(s) on a monthly plan. This is"
                      % (m["plan_allowance_usd"], m["plan_allowance_records"]))
                print("                        the provider's own meter against a PER-MODEL")
                print("                        allowance, not an invoice — and it is what runs out")
                print("                        and sends a tier to its fallback.")
                for mod, v in (m.get("plan_allowance_by_model") or {}).items():
                    print("         %-30s $%s of allowance" % (mod, v))
            if m.get("money_mixed_usd"):
                print("     also billed      : $%s on %d run(s) whose window mixed billing modes —"
                      % (m["money_mixed_usd"], m["money_mixed_records"]))
                print("                        real money, but not separable from the part a")
                print("                        subscription had already paid for.")
            for mod, c in (m.get("models") or {}).items():
                bits = []
                if c.get("list_usd"):
                    bits.append("list $%s" % c["list_usd"])
                sp = (m.get("spend_by_model") or {}).get(mod)
                if sp:
                    bits.append("billed $%s" % sp["usd"])
                if bits:
                    print("         %-30s %s" % (mod, " · ".join(bits)))
            un = m.get("spend_unattributed") or {}
            if un.get("records"):
                print("         %-30s billed $%-8s over %d run(s) — the window ran several"
                      % ("(not attributed)", un["usd"], un["records"]))
                print("             models, and one window's dollars are not split by token share.")
        # `bm` used to be assigned inside `if m["reqs_touched_total"] or m["files_written_total"]:`
        # and read outside it, so --phases crashed with UnboundLocalError on any phase that
        # touched no REQ and wrote no file — which is every metrics-report and every render.
        # MISS-TechieFlow-20260910-03.
        bm = m.get("by_mode") or {}
        if len(bm) > 1:
            print("     by mode          : (in the order they ran)")
            for mode, v in bm.items():
                unm = ("  [%d unmeasured]" % v["tokens_unmeasured_n"]) if v["tokens_unmeasured_n"] else ""
                print("         %-22s %2d run(s)  %8s  %8s out  %3d file(s)%s"
                      % (mode, v["runs"], _hms(v["duration_s"]), _k(v["tokens_out"]),
                         v["files_written"], unm))
        print("     work             : %d REQ touch(es) · %d file(s) written"
                  % (m["reqs_touched_total"], m["files_written_total"]))
        print("")


def print_misses(m, W):
    """The §5.5 block. Two exclusions are printed with the figures they bound —
    an exclusion the reader cannot see is indistinguishable from a bug."""
    if not m["misses_total"] and not m["miss_fixes_total"] and not m.get("reviews_n"):
        return
    print("")
    print("-" * W)
    print("MISSES — what was missed, who missed it, what the fix cost (SCHEMA.md §5.5)")
    print("-" * W)
    print("  misses logged       : %d   (%d open, %d resolved, %d wont-fix; %d fix records)"
          % (m["misses_total"], m["open_misses"], m["resolved_misses"],
             m["wont_fix"], m["miss_fixes_total"]))
    if m["wont_fix"]:
        print("                        (wont-fix is a DECISION, not a backlog item, so it is not")
        print("                         counted as open. The collapse check still treats it as a")
        print("                         live defect, so a repeat failure will not open a duplicate.)")
    if m["orphan_fixes"]:
        print("     ⚠ %d miss-fix record(s) name a miss_id with no opening record" % m["orphan_fixes"])
    print("  design-miss share   : %s   (miss_class=unspecified-gap — the spec, not the build)"
          % m["design_miss_share"])
    print("  found by a human    : %s   (found_by owner/production — reported BESIDE the"
          % m["escape_share"])
    print("                        gates.jsonl escape rate above, never merged with it)")
    if m["class_distribution"]:
        print("  miss classes        :")
        for k, n in m["class_distribution"].items():
            print("      %-24s %4d  %s" % (k, n, pct(n, m["misses_total"])))
    if m["found_by"]:
        print("  found by            : " +
              "  ".join("%s=%d" % kv for kv in m["found_by"].items()))
    # which PRACTICE failed — the field that says whether specification or verification
    # is the weak one. Optional, so it is reported against its own denominator.
    if m["why_missed"]:
        print("  why it was missed   : (%d of %d misses assessed)"
              % (m["why_missed_n"], m["why_missed_eligible"]))
        for k, n in m["why_missed"].items():
            print("      %-26s %4d  %s" % (k, n, pct(n, m["why_missed_n"])))
    if m["why_missed_predates_field"]:
        print("     %d miss(es) predate the field (added %s) and are outside that"
              % (m["why_missed_predates_field"], FIELD_SINCE["why_missed"]))
        print("     denominator — they had no field to fill, which is not the same as")
        print("     leaving one empty (SCHEMA.md §3.5, §5.5.6).")
    if m["escapes_missing_why"]:
        print("     ⚠ %d escape(s) carry no why_missed — something got past every gate and"
              % m["escapes_missing_why"])
        print("       nothing recorded why. That is the most valuable record in the stream.")
        print("       Complete it: tf-emit.sh --amend <miss_id> why_missed <value>  (§5.5.7)")
    # whose gap — the four-question sort (§5.5.10). Its own denominator, like why_missed.
    if m.get("sort"):
        print("  whose gap           : (%d of %d misses sorted)" % (m["sort_n"], m["sort_eligible"]))
        for k, n in m["sort"].items():
            print("      %-12s %4d  %-5s %s" % (k, n, pct(n, m["sort_n"]), SORT_WORDS.get(k, "")))
    if m.get("sort_predates_field"):
        print("     %d miss(es) predate the sort field (added %s); sort them with"
              % (m["sort_predates_field"], FIELD_SINCE["sort"]))
        print("     tf-emit.sh --amend <miss_id> sort <spec|unsaid|weak-check|ignored>")
    if m["amendments_applied"]:
        print("  amendments folded   : %d field(s) completed by miss-amend records (§5.5.7)"
              % m["amendments_applied"])
    # owner reviews (§5.5.9): corrections per reviewed phase, and the two costs
    if m.get("reviews_n"):
        print("  owner reviews       : %d review(s), %d correction(s) given — "
              % (m["reviews_n"], m["review_corrections"])
              + "  ".join("%s=%d" % kv for kv in m["reviews_by_phase"].items()))
        print("     tokens to produce the reviewed output : %s (n=%d)"
              % (m["review_tokens_produce_mean"] if m["review_tokens_produce_mean"] is not None
                 else "insufficient data", m["review_tokens_produce_n"]))
        print("     tokens to apply the corrections       : %s (n=%d)"
              % (m["review_tokens_correct_mean"] if m["review_tokens_correct_mean"] is not None
                 else "insufficient data", m["review_tokens_correct_n"]))
    if m.get("misses_voided_n"):
        print("  withdrawn           : %d miss(es) named by a miss-void, in no figure above:" % m["misses_voided_n"])
        for line in m["misses_voided"][:6]:
            print("     " + line)
        if m["misses_voided_n"] > 6:
            print("     ... and %d more" % (m["misses_voided_n"] - 6))
    if m.get("miss_voids_orphaned_n"):
        print("     ⚠ %d miss-void record(s) name no miss on this stream — nothing was excluded for them"
              % m["miss_voids_orphaned_n"])
    if m["orphan_amends"]:
        print("     ⚠ %d miss-amend record(s) name no known miss, or a field outside the"
              % m["orphan_amends"])
        print("       allowlist — counted, never applied")

    # ---- attribution-bounded figures
    print("")
    print("  ATTRIBUTION — linked records only (%d of %d; %d excluded as inferred/unknown)"
          % (m["attributed_n"], m["misses_total"], m["attribution_excluded"]))
    if m["attribution_excluded"]:
        print("     Excluded records named a phase no runs.jsonl record backs, so their model")
        print("     is unknown. A per-model rate computed from guesses is a routing decision")
        print("     made on invented evidence — SCHEMA.md §6, third separation.")
    if m["attributed_n"] < MIN_N:
        print("     insufficient data (n=%d)" % m["attributed_n"])
    else:
        for label, key in (("by origin phase", "by_origin_phase"),
                           ("by origin agent", "by_origin_agent"),
                           ("by origin model", "by_origin_model")):
            if m[key]:
                print("     %-16s: " % label +
                      "  ".join("%s=%d" % kv for kv in m[key].items()))

    # ---- discovery beside fix, per miss (TechieBlog TF-004)
    if not m.get("per_miss_cost"):
        print("")
        print("  DISCOVERY COST PER MISS — none recorded yet (%d misses were written before the field existed)"
              % m.get("discovery_not_recorded_n", 0))
    else:
        print("")
        print("  DISCOVERY AND FIX COST PER MISS — tokens out; a share is labelled, never an even split of discovery")
        print("     discovery per miss : %s   (n=%d measured, %d not measured, %d before 2026-11-05)" % (
            ("%s tokens out, %s min" % (m["discovery_tokens_per_miss"], m["discovery_minutes_per_miss"]))
            if m["discovery_tokens_per_miss"] is not None else "insufficient data (fewer than %d measured)" % MIN_N,
            m["discovery_measured_n"], m["discovery_not_measured_n"], m["discovery_not_recorded_n"]))
        rows = m["per_miss_cost"][-20:]
        for r in rows:
            d = ("%s tokens, %s min" % (_k(r["discovery_tokens_out"]), round((r.get("discovery_s") or 0) / 60.0, 1))
                 if r["discovery"] == "measured" else "not measured (%s)" % (r.get("discovery_why") or "")[:48])
            fx = ("%s tokens%s" % (_k(r["fix_tokens_out"]), "" if r["fix"] == "measured" else " (" + r["fix"] + ")")
                  if "fix_tokens_out" in r else r["fix"])
            print("     %-26s %-12s found: %-40s fix: %s" % ((r.get("miss_id") or "")[-26:], r.get("req_id") or "-", d, fx))
        if len(m["per_miss_cost"]) > len(rows):
            print("     … %d earlier misses in the JSON (--json)" % (len(m["per_miss_cost"]) - len(rows)))

    # ---- cost, measured and apportioned, NEVER combined
    print("")
    print("  REWORK COST — measured and apportioned are separate columns, never one number")
    print("     sole (measured)   : %d fix records" % m["cost_sole_n"])
    print("        tokens out per miss : %s   (n=%d priced)" %
          ((m["tokens_per_miss_measured"] if m["tokens_per_miss_measured"] is not None
            else "insufficient data (n=%d)" % m["tokens_per_miss_measured_n"]),
           m["tokens_per_miss_measured_n"]))
    # An unrecorded token count is NOT a zero. Excluding it from the divisor is the
    # whole fix; saying how many were excluded is what makes the figure defensible.
    if m.get("tokens_unrecorded_sole_n"):
        print("        %d sole fix record(s) carry NO tokens_out and are outside that"
              % m["tokens_unrecorded_sole_n"])
        print("        divisor — an unmeasured repair is unmeasured, never a free one.")
    if m["cost_usd_per_miss_measured"] is not None:
        print("        USD per miss        : $%s  (MEASURED — %d OpenCode records)"
              % (m["cost_usd_per_miss_measured"], m["cost_usd_records"]))
    else:
        print("        USD per miss        : no measured dollars (%d priced records)"
              % m["cost_usd_records"])
        print("           Claude Code carries cost_usd:null permanently and is NEVER")
        print("           priced from a rate card here (SCHEMA.md §4). Real dollars come from")
        print("           OpenCode runs; token counts are the honest figure everywhere else.")
    if m.get("cost_list_usd_per_miss") is not None:
        print("        list price per miss : $%s  (%d record(s)) — the repair's tokens at the"
              % (m["cost_list_usd_per_miss"], m["cost_list_usd_records"]))
        print("        published rate. Works on every harness, and is a price, not a bill.")
    if m.get("cost_usd_excluded_not_money_n"):
        print("        %d fix record(s) measured a cost that is NOT money — a subscription's"
              % m["cost_usd_excluded_not_money_n"])
        print("        zero or a local model's absent bill — and are outside that figure")
        print("        rather than averaged in as free repairs (SCHEMA.md §2.5b).")
    print("     shared (apportioned): %d fix records — equal division, NOT a measurement"
          % m["cost_shared_n"])
    print("        tokens out per miss : %s   (n=%d priced)" %
          ((m["tokens_per_miss_apportioned"] if m["tokens_per_miss_apportioned"] is not None
            else "insufficient data (n=%d)" % m["tokens_per_miss_apportioned_n"]),
           m["tokens_per_miss_apportioned_n"]))
    if m.get("tokens_unrecorded_shared_n"):
        print("        %d apportioned fix record(s) carry no tokens_out — same exclusion"
              % m["tokens_unrecorded_shared_n"])
    print("     unattributable    : %d fix records with no usable token window"
          % m["cost_unattributable_n"])
    if m["cost_unattributable_n"]:
        print("        A miss fixed inline, with no distinct run record, cannot be costed.")
        print("        It counts toward the miss count and contributes nothing to the money.")
    if m.get("cost_recovered_n"):
        print("     recovered         : %d fix record(s) stored as 'none' that DO have a"
              % m["cost_recovered_n"])
        print("        measured window — the divisor is recomputed here from the misses")
        print("        each run actually closed (SCHEMA.md §5.5.3). Records written before")
        print("        2026-08-28 in a repo with no REQs were all written off this way.")


# -------------------------------------------------------------------- main
def main(argv):
    if not argv or argv[0] in ("-h", "--help"):
        print("tf-metrics.sh — OWNER-RUN telemetry reporting & backfill (the only file")
        print("                in the framework allowed to contain git commands).")
        print("")
        print("  --report           [<repo>] [--json]   roll up one repo to stdout")
        print("  --rollup <repo>...          [--json]   cross-project view, still segmented")
        print("  --estimates [<repo>...]     [--json]   each phase's estimate beside its actual")
        print("                     (SCHEMA.md §2.8). Read-only; *handoff-phase prints it.")
        print("  --phases  [<repo>...]       [--json]   effort per phase: time, tokens,")
        print("                     model split, subagent fan-out (SCHEMA.md §2.6).")
        print("                     Read-only and agent-safe, exactly like --report.")
        print("  --backfill-commits [<repo>] [--limit N] [--quiet] [--dry-run]")
        print("                     reconcile commits.jsonl against git log — idempotent,")
        print("                     gap-filling, and safe to run on any machine at any time.")
        print("                     This is how commits made on ANOTHER machine get recorded.")
        print("  --backfill-gates   [<repo>] [--dry-run]  parse the checklist -> gates.jsonl")
        print("")
        print("Live and backfilled figures are NEVER combined, and app/library/docs are")
        print("never pooled, for first-pass rate / gate distribution / escape rate.")
        print("There is no flag to turn that off. See .tfcore/telemetry/SCHEMA.md §6.")
        return 0

    mode = argv[0]
    rest = argv[1:]
    dry_run = "--dry-run" in rest
    as_json = "--json" in rest
    quiet = "--quiet" in rest
    limit = None
    for i, a in enumerate(rest):
        if a == "--limit" and i + 1 < len(rest):
            try:
                limit = int(rest[i + 1])
            except ValueError:
                die("--limit takes an integer")
    skip = set()
    for i, a in enumerate(rest):
        if a == "--limit":
            skip.add(i + 1)
    repos = [a for i, a in enumerate(rest) if not a.startswith("--") and i not in skip] or ["."]
    for r in repos:
        if not os.path.isdir(r):
            die("not a directory: %s" % r)

    if mode == "--backfill-commits":
        backfill_commits(repos[0], dry_run, limit=limit, quiet=quiet)
    elif mode == "--backfill-gates":
        backfill_gates(repos[0], dry_run)
    elif mode in ("--report", "--rollup"):
        a = analyse(repos)
        if as_json:
            print(json.dumps(a, indent=2))
        else:
            print_report(a, repos)
    elif mode == "--estimates":
        e = analyse_estimates(repos)
        if as_json:
            print(json.dumps(e, indent=2))
        else:
            print("=" * 78)
            print("TechieFlow estimates against actuals")
            print("=" * 78)
            print_estimates(e, 78)
            print("=" * 78)
    elif mode == "--phases":
        # The §2.6 effort view on its own. Read-only, no git, agent-safe — the same
        # standing as --report, which is what the parity gate and the *metrics task
        # already invoke.
        a = analyse(repos)
        if as_json:
            print(json.dumps(a["phases"], indent=2))
        else:
            print("=" * 78)
            print("TechieFlow effort per phase")
            print("=" * 78)
            print_phases(a["phases"], 78)
            print("=" * 78)
    else:
        die("unknown mode '%s' — see --help" % mode)
    return 0


raise SystemExit(main(sys.argv[1:]))
PYEOF
