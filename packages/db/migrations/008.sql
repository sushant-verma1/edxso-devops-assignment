-- Preserve an active synthetic journey's session when cleanup is deferred.
GRANT CREATE ON SCHEMA app TO edxso_probe_owner;
SET ROLE edxso_probe_owner;
CREATE OR REPLACE FUNCTION app.probe_cleanup(p_id uuid) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
BEGIN
 IF NOT EXISTS(SELECT 1 FROM app.probe_registry WHERE user_id=p_id) THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=p_id FOR UPDATE;
 IF EXISTS(SELECT 1 FROM app.jobs WHERE user_id=p_id AND state IN ('QUEUED','RUNNING')) THEN RETURN false; END IF;
 DELETE FROM app.sessions WHERE user_id=p_id;
 DELETE FROM app.results WHERE user_id=p_id;
 DELETE FROM app.outbox WHERE job_id IN (SELECT id FROM app.jobs WHERE user_id=p_id);
 DELETE FROM app.ledger WHERE user_id=p_id;
 DELETE FROM app.reservations WHERE user_id=p_id;
 DELETE FROM app.jobs WHERE user_id=p_id;
 DELETE FROM app.credit_accounts WHERE user_id=p_id;
 DELETE FROM app.users WHERE id=p_id;
 RETURN true;
END $$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_probe_owner;
