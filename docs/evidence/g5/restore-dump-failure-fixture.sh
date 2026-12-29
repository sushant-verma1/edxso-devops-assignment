set -eu
D=/tmp/edxso-negative-independent-cluster-v3
initdb -D "$D" -A trust >/dev/null
pg_ctl -D "$D" -o "-p 5545 -c listen_addresses=''" -l /tmp/edxso-negative-independent-cluster-v3.log start >/dev/null
trap 'pg_ctl -D "$D" -m fast stop >/dev/null' EXIT
pg_dumpall -U migration_owner --globals-only --no-role-passwords > /tmp/edxso-negative-test-globals.sql
psql -X -q -v ON_ERROR_STOP=1 -U postgres -p 5545 -d postgres -f /tmp/edxso-negative-test-globals.sql >/dev/null
createdb -U postgres -p 5545 -O migration_owner restored
pg_dump -U migration_owner -Fc -f /tmp/edxso-negative-independent.dump edxso
pg_restore --exit-on-error -U postgres -p 5545 -d restored /tmp/edxso-negative-independent.dump
echo INJECTED_SOURCE_DUMP_FAILURE >&2; false
sed '/^\\restrict /d; /^\\unrestrict /d' /tmp/negative-source-schema-raw.sql > /tmp/negative-source-schema.sql
pg_dump -U postgres -p 5545 --schema-only --no-owner --no-privileges restored > /tmp/negative-restored-schema-raw.sql
sed '/^\\restrict /d; /^\\unrestrict /d' /tmp/negative-restored-schema-raw.sql > /tmp/negative-restored-schema.sql
test -s /tmp/negative-source-schema.sql; cmp /tmp/negative-source-schema.sql /tmp/negative-restored-schema.sql; echo 'INDEPENDENT_SCHEMA_DEFINITIONS_MATCH=PASS (ownership and grants excluded)'
roles=$(psql -XAt -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c "SELECT rolname FROM pg_roles WHERE rolname = 'migration_owner' OR rolname LIKE 'edxso_%' ORDER BY rolname") || { echo 'role enumeration failed' >&2; exit 1; }
expected_roles=$(printf '%s\n' edxso_api edxso_auth_owner edxso_credit_owner edxso_function_owner edxso_probe edxso_probe_owner edxso_schema_owner edxso_worker edxso_worker_owner migration_owner)
[ -n "$roles" ] && [ "$roles" = "$expected_roles" ] || { echo 'unexpected role set' >&2; exit 1; }
for role in $roles; do
 q="SELECT rolname||':'||rolsuper||':'||rolcreaterole||':'||rolcreatedb||':'||rolcanlogin||':'||rolbypassrls FROM pg_roles WHERE rolname='$role'"
 a=$(psql -XAt -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c "$q"); b=$(psql -XAt -v ON_ERROR_STOP=1 -U postgres -p 5545 -d restored -c "$q"); [ -n "$a" ] || exit 1; [ "$a" = "$b" ] || exit 1; echo "INDEPENDENT_ROLE_ATTRIBUTES_MATCH=$role"
done
q="SELECT row_to_json(p)::text FROM (SELECT schemaname,tablename,policyname,permissive,roles,cmd,qual,with_check FROM pg_policies WHERE schemaname='app' ORDER BY 1,2,3) p"
psql -XAt -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c "$q" > /tmp/negative-source-policies
psql -XAt -v ON_ERROR_STOP=1 -U postgres -p 5545 -d restored -c "$q" > /tmp/negative-restored-policies
test -s /tmp/negative-source-policies; cmp /tmp/negative-source-policies /tmp/negative-restored-policies; echo "INDEPENDENT_POLICY_DEFINITIONS_MATCH=$(wc -l </tmp/negative-source-policies)"
tables=$(psql -XAt -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c "SELECT tablename FROM pg_tables WHERE schemaname='app' ORDER BY tablename") || { echo 'table enumeration failed' >&2; exit 1; }
expected_tables=$(printf '%s\n' credit_accounts jobs ledger outbox probe_registry reservations results sessions users)
[ -n "$tables" ] && [ "$tables" = "$expected_tables" ] || { echo 'unexpected table set' >&2; exit 1; }
for t in $tables; do
 q="SELECT count(*)::text||':'||md5(coalesce(string_agg(row_to_json(t)::text, '' ORDER BY row_to_json(t)::text),'')) FROM app.$t t"
 a=$(psql -XAt -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c "$q"); b=$(psql -XAt -v ON_ERROR_STOP=1 -U postgres -p 5545 -d restored -c "$q"); [ -n "$a" ] || exit 1; [ "$a" = "$b" ] || exit 1; echo "INDEPENDENT_ROW_CONTENT_MATCH=$t count=${a%%:*}"
done
echo 'INDEPENDENT_CLUSTER_ROLES_RLS_DATA_MATCH=PASS; role passwords intentionally omitted and must be reprovisioned'
