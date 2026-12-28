import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {docker,sql,client,sleep,until} from './helpers.mjs';
const code="import {Queue} from 'bullmq';const q=new Queue('generation',{connection:{host:process.env.REDIS_HOST}});const [op,id]=process.argv.slice(1);if(op==='pause')await q.pause();if(op==='resume')await q.resume();if(op==='exists')console.log((await q.getJob(id))?'yes':'no');await q.close();";
const control=(op,id='')=>docker('exec','-T','worker','node','--input-type=module','-e',code,op,id);
const c=client();await c('/api/csrf');assert.equal((await c('/api/auth/register',{method:'POST',body:{email:`dispatch-${crypto.randomBytes(6).toString('hex')}@example.invalid`,password:`fixture-${crypto.randomBytes(18).toString('hex')}`}})).status,201);
try{
 control('pause');
 sql("CREATE FUNCTION public.test_hold_outbox_publish() RETURNS trigger LANGUAGE plpgsql AS $$ BEGIN IF NEW.published_at IS NOT NULL AND OLD.published_at IS NULL THEN PERFORM pg_sleep(30); END IF; RETURN NEW; END $$; CREATE TRIGGER test_hold_outbox_publish BEFORE UPDATE ON app.outbox FOR EACH ROW EXECUTE FUNCTION public.test_hold_outbox_publish();");
 const created=await c('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:'Fictional dispatcher crash window'}});assert.equal(created.status,202);const id=created.data.id;
 await until(()=>control('exists',`job-${id}-1`)==='yes',30000);
 docker('kill','-s','SIGKILL','worker');try{docker('stop','worker');}catch{}
 assert.equal(sql(`SELECT count(*) FROM app.outbox WHERE job_id='${id}' AND published_at IS NULL AND claim_id IS NOT NULL`),'1');
 sql('DROP TRIGGER test_hold_outbox_publish ON app.outbox; DROP FUNCTION public.test_hold_outbox_publish();');
 await sleep(16000);docker('up','-d','worker');
 await until(()=>sql(`SELECT count(*) FROM app.outbox WHERE job_id='${id}' AND published_at IS NOT NULL`)==='1',60000);
 assert.equal(sql(`SELECT generation FROM app.jobs WHERE id='${id}'`),'1');control('resume');
 await until(()=>sql(`SELECT state FROM app.jobs WHERE id='${id}'`)==='SUCCEEDED',180000);
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${id}' AND event='SETTLE'`),'1');
 console.log(JSON.stringify({scenario:'dispatcher_killed_after_publish_before_ack_replays_same_generation',result:'PASS',detail:'isolated fixture trigger delayed acknowledgement'}));
}finally{try{sql('DROP TRIGGER IF EXISTS test_hold_outbox_publish ON app.outbox; DROP FUNCTION IF EXISTS public.test_hold_outbox_publish();');}catch{}try{docker('up','-d','worker');control('resume');}catch{}}
