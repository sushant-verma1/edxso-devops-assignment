-- Separate non-login owners so a compromised function cannot mutate unrelated tables.
GRANT USAGE,CREATE ON SCHEMA app TO edxso_auth_owner,edxso_credit_owner,edxso_worker_owner;
GRANT SELECT,INSERT ON app.users TO edxso_auth_owner;
GRANT SELECT,INSERT,UPDATE ON app.sessions TO edxso_auth_owner;
GRANT INSERT ON app.credit_accounts,app.ledger TO edxso_auth_owner;
GRANT SELECT ON app.jobs TO edxso_auth_owner;
GRANT SELECT,UPDATE ON app.credit_accounts TO edxso_credit_owner;
GRANT SELECT,INSERT ON app.jobs TO edxso_credit_owner;
GRANT INSERT ON app.reservations,app.ledger,app.outbox TO edxso_credit_owner;
GRANT SELECT,UPDATE ON app.credit_accounts,app.jobs,app.reservations TO edxso_worker_owner;
GRANT INSERT ON app.ledger,app.results TO edxso_worker_owner;
GRANT SELECT,INSERT,UPDATE ON app.outbox TO edxso_worker_owner;
GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA app TO edxso_auth_owner,edxso_credit_owner,edxso_worker_owner;
CREATE POLICY auth_users ON app.users TO edxso_auth_owner USING (true) WITH CHECK (true);
CREATE POLICY auth_sessions ON app.sessions TO edxso_auth_owner USING (true) WITH CHECK (true);
CREATE POLICY auth_account ON app.credit_accounts TO edxso_auth_owner WITH CHECK (true);
CREATE POLICY auth_ledger ON app.ledger TO edxso_auth_owner WITH CHECK (true);
CREATE POLICY auth_jobs ON app.jobs FOR SELECT TO edxso_auth_owner USING (true);
CREATE POLICY credit_account ON app.credit_accounts TO edxso_credit_owner USING (true) WITH CHECK (true);
CREATE POLICY credit_jobs ON app.jobs TO edxso_credit_owner USING (true) WITH CHECK (true);
CREATE POLICY credit_reservation ON app.reservations TO edxso_credit_owner WITH CHECK (true);
CREATE POLICY credit_ledger ON app.ledger TO edxso_credit_owner WITH CHECK (true);
CREATE POLICY credit_outbox ON app.outbox TO edxso_credit_owner WITH CHECK (true);
CREATE POLICY worker_account ON app.credit_accounts TO edxso_worker_owner USING (true) WITH CHECK (true);
CREATE POLICY worker_jobs ON app.jobs TO edxso_worker_owner USING (true) WITH CHECK (true);
CREATE POLICY worker_reservation ON app.reservations TO edxso_worker_owner USING (true) WITH CHECK (true);
CREATE POLICY worker_ledger ON app.ledger TO edxso_worker_owner WITH CHECK (true);
CREATE POLICY worker_result ON app.results TO edxso_worker_owner WITH CHECK (true);
CREATE POLICY worker_outbox ON app.outbox TO edxso_worker_owner USING (true) WITH CHECK (true);

ALTER FUNCTION app.register_user(uuid,text,text) OWNER TO edxso_auth_owner;
ALTER FUNCTION app.auth_user(text) OWNER TO edxso_auth_owner;
ALTER FUNCTION app.session_create(uuid,text,text) OWNER TO edxso_auth_owner;
ALTER FUNCTION app.session_lookup(text) OWNER TO edxso_auth_owner;
ALTER FUNCTION app.session_revoke(text) OWNER TO edxso_auth_owner;
ALTER FUNCTION app.admin_summary() OWNER TO edxso_auth_owner;
ALTER FUNCTION app.create_job(uuid,text,text,text,uuid) OWNER TO edxso_credit_owner;
ALTER FUNCTION app.outbox_claim(uuid) OWNER TO edxso_worker_owner;
ALTER FUNCTION app.outbox_published(uuid,integer,uuid) OWNER TO edxso_worker_owner;
ALTER FUNCTION app.worker_claim(uuid,integer) OWNER TO edxso_worker_owner;
ALTER FUNCTION app.worker_heartbeat(uuid,bigint) OWNER TO edxso_worker_owner;
ALTER FUNCTION app.worker_complete(uuid,bigint) OWNER TO edxso_worker_owner;
ALTER FUNCTION app.worker_recover(uuid,integer,text) OWNER TO edxso_worker_owner;
ALTER FUNCTION app.reconcile_candidates() OWNER TO edxso_worker_owner;
ALTER FUNCTION app.urgent_reconcile_candidates() OWNER TO edxso_worker_owner;
ALTER FUNCTION app.missing_reconcile_candidates() OWNER TO edxso_worker_owner;
ALTER FUNCTION app.worker_metrics() OWNER TO edxso_worker_owner;
REVOKE ALL ON ALL TABLES IN SCHEMA app FROM edxso_function_owner;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA app FROM edxso_function_owner;

