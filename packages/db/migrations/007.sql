-- The browser probe can create and remove only accounts registered by its
-- dedicated function. It has no direct table privileges or ordinary API access.
SET ROLE edxso_schema_owner;
CREATE TABLE app.probe_registry (user_id uuid PRIMARY KEY REFERENCES app.users(id) ON DELETE CASCADE, created_at timestamptz NOT NULL DEFAULT now());
ALTER TABLE app.probe_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE app.probe_registry FORCE ROW LEVEL SECURITY;
CREATE POLICY probe_registry_owner ON app.probe_registry TO edxso_probe_owner USING (true) WITH CHECK (true);
CREATE POLICY probe_users ON app.users TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=users.id));
CREATE POLICY probe_sessions ON app.sessions TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=sessions.user_id));
CREATE POLICY probe_accounts ON app.credit_accounts TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=credit_accounts.user_id)) WITH CHECK (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=credit_accounts.user_id));
CREATE POLICY probe_jobs ON app.jobs TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=jobs.user_id));
CREATE POLICY probe_reservations ON app.reservations TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=reservations.user_id));
CREATE POLICY probe_ledger ON app.ledger TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=ledger.user_id));
CREATE POLICY probe_results ON app.results TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.probe_registry p WHERE p.user_id=results.user_id));
CREATE POLICY probe_outbox ON app.outbox TO edxso_probe_owner USING (EXISTS (SELECT 1 FROM app.jobs j WHERE j.id=outbox.job_id));
RESET ROLE;
GRANT USAGE ON SCHEMA app TO edxso_probe,edxso_probe_owner;
GRANT CREATE ON SCHEMA app TO edxso_probe_owner,edxso_worker_owner;
GRANT SELECT,INSERT,DELETE ON app.probe_registry TO edxso_probe_owner;
GRANT SELECT,DELETE ON app.users,app.sessions,app.jobs,app.reservations,app.ledger,app.results,app.outbox TO edxso_probe_owner;
GRANT SELECT,UPDATE,DELETE ON app.credit_accounts TO edxso_probe_owner;
GRANT EXECUTE ON FUNCTION app.register_user(uuid,text,text) TO edxso_probe_owner;
SET ROLE edxso_probe_owner;
CREATE FUNCTION app.probe_create(p_id uuid,p_hash text) RETURNS text LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE address text := 'probe+'||p_id::text||'@probe.invalid';
BEGIN
 IF p_hash !~ '^scrypt:[0-9a-f]{32}:[0-9a-f]{128}$' THEN RAISE EXCEPTION 'invalid probe hash'; END IF;
 PERFORM app.register_user(p_id,address,p_hash);
 INSERT INTO app.probe_registry(user_id) VALUES(p_id);
 RETURN address;
END $$;
CREATE FUNCTION app.probe_cleanup(p_id uuid) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM app.probe_registry WHERE user_id=p_id) THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=p_id FOR UPDATE;
 DELETE FROM app.sessions WHERE user_id=p_id;
 IF EXISTS(SELECT 1 FROM app.jobs WHERE user_id=p_id AND state IN ('QUEUED','RUNNING')) THEN RETURN false; END IF;
 DELETE FROM app.results WHERE user_id=p_id;
 DELETE FROM app.outbox WHERE job_id IN (SELECT id FROM app.jobs WHERE user_id=p_id);
 DELETE FROM app.ledger WHERE user_id=p_id;
 DELETE FROM app.reservations WHERE user_id=p_id;
 DELETE FROM app.jobs WHERE user_id=p_id;
 DELETE FROM app.credit_accounts WHERE user_id=p_id;
 DELETE FROM app.users WHERE id=p_id;
 RETURN true;
END $$;
CREATE FUNCTION app.probe_gc() RETURNS integer LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE item record; removed integer:=0;
BEGIN
 FOR item IN SELECT user_id FROM app.probe_registry WHERE created_at<now()-interval '3 minutes' ORDER BY created_at LIMIT 20 LOOP
  IF app.probe_cleanup(item.user_id) THEN removed:=removed+1; END IF;
 END LOOP;
 RETURN removed;
END $$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_probe_owner;
REVOKE ALL ON FUNCTION app.probe_create(uuid,text),app.probe_cleanup(uuid),app.probe_gc() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.probe_create(uuid,text),app.probe_cleanup(uuid),app.probe_gc() TO edxso_probe;

SET ROLE edxso_worker_owner;
CREATE FUNCTION app.worker_job_totals() RETURNS TABLE(succeeded bigint,failed bigint) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
 SELECT count(*) FILTER (WHERE state='SUCCEEDED'),count(*) FILTER (WHERE state='FAILED') FROM app.jobs
$$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_worker_owner;
REVOKE ALL ON FUNCTION app.worker_job_totals() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.worker_job_totals() TO edxso_worker;
