GRANT CREATE ON SCHEMA app TO edxso_worker_owner;
SET ROLE edxso_worker_owner;
CREATE FUNCTION app.worker_reservation_metrics() RETURNS TABLE(active bigint,aged bigint) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
 SELECT count(*),count(*) FILTER (WHERE j.created_at < now()-interval '15 minutes')
 FROM app.reservations r JOIN app.jobs j ON j.id=r.job_id WHERE r.state='ACTIVE'
$$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_worker_owner;
REVOKE ALL ON FUNCTION app.worker_reservation_metrics() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.worker_reservation_metrics() TO edxso_worker;