-- Fences are checked against the actual wall clock after account/job locks.
SET ROLE edxso_worker_owner;
CREATE OR REPLACE FUNCTION app.worker_claim(p_job uuid,p_generation integer) RETURNS TABLE(fence bigint,prompt text) LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF j.state<>'QUEUED' OR j.generation<>p_generation OR j.available_at>clock_timestamp() THEN RETURN; END IF;
 RETURN QUERY UPDATE app.jobs SET state='RUNNING',attempt=attempt+1,fence=app.jobs.fence+1,lease_until=clock_timestamp()+interval '20 seconds',updated_at=clock_timestamp() WHERE id=p_job RETURNING app.jobs.fence,app.jobs.prompt;
END $$;
CREATE OR REPLACE FUNCTION app.worker_heartbeat(p_job uuid,p_fence bigint) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
BEGIN UPDATE app.jobs SET lease_until=clock_timestamp()+interval '20 seconds',updated_at=clock_timestamp() WHERE id=p_job AND state='RUNNING' AND fence=p_fence AND lease_until>clock_timestamp(); RETURN FOUND; END $$;
CREATE OR REPLACE FUNCTION app.worker_complete(p_job uuid,p_fence bigint) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE; r app.reservations%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF j.state<>'RUNNING' OR j.fence<>p_fence OR j.lease_until<=clock_timestamp() THEN RETURN false; END IF;
 SELECT * INTO r FROM app.reservations WHERE job_id=p_job FOR UPDATE;
 IF r.state<>'ACTIVE' THEN RETURN false; END IF;
 INSERT INTO app.results(job_id,user_id,content) VALUES(p_job,uid,jsonb_build_object('kind','fictional-simulated-result','jobId',p_job));
 UPDATE app.credit_accounts SET balance=balance-r.amount,reserved=reserved-r.amount WHERE user_id=uid;
 UPDATE app.reservations SET state='SETTLED' WHERE job_id=p_job;
 INSERT INTO app.ledger(user_id,job_id,event,amount) VALUES(uid,p_job,'SETTLE',r.amount);
 UPDATE app.jobs SET state='SUCCEEDED',lease_until=NULL,updated_at=clock_timestamp() WHERE id=p_job;
 RETURN true;
END $$;
CREATE OR REPLACE FUNCTION app.worker_recover(p_job uuid,p_generation integer,p_mode text) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE; r app.reservations%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF j.state IN ('SUCCEEDED','FAILED') OR j.generation<>p_generation THEN RETURN false; END IF;
 IF p_mode='expired' AND NOT (j.state='RUNNING' AND j.lease_until<clock_timestamp()) THEN RETURN false; END IF;
 IF p_mode='missing' AND NOT (j.state='QUEUED' AND j.available_at<clock_timestamp()-interval '3 minutes') THEN RETURN false; END IF;
 IF p_mode='age' AND NOT (j.created_at<clock_timestamp()-interval '15 minutes') THEN RETURN false; END IF;
 IF p_mode NOT IN ('expired','missing','age') THEN RETURN false; END IF;
 IF j.attempt>=3 OR p_mode='age' THEN
   SELECT * INTO r FROM app.reservations WHERE job_id=p_job FOR UPDATE;
   IF r.state='ACTIVE' THEN
     UPDATE app.credit_accounts SET reserved=reserved-r.amount WHERE user_id=uid;
     UPDATE app.reservations SET state='RELEASED' WHERE job_id=p_job;
     INSERT INTO app.ledger(user_id,job_id,event,amount) VALUES(uid,p_job,'RELEASE',r.amount);
   END IF;
   UPDATE app.jobs SET state='FAILED',fence=fence+1,lease_until=NULL,failure_code='PROCESSING_FAILED',updated_at=clock_timestamp() WHERE id=p_job;
 ELSE
   UPDATE app.jobs SET state='QUEUED',fence=fence+1,generation=generation+1,lease_until=NULL,available_at=clock_timestamp()+interval '2 seconds',updated_at=clock_timestamp() WHERE id=p_job;
   INSERT INTO app.outbox(job_id,generation,available_at) VALUES(p_job,j.generation+1,clock_timestamp()+interval '2 seconds');
 END IF;
 RETURN true;
END $$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_auth_owner,edxso_credit_owner,edxso_worker_owner;
