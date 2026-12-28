CREATE SCHEMA app AUTHORIZATION edxso_schema_owner;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA app FROM PUBLIC;
GRANT USAGE ON SCHEMA app TO edxso_api, edxso_worker, edxso_function_owner;
SET ROLE edxso_schema_owner;
CREATE TABLE app.users (id uuid PRIMARY KEY, email text NOT NULL UNIQUE, password_hash text NOT NULL, role text NOT NULL DEFAULT 'user' CHECK (role IN ('user','admin')), created_at timestamptz NOT NULL DEFAULT now());
CREATE TABLE app.sessions (token_hash text PRIMARY KEY, user_id uuid NOT NULL REFERENCES app.users(id), csrf_hash text NOT NULL, expires_at timestamptz NOT NULL, revoked_at timestamptz);
CREATE TABLE app.credit_accounts (user_id uuid PRIMARY KEY REFERENCES app.users(id), balance integer NOT NULL CHECK(balance >= 0), reserved integer NOT NULL DEFAULT 0 CHECK(reserved >= 0 AND reserved <= balance));
CREATE TABLE app.jobs (id uuid PRIMARY KEY, user_id uuid NOT NULL REFERENCES app.users(id), idempotency_key text NOT NULL, fingerprint text NOT NULL, prompt text NOT NULL, cost integer NOT NULL CHECK(cost > 0), state text NOT NULL CHECK(state IN ('QUEUED','RUNNING','SUCCEEDED','FAILED')), attempt integer NOT NULL DEFAULT 0, fence bigint NOT NULL DEFAULT 0, generation integer NOT NULL DEFAULT 1, lease_until timestamptz, available_at timestamptz NOT NULL DEFAULT now(), created_at timestamptz NOT NULL DEFAULT now(), updated_at timestamptz NOT NULL DEFAULT now(), parent_id uuid, failure_code text, UNIQUE(user_id,idempotency_key), UNIQUE(id,user_id), FOREIGN KEY(parent_id,user_id) REFERENCES app.jobs(id,user_id));
CREATE TABLE app.reservations (job_id uuid PRIMARY KEY, user_id uuid NOT NULL, amount integer NOT NULL CHECK(amount > 0), state text NOT NULL CHECK(state IN ('ACTIVE','SETTLED','RELEASED')), FOREIGN KEY(job_id,user_id) REFERENCES app.jobs(id,user_id));
CREATE TABLE app.ledger (id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, user_id uuid NOT NULL REFERENCES app.users(id), job_id uuid, event text NOT NULL CHECK(event IN ('GRANT','RESERVE','SETTLE','RELEASE')), amount integer NOT NULL CHECK(amount > 0), created_at timestamptz NOT NULL DEFAULT now(), UNIQUE(job_id,event), FOREIGN KEY(job_id,user_id) REFERENCES app.jobs(id,user_id));
CREATE UNIQUE INDEX ledger_initial_grant ON app.ledger(user_id) WHERE event='GRANT';
CREATE TABLE app.results (job_id uuid PRIMARY KEY, user_id uuid NOT NULL, content jsonb NOT NULL, FOREIGN KEY(job_id,user_id) REFERENCES app.jobs(id,user_id));
CREATE TABLE app.outbox (id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY, job_id uuid NOT NULL REFERENCES app.jobs(id), generation integer NOT NULL, available_at timestamptz NOT NULL DEFAULT now(), claim_id uuid, claim_until timestamptz, published_at timestamptz, UNIQUE(job_id,generation));
CREATE INDEX jobs_reconcile ON app.jobs(state,updated_at);
CREATE INDEX outbox_due ON app.outbox(available_at) WHERE published_at IS NULL;
ALTER TABLE app.users ENABLE ROW LEVEL SECURITY; ALTER TABLE app.users FORCE ROW LEVEL SECURITY;
ALTER TABLE app.sessions ENABLE ROW LEVEL SECURITY; ALTER TABLE app.sessions FORCE ROW LEVEL SECURITY;
ALTER TABLE app.credit_accounts ENABLE ROW LEVEL SECURITY; ALTER TABLE app.credit_accounts FORCE ROW LEVEL SECURITY;
ALTER TABLE app.jobs ENABLE ROW LEVEL SECURITY; ALTER TABLE app.jobs FORCE ROW LEVEL SECURITY;
ALTER TABLE app.reservations ENABLE ROW LEVEL SECURITY; ALTER TABLE app.reservations FORCE ROW LEVEL SECURITY;
ALTER TABLE app.ledger ENABLE ROW LEVEL SECURITY; ALTER TABLE app.ledger FORCE ROW LEVEL SECURITY;
ALTER TABLE app.results ENABLE ROW LEVEL SECURITY; ALTER TABLE app.results FORCE ROW LEVEL SECURITY;
ALTER TABLE app.outbox ENABLE ROW LEVEL SECURITY; ALTER TABLE app.outbox FORCE ROW LEVEL SECURITY;
CREATE POLICY api_account ON app.credit_accounts FOR SELECT TO edxso_api USING (user_id::text = nullif(current_setting('app.user_id',true),''));
CREATE POLICY api_jobs ON app.jobs FOR SELECT TO edxso_api USING (user_id::text = nullif(current_setting('app.user_id',true),''));
CREATE POLICY api_results ON app.results FOR SELECT TO edxso_api USING (user_id::text = nullif(current_setting('app.user_id',true),''));
CREATE POLICY function_users ON app.users TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_sessions ON app.sessions TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_account ON app.credit_accounts TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_jobs ON app.jobs TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_reservations ON app.reservations TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_ledger ON app.ledger TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_results ON app.results TO edxso_function_owner USING (true) WITH CHECK (true);
CREATE POLICY function_outbox ON app.outbox TO edxso_function_owner USING (true) WITH CHECK (true);
GRANT SELECT ON app.credit_accounts,app.jobs,app.results TO edxso_api;
GRANT SELECT,INSERT,UPDATE ON ALL TABLES IN SCHEMA app TO edxso_function_owner;
GRANT USAGE,SELECT ON ALL SEQUENCES IN SCHEMA app TO edxso_function_owner;
RESET ROLE;
GRANT CREATE ON SCHEMA app TO edxso_function_owner;
SET ROLE edxso_function_owner;
CREATE FUNCTION app.register_user(p_id uuid,p_email text,p_hash text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
BEGIN
 INSERT INTO app.users(id,email,password_hash) VALUES(p_id,p_email,p_hash);
 INSERT INTO app.credit_accounts(user_id,balance) VALUES(p_id,100);
 INSERT INTO app.ledger(user_id,event,amount) VALUES(p_id,'GRANT',100);
 RETURN p_id;
END $$;
CREATE FUNCTION app.auth_user(p_email text) RETURNS TABLE(id uuid,password_hash text) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$ SELECT u.id,u.password_hash FROM app.users u WHERE u.email=p_email $$;
CREATE FUNCTION app.session_create(p_user uuid,p_token text,p_csrf text) RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$ INSERT INTO app.sessions(token_hash,user_id,csrf_hash,expires_at) VALUES(p_token,p_user,p_csrf,now()+interval '12 hours') $$;
CREATE FUNCTION app.session_lookup(p_token text) RETURNS TABLE(user_id uuid,role text,csrf_hash text) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$ SELECT u.id,u.role,s.csrf_hash FROM app.sessions s JOIN app.users u ON u.id=s.user_id WHERE s.token_hash=p_token AND s.revoked_at IS NULL AND s.expires_at>now() $$;
CREATE FUNCTION app.session_revoke(p_token text) RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$ UPDATE app.sessions SET revoked_at=now() WHERE token_hash=p_token AND revoked_at IS NULL $$;
CREATE FUNCTION app.admin_summary() RETURNS TABLE(users bigint,jobs bigint) LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid := nullif(current_setting('app.user_id',true),'')::uuid;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM app.users WHERE id=uid AND role='admin') THEN RAISE EXCEPTION 'forbidden' USING ERRCODE='P0005'; END IF;
 RETURN QUERY SELECT (SELECT count(*) FROM app.users),(SELECT count(*) FROM app.jobs);
