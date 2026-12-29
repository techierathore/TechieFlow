# tests/faults/n30-db-cases.sh — sourced by tests/faults/run.sh; the owner's database rules f and j of 30 Nov 2026.
# Rule f: project A's run wrote tests/verify/db-reach-check.py, proving before the first test that nothing could reach
# the owner's database; every verify of every project with a database now runs that proof first
# (tf-db-reach.py, from tf-verify-list.sh). Rule j: project A's run of 29 Nov left four test databases on the owner's
# PostgreSQL (project AVerify…, project ATest…), TechieBlog left fxd_techieblog and project L a fixed test database, named as a
# fixed database in its tests; what a test makes is now recorded and removed when the run ends (tf-resources.sh), at
# the next start after a killed run, by the goal supervisor's exit, and the Stop hook refuses to close while any is
# left. Every case fails on the scripts of 29 Nov (TF_REGRESSION_UTILS / TF_REGRESSION_HOOKS) and has a control half.
# No real server is touched: a stub psql on PATH logs its SQL and answers SELECT datname from a list file; the
# fixture's server is 127.0.0.1 port 9, where nothing listens, should a real client ever be reached instead.

_n30_stubs() {   # <dir>: bin/psql, bin/docker, bin/cmdkey.exe; dbs = the server's databases; sql.log = what they ran
  local d="$1"; mkdir -p "$d/bin"; : > "$d/sql.log"; : > "$d/dbs"
  cat > "$d/bin/psql" <<EOF
#!/usr/bin/env bash
printf 'ARGV %s | PGDATABASE=%s PGPASSWORD=%s\n' "\$*" "\${PGDATABASE:-}" "\${PGPASSWORD:+set}" >> "$d/sql.log"
sql=""; while [[ \$# -gt 0 ]]; do [[ "\$1" == -c ]] && { sql="\$2"; shift; }; shift; done
printf 'SQL %s\n' "\$sql" >> "$d/sql.log"
case "\$sql" in
  *"SELECT datname"*) cat "$d/dbs" ;;
  *"DROP DATABASE"*) n="\$(printf '%s' "\$sql" | sed -n 's/.*"\([^"]*\)".*/\1/p')"; grep -vxF "\$n" "$d/dbs" > "$d/dbs.n"; mv "$d/dbs.n" "$d/dbs" ;;
esac
EOF
  cat > "$d/bin/docker" <<EOF
#!/usr/bin/env bash
printf 'DOCKER %s\n' "\$*" >> "$d/sql.log"
case "\$1" in inspect) grep -qxF "\${@: -1}" "$d/containers" 2>/dev/null ;; rm) grep -vxF "\${@: -1}" "$d/containers" > "$d/c.n"; mv "$d/c.n" "$d/containers" ;; esac
EOF
  cat > "$d/bin/cmdkey.exe" <<EOF
#!/usr/bin/env bash
printf 'CMDKEY %s\n' "\$*" >> "$d/sql.log"; echo "Credential deleted successfully."
EOF
  chmod +x "$d/bin/psql" "$d/bin/docker" "$d/bin/cmdkey.exe"
}
_n30_settings() {   # <project> <App> <json for tests/verify/testsettings.json>
  mkdir -p "$1/tests/verify" "$1/docs" "$1/tests/.artifacts"; : > "$1/docs/$2-Checklist.md"; printf '%s\n' "$3" > "$1/tests/verify/testsettings.json"
}
N30_SERVER='"Server":"Host=127.0.0.1;Port=9;Username=tester;Password=s3cretpw;Database=postgres"'

# --- rule f: the reach check runs first in every verify, and stops it ---------------------------------------------------
# a: project A's shape — the test settings point a test at the owner's database, a seed reads the app's user secrets,
#    a spec opens the owner's database by name. The verify stops before it lists anything.
db_reach_30a() {
  local d="$SCRATCH/n30reach_a" out rc
  rm -rf "$d"; mkdir -p "$d/tests/unit" "$d/tests/verify/seed"
  _n30_settings "$d" Orchardly "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"Orchardly\"]},\"AppEnv\":{\"DatabaseName\":\"Orchardly\"}}}"
  printf 'var c = new ConfigurationBuilder().AddUserSecrets<Program>().Build();\n' > "$d/tests/unit/Seed.cs"
  printf "const c = new Client({ connectionString: 'Host=x;Database=Orchardly;' });\nimport pg from 'pg';\n" > "$d/tests/verify/chart.spec.ts"
  out="$(cd "$d" && TF_SKIP_SELFCHECK=1 bash "$UTILS/tf-verify-list.sh" Orchardly all 2>&1)"; rc=$?
  grep -q '^FAIL  1 ' <<<"$out" && grep -q 'tests/unit/Seed.cs:1 reads user secrets' <<<"$out" \
    && grep -q 'tests/verify/chart.spec.ts:1 names an owner database in a connection' <<<"$out" \
    && grep -q 'Verify:AppEnv:DatabaseName is the owner database Orchardly' <<<"$out" && grep -q 'fix these first' <<<"$out" \
    && ! grep -q 'Rows to grade' <<<"$out" && [[ $rc -ne 0 && ! -f "$d/tests/.artifacts/verify/list.json" ]] && ! grep -q s3cretpw <<<"$out" \
    && ok db_reach_30a "a test settings key on the owner's database, a seed reading user secrets and a spec naming the owner's database stop the verify before it lists a row (exit $rc), each named by file and line, no secret printed" \
    || bad db_reach_30a "exit $rc: $(grep -E '^(FAIL|PASS|SKIP)|fix these|Rows to grade|^        ' <<<"$out" | head -8 | cut -c1-110 | tr '\n' '/')"
}

