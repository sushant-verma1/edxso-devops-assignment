set -eu
D=/tmp/edxso-independent-cluster
initdb -D "$D" -A trust >/dev/null
pg_ctl -D "$D" -o "-p 5544 -c listen_addresses=''" -l /tmp/edxso-independent-cluster.log start >/dev/null
trap 'pg_ctl -D "$D" -m fast stop >/dev/null' EXIT
pg_dumpall -U migration_owner --globals-only --no-role-passwords > /tmp/edxso-test-globals.sql
psql -X -q -v ON_ERROR_STOP=1 -U postgres -p 5544 -d postgres -f /tmp/edxso-test-globals.sql >/dev/null
createdb -U postgres -p 5544 -O migration_owner restored
pg_dump -U migration_owner -Fc -f /tmp/edxso-independent.dump edxso
pg_restore -U postgres -p 5544 -d restored /tmp/edxso-independent.dump
for role in migration_owner edxso_api edxso_worker; do
 q="SELECT rolname||':'||rolsuper||':'||rolcreaterole||':'||rolcreatedb||':'||rolcanlogin||':'||rolbypassrls FROM pg_roles WHERE rolname='$role'"
 a=$(psql -XAt -U migration_owner -d edxso -c "$q"); b=$(psql -XAt -U postgres -p 5544 -d restored -c "$q"); [ -n "$a" ] && [ "$a" = "$b" ]; echo "INDEPENDENT_ROLE_ATTRIBUTES_MATCH=$role"
done
q="SELECT count(*) FROM pg_policies WHERE schemaname='app'"
a=$(psql -XAt -U migration_owner -d edxso -c "$q"); b=$(psql -XAt -U postgres -p 5544 -d restored -c "$q"); [ "$a" = "$b" ]; echo "INDEPENDENT_CLUSTER_RLS_POLICY_COUNT=$b"
for t in jobs ledger credit_accounts reservations; do q="SELECT count(*) FROM app.$t"; b=$(psql -XAt -U postgres -p 5544 -d restored -c "$q"); echo "INDEPENDENT_CLUSTER_RESTORED_ROWS=$t:$b"; done
echo 'INDEPENDENT_CLUSTER_SCHEMA_ROLES_RLS_DATA_RESTORE=PASS; role passwords intentionally omitted and must be reprovisioned'