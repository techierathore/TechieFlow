#!/usr/bin/env python3
"""tf_guard_deps.py — the program of .tfcore/hooks/guard-verify-deps.sh (its header says what it does). Run by that hook
only; reads the hook payload from TF_HOOK_INPUT; exit 2 refuses the command. In a file of its own since 5 Dec 2026."""
import json, os, re, sys

try:
    data = json.loads(os.environ.get("TF_HOOK_INPUT", ""))
except Exception:
    sys.exit(0)

cmd = (data.get("tool_input") or {}).get("command")
if not isinstance(cmd, str) or not cmd.strip():
    sys.exit(0)

def block(what, instead):
    print("BLOCKED by TechieFlow policy: %s\n"
          "A verify run may START a service the project already defines; it may not CREATE "
          "one, and it may never measure the application against a different instance — a "
          "green suite against the wrong database is worse than a red one, because it is "
          "quotable.\n%s\n"
          "If the dependency is down and you cannot start the project's own definition of "
          "it BY NAME, stop and ask, naming the one command the owner should run. Record "
          "the resolved target (host, port, database — never credentials) in the verify "
          "report, so which system was measured is on the face of it."
          % (what, instead), file=sys.stderr)
    sys.exit(2)

# --- creating infrastructure, rather than starting what the project already defines ------
COMPOSE = r"docker(?:\s+compose|-compose)"

# a bare `up`: no service name before the end of the segment. Flags are not service names.
for seg in re.split(r"(?:\|\||&&|;|\||\n)", cmd):
    seg = seg.strip()
    m = re.search(COMPOSE + r"\s+up\b(.*)$", seg, re.I)
    if m:
        rest = m.group(1)
        # drop flags and their values; whatever is left is a service name
        words = [w for w in re.split(r"\s+", rest.strip()) if w]
        svc = []
        skip = False
        for w in words:
            if skip:
                skip = False
                continue
            if w.startswith("-"):
                if "=" not in w and w in ("--scale", "--timeout", "--project-name", "-p", "--file", "-f"):
                    skip = True
                continue
            svc.append(w)
        if not svc:
            block("`%s` starts EVERY service in the compose file." % seg[:120],
                  "Name the service: `docker compose up -d <service>` — and check the name, "
                  "because a `|| docker compose up` fallback runs the bare command exactly "
                  "when the named one was wrong.")

if re.search(r"\|\|\s*" + COMPOSE + r"\s+up\b", cmd, re.I):
    block("a `|| docker compose up` fallback widens the command when the named service failed.",
          "Drop the fallback. If the named service does not exist, the name is wrong — fix "
          "the name or ask; do not start everything instead.")

# *develop-end-to-end (_develop-mode.md): the owner asked for the database to be created when none is
# reachable. Inside that run only (TF_DEVELOP_RUN = develop.json's run_id), ONE command is allowed: a single
# `docker run|create` of the container that rule names, `--name <app>-db`, nothing else in the command.
# Found by the first proof run, which stopped "blocked" because this hook refused it (2026-10-08).
root = os.environ.get("CLAUDE_PROJECT_DIR") or os.environ.get("TF_PROJECT_DIR") or os.getcwd()
dev = os.path.join(root, ".tfcore", ".session", "develop.json")
if os.path.isfile(dev):
    try: d = json.load(open(dev)); app = (d.get("app") or "").lower() if d.get("run_id") and d.get("run_id") == os.environ.get("TF_DEVELOP_RUN") else ""
    except Exception: app = ""
    one = not re.search(r"(?:&&|\|\||;|\||\n|\$\(|`)", cmd)   # && first: the portability check reads a pipe-ampersand pair as bash 4
    if app and one and re.match(r"\s*docker\s+(?:run|create)\b", cmd, re.I) \
            and re.search(r"--name[ =]%s-db(?:\s|$)" % re.escape(app), cmd):
        sys.exit(0)

if re.search(COMPOSE + r"\s+(?:run|create)\b", cmd, re.I) or \
   re.search(r"\bdocker\s+(?:run|create)\b", cmd, re.I) or \
   re.search(r"\bdocker\s+volume\s+create\b", cmd, re.I):
    block("this CREATES container or volume state the owner did not ask for.",
          "Start what the project defines: `docker start <name>` or `docker compose up -d <service>`.")

# --- repointing the application at a different instance ----------------------------------
# The variable is whatever the project named it, so match the SHAPE of a connection string
# rather than a list of names that would never be complete.
CONNSTR = r"(?:Host|Server|Data\s*Source|Endpoint)\s*=|(?:postgres|postgresql|mysql|mongodb|mssql|sqlserver|redis)(?:\+srv)?://"
ASSIGN = r"(?:\bexport\s+|\bset\s+|^|\s|;|&&)([A-Za-z_][A-Za-z0-9_]*)\s*=\s*[\"']?([^\"'\s;&|]*)"

def shell_only(c):
    """The command with the program text it hands to another language taken out (AstroLyfe TF-069): a heredoc's
    body fed to python, node or a file, and the source of `python3 -c '…'`. A heredoc fed to a shell stays."""
    def body(m):
        return m.group(0) if re.search(r"(?:^|[\s;&|(])(?:ba|z|da|k)?sh\b[^\n]*$", m.group(1)) else m.group(1) + "\n"
    c = re.sub(r"(?ms)^([^\n]*<<-?\s*(['\"]?)(\w+)\2[^\n]*)\n.*?^\s*\3\s*$", body, c)
    return re.sub(r"\b(?:python3?|node|ruby|perl)\s+-[ce]\s+(['\"]).*?(?<!\\)\1", "", c, flags=re.S)


for m in re.finditer(ASSIGN, shell_only(cmd)):
    name, val = m.group(1), m.group(2)
    if re.search(CONNSTR, val, re.I) or (re.search(r"conn|db|database|datasource", name, re.I)
                                         and re.search(r"[=:]//|Host\s*=|Port\s*=", val, re.I)):
        block("`%s` points the application or its tests at a connection string chosen here, "
              "not the one the project is configured with." % name,
              "Use the app's own configured connection. TfLens's own test helper already "
              "carries this rule — \"there is deliberately no default here … so tests and app "
              "can never drift onto different servers again\" — and it cost a day to learn.")

sys.exit(0)