# b: project L's shape — a spec and a C# helper fall back to the fixed database a fixed test database, and the test settings name
#    it. Controls: a doc comment naming it, a placeholder connection to port 65500 and a name built from the prefix pass.
db_reach_30b() {
  local d="$SCRATCH/n30reach_b" out rc
  rm -rf "$d"; mkdir -p "$d/tests/verify" "$d/tests/unit"
  _n30_settings "$d" Scribo "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"QuillNotesDb\"]}},\"Database\":{\"TestName\":\"QuillNotesTestDb\"}}"
  cat > "$d/tests/verify/fn175-double-publish.spec.ts" <<'TS'
/** Owner: "do both on the test database, QuillNotesTestDb, where publishing harms nothing" */
const TEST_DB = testSetting('Database:TestName') || 'QuillNotesTestDb';
const NEVER = "Host=127.0.0.1;Port=65500;Database=ScriboTestsNeverConnects";
const OWN = testSetting('Verify:Db:TestPrefix') + 'run';
TS
  cat > "$d/tests/unit/SerialChapterRealRunTests.cs" <<'CS'
    /// <summary>The test database's name: Database:TestName in the test settings file, else a fixed test database.</summary>
    private static string TestDbName(string vName) { return string.IsNullOrWhiteSpace(vName) ? "QuillNotesTestDb" : vName; }
        var vTest = new NpgsqlConnectionStringBuilder(vServer) { Database = TestDbName() }.ConnectionString;
    private const string Inert = "Host=127.0.0.1;Database=ScriboTestsNeverConnects";
CS
  out="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Scribo 2>&1)"; rc=$?
  grep -q '^FAIL  5 ' <<<"$out" && grep -q 'fn175-double-publish.spec.ts:2 names the fixed test database QuillNotesTestDb' <<<"$out" \
    && grep -q 'SerialChapterRealRunTests.cs:2 names the fixed test database QuillNotesTestDb' <<<"$out" \
    && grep -q 'Database:TestName = QuillNotesTestDb is a fixed database' <<<"$out" \
    && ! grep -qE 'spec.ts:(1|3|4) |\.cs:(1|3|4) |NeverConnects|TestDbName' <<<"$out" && [[ $rc -eq 1 ]] \
    && ok db_reach_30b "Scribo's fixed QuillNotesTestDb is refused in a spec, a C# helper and the test settings; a doc comment, a port-65500 placeholder, a never-connects name, Database = TestDbName() in code and a prefix-built name pass" \
    || bad db_reach_30b "exit $rc: $(grep -E '^(FAIL|PASS|SKIP)|^        ' <<<"$out" | head -10 | cut -c1-110 | tr '\n' '/')"
}

# c: a project whose source shows a database (an Npgsql package) but whose test settings do not declare one fails
#    with "declare it"; control: the same project with Engine set and a clean test passes.
db_reach_30c() {
  local d="$SCRATCH/n30reach_c" out1 rc1 out2 rc2
  rm -rf "$d"; mkdir -p "$d/source/FxApi" "$d/tests/unit"
  _n30_settings "$d" Fx '{"Verify":{}}'
  printf '<Project><ItemGroup><PackageReference Include="Npgsql" Version="8.0.0" /></ItemGroup></Project>\n' > "$d/source/FxApi/FxApi.csproj"
  out1="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Fx 2>&1)"; rc1=$?
  printf '{"Verify":{"Db":{"Engine":"postgres",%s}}}\n' "$N30_SERVER" > "$d/tests/verify/testsettings.json"
  printf 'public class MathTests { [Fact] public void Adds() => Assert.Equal(2, 1 + 1); }\n' > "$d/tests/unit/MathTests.cs"
  out2="$(cd "$d" && python3 "$UTILS/tf-db-reach.py" --root "$d" --app Fx 2>&1)"; rc2=$?
  grep -q 'declare it' <<<"$out1" && grep -q 'source/FxApi/FxApi.csproj: Npgsql' <<<"$out1" && [[ $rc1 -eq 1 ]] \
    && [[ $rc2 -eq 0 ]] && grep -q "^PASS  no test, seed or setting can reach the owner's databases" <<<"$out2" \
    && ok db_reach_30c "a database in the source with no Verify:Db:Engine fails with 'declare it' (exit $rc1); declared and clean, it passes" \
    || bad db_reach_30c "undeclared (exit $rc1): $(grep -E '^(FAIL|SKIP)|^        ' <<<"$out1" | head -3 | tr '\n' '/') // declared (exit $rc2): $(tail -1 <<<"$out2")"
}