END $$;
CREATE FUNCTION app.create_job(p_id uuid,p_key text,p_fingerprint text,p_prompt text,p_parent uuid DEFAULT NULL) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid := nullif(current_setting('app.user_id',true),'')::uuid; a app.credit_accounts%ROWTYPE; prior app.jobs%ROWTYPE;
BEGIN
 IF uid IS NULL THEN RAISE EXCEPTION 'unauthenticated' USING ERRCODE='P0001'; END IF;
 SELECT * INTO a FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 IF NOT FOUND THEN RAISE EXCEPTION 'account missing' USING ERRCODE='P0001'; END IF;
 SELECT * INTO prior FROM app.jobs WHERE user_id=uid AND idempotency_key=p_key;
 IF FOUND THEN IF prior.fingerprint<>p_fingerprint THEN RAISE EXCEPTION 'idempotency conflict' USING ERRCODE='P0002'; END IF; RETURN prior.id; END IF;
 IF p_parent IS NOT NULL AND NOT EXISTS(SELECT 1 FROM app.jobs WHERE id=p_parent AND user_id=uid AND state='FAILED') THEN RAISE EXCEPTION 'retry unavailable' USING ERRCODE='P0003'; END IF;
 IF a.balance-a.reserved<10 THEN RAISE EXCEPTION 'insufficient credits' USING ERRCODE='P0004'; END IF;
 UPDATE app.credit_accounts SET reserved=reserved+10 WHERE user_id=uid;
 INSERT INTO app.jobs(id,user_id,idempotency_key,fingerprint,prompt,cost,state,parent_id) VALUES(p_id,uid,p_key,p_fingerprint,p_prompt,10,'QUEUED',p_parent);
 INSERT INTO app.reservations(job_id,user_id,amount,state) VALUES(p_id,uid,10,'ACTIVE');
 INSERT INTO app.ledger(user_id,job_id,event,amount) VALUES(uid,p_id,'RESERVE',10);
 INSERT INTO app.outbox(job_id,generation) VALUES(p_id,1);
 RETURN p_id;
