import pg from 'pg';
import { readFile } from 'node:fs/promises';

const required = name => { const value = process.env[name]; if (!value || value.includes('<')) throw new Error(`Missing ${name}`); return value; };
const client = new pg.Client({ host: required('DB_HOST'), database: required('DB_NAME'), user: 'migration_owner', password: required('DB_OWNER_PASSWORD') });
const quote = value => `'${value.replaceAll("'", "''")}'`;
await client.connect();
try {
  await client.query('BEGIN');
  await client.query('SELECT pg_advisory_xact_lock($1)', [193711001]);
  for (const [role, password] of [['edxso_api', required('DB_API_PASSWORD')], ['edxso_worker', required('DB_WORKER_PASSWORD')]]) {
    const exists = await client.query('SELECT 1 FROM pg_roles WHERE rolname=$1', [role]);
    if (!exists.rowCount) await client.query(`CREATE ROLE ${role} LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS PASSWORD ${quote(password)}`);
  }
  for (const role of ['edxso_schema_owner', 'edxso_function_owner', 'edxso_auth_owner', 'edxso_credit_owner', 'edxso_worker_owner', 'edxso_probe_owner']) {
    const exists = await client.query('SELECT 1 FROM pg_roles WHERE rolname=$1', [role]);
    if (!exists.rowCount) await client.query(`CREATE ROLE ${role} NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS`);
  }
  const probe = await client.query("SELECT 1 FROM pg_roles WHERE rolname='edxso_probe'");
  if (!probe.rowCount) await client.query('CREATE ROLE edxso_probe NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS');
  if (process.env.DB_PROBE_PASSWORD) await client.query(`ALTER ROLE edxso_probe LOGIN PASSWORD ${quote(required('DB_PROBE_PASSWORD'))}`);
  await client.query('CREATE TABLE IF NOT EXISTS public.schema_migrations (version text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())');
  for (const version of ['001', '002', '003', '004', '005', '006', '007', '008', '009']) {
    const applied = await client.query('SELECT 1 FROM public.schema_migrations WHERE version=$1', [version]);
    if (!applied.rowCount) {
      await client.query(await readFile(new URL(`./migrations/${version}.sql`, import.meta.url), 'utf8'));
      await client.query('INSERT INTO public.schema_migrations(version) VALUES ($1)', [version]);
    }
  }
  await client.query('COMMIT');
  console.log(JSON.stringify({ service: 'migration', event: 'complete', version: '009' }));
} catch (error) {
  await client.query('ROLLBACK');
  console.error(JSON.stringify({ service: 'migration', event: 'failed', code: error.code || 'unknown' }));
  process.exitCode = 1;
} finally { await client.end(); }