# d: controls through the verify's first script — a project with no database gets one SKIP line and is listed; a clean
#    project with a database (a guard that refuses the owner's database, a test that goes through it) passes and is
#    listed. Both fail on 29 Nov's tf-verify-list.sh, which printed neither line.
db_reach_30d() {
  local d="$SCRATCH/n30reach_d" o1 r1 o2 r2
  rm -rf "$d"; mkdir -p "$d/none" "$d/clean/tests/unit"
  _n30_settings "$d/none" Fx '{"Verify":{"Runner":"wsl"}}'
  _n30_settings "$d/clean" Orchardly "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"Orchardly\"]}}}"
  cat > "$d/clean/tests/unit/TestDb.cs" <<'CS'
public static class TestDb {
    public static NpgsqlConnection Open(string vDatabase) {
        if (vDatabase.Equals("Orchardly", StringComparison.OrdinalIgnoreCase)) throw new InvalidOperationException("REFUSED: the owner's database");
        return new NpgsqlConnection(Build(vDatabase));
    }
}
CS
  printf 'public class ChartTests { void Run() { using var c = new NpgsqlConnection(TestDb.Server()); } }\n' > "$d/clean/tests/unit/ChartTests.cs"
  # not reads: a container's own connection string (Testcontainers), and a checker's patterns in raw strings
  printf 'public class PgFixture { void Up() { Conn = container.GetConnectionString(); } }\n' > "$d/clean/tests/unit/PgFixture.cs"
  printf '%s\n' "SECRET_READS = [(r'AddUserSecrets\s*\(', 'reads user secrets'), (r'ConnectionStrings[:.]Default', 'x')]" > "$d/clean/tests/unit/check.py"
  o1="$(cd "$d/none" && TF_SKIP_SELFCHECK=1 bash "$UTILS/tf-verify-list.sh" Fx all 2>&1)"; r1=$?
  o2="$(cd "$d/clean" && TF_SKIP_SELFCHECK=1 bash "$UTILS/tf-verify-list.sh" Orchardly all 2>&1)"; r2=$?
  grep -q '^SKIP  no database' <<<"$o1" && ! grep -q 'fix these first' <<<"$o1" && grep -q 'Fx-Checklist.md has no REQ rows' <<<"$o1" \
    && grep -q "^PASS  no test, seed or setting can reach the owner's databases" <<<"$o2" && grep -q '^PASS  4 .*(2 files).*(1 such guard' <<<"$o2" \
    && ! grep -q 'fix these first' <<<"$o2" \
    && ok db_reach_30d "a project with no database gets a SKIP line and the list goes on; a clean project's helper that refuses the owner's database passes check 4 and the list goes on" \
    || bad db_reach_30d "no db (exit $r1): $(head -2 <<<"$o1" | cut -c1-100 | tr '\n' '/') // clean (exit $r2): $(grep -E '^(FAIL|PASS)' <<<"$o2" | head -7 | cut -c1-90 | tr '\n' '/')"
}

# e: the coding standards scan runs right after the reach check when the framework has one; a failing scan stops the
#    verify, a passing one lets it go on.
db_reach_30e() {
  local d="$SCRATCH/n30reach_e" o1 r1 o2 r2
  rm -rf "$d"; mkdir -p "$d/u" "$d/p"; cp -R "$UTILS"/. "$d/u/"
  _n30_settings "$d/p" Fx '{"Verify":{}}'
  printf 'import sys\nprint("FAIL  standards: tests/unit/X.cs:3 uses a forbidden name")\nsys.exit(1)\n' > "$d/u/tf-standards-scan.py"
  o1="$(cd "$d/p" && TF_SKIP_SELFCHECK=1 bash "$d/u/tf-verify-list.sh" Fx all 2>&1)"; r1=$?
  printf 'print("PASS  standards")\n' > "$d/u/tf-standards-scan.py"
  o2="$(cd "$d/p" && TF_SKIP_SELFCHECK=1 bash "$d/u/tf-verify-list.sh" Fx all 2>&1)"; r2=$?
  grep -q 'uses a forbidden name' <<<"$o1" && grep -q 'standards scan fails' <<<"$o1" && [[ $r1 -ne 0 ]] \
    && grep -q '^PASS  standards' <<<"$o2" && ! grep -q 'fix these first' <<<"$o2" && grep -q 'Fx-Checklist.md has no REQ rows' <<<"$o2" \
    && ok db_reach_30e "a failing standards scan stops the verify after the reach check (exit $r1); a passing one lets it go on" \
    || bad db_reach_30e "failing (exit $r1): $(head -3 <<<"$o1" | cut -c1-100 | tr '\n' '/') // passing (exit $r2): $(head -3 <<<"$o2" | cut -c1-100 | tr '\n' '/')"
}

