#!/usr/bin/env python3
"""tf_real_app_set.py — which part of an app a framework change can touch (owner, 12 Dec 2026). Read by tf-real-app.py.

A fix to a checker is proved by the part it touched: the faults suite, plus a rerun of the phases, head and screens the
changed files can affect, both frameworks, on one app. The whole app on both heads is the weekly library run.

    files(root)                         {path: hash} of every file under .tfcore/ a project receives
    changed(root, base)                 the files added, removed or changed since <base> (a files() map)
    affected(paths, cfg, start_phase)   {"heads", "phases", "screens", "why"}: what those files can change

Every script under .tfcore/utils is in one of the lists below. One that is not is refused at once ("unknown"), here and by
the faults suite (set_29), so a new script cannot run hours of proof on both heads, or none, because nobody listed it
(29 Dec 2026: tf-maintain.py, which no verify reads, had cost every phase on both heads).

tf_feedback.py is listed for both heads, and spared them when the grading, its only reader, is told the same by it as by the
approved one, in every app here (scripts/tf_real_app_reads.py); where that cannot be shown the check stops and says why.

A file only the Mac head runs (the Appium side) touches the Mac head, every phase: since 12 Dec 2026 (evening) every
listed screen is opened and graded inside the Mac app, not only the screen it opens on. A file only the web head runs touches every phase of the web head. A file both read
(the list, the boot, the verdict, the shared helpers) touches both heads, every phase. A file
no verify reads (tasks, personas, templates, hooks, telemetry, document tools) touches nothing: the faults suite is its
proof. Python 3 standard library only.
"""
import hashlib
import os

PARTS = ("agents", "tasks", "templates", "checklists", "data", "utils", "hooks", "standards", "telemetry")
MAC_ONLY = {"tf-appium.mjs", "tf-native-reach.mjs", "tf-verify-native.mjs", "tf-native-grade.mjs", "tf-mac-open.mjs", "tf-mockup-parity-native.mjs",
            "tf-mac-buildargs.sh", "tf-mac-host-check.sh", "tf-maccatalyst-check.sh", "tf-appium-lock.sh"}
WEB_ONLY = {"tf-verify-screens.mjs", "tf-login.mjs", "tf-menus.mjs", "tf-dropdowns.mjs", "tf-theme.mjs", "tf-assets.sh", "tf-assets-browser.mjs",
            "tf-mockup-parity.mjs", "tf-mockup-words.mjs", "tf-parity-pair.mjs", "tf-text-fit.mjs", "tf-seed-settle.mjs", "tf-mockup-seed.mjs", "tf-close.mjs", "tf-chooser.mjs", "tf-popup.mjs",
            "tf-cdp-relay.ps1", "tf-perf.sh", "tf-perf-grade.sh", "tf-mockup-gate.py", "tf-mockup-check.py", "tf-mockup-check.sh", "tf_mockup_base.py", "tf_mockup_counts.py",
            "tf_mockup_design.py", "tf_mockup_dom.py", "tf_mockup_present.py", "tf_mockup_source.py",
            "tf-mockups-locate.py", "tf-mockups-locate.sh", "tf-register-test-users.mjs"}
# both heads: the list, the build and boot, the settings, the tests whose results both verdicts read, the verdict, and the two
# modules each side imports (tf-mac-start.mjs gives the web check its list of controls, tf-secret-mask.mjs hides a secret on both)
BOTH = {"tf-boot-heads.py", "tf-boot-launch.sh", "tf-build.sh", "tf-clean.sh", "tf-phase.sh", "tf-checklist-edit.py", "tf-db-common.py", "tf-db-reach.py", "tf-limit.sh", "tf-lock.sh",
        "tf-mac-start.mjs", "tf-mockup-parity.sh", "tf-portable.sh", "tf-profile-watch.py", "tf-req-ids.py", "tf-resources.py", "tf-resources.sh", "tf_prefs.py",
        "tf-run-env.sh", "tf-screen.sh", "tf-secret.py", "tf-secret.sh", "tf-secret-mask.mjs", "tf-stack-check.sh", "tf-standards-scan.py",
        "tf-test-guard.sh", "tf-test-users-check.py", "tf-testsettings.mjs", "tf-testsettings.py", "tf-verify-boot.sh", "tf-verify-env.sh",
        "tf-verify-list.py", "tf-verify-list.sh", "tf-verify-screens.sh", "tf-verify-settings.py", "tf-verify-tests.sh", "tf-verify-verdict.py",
        "tf-verify-verdict.sh", "tf-verify-zoom.mjs", "tf-verify-zoom.sh", "tf_boot_pids.py", "tf_cause.py", "tf_defect.py", "tf_dispute.py",
        "tf_feedback.py", "tf-perf-grade.py", "tf-verify-around.sh", "tf_looks.py", "tf_nav.py", "tf_signin.py", "tf_stack_check.py", "tf_verdict_text.py"}
