import pg from 'pg';
import { readFile } from 'node:fs/promises';

const required = name => { const value = process.env[name]; if (!value || value.includes('<')) throw new Error(`Missing ${name}`); return value; };
const client = new pg.Client({ host: required('DB_HOST'), database: required('DB_NAME'), user: 'migration_owner', password: required('DB_OWNER_PASSWORD') });
const quote = value => `'${value.replaceAll("'", "''")}'`;
await client.connect();
try {
  await client.query('BEGIN');
  for (const [role, password] of [['edxso_api', required('DB_API_PASSWORD')], ['edxso_worker', required('DB_WORKER_PASSWORD')]]) {
    const exists = await client.query('SELECT 1 FROM pg_roles WHERE rolname=$1', [role]);
    if (!exists.rowCount) await client.query(`CREATE ROLE ${role} LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS PASSWORD ${quote(password)}`);
  }
  for (const role of ['edxso_schema_owner', 'edxso_function_owner']) {
    const exists = await client.query('SELECT 1 FROM pg_roles WHERE rolname=$1', [role]);
    if (!exists.rowCount) await client.query(`CREATE ROLE ${role} NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOINHERIT NOBYPASSRLS`);
  }
  await client.query('CREATE TABLE IF NOT EXISTS public.schema_migrations (version text PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())');
  const applied = await client.query('SELECT 1 FROM public.schema_migrations WHERE version=$1', ['001']);
  if (!applied.rowCount) {
    await client.query(await readFile(new URL('./migrations/001.sql', import.meta.url), 'utf8'));
    await client.query('INSERT INTO public.schema_migrations(version) VALUES ($1)', ['001']);
  }
  await client.query('COMMIT');
  console.log(JSON.stringify({ service: 'migration', event: 'complete', version: '001' }));
} catch (error) {
  await client.query('ROLLBACK');
  console.error(JSON.stringify({ service: 'migration', event: 'failed', code: error.code || 'unknown' }));
  process.exitCode = 1;
} finally { await client.end(); }