# --- rule j: what a test makes is recorded and removed ------------------------------------------------------------------
# a: new-db names a database the framework can recognise and records it at once; cleanup drops the two this run made,
#    through the client, the password only in its environment; a recorded name that is not the framework's
#    (fxd_project A) is refused, never dropped, and `left` keeps listing it.
res_30a() {
  local d="$SCRATCH/n30res_a" p n1 n2 out rc left lrc
  rm -rf "$d"; _n30_stubs "$d"; p="$d/Orchardly"
  _n30_settings "$p" Orchardly "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"Orchardly\"]}}}"
  printf 'Orchardly\npostgres\nfxd_orchardly\n' > "$d/dbs"
  n1="$(cd "$p" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" new-db login 2>&1)"
  n2="$(cd "$p" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" new-db 2>&1)"
  printf '%s\n%s\n' "$n1" "$n2" >> "$d/dbs"
  (cd "$p" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" record db fxd_orchardly >/dev/null 2>&1)
  out="$(cd "$p" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" cleanup 2>&1)"; rc=$?
  left="$(cd "$p" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" left 2>&1)"; lrc=$?
  [[ "$n1" =~ ^tft_orchardly_[0-9]{14}_[0-9a-f]{4}$ && "$n2" =~ ^tft_orchardly_[0-9]{14}_[0-9a-f]{4}$ && "$n1" != "$n2" ]] \
    && grep -q "SQL DROP DATABASE IF EXISTS \"$n1\"" "$d/sql.log" && grep -q "SQL DROP DATABASE IF EXISTS \"$n2\"" "$d/sql.log" \
    && ! grep -q 'DROP DATABASE.*fxd_orchardly' "$d/sql.log" && grep -qx fxd_orchardly "$d/dbs" && grep -qx Orchardly "$d/dbs" \
    && grep -q 'REFUSED db fxd_orchardly' <<<"$out" && [[ $rc -eq 1 && $lrc -eq 1 ]] && grep -q '^LEFT db fxd_orchardly' <<<"$left" \
    && grep -q 'PGDATABASE=postgres PGPASSWORD=set' "$d/sql.log" && ! grep -q s3cretpw "$d/sql.log" && ! grep -q s3cretpw <<<"$out$left" \
    && ok res_30a "new-db names $n1 and records it; cleanup drops the two the run made through the client (password in its environment only); fxd_orchardly is refused, never dropped, and stays listed" \
    || bad res_30a "names: $n1 $n2 // cleanup (exit $rc): $(tr '\n' '/' <<<"$out" | cut -c1-200) // left (exit $lrc): $(head -2 <<<"$left" | tr '\n' '/') // sql: $(grep -c DROP "$d/sql.log") drop(s)"
}

# b: a container, a credential entry and a folder are removed; a folder outside the project is refused when recorded,
#    and nothing the ledger does not name is touched.
res_30b() {
  local d="$SCRATCH/n30res_b" p out rc
  rm -rf "$d"; _n30_stubs "$d"; p="$d/Fx"
  _n30_settings "$p" Fx '{"Verify":{}}'
  mkdir -p "$p/tests/.artifacts/run-data/x" "$p/tests/.artifacts/keep-me" "$d/outside"
  printf 'fx-test-pg\nowner-container\n' > "$d/containers"
  printf '{"kind":"container","name":"fx-test-pg","made":"2026-11-30T01:00:00Z","run":""}\n{"kind":"credential","name":"Fx:Test:ApiKey","made":"2026-11-30T01:00:00Z","run":""}\n' > "$p/tests/.artifacts/resources.jsonl"
  (cd "$p" && bash "$UTILS/tf-resources.sh" record folder tests/.artifacts/run-data >/dev/null 2>&1)
  (cd "$p" && bash "$UTILS/tf-resources.sh" record folder "$d/outside" >/dev/null 2>&1); local orc=$?
  out="$(cd "$p" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" cleanup 2>&1)"; rc=$?
  [[ $rc -eq 0 && $orc -ne 0 && ! -d "$p/tests/.artifacts/run-data" && -d "$p/tests/.artifacts/keep-me" && -d "$d/outside" ]] \
    && grep -q 'DOCKER rm -f fx-test-pg' "$d/sql.log" && grep -qx owner-container "$d/containers" && ! grep -qx fx-test-pg "$d/containers" \
    && grep -q 'CMDKEY /delete:Fx:Test:ApiKey' "$d/sql.log" && [[ ! -f "$p/tests/.artifacts/resources.jsonl" && -s "$p/tests/.artifacts/resources.history.jsonl" ]] \
    && ok res_30b "a container (docker rm -f), a credential entry (cmdkey /delete) and a folder inside the project are removed, a folder outside is refused at record time, nothing unrecorded is touched, the ledger settles" \
    || bad res_30b "cleanup (exit $rc, outside record exit $orc): $(tr '\n' '/' <<<"$out" | cut -c1-220) // log: $(tr '\n' '/' < "$d/sql.log" | cut -c1-160)"
}

