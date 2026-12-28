#!/usr/bin/env python3
"""tf-db-reach.py — before the first test, proves no test, seed or setting can reach the owner's databases.

    python3 .tfcore/utils/tf-db-reach.py --root <project> [--app <App>]

Owner, 30 Nov 2026 (rule f): "AstroLyfe's run wrote a check, tests/verify/db-reach-check.py, that proves before
the first test that no script, seed or setting can reach my database. Make that a framework step every verify
runs first, for every project that has a database." This is that check, in words that fit any stack; it is the
first thing tf-verify-list.sh (the verify's first script) runs, and a FAIL stops the verify there.

A project has a database when its test settings say so (Verify:Db:Engine) or its source plainly shows one (a
database client package, a connection string in an app settings file). Neither: one SKIP line, exit 0. Signs of
one with no Engine: FAIL, "declare it". Otherwise five checks, each a PASS or FAIL line, then one verdict line:
  1 no test, seed or helper reads user secrets, the app's own connection string or its credential entry
  2 no test names an owner database in a connection
  3 every database the test settings point tests at is a test database (starts with the test prefix, or is one the
    owner chose to keep, listed by name in Verify:Db:KeptTestDatabases: AstroLyfe TF-072), and the
    test-server connection names only the maintenance database (postgres, master)
  4 every test file that opens a database goes through something that refuses the owner's databases: a file
    that opens one and refuses by name (AstroLyfe's TestDb), a file naming that helper, or a database name the
    framework made (Verify:Db:TestPrefix, tf-resources.sh new-db). A reading of the code, not a proof.
  5 no test names a fixed test database (rule j: Lekhak's tests fell back to a fixed test database, which was left on
    the server for weeks): each run makes its own with tf-resources.sh new-db and drops it
Exit 0 pass or skip, 1 a FAIL. Prints file:line and a reason, never a line's text, a password or a connection
string. Settings and the scanned folders: tf-db-common.py. Python 3 standard library only.
"""
import importlib.util
import json
import os
import re
import sys

_spec = importlib.util.spec_from_file_location("tf_db_common", os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                                            "tf-db-common.py"))
C = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(C)

# ---- does the project have a database at all ------------------------------------------------------------------------
NUGET = re.compile(r"(?i)<Package(?:Reference|Version)\s+Include=\"(Npgsql[\w.]*|Microsoft\.Data\.SqlClient|System\.Data\."
                   r"SqlClient|MySql\.Data|MySqlConnector|Pomelo\.EntityFrameworkCore\.MySql|Microsoft\.EntityFrameworkCore"
                   r"\.(?:SqlServer|Sqlite)|Microsoft\.Data\.Sqlite|System\.Data\.SQLite[\w.]*|Oracle\.ManagedDataAccess[\w.]*)\"")
NPM = {"pg", "postgres", "mysql", "mysql2", "mssql", "tedious", "better-sqlite3", "sqlite3", "@prisma/client", "prisma",
       "typeorm", "sequelize", "knex", "drizzle-orm", "pg-promise", "@neondatabase/serverless"}
PYPI = re.compile(r"(?im)^\s*[\"']?(psycopg2?(?:-binary)?|psycopg|asyncpg|pymysql|mysqlclient|mysql-connector-python|pyodbc"
                  r"|sqlalchemy|aiosqlite)\b")
OTHER = re.compile(r"(?i)github\.com/(?:lib/pq|jackc/pgx|go-sql-driver/mysql|denisenkom/go-mssqldb|microsoft/go-mssqldb|"
                   r"mattn/go-sqlite3)|gem\s+[\"'](?:pg|mysql2|sqlite3)[\"']|org\.postgresql|mysql-connector-j|mssql-jdbc|"
                   r"sqlite-jdbc|^\s*(?:sqlx|tokio-postgres|rusqlite|diesel)\s*=")
