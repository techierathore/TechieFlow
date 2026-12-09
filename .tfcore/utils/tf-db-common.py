#!/usr/bin/env python3
"""tf-db-common.py — what tf-db-reach.py and tf-resources.py share: the project's database settings, the
name every test database carries, and the engine's own client (owner, 30 Nov 2026: rules f and j).

Not run on its own; the two scripts load it with importlib. Python 3 standard library only.

The settings, from the project's test settings file (tests/verify/testsettings.json, with the git-ignored
testsettings.Local.json laid over it, read through tf-testsettings.py; TF_TESTSETTINGS_DIR names another
folder for the self-tests):
  Verify:Db:Engine          postgres | sqlserver | mysql | sqlite; empty = the project has no database
  Verify:Db:Server          connection string to the TEST server's maintenance database (a secret: Local
                            file only); falls back to Db:ConnectionString, the key AstroLyfe uses
  Verify:Db:OwnerDatabases  the owner's own databases, never touched; falls back to Db:OwnerDatabases
  Verify:Db:TestPrefix      what every database a test makes starts with; default tft_<app lowercased>_

A password reaches the client only through the child's environment (PGPASSWORD, SQLCMDPASSWORD,
MYSQL_PWD), never its arguments, and nothing here prints one: an error text has it masked out.
"""
import glob
import importlib.util
import json
import os
import re
import shutil
import subprocess
import urllib.parse

ENGINES = ("postgres", "sqlserver", "mysql", "sqlite")
MAINTENANCE = {"postgres": {"postgres"}, "sqlserver": {"master"}, "mysql": {"", "mysql"}}
# Folders no scan walks: build output, packages, run material, and every hidden folder (.git, .tfcore, …).
SKIP_DIRS = {"bin", "obj", "node_modules", "packages", "dist", "TestResults", "test-results", "playwright-report",
             "__pycache__", "venv"}
CODE_EXTS = (".cs", ".fs", ".vb", ".ts", ".tsx", ".mts", ".js", ".mjs", ".cjs", ".py", ".sh", ".ps1", ".bash",
             ".java", ".kt", ".go", ".rb", ".php", ".rs", ".swift", ".dart", ".json", ".yml", ".yaml", ".sql")
HERE = os.path.dirname(os.path.abspath(__file__))


def _load(name, file):
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, file))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


TS = _load("tf_testsettings", "tf-testsettings.py")


class Project:
    """One project's database settings. Never holds more of a secret than the client needs."""

    def __init__(self, root, app=None):
        self.root = os.path.abspath(root)
        d = os.environ.get("TF_TESTSETTINGS_DIR") or os.path.join(self.root, "tests", "verify")
        self.settings = TS._layer(TS._read(os.path.join(d, "testsettings.json")),
                                  TS._read(os.path.join(d, "testsettings.Local.json")))
        self.app = app or app_name(self.root)
        self.engine = self.get("Verify:Db:Engine").strip().lower()
        self.server_key = "Verify:Db:Server" if self.get("Verify:Db:Server") else "Db:ConnectionString"
        self.server = self.get(self.server_key).strip()
        # the owner's databases as the settings list them; with none listed, the one named like the app (AstroLyfe's)
        self.owners = {o.lower() for o in self.list("Verify:Db:OwnerDatabases") + self.list("Db:OwnerDatabases")} \
            or {self.app.lower()}
        self.prefix = self.get("Verify:Db:TestPrefix").strip() or default_prefix(self.app)
        # fixed test databases the owner chose to keep (AstroLyfe TF-072): allowed by name, never an owner database,
        # never dropped (only a name this framework made is), and written down where the next run reads it
        self.kept = {k.lower() for k in self.list("Verify:Db:KeptTestDatabases")} - self.owners

    def get(self, key):
        return TS.text(TS.lookup(self.settings, key))

    def list(self, key):
        v = TS.lookup(self.settings, key)
        if isinstance(v, list):
            return [str(x).strip() for x in v if str(x).strip()]
        return [x.strip() for x in str(v or "").split(",") if x.strip()]

    def is_framework_name(self, name):
        """Only a name this framework made — <prefix><UTC yyyymmddHHMMSS>_<4 hex> — is ever dropped."""
        return bool(re.fullmatch(re.escape(self.prefix) + r"\d{14}_[0-9a-f]{4}", name or ""))

    def ledger(self):
        return os.path.join(self.root, "tests", ".artifacts", "resources.jsonl")