# c: a run made two databases and was killed: the next command's step 0 (tf-phase.sh start) drops them. Control: a verify
#    started inside a build (a chained command) leaves the outer command's databases alone.
res_30c() {
  local d="$SCRATCH/n30res_c" p out out2 n1=tft_fx_20261129230000_aa11 n2=tft_fx_20261129230005_bb22
  rm -rf "$d"; _n30_stubs "$d"; p="$d/Fx"
  _n30_settings "$p" Fx "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER}}}"
  mkdir -p "$p/.tfcore/utils" "$p/.tfcore/.session"
  cp "$UTILS/tf-phase.sh" "$p/.tfcore/utils/"; cp "$UTILS"/tf-resources.* "$UTILS/tf-db-common.py" "$UTILS/tf-testsettings.py" "$p/.tfcore/utils/" 2>/dev/null
  printf 'Fx\npostgres\n%s\n%s\n' "$n1" "$n2" > "$d/dbs"
  printf '{"kind":"db","name":"%s","made":"2026-11-29T23:00:00Z","run":"2026-11-29T22:59:00Z"}\n{"kind":"db","name":"%s","made":"2026-11-29T23:00:05Z","run":"2026-11-29T22:59:00Z"}\n' "$n1" "$n2" > "$p/tests/.artifacts/resources.jsonl"
  printf '{"cmd":"build-phase","app":"Fx","started":"%s"}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$p/.tfcore/.session/phase.json"
  out2="$(cd "$p" && PATH="$d/bin:$PATH" TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-phase.sh start verify-phase Fx 2>&1)"
  local chained_kept=1; grep -q DROP "$d/sql.log" && chained_kept=0
  out="$(cd "$p" && PATH="$d/bin:$PATH" TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-phase.sh start build-phase Fx 2>&1)"
  [[ $chained_kept -eq 1 ]] && grep -q "DROP DATABASE IF EXISTS \"$n1\"" "$d/sql.log" && grep -q "DROP DATABASE IF EXISTS \"$n2\"" "$d/sql.log" \
    && ! grep -qx "$n1" "$d/dbs" && grep -qx Fx "$d/dbs" && [[ ! -f "$p/tests/.artifacts/resources.jsonl" ]] && grep -q "tf-phase: removed db $n1" <<<"$out" \
    && ok res_30c "the next command's start drops the two databases a killed run left and says so; a verify chained inside a build leaves them for the build" \
    || bad res_30c "chained kept=$chained_kept // start: $(grep -iE 'removed|cleanup' <<<"$out" | tr '\n' '/' | cut -c1-160) // dbs: $(tr '\n' ' ' < "$d/dbs")"
}

