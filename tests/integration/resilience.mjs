import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {docker,sql,client,sleep} from './helpers.mjs';
function pass(scenario,detail=''){console.log(JSON.stringify({scenario,result:'PASS',detail}));}
const c=client(); await c('/api/csrf');
const email=`resilience-${crypto.randomBytes(6).toString('hex')}@example.invalid`;
assert.equal((await c('/api/auth/register',{method:'POST',body:{email,password:`fixture-${crypto.randomBytes(20).toString('hex')}`}})).status,201);
try {
 docker('stop','redis');
 const start=Date.now();const created=await c('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:'Fictional Redis outage'}});
 assert.equal(created.status,202);const id=created.data.id;
 assert.equal(sql(`SELECT count(*) FROM app.outbox WHERE job_id='${id}' AND published_at IS NULL`),'1');
 assert.equal(sql(`SELECT state FROM app.reservations WHERE job_id='${id}'`),'ACTIVE');
 pass('redis_outage_durable_acceptance',`202 in ${Date.now()-start}ms; outbox pending and reservation active`);
 docker('start','redis');
 let published=false;const publishDeadline=Date.now()+90000;while(Date.now()<publishDeadline){if(sql(`SELECT count(*) FROM app.outbox WHERE job_id='${id}' AND published_at IS NOT NULL`)==='1'){published=true;break;}await sleep(2000);}assert.equal(published,true);pass('redis_recovery_outbox_published');
 let running;const runningDeadline=Date.now()+240000;while(Date.now()<runningDeadline){running=sql(`SELECT id::text||'|'||fence::text||'|'||generation::text FROM app.jobs WHERE id='${id}' AND state='RUNNING'`);if(running)break;await sleep(2000);}assert.ok(running,'the fixture job must be running');
 const [victim,fence,generation]=running.split('|');docker('kill','-s','SIGKILL','worker');
 await sleep(22000);docker('up','-d','worker');
 let recovered=false;const recoveryDeadline=Date.now()+60000;while(Date.now()<recoveryDeadline){const s=sql(`SELECT generation::text||'|'||fence::text FROM app.jobs WHERE id='${victim}'`);const [nextGeneration,nextFence]=s.split('|').map(Number);if(nextGeneration>Number(generation)&&nextFence>Number(fence)){recovered=true;break;}await sleep(2000);}assert.equal(recovered,true);
 const stale=sql(`BEGIN; SET LOCAL ROLE edxso_worker; SELECT app.worker_complete('${victim}',${fence}); ROLLBACK;`);assert.equal(stale,'f');pass('worker_kill_lease_recovery_and_stale_fence');
 docker('stop','worker');
 const abandoned=await c('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:'Fictional abandoned job'}});assert.equal(abandoned.status,202);
 sql(`UPDATE app.jobs SET created_at=now()-interval '16 minutes' WHERE id='${abandoned.data.id}'`);
 const released=sql(`BEGIN; SET LOCAL ROLE edxso_worker; SELECT app.worker_recover('${abandoned.data.id}',1,'age'); COMMIT;`);assert.equal(released,'t');
 assert.equal(sql(`SELECT state FROM app.reservations WHERE job_id='${abandoned.data.id}'`),'RELEASED');
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${abandoned.data.id}' AND event='RELEASE'`),'1');
 assert.equal((await c(`/api/jobs/${abandoned.data.id}`)).data.state,'FAILED');
 const retry=await c(`/api/jobs/${abandoned.data.id}/retry`,{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:'Fictional abandoned job'}});assert.equal(retry.status,202);assert.notEqual(retry.data.id,abandoned.data.id);
 pass('abandoned_reconciliation_and_manual_retry');docker('up','-d','worker');
 let succeeded;const doneDeadline=Date.now()+240000;while(Date.now()<doneDeadline){succeeded=sql(`SELECT id::text||'|'||fence::text FROM app.jobs WHERE id='${id}' AND state='SUCCEEDED'`);if(succeeded)break;await sleep(2000);}assert.ok(succeeded);const [done,doneFence]=succeeded.split('|');
 assert.equal(sql(`BEGIN; SET LOCAL ROLE edxso_worker; SELECT app.worker_complete('${done}',${doneFence}); ROLLBACK;`),'f');
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${done}' AND event='SETTLE'`),'1');pass('duplicate_settlement_rejected');
 assert.equal(sql("SELECT count(*) FROM app.credit_accounts a WHERE reserved<>(SELECT coalesce(sum(amount),0) FROM app.reservations r WHERE r.user_id=a.user_id AND r.state='ACTIVE') OR balance<reserved OR reserved<0"),'0');pass('credit_invariants_after_failures');
} finally {try{docker('start','redis');}catch{}try{docker('up','-d','worker');}catch{}}
console.log(JSON.stringify({result:'PASS',scope:'local crash and outage checks'}));