def default_prefix(app):
    return "tft_" + (re.sub(r"[^a-z0-9]+", "_", app.lower()).strip("_") or "app") + "_"


def app_name(root):
    """The application's name: the one docs/<App>-Checklist.md (or -BRD.md) carries, else the folder's name."""
    for pat in (r"^(.+?)-(?:P\d+-)?Checklist\.md$", r"^(.+?)-(?:P\d+-)?BRD\.md$"):
        names = {m.group(1) for f in os.listdir(os.path.join(root, "docs")) if (m := re.match(pat, f))} \
            if os.path.isdir(os.path.join(root, "docs")) else set()
        if len(names) == 1:
            return names.pop()
    return os.path.basename(os.path.abspath(root))


def parse_conn(conn):
    """A connection string, key=value; or a URL, -> {host, port, user, password, database, trust, integrated, sslmode}."""
    out = {"host": "", "port": "", "user": "", "password": "", "database": "", "trust": False, "integrated": False,
           "sslmode": ""}
    conn = (conn or "").strip()
    if "://" in conn:
        u = urllib.parse.urlparse(conn)
        out.update(host=u.hostname or "", port=str(u.port or ""), user=urllib.parse.unquote(u.username or ""),
                   password=urllib.parse.unquote(u.password or ""), database=u.path.lstrip("/"))
        q = urllib.parse.parse_qs(u.query)
        out["sslmode"] = (q.get("sslmode") or [""])[0]
        return out
    for part in conn.split(";"):
        if "=" not in part:
            continue
        k, v = (x.strip() for x in part.split("=", 1))
        k = k.lower().replace(" ", "")
        if k in ("host", "server", "datasource", "address", "addr"):
            if "," in v and not out["port"]:
                v, out["port"] = (x.strip() for x in v.split(",", 1))
            out["host"] = v[4:] if v.lower().startswith("tcp:") else v
        elif k == "port":
            out["port"] = v
        elif k in ("username", "user", "userid", "uid"):
            out["user"] = v
        elif k in ("password", "pwd"):
            out["password"] = v
        elif k in ("database", "initialcatalog", "dbname"):
            out["database"] = v
        elif k == "trustservercertificate":
            out["trust"] = v.lower() in ("true", "yes", "1")
        elif k in ("integratedsecurity", "trustedconnection"):
            out["integrated"] = v.lower() in ("true", "yes", "sspi", "1")
        elif k in ("sslmode",):
            out["sslmode"] = v.lower()
    return out


DB_URL = re.compile(r"(?i)^(?:postgres(?:ql)?|mysql|mariadb|sqlserver|mssql|jdbc:\w+)://")


def conn_database(text):
    """The database a connection string names, or None when it is not one."""
    if re.search(r"(?i)(^|;)\s*(database|initial catalog|dbname)\s*=", text or "") or DB_URL.match(text or ""):
        return parse_conn(text)["database"]
    return None


# ---- scanning the project's test code -------------------------------------------------------------------------------
def walk(root, depth):
    """os.walk to a depth, past hidden and build folders: a full walk of a big repository on a Windows drive from
    WSL took a minute and a half (Lekhak, 30 Nov 2026), and this runs before every verify."""
    base = root.rstrip(os.sep).count(os.sep)
    for d, subs, names in os.walk(root):
        subs[:] = [s for s in subs if not s.startswith(".") and s not in SKIP_DIRS] \
            if d.count(os.sep) - base < depth else []
        yield d, subs, names


_FILES = {}