# d: the closing check — the Stop hook tries cleanup once, then refuses to end the turn while a recorded name it may not
#    drop, or a database on the server carrying the project's prefix, is still there, listing each. Controls: a run whose
#    leftovers cleanup can remove closes normally; a second stop of the same turn always closes.
res_30d() {
  local d="$SCRATCH/n30res_d" p e1 r1 e2 r2 r3 n=tft_fx_20261130080000_cc33 stray=tft_fx_20261101000000_dd44
  rm -rf "$d"; _n30_stubs "$d"; p="$d/Fx"
  _n30_settings "$p" Fx "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER}}}"
  printf 'Fx\npostgres\nfxd_fx\n%s\n%s\n' "$n" "$stray" > "$d/dbs"
  printf '{"kind":"db","name":"fxd_fx","made":"2026-11-30T08:00:00Z","run":""}\n{"kind":"db","name":"%s","made":"2026-11-30T08:00:01Z","run":""}\n' "$n" > "$p/tests/.artifacts/resources.jsonl"
  e1="$(cd "$p" && printf '{}' | CLAUDE_PROJECT_DIR="$p" PATH="$d/bin:$PATH" bash "$HOOKS/guard-status-html.sh" 2>&1 >/dev/null)"; r1=$?
  r3="$(cd "$p" && printf '{"stop_hook_active":true}' | CLAUDE_PROJECT_DIR="$p" PATH="$d/bin:$PATH" bash "$HOOKS/guard-status-html.sh" >/dev/null 2>&1; echo $?)"
  # the person drops fxd_fx and the stray by hand and says so; then the run has nothing left and closes
  printf 'Fx\npostgres\n' > "$d/dbs"; printf '{"kind":"db","name":"tft_fx_20261130090000_ee55","made":"2026-11-30T09:00:00Z","run":""}\n' >> "$p/tests/.artifacts/resources.jsonl"
  echo tft_fx_20261130090000_ee55 >> "$d/dbs"
  e2="$(cd "$p" && printf '{}' | CLAUDE_PROJECT_DIR="$p" PATH="$d/bin:$PATH" bash "$HOOKS/guard-status-html.sh" 2>&1 >/dev/null)"; r2=$?
  [[ $r1 -eq 2 && $r2 -eq 0 && "$r3" == 0 ]] && grep -q 'LEFT db fxd_fx' <<<"$e1" && grep -q "LEFT db $stray .*not in the ledger" <<<"$e1" \
    && ! grep -q "LEFT db $n" <<<"$e1" && grep -q "DROP DATABASE IF EXISTS \"$n\"" "$d/sql.log" && ! grep -q 'DROP DATABASE.*fxd_fx' "$d/sql.log" \
    && grep -q 'DROP DATABASE IF EXISTS "tft_fx_20261130090000_ee55"' "$d/sql.log" && ! grep -q s3cretpw <<<"$e1$e2" \
    && ok res_30d "the closing check drops what it may, then refuses to close while fxd_fx and a prefixed stray are on the server, listing each; a run that left only droppable ones closes; a second stop always closes" \
    || bad res_30d "blocked exit $r1: $(tr '\n' '/' <<<"$e1" | cut -c1-260) // clean exit $r2: $(head -c 160 <<<"$e2") // second stop exit $r3"
}

# e: orphans lists every database on the server this project's tests made and left — the framework's prefix, project A's
#    project AVerify… and project ATest…, fxd_<app>, and (project L) a fixed name its test code mentions — and never the
#    owner's database or another project's; it drops nothing and says how a person drops one.
res_30e() {
  local d="$SCRATCH/n30res_e" a l
  rm -rf "$d"; _n30_stubs "$d"
  _n30_settings "$d/Orchardly" Orchardly "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER}},\"Db\":{\"OwnerDatabases\":[\"Orchardly\"]}}"
  _n30_settings "$d/Scribo" Scribo "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"QuillNotesDb\"]}}}"
  mkdir -p "$d/Scribo/tests/verify"; printf "const TEST_DB = testSetting('Database:TestName') || 'QuillNotesTestDb';\n" > "$d/Scribo/tests/verify/ui154.spec.ts"
  printf 'Orchardly\npostgres\norchardlyverify_x\nOrchardlyTest_y\nfxd_orchardly\ntft_orchardly_20261129010101_ab12\nfxd_techieblog\nQuillNotesDb\nQuillNotesTestDb\nSevakDb\n' > "$d/dbs"
  a="$(cd "$d/Orchardly" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" orphans Orchardly 2>&1)"
  l="$(cd "$d/Scribo" && PATH="$d/bin:$PATH" bash "$UTILS/tf-resources.sh" orphans 2>&1)"
  local got; got="$(grep '^ORPHAN' <<<"$a" | awk '{print $2}' | LC_ALL=C sort | tr '\n' ' ')"
  [[ "$got" == "OrchardlyTest_y fxd_orchardly orchardlyverify_x tft_orchardly_20261129010101_ab12 " ]] \
    && [[ "$(grep '^ORPHAN' <<<"$l" | awk '{print $2}' | tr '\n' ' ')" == "QuillNotesTestDb " ]] && grep -q 'ui154.spec.ts:1' <<<"$l" \
    && ! grep -q DROP "$d/sql.log" && grep -q 'Nothing was dropped. To drop one, one at a time' <<<"$a" && ! grep -q s3cretpw <<<"$a$l" \
    && ok res_30e "orphans finds Orchardly's four (prefix, Verify, Test, fxd_) and Scribo's QuillNotesTestDb from its test code, never the owner's or another project's, and drops nothing" \
    || bad res_30e "Orchardly: $got // Scribo: $(grep '^ORPHAN' <<<"$l" | tr '\n' '/') // drops: $(grep -c DROP "$d/sql.log")"
}