MANIFESTS = re.compile(r"(?i)(\.csproj|\.fsproj|\.vbproj|^directory\.packages\.props|^package\.json|^requirements[\w.-]*\.txt"
                       r"|^pyproject\.toml|^pipfile|^go\.mod|^gemfile|^pom\.xml|^build\.gradle(\.kts)?|^cargo\.toml"
                       r"|^appsettings[\w.]*\.json)$")


def signs(root, depth=4):
    """Up to three 'file: what' lines that show a database in the source, read from package manifests and app
    settings files four levels down (never a secrets file, never a value)."""
    out = []
    for d, subs, names in C.walk(root, depth):
        for n in names:
            if not MANIFESTS.search(n) or len(out) >= 3:
                continue
            p = os.path.join(d, n)
            rel = os.path.relpath(p, root)
            try:
                if os.path.getsize(p) > 2_000_000:
                    continue
                text = open(p, encoding="utf-8-sig", errors="replace").read()
            except OSError:
                continue
            low = n.lower()
            if low == "package.json":
                try:
                    j = json.loads(text)
                    deps = set(j.get("dependencies") or {}) | set(j.get("devDependencies") or {})
                except (ValueError, AttributeError):
                    deps = set()
                hit = sorted(deps & NPM)
                if hit:
                    out.append(f"{rel}: the package {hit[0]}")
            elif low.startswith("appsettings"):
                if re.search(r'(?is)"ConnectionStrings"\s*:\s*\{[^}]*"[^"]*"\s*:\s*"[^"]*(?:Host|Server|Data Source|Database)\s*=', text):
                    out.append(f"{rel}: a connection string")
            else:
                m = NUGET.search(text) or PYPI.search(text) or OTHER.search(text)
                if m:
                    out.append(f"{rel}: {(m.group(1) if m.groups() and m.group(1) else m.group(0)).strip()}")
    return out


# ---- the checks ------------------------------------------------------------------------------------------------------
def secret_reads(app):
    return [
        (r"AddUserSecrets\s*[<(]", "reads user secrets"),
        (r"Microsoft[\\/]+UserSecrets", "reads a user-secrets file"),
        (r"dotnet\s+user-secrets\b", "runs the user-secrets tool"),
        (r"ConnectionStrings(?::|\.|\[|__)", "reads an app connection string"),
        (r"(?i)config\w*\??\.GetConnectionString\s*\(", "reads an app connection string"),
        (r"\bDATABASE_URL\b", "reads the app's database address variable"),
        (r"\bload_dotenv\b|\bdotenv\b", "reads the app's .env file"),
        (r"AddJsonFile\s*\([^)]*appsettings", "reads the app's own settings file"),
        (r"(?i)\b" + re.escape(app) + r"[:.]ConnectionString\b(?![:.]?\w*(?:Test|Verify))",
         "reads the app's own credential entry"),
    ]


def owner_patterns(owners):
    out = []
    for o in sorted(owners):
        n = re.escape(o)
        out += [r"(?i)(?:database|initial catalog|dbname)\s*=\s*" + n + r"\s*(?:;|[\"'`]|$)",
                r"(?i)(?:^|\s)(?:-d|--dbname[= ])\s*[\"']?" + n + r"[\"']?(?:\s|$|[\"'`;])",
                r"(?i)\b(?:database|db|dbname)[\"']?\s*[:=]\s*[\"'`]" + n + r"[\"'`]",
                r"(?i)\bTEMPLATE\s+\"?" + n + r"\"?(?:\s|;|$)",
                r"(?i)://[^\s\"'`]*/" + n + r"(?:\?|[\"'`\s]|$)"]
    return out


OPENERS = [r"new\s+(?:Npgsql|Sql|MySql|Sqlite|SQLite|Oracle)Connection\s*\(", r"NpgsqlDataSource(?:Builder)?\b",
           r"\b(?:psycopg2?|pymysql|pyodbc|MySQLdb|asyncpg|mysql\.connector)\.connect\s*\(", r"\bcreate_engine\s*\(",
           r"\bmysql2?\b[\w./'\")]*\.(?:createConnection|createPool)\s*\(", r"\bsql\.Open\s*\(",
           r"DriverManager\.getConnection\s*\(", r"\bnew\s+(?:sql\.)?ConnectionPool\s*\(",
           r"(?m)(?:^|[;&|(]\s*|\$\(\s*)(?:\S*/)?(?:psql|sqlcmd|mysql|createdb|dropdb)(?:\.exe)?\s"]