def scan_files(root, max_bytes=1_000_000):
    """Every test, seed and helper file: tests/ and any folder named seed/seeds/seeding three levels down, never a
    settings file the framework reads itself (testsettings*.json: the Local one holds secrets) nor an .env file."""
    if root in _FILES:
        return list(_FILES[root])
    _FILES[root] = list(_scan_files(root, max_bytes))
    return list(_FILES[root])


def _scan_files(root, max_bytes):
    bases = [os.path.join(root, "tests")]
    for d, subs, _ in walk(root, 3):
        if d == bases[0]:
            subs[:] = []
        bases += [os.path.join(d, s) for s in subs if s.lower() in ("seed", "seeds", "seeding")]
    seen = set()
    for base in bases:
        for d, subs, names in os.walk(base):
            subs[:] = [s for s in subs if not s.startswith(".") and s not in SKIP_DIRS]
            for n in names:
                p = os.path.join(d, n)
                low = n.lower()
                if p in seen or not low.endswith(CODE_EXTS) or low.startswith(("testsettings", ".env")):
                    continue
                seen.add(p)
                yield p


_TEXT = {}
# a pattern is not a read: a raw string (r'…') or a regular-expression literal (/…/i) is taken out of a line before
# it is matched (AstroLyfe's own reach check named every pattern it looks for)
PATTERN_LITERAL = re.compile(r"""\br(["'])(?:\\.|(?!\1).)*\1|(?<=[(=,:!&|?;\s])/(?![/*\s])(?:\\.|[^/\n])+/[gimsuy]*""")


def text(path, max_chars=1_000_000):
    """A file's text, read once per run however many checks look at it; a file over a megabyte is data, not code."""
    if path not in _TEXT:
        try:
            with open(path, encoding="utf-8", errors="replace") as fh:
                t = fh.read(max_chars + 1)
            _TEXT[path] = t if len(t) <= max_chars else ""
        except OSError:
            _TEXT[path] = ""
    return _TEXT[path]


_LINES = {}


def code_lines(path):
    """(line number, line) for every line that is not a comment line: a sentence about a database is not a test
    reaching it. An assertion on a text, or a line handing a test's own values to in-memory settings, is not
    either (both from AstroLyfe's check)."""
    if path not in _LINES:
        out = []
        for no, line in enumerate(text(path).splitlines(), 1):
            s = line.strip()
            if s.startswith(("//", "#", "*", "/*", "<!--")) or (path.endswith(".sql") and s.startswith("--")) \
                    or "Assert." in line or "expect(" in line or "AddInMemoryCollection" in line:
                continue
            out.append((no, PATTERN_LITERAL.sub('""', line)))
        _LINES[path] = out
    return _LINES[path]


TEST_LOOKING = re.compile(r"(?i)test|verify|fixture|fxd")
_NAME = r"([A-Za-z_][A-Za-z0-9_$-]*)"
FIXED_PATTERNS = [
    re.compile(r"(?i)(?:database|initial catalog|dbname)\s*=\s*" + _NAME),        # a connection string
    re.compile(r"(?i)(?:^|\s)(?:-d|--dbname[= ])\s*[\"']?" + _NAME),               # a client's argument
    re.compile(r"(?i)\b(?:database|db|dbname)\s*[:=]\s*[\"'`]" + _NAME + r"[\"'`]"),  # database: 'x', db = "x"
    re.compile(r"[\"'`]" + r"([A-Za-z][A-Za-z0-9_]*(?:Test|Verify|Fixture|TEST|VERIFY)[A-Za-z0-9_]*(?:Db|DB|Database))"
               + r"[\"'`]"),                                                        # a literal that is a test db's name
    re.compile(r"[\"'`](fxd_[A-Za-z0-9_]+)[\"'`]"),
]
# a whole file is read line by line only when this finds something in it (a run over Lekhak's 515 test files took 56 s)
FIXED_ANY = re.compile(r"(?i)database|dbname|catalog|(?:^|\s)-d\s|\bdb[\"']?\s*[:=]|fxd_|(?:test|verify|fixture)\w*(?:db|database)\b")
# A connection string to a port nothing listens on is a placeholder, not a database, and so is a name that says it is
# not a real one (Lekhak's never-connect name, handed to code that never opens it).
PLACEHOLDER = re.compile(r"(?i)port\s*=\s*(?:6[5-9]\d{3}|[1-9])\b|\.invalid\b")
NOT_REAL = re.compile(r"(?i)never|unused|dummy|placeholder|fake|nonexist|bogus")