# f: the goal supervisor's run ends — here blocked, by the agent's sentinel — and what its tests made goes, as a
#    C# or TypeScript fixture would record it: one line appended to the ledger.
res_30f() {
  local d="$SCRATCH/n30res_f" app rc
  rm -rf "$d"; mkdir -p "$d"; app="$d/fakeapp"; mkdir -p "$app/.tfcore/utils" "$app/docs"
  _n30_settings "$app" Fx '{"Verify":{}}'
  cp "$UTILS/tf-yolo.sh" "$app/.tfcore/utils/" 2>/dev/null
  local fake='mkdir -p tests/.artifacts/fixture-data && printf "{\"kind\":\"folder\",\"name\":\"tests/.artifacts/fixture-data\",\"made\":\"2026-11-30T10:00:00Z\",\"run\":\"\"}\n" >> tests/.artifacts/resources.jsonl; printf "{\"outcome\":\"blocked\"}" > .tfcore/.session/goal-done.json; echo blocked'
  (unset CLAUDE_PROJECT_DIR TF_PROJECT_DIR TF_METRICS_ROOT; TF_GOAL_FAKE_CMD="$fake" TF_GOAL_STALL_TICK=1 tf_timeout 60 bash "$UTILS/tf-goal.sh" --max-cycles 1 --idle-retry-sec 1 "$app" "make a fixture" >"$d/goal.out" 2>&1); rc=$?
  [[ $rc -eq 3 && ! -d "$app/tests/.artifacts/fixture-data" && ! -f "$app/tests/.artifacts/resources.jsonl" ]] && grep -q 'removed folder tests/.artifacts/fixture-data' "$app/.tfcore/.session/goal.log" \
    && ok res_30f "the goal run ended (exit $rc) and the folder its test recorded is removed by the supervisor's exit, the ledger settled" \
    || bad res_30f "exit $rc; folder there: $([[ -d "$app/tests/.artifacts/fixture-data" ]] && echo yes || echo no); ledger: $(head -c 120 "$app/tests/.artifacts/resources.jsonl" 2>/dev/null); log: $(grep -iE 'cleanup|removed' "$app/.tfcore/.session/goal.log" 2>/dev/null | head -2)"
}

# g: a database a test makes under a name the framework does not make (project AVerify20261130b, in project A's own
#    settings on 30 Nov) escaped the ledger. A command's start records the server's databases; the closing check names a
#    database new since then, whatever its name, and drops nothing it did not make. Controls: databases there before the
#    run and the owner's are never named; once a person drops it by hand and says so (forget), the run closes.
res_30g() {
  local d="$SCRATCH/n30res_g" p e1 r1 e2 r2
  rm -rf "$d"; _n30_stubs "$d"; p="$d/Fx"
  _n30_settings "$p" Fx "{\"Verify\":{\"Db\":{\"Engine\":\"postgres\",$N30_SERVER,\"OwnerDatabases\":[\"Fx\"]}}}"
  mkdir -p "$p/.tfcore/utils" "$p/.tfcore/.session" "$p/.tfcore/hooks"
  cp "$UTILS/tf-phase.sh" "$p/.tfcore/utils/"; cp "$UTILS"/tf-resources.* "$UTILS/tf-db-common.py" "$UTILS/tf-testsettings.py" "$p/.tfcore/utils/" 2>/dev/null
  cp "$HOOKS/guard-status-html.sh" "$p/.tfcore/hooks/"
  printf 'Fx\npostgres\nOldReport\n' > "$d/dbs"
  (cd "$p" && PATH="$d/bin:$PATH" TF_SKIP_SELFCHECK=1 bash .tfcore/utils/tf-phase.sh start build-phase Fx >/dev/null 2>&1)
  echo FxVerify20261130b >> "$d/dbs"   # a test made it under its own fixed name and recorded nothing
  e1="$(cd "$p" && printf '{}' | CLAUDE_PROJECT_DIR="$p" PATH="$d/bin:$PATH" bash .tfcore/hooks/guard-status-html.sh 2>&1 >/dev/null)"; r1=$?
  grep -vxF FxVerify20261130b "$d/dbs" > "$d/dbs.n"; mv "$d/dbs.n" "$d/dbs"   # the person drops it by hand …
  (cd "$p" && bash .tfcore/utils/tf-resources.sh --root "$p" forget db FxVerify20261130b >/dev/null 2>&1)   # … and says so
  e2="$(cd "$p" && printf '{}' | CLAUDE_PROJECT_DIR="$p" PATH="$d/bin:$PATH" bash .tfcore/hooks/guard-status-html.sh 2>&1 >/dev/null)"; r2=$?
  [[ $r1 -eq 2 ]] && grep -q 'LEFT db FxVerify20261130b — new on the test server since this run began' <<<"$e1" \
    && ! grep -qE 'LEFT db (OldReport|Fx|postgres) ' <<<"$e1" && ! grep -q 'DROP DATABASE' "$d/sql.log" && ! grep -q s3cretpw <<<"$e1" \
    && ! grep -q 'LEFT db' <<<"$e2" \
    && ok res_30g "a database a test made under its own name is named at close as new since the run began and never dropped; databases there before and the owner's are not named; once dropped by hand and forgotten, nothing is left" \
    || bad res_30g "first close exit $r1: $(tr '\n' '/' <<<"$e1" | cut -c1-240) // after forget exit $r2: $(tr '\n' '/' <<<"$e2" | cut -c1-160)"
}