END $$;
CREATE FUNCTION app.outbox_claim(p_claim uuid) RETURNS TABLE(job_id uuid,generation integer) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
 WITH picked AS (SELECT id FROM app.outbox WHERE published_at IS NULL AND available_at<=now() AND (claim_until IS NULL OR claim_until<now()) ORDER BY id FOR UPDATE SKIP LOCKED LIMIT 20)
 UPDATE app.outbox o SET claim_id=p_claim,claim_until=now()+interval '15 seconds' FROM picked WHERE o.id=picked.id RETURNING o.job_id,o.generation $$;
CREATE FUNCTION app.outbox_published(p_job uuid,p_generation integer,p_claim uuid) RETURNS void LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$ UPDATE app.outbox SET published_at=now(),claim_until=NULL WHERE job_id=p_job AND generation=p_generation AND claim_id=p_claim $$;
CREATE FUNCTION app.worker_claim(p_job uuid,p_generation integer) RETURNS TABLE(fence bigint,prompt text) LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF j.state<>'QUEUED' OR j.generation<>p_generation OR j.available_at>now() THEN RETURN; END IF;
 RETURN QUERY UPDATE app.jobs SET state='RUNNING',attempt=attempt+1,fence=app.jobs.fence+1,lease_until=now()+interval '20 seconds',updated_at=now() WHERE id=p_job RETURNING app.jobs.fence,app.jobs.prompt;
END $$;
CREATE FUNCTION app.worker_heartbeat(p_job uuid,p_fence bigint) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
BEGIN UPDATE app.jobs SET lease_until=now()+interval '20 seconds',updated_at=now() WHERE id=p_job AND state='RUNNING' AND fence=p_fence AND lease_until>now(); RETURN FOUND; END $$;
CREATE FUNCTION app.worker_complete(p_job uuid,p_fence bigint) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE; r app.reservations%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF j.state<>'RUNNING' OR j.fence<>p_fence OR j.lease_until<=now() THEN RETURN false; END IF;
 SELECT * INTO r FROM app.reservations WHERE job_id=p_job FOR UPDATE;
 IF r.state<>'ACTIVE' THEN RETURN false; END IF;
 INSERT INTO app.results(job_id,user_id,content) VALUES(p_job,uid,jsonb_build_object('kind','fictional-simulated-result','jobId',p_job));
 UPDATE app.credit_accounts SET balance=balance-r.amount,reserved=reserved-r.amount WHERE user_id=uid;
 UPDATE app.reservations SET state='SETTLED' WHERE job_id=p_job;
 INSERT INTO app.ledger(user_id,job_id,event,amount) VALUES(uid,p_job,'SETTLE',r.amount);
 UPDATE app.jobs SET state='SUCCEEDED',lease_until=NULL,updated_at=now() WHERE id=p_job;
 RETURN true;