def in_string(line, pos):
    """Whether a position on a line sits inside a quoted string: `Database = TestDbName()` in C# is code, not a
    connection string naming a database."""
    head = re.sub(r"\\.", "", line[:pos])
    return any(head.count(q) % 2 == 1 for q in "\"'`")


def fixed_test_names(proj):
    """[(path, line, name)] for every literal database name in test code that looks like a test database and is
    not built from the test prefix (rule j: Lekhak's tests fall back to a fixed name)."""
    hits = []
    pre = proj.prefix.lower()
    for path in scan_files(proj.root):
        if not FIXED_ANY.search(text(path)):
            continue
        for no, line in code_lines(path):
            if PLACEHOLDER.search(line):
                continue
            for i, rx in enumerate(FIXED_PATTERNS):
                for m in rx.finditer(line):
                    name = m.group(1)
                    low = name.lower()
                    after = line[m.end(1):m.end(1) + 1]
                    if (i < 2 and not in_string(line, m.start())) or after in ("(", ".") or NOT_REAL.search(name):
                        continue
                    if TEST_LOOKING.search(name) and not low.startswith(pre) and low not in proj.owners \
                            and low not in proj.kept \
                            and (path, no, name) not in hits:
                        hits.append((path, no, name))
    return hits


# ---- the engine's own client ----------------------------------------------------------------------------------------
CLIENT = {"postgres": "psql", "sqlserver": "sqlcmd", "mysql": "mysql"}
WINDOWS_CLIENT = {   # on WSL the client is often only installed on the Windows side
    "postgres": ["/mnt/c/Program Files/PostgreSQL/*/bin/psql.exe"],
    "sqlserver": ["/mnt/c/Program Files/SqlCmd/sqlcmd.exe",
                  "/mnt/c/Program Files/Microsoft SQL Server/Client SDK/ODBC/*/Tools/Binn/SQLCMD.EXE"],
    "mysql": ["/mnt/c/Program Files/MySQL/MySQL Server */bin/mysql.exe"],
}
MAC_CLIENT = {
    "postgres": ["/Applications/Postgres.app/Contents/Versions/latest/bin/psql", "/opt/homebrew/opt/libpq/bin/psql",
                 "/usr/local/opt/libpq/bin/psql", "/opt/homebrew/bin/psql", "/usr/local/bin/psql"],
    "sqlserver": ["/opt/homebrew/bin/sqlcmd", "/usr/local/bin/sqlcmd"],
    "mysql": ["/opt/homebrew/bin/mysql", "/usr/local/bin/mysql"],
}


def find_client(engine):
    name = CLIENT.get(engine)
    if not name:
        return None
    hit = shutil.which(name)
    if hit:
        return hit

    def ver(p):
        return [int(x) for x in re.findall(r"\d+", p)]
    for pat in MAC_CLIENT.get(engine, []) + WINDOWS_CLIENT.get(engine, []):
        found = sorted(glob.glob(pat), key=ver, reverse=True)
        if found:
            return found[0]
    return None