# h (rule c): the app under test, not an agent, wrote its data outside the project (project A, 29-30 Nov: under
#    %LOCALAPPDATA% and the Start menu). No hook sees the app's own writes; the boot records the app's data places when a
#    desktop head starts and `stop` says what changed, and the closing check lists it until the profile is moved inside and
#    a person says so. Controls: another app's folder changing, and an untouched one, are never named.
res_30h() {
  local d="$SCRATCH/n30res_h" p o1 e1 r1 e2 r2
  rm -rf "$d"; p="$d/Fxapp"; mkdir -p "$p/docs" "$p/tests/.artifacts" "$d/Local/Fxapp" "$d/Local/Other" "$d/Roaming"
  : > "$p/docs/Fxapp-Checklist.md"; echo old > "$d/Local/Fxapp/settings.json"; echo old > "$d/Local/Other/a.txt"
  export TF_PROFILE_ROOTS="$d/Local:$d/Roaming"
  (cd "$p" && python3 "$UTILS/tf-profile-watch.py" snapshot src/Fxapp.Desk/Fxapp.Desk.csproj >/dev/null 2>&1)
  sleep 1; echo new > "$d/Local/Fxapp/profile.db"; mkdir -p "$d/Roaming/Fxapp.Desk"; echo x > "$d/Roaming/Fxapp.Desk/state.json"; echo changed > "$d/Local/Other/a.txt"
  o1="$(cd "$p" && python3 "$UTILS/tf-profile-watch.py" check 2>&1)"
  unset TF_PROFILE_ROOTS
  e1="$(cd "$p" && printf '{}' | TF_HOOK_INPUT='{}' bash "$UTILS/tf-resources.sh" --root "$p" stop-gate 2>&1)"; r1=$?
  (cd "$p" && bash "$UTILS/tf-resources.sh" --root "$p" forget outside "$d/Local/Fxapp" >/dev/null 2>&1; bash "$UTILS/tf-resources.sh" --root "$p" forget outside "$d/Roaming/Fxapp.Desk" >/dev/null 2>&1)
  e2="$(cd "$p" && TF_HOOK_INPUT='{}' bash "$UTILS/tf-resources.sh" --root "$p" stop-gate 2>&1)"; r2=$?
  [[ $r1 -eq 2 && $r2 -eq 0 ]] && grep -q "OUTSIDE the app under test wrote 1 file(s) in $d/Local/Fxapp" <<<"$o1" && grep -q "in $d/Roaming/Fxapp.Desk (new path, creator unknown)" <<<"$o1" \
    && ! grep -q Other <<<"$o1$e1" && grep -q "LEFT outside $d/Local/Fxapp" <<<"$e1" && grep -q "^warning: outside $d/Roaming/Fxapp.Desk" <<<"$e1" \
    && ! grep -q "LEFT outside $d/Roaming" <<<"$e1" && [[ -f "$d/Local/Fxapp/profile.db" && -f "$d/Roaming/Fxapp.Desk/state.json" ]] \
    && grep -q 'stop)' "$UTILS/tf-verify-boot.sh" && grep -q 'tf-profile-watch.py" check' "$UTILS/tf-verify-boot.sh" && grep -q 'tf-profile-watch.py" snapshot' "$UTILS/tf-verify-boot.sh" \
    && ok res_30h "what the app under test writes in its own data places is said at boot stop; a file in its own folder holds the close until forgotten, a new folder whose maker is not known is a warning, nothing is deleted, and another app's folder is never named" \
    || bad res_30h "check: $(tr '\n' '/' <<<"$o1" | cut -c1-220) // close exit $r1: $(tr '\n' '/' <<<"$e1" | cut -c1-160) // after forget exit $r2"
}

N30_CASES+=(db_reach_30a db_reach_30b db_reach_30c db_reach_30d db_reach_30e res_30a res_30b res_30c res_30d res_30e res_30f res_30g res_30h)