END $$;
CREATE FUNCTION app.worker_recover(p_job uuid,p_generation integer,p_mode text) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
DECLARE uid uuid; j app.jobs%ROWTYPE; r app.reservations%ROWTYPE;
BEGIN
 SELECT user_id INTO uid FROM app.jobs WHERE id=p_job; IF uid IS NULL THEN RETURN false; END IF;
 PERFORM 1 FROM app.credit_accounts WHERE user_id=uid FOR UPDATE;
 SELECT * INTO j FROM app.jobs WHERE id=p_job FOR UPDATE;
 IF j.state IN ('SUCCEEDED','FAILED') OR j.generation<>p_generation THEN RETURN false; END IF;
 IF p_mode='expired' AND NOT (j.state='RUNNING' AND j.lease_until<now()) THEN RETURN false; END IF;
 IF p_mode='missing' AND NOT (j.state='QUEUED' AND j.available_at<now()-interval '3 minutes') THEN RETURN false; END IF;
 IF p_mode='age' AND NOT (j.created_at<now()-interval '15 minutes') THEN RETURN false; END IF;
 IF p_mode NOT IN ('expired','missing','age') THEN RETURN false; END IF;
 IF j.attempt>=3 OR p_mode='age' THEN
   SELECT * INTO r FROM app.reservations WHERE job_id=p_job FOR UPDATE;
   IF r.state='ACTIVE' THEN
     UPDATE app.credit_accounts SET reserved=reserved-r.amount WHERE user_id=uid;
     UPDATE app.reservations SET state='RELEASED' WHERE job_id=p_job;
     INSERT INTO app.ledger(user_id,job_id,event,amount) VALUES(uid,p_job,'RELEASE',r.amount);
   END IF;
   UPDATE app.jobs SET state='FAILED',fence=fence+1,lease_until=NULL,failure_code='PROCESSING_FAILED',updated_at=now() WHERE id=p_job;
 ELSE
   UPDATE app.jobs SET state='QUEUED',fence=fence+1,generation=generation+1,lease_until=NULL,available_at=now()+interval '2 seconds',updated_at=now() WHERE id=p_job;
   INSERT INTO app.outbox(job_id,generation,available_at) VALUES(p_job,j.generation+1,now()+interval '2 seconds');
 END IF;
 RETURN true;
END $$;
CREATE FUNCTION app.reconcile_candidates() RETURNS TABLE(id uuid,generation integer,state text,too_old boolean) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$
 SELECT j.id,j.generation,j.state,j.created_at<now()-interval '15 minutes' FROM app.jobs j WHERE (j.state='RUNNING' AND j.lease_until<now()) OR (j.state='QUEUED' AND (j.available_at<now()-interval '3 minutes' OR j.created_at<now()-interval '15 minutes')) LIMIT 100 $$;
CREATE FUNCTION app.worker_metrics() RETURNS TABLE(queued bigint,running bigint,oldest_seconds double precision) LANGUAGE sql SECURITY DEFINER SET search_path=pg_catalog,app AS $$ SELECT count(*) FILTER (WHERE state='QUEUED'),count(*) FILTER (WHERE state='RUNNING'),coalesce(extract(epoch from now()-min(created_at) FILTER (WHERE state='QUEUED')),0)::float8 FROM app.jobs $$;
RESET ROLE;
REVOKE CREATE ON SCHEMA app FROM edxso_function_owner;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA app FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.register_user(uuid,text,text),app.auth_user(text),app.session_create(uuid,text,text),app.session_lookup(text),app.session_revoke(text),app.admin_summary(),app.create_job(uuid,text,text,text,uuid) TO edxso_api;
GRANT EXECUTE ON FUNCTION app.outbox_claim(uuid),app.outbox_published(uuid,integer,uuid),app.worker_claim(uuid,integer),app.worker_heartbeat(uuid,bigint),app.worker_complete(uuid,bigint),app.worker_recover(uuid,integer,text),app.reconcile_candidates(),app.worker_metrics() TO edxso_worker;