# the scripts that open a page or a window: what they find is known only from a running app (scripts/measure-projects.py)
SCREEN_SIDE = {"tf-verify-screens.mjs", "tf-mockup-parity.mjs", "tf-mockup-words.mjs", "tf-menus.mjs", "tf-login.mjs", "tf-theme.mjs", "tf-dropdowns.mjs",
               "tf-text-fit.mjs", "tf-close.mjs", "tf-chooser.mjs", "tf-popup.mjs", "tf-parity-pair.mjs", "tf-mockup-seed.mjs", "tf-seed-settle.mjs",
               "tf-verify-native.mjs", "tf-native-reach.mjs", "tf-native-grade.mjs", "tf-appium.mjs", "tf-mac-start.mjs", "tf-mac-open.mjs", "tf-mockup-parity-native.mjs"}
BROWSER_SIDE = SCREEN_SIDE | {"tf-assets.sh", "tf-assets-browser.mjs", "tf-verify-boot.sh", "tf-verify-tests.sh", "tf-build.sh", "tf-mac-host-check.sh"}
# no verify reads them: the faults suite is their proof (tasks, personas, templates, hooks, telemetry, documents, tooling)
NO_VERIFY_PARTS = {"agents", "tasks", "templates", "checklists", "data", "hooks", "telemetry"}
NO_VERIFY = {"tf-emit.sh", "tf-doc-check.py", "tf-doc-check.sh", "tf_doc_schema.py", "tf-render-html.py", "tf-render-html.sh", "tf-goal.sh",
             "tf-develop.sh", "tf-develop-plan.py", "tf-develop-watch.py", "tf-yolo.sh", "tf-yolo-alias.sh", "tf-yolo-perms.py", "tf-yolo-start.sh",
             "tf-routing.sh", "tf-routing-bind.sh", "tf-split-brd.py", "tf-split-brd.sh", "tf-day1-files.py", "tf-day1-files.sh", "tf-log-miss.py",
             "tf-log-miss.sh", "tf-misses-md.py", "tf-misses-md.sh", "tf-status-facts.py", "tf-status-facts.sh", "tf-status-evidence.sh",
             "tf-owner-text.py", "tf-owner-text.sh", "tf-amend.py", "tf-brd-status.py", "tf-brd-status.sh", "tf-plan-usage.py",
             "tf-plan-usage.sh", "tf-model-pick.sh", "tf-harness.sh", "tf-long.sh", "tf-feedback.sh", "tf-feedback-gate.py", 
             "tf-gitignore-audit.sh", "tf-gitignore-blocks.sh", "tf-fix-close.sh", "tf-ci-repro.py", "tf-ci-repro.sh", "tf-triage.py",
             "tf-triage.sh", "tf-devguide-list.py", "tf-devguide-list.sh", "tf-build-list.py", "tf-build-list.sh", "tf-opencode-audit.py",
             "tf-verify-emit.py", "tf-verify-emit.sh", "tf-selfcheck.sh", "tf-checks-model.py", "tf_roadmap.py", "tf-release-number.py",
             "tf-doc-tests.sh", "tf-discovery-gate.py", "tf-maintain.py"}


def files(root):
    out = {}
    for part in PARTS:
        for d, dirs, fs in os.walk(os.path.join(root, ".tfcore", part)):
            dirs[:] = sorted(x for x in dirs if x != "__pycache__")
            for f in sorted(fs):
                p = os.path.join(d, f)
                with open(p, "rb") as fh:
                    out[os.path.relpath(p, root).replace(os.sep, "/")] = hashlib.sha256(fh.read().replace(b"\r\n", b"\n")).hexdigest()[:16]
    return out


def changed(root, base):
    now = files(root)
    return sorted(p for p in set(now) | set(base) if now.get(p) != base.get(p))


def kind(path):
    """-> mac | web | both | none | unknown"""
    parts = path.split("/")
    name = parts[-1]
    if len(parts) > 2 and parts[1] in NO_VERIFY_PARTS:
        return "none"
    if name in MAC_ONLY:
        return "mac"
    if name in WEB_ONLY:
        return "web"
    if name in NO_VERIFY or name.endswith(".md") and len(parts) > 2 and parts[1] == "utils":
        return "none"
    if name in BOTH or len(parts) > 2 and parts[1] == "standards":
        return "both"
    return "unknown"


def unknown(paths):
    return [p for p in paths if kind(p) == "unknown"]


def affected(paths, phases, start_phase, start_screen):
    heads, why = {}, []
    for p in paths:
        k = kind(p)
        why.append(f"{p}: " + {"mac": "the Mac head only, every phase", "web": "the web head only, every phase",
                                "both": "both heads, every phase", "unknown": "not listed in scripts/tf_real_app_set.py", "none": "no verify reads it (the faults suite proves it)"}[k])
        if k in ("web", "both"):
            heads["web"] = set(phases)
        if k in ("mac", "both"):
            heads["mac"] = set(phases)
    screens = {"mac": []}   # every screen of the phase (start_phase, start_screen: kept for the callers)
    return {"heads": {h: sorted(v, key=lambda x: int(x) if str(x).isdigit() else 0) for h, v in heads.items()}, "screens": screens, "why": why}
