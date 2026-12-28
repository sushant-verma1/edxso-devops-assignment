-- Null arguments must never bypass SQL three-valued fencing conditions.
ALTER FUNCTION app.worker_claim(uuid,integer) STRICT;
ALTER FUNCTION app.worker_heartbeat(uuid,bigint) STRICT;
ALTER FUNCTION app.worker_complete(uuid,bigint) STRICT;
ALTER FUNCTION app.worker_recover(uuid,integer,text) STRICT;
ALTER FUNCTION app.outbox_claim(uuid) STRICT;
ALTER FUNCTION app.outbox_published(uuid,integer,uuid) STRICT;

ALTER TABLE app.jobs ADD COLUMN reconcile_checked_at timestamptz;
GRANT CREATE ON SCHEMA app TO edxso_function_owner;
SET ROLE edxso_function_owner;
CREATE FUNCTION app.urgent_reconcile_candidates() RETURNS TABLE(id uuid,generation integer,mode text)
LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
 SELECT j.id,j.generation,CASE WHEN j.created_at<now()-interval '15 minutes' THEN 'age' ELSE 'expired' END
 FROM app.jobs j
 WHERE j.state IN ('QUEUED','RUNNING') AND (j.created_at<now()-interval '15 minutes' OR (j.state='RUNNING' AND j.lease_until<now()))
 ORDER BY j.created_at,j.id LIMIT 100
$$;
CREATE FUNCTION app.missing_reconcile_candidates() RETURNS TABLE(id uuid,generation integer)
LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
 WITH picked AS (
   SELECT j.id FROM app.jobs j
   WHERE j.state='QUEUED' AND j.available_at<now()-interval '3 minutes' AND j.created_at>=now()-interval '15 minutes'
   ORDER BY j.reconcile_checked_at NULLS FIRST,j.id FOR UPDATE SKIP LOCKED LIMIT 50
 )
 UPDATE app.jobs j SET reconcile_checked_at=now() FROM picked WHERE j.id=picked.id RETURNING j.id,j.generation
$$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_function_owner;
REVOKE ALL ON FUNCTION app.urgent_reconcile_candidates(),app.missing_reconcile_candidates() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.urgent_reconcile_candidates(),app.missing_reconcile_candidates() TO edxso_worker;