PG_JS = re.compile(r"""from\s+['"]pg['"]|require\(\s*['"]pg['"]\s*\)|from\s+['"]postgres['"]""")
REFUSES = re.compile(r"(?i)refus|throw|raise\b|\bexit\b|abort|\bfail")


def strip_comments(text, path):
    keep = []
    for line in text.splitlines():
        s = line.strip()
        if not s.startswith(("//", "#", "*", "/*")) or (path.endswith(".sh") and s.startswith("#!")):
            keep.append(line)
    return "\n".join(keep)


def opens_db(text):
    return any(re.search(rx, text) for rx in OPENERS) or bool(PG_JS.search(text) and re.search(r"\bnew\s+(?:pg\.)?(?:Client|Pool)\s*\(", text))


def main(argv):
    root = os.path.abspath(argv[argv.index("--root") + 1]) if "--root" in argv else os.getcwd()
    app = argv[argv.index("--app") + 1] if "--app" in argv else None
    proj = C.Project(root, app)
    found = signs(root)
    if not proj.engine and not found:
        print(f"SKIP  no database: Verify:Db:Engine is empty in the test settings and the source shows no database "
              f"client or connection string — nothing a test could reach ({proj.app})")
        return 0
    rel = lambda p: os.path.relpath(p, root)
    fails = []

    def report(cond_ok, title, hits):
        print(("PASS" if cond_ok else "FAIL") + "  " + title)
        for h in hits:
            print("        " + h)
        if not cond_ok:
            fails.extend(hits or [title])

    print(f"tf-db-reach — {proj.app} — engine {proj.engine or '(not declared)'} — test prefix {proj.prefix} — "
          f"owner databases: {', '.join(sorted(proj.owners))}")
    if not proj.engine:
        report(False, "the source shows a database but the test settings do not declare it: declare it — set "
                      "Verify:Db:Engine in tests/verify/testsettings.json (postgres | sqlserver | mysql | sqlite)", found)
    elif proj.engine not in C.ENGINES:
        report(False, f"Verify:Db:Engine is {proj.engine}; it must be one of {' | '.join(C.ENGINES)}", [])

    files = list(C.scan_files(root))
    h1, h2 = [], []
    reads = [(re.compile(rx), why) for rx, why in secret_reads(proj.app)]
    owns = [re.compile(rx) for rx in owner_patterns(proj.owners)]
    for p in files:
        whole = C.text(p)   # line by line only in a file where some pattern hits at all
        r1 = [(rx, why) for rx, why in reads if rx.search(whole)]
        r2 = [rx for rx in owns if rx.search(whole)]
        for no, line in (C.code_lines(p) if r1 or r2 else []):
            h1 += [f"{rel(p)}:{no} {why}" for rx, why in r1 if rx.search(line)]
            if any(rx.search(line) for rx in r2):
                h2.append(f"{rel(p)}:{no} names an owner database in a connection")
    report(not h1, f"1 no test, seed or helper reads user secrets, the app's own connection string or its credential "
                   f"entry ({len(files)} files read)", h1)
    report(not h2, "2 no test names an owner database in a connection", h2)

    # 3: the test settings
    h3, named = [], []
    server_db = C.parse_conn(proj.server)["database"] if proj.server else None
    if proj.server and proj.engine in C.MAINTENANCE and server_db.lower() not in C.MAINTENANCE[proj.engine]:
        want = " or ".join(sorted(x for x in C.MAINTENANCE[proj.engine] if x)) or "none"
        h3.append(f'{proj.server_key} names database "{server_db or "(none)"}"; it must name only the maintenance '
                  f"database ({want})")
    skip_keys = {"verify:db:server", "verify:db:engine", "verify:db:ownerdatabases", "verify:db:testprefix", "verify:db:kepttestdatabases",
                 "db:connectionstring", "db:ownerdatabases"}

    def walk(node, path):
        if isinstance(node, dict):
            for k, v in node.items():
                walk(v, path + [k])
        elif isinstance(node, str) and node.strip() and ":".join(path).lower() not in skip_keys:
            key, leaf = ":".join(path), path[-1].lower()
            parents = [x.lower() for x in path[:-1]]
            db = C.conn_database(node)
            if db is None and (re.search(r"(database|db|catalog)(name)?$", leaf) or (leaf.endswith("name") and any(
                    "database" in x or x.endswith("db") for x in parents))) and re.fullmatch(r"[\w.$/\\-]+", node.strip()):
                db = os.path.splitext(os.path.basename(node.strip()))[0] if proj.engine == "sqlite" else node.strip()
            if db:
                named.append(f"{key}={db}")
                if db.lower() in proj.owners:
                    h3.append(f"{key} is the owner database {db}")
                elif db.lower() in proj.kept:
                    named[-1] += " (kept by the owner)"
                elif not db.lower().startswith(proj.prefix.lower()):
                    move = (f"; when it is the test server's connection, the owner moves it, once (a run may do neither half): "
                            f"! python3 .tfcore/utils/tf-testsettings.py move {key} Verify:Db:Server"
                            if C.conn_database(node) is not None and db.lower() == (server_db or db).lower() else "")   # Sevak TF-065
                    h3.append(f"{key} = {db} is a fixed database, not one built from the test prefix {proj.prefix}: "
                              f"let each run make its own (bash .tfcore/utils/tf-resources.sh new-db), or, when the owner "
                              f"chose to keep it, list it in Verify:Db:KeptTestDatabases{move}")
    walk(proj.settings, [])
    srv = (f"{proj.server_key} set, names {server_db or '(none)'}" if proj.server else
           "the test server (Verify:Db:Server) is not set")
    report(not h3, f"3 every database the test settings point tests at is a test database ({srv}; "
                   f"{', '.join(named) or 'no database named'})", h3)

    # 4: every opener goes through a refusal
    texts = {p: strip_comments(C.text(p), p) for p in files}
    openers = [p for p, t in texts.items() if opens_db(t)]
    owner_rx = re.compile(r"(?i)\b(?:" + "|".join(re.escape(o) for o in sorted(proj.owners)) + r")\b|OwnerDatabases")
    # a file that refuses the owner's databases is a guard whether or not it opens one itself (project A TF-094)
    guards = [p for p in files if owner_rx.search(texts[p]) and REFUSES.search(texts[p])]
    stems = {os.path.splitext(os.path.basename(g))[0] for g in guards}
    stems = {s for s in stems if len(s) >= 4}
    h4 = []
    for p in openers:
        t = texts[p]
        if p in guards or any(re.search(r"\b" + re.escape(s) + r"\b", t) for s in stems) \
                or re.search(r"TestPrefix|tf-resources", t):
            continue
        h4.append(f"{rel(p)} opens a database without going through something that refuses the owner's databases")
    report(not h4, f"4 every place test code opens a database ({len(openers)} files) goes through something that "
                   f"refuses the owner's databases ({len(guards)} such guard(s))", h4)

    # 5: no fixed test database
    h5 = [f"{rel(p)}:{no} names the fixed test database {name}; make one per run (tf-resources.sh new-db) and drop it"
          for p, no, name in C.fixed_test_names(proj)]
    report(not h5, "5 no test names a fixed test database (test settings: check 3)", h5)

    owners = ", ".join(sorted(proj.owners))
    print(("PASS" if not fails else "FAIL") + f"  no test, seed or setting can reach the owner's databases ({owners})"
          + ("" if not fails else f" — {len(fails)} problem(s) above"))
    return 0 if not fails else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