class Client:
    """Runs one SQL text on the test server's maintenance database through the engine's client."""

    def __init__(self, proj):
        self.proj = proj
        self.path = find_client(proj.engine)
        self.conn = parse_conn(proj.server)
        self.why = ""
        if proj.engine not in CLIENT:
            self.why = f"engine {proj.engine or '(none)'} has no server"
        elif not proj.server:
            self.why = "the test server (Verify:Db:Server) is not set"
        elif not self.path:
            self.why = f"no {CLIENT[proj.engine]} client found on PATH (nor the Windows or Mac install folders)"

    def ok(self):
        return not self.why

    def run(self, sql, timeout=30):
        """-> (rc, stdout lines, short error with the password masked)"""
        c, e = self.conn, self.proj.engine
        env = dict(os.environ)
        names = []
        if e == "postgres":
            maint = c["database"] or "postgres"
            env.update(PGHOST=c["host"] or "localhost", PGPORT=c["port"] or "5432", PGUSER=c["user"],
                       PGPASSWORD=c["password"], PGDATABASE=maint, PGCONNECT_TIMEOUT="5")
            names = ["PGHOST", "PGPORT", "PGUSER", "PGPASSWORD", "PGDATABASE", "PGCONNECT_TIMEOUT"]
            if c["sslmode"]:
                env["PGSSLMODE"] = c["sslmode"]
                names.append("PGSSLMODE")
            argv = [self.path, "-X", "-w", "-A", "-t", "-q", "-v", "ON_ERROR_STOP=1", "-c", sql]
        elif e == "sqlserver":
            host = c["host"] + ("," + c["port"] if c["port"] else "")
            argv = [self.path, "-S", host or "localhost", "-d", c["database"] or "master", "-b", "-h", "-1", "-W",
                    "-l", "5", "-Q", sql]
            argv += ["-E"] if c["integrated"] or not c["user"] else ["-U", c["user"]]
            if c["trust"]:
                argv.append("-C")
            env["SQLCMDPASSWORD"] = c["password"]
            names = ["SQLCMDPASSWORD"]
        else:
            argv = [self.path, "-h", c["host"] or "localhost", "-P", c["port"] or "3306", "-u", c["user"], "-N", "-B",
                    "--connect-timeout=5", "-e", sql]
            env["MYSQL_PWD"] = c["password"]
            names = ["MYSQL_PWD"]
        if self.path.lower().endswith(".exe"):   # a Windows client sees a WSL variable only when WSLENV names it
            env["WSLENV"] = ":".join([x for x in [env.get("WSLENV", "")] if x] + names)
        try:
            r = subprocess.run(argv, env=env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=timeout)
        except subprocess.TimeoutExpired:
            return 124, [], f"the client took over {timeout}s"
        except OSError as x:
            return 127, [], str(x)
        err = (r.stderr or r.stdout or "").strip().splitlines()
        err = err[0][:200] if err else ""
        if c["password"]:
            err = err.replace(c["password"], "***")
        return r.returncode, [ln.strip() for ln in r.stdout.splitlines() if ln.strip()], err

    def databases(self):
        """-> (list of names, error)"""
        sql = {"postgres": "SELECT datname FROM pg_database WHERE datistemplate = false",
               "sqlserver": "SET NOCOUNT ON; SELECT name FROM sys.databases", "mysql": "SHOW DATABASES"}[self.proj.engine]
        rc, lines, err = self.run(sql)
        return (lines, "") if rc == 0 else (None, err or f"the client exited {rc}")

    def drop(self, name):
        """Drops one database. The caller has checked the name is the framework's; checked again here."""
        if not self.proj.is_framework_name(name) or not re.fullmatch(r"[A-Za-z0-9_]+", name):
            return False, "not a name this framework makes"
        e = self.proj.engine
        if e == "postgres":
            rc, _, err = self.run(f'DROP DATABASE IF EXISTS "{name}" WITH (FORCE)')
            if rc != 0:   # before PostgreSQL 13 there is no FORCE
                rc, _, err = self.run(f'DROP DATABASE IF EXISTS "{name}"')
        elif e == "sqlserver":
            rc, _, err = self.run(f"IF DB_ID(N'{name}') IS NOT NULL BEGIN ALTER DATABASE [{name}] SET SINGLE_USER WITH "
                                  f"ROLLBACK IMMEDIATE; DROP DATABASE [{name}]; END")
        else:
            rc, _, err = self.run(f"DROP DATABASE IF EXISTS `{name}`")
        return rc == 0, err


def jdump(obj):
    return json.dumps(obj, separators=(",", ":"), ensure_ascii=False)
