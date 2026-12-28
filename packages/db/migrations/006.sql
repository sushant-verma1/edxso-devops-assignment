GRANT CREATE ON SCHEMA app TO edxso_worker_owner;
SET ROLE edxso_worker_owner;
CREATE OR REPLACE FUNCTION app.worker_heartbeat(p_job uuid,p_fence bigint) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE j app.jobs%ROWTYPE;
BEGIN
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF NOT FOUND OR j.state<>'RUNNING' OR j.fence<>p_fence OR j.lease_until IS NULL OR j.lease_until<=clock_timestamp() THEN RETURN false; END IF;
 UPDATE app.jobs SET lease_until=clock_timestamp()+interval '20 seconds',updated_at=clock_timestamp() WHERE id=p_job;
 RETURN true;
END $$;
CREATE OR REPLACE FUNCTION app.worker_complete(p_job uuid,p_fence bigint) RETURNS boolean LANGUAGE plpgsql STRICT SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE; r app.reservations%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF NOT FOUND OR j.state<>'RUNNING' OR j.fence<>p_fence OR j.lease_until IS NULL OR j.lease_until<=clock_timestamp() THEN RETURN false; END IF;
 SELECT * INTO r FROM app.reservations WHERE job_id=p_job FOR UPDATE;
 IF NOT FOUND OR r.state<>'ACTIVE' OR j.lease_until<=clock_timestamp() THEN RETURN false; END IF;
 INSERT INTO app.results(job_id,user_id,content) VALUES(p_job,uid,jsonb_build_object('kind','fictional-simulated-result','jobId',p_job));
 UPDATE app.credit_accounts SET balance=balance-r.amount,reserved=reserved-r.amount WHERE user_id=uid;
 UPDATE app.reservations SET state='SETTLED' WHERE job_id=p_job;
 INSERT INTO app.ledger(user_id,job_id,event,amount) VALUES(uid,p_job,'SETTLE',r.amount);
 UPDATE app.jobs SET state='SUCCEEDED',lease_until=NULL,updated_at=clock_timestamp() WHERE id=p_job;
 RETURN true;
END $$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_worker_owner;
