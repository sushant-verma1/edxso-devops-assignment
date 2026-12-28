import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
const base=process.env.TEST_ORIGIN||'http://localhost:18431';
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
function docker(...args){return execFileSync('docker',['compose',...args],{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim();}
function sql(q){return docker('exec','-T','db','psql','-X','-A','-t','-v','ON_ERROR_STOP=1','-U','migration_owner','-d','edxso','-c',q).split(/\r?\n/).filter(x=>x&&!['BEGIN','COMMIT','ROLLBACK','SET'].includes(x)).at(-1);}
function client(){let jar={};return async(path,options={})=>{const headers={origin:base,...options.headers};headers.cookie=Object.entries(jar).map(([k,v])=>`${k}=${v}`).join('; ');if(options.body!==undefined){headers['content-type']='application/json';headers['x-csrf-token']=jar.csrf;}const r=await fetch(base+path,{...options,headers,body:options.body===undefined?undefined:JSON.stringify(options.body)});for(const c of r.headers.getSetCookie()){const [kv]=c.split(';');const p=kv.indexOf('=');jar[kv.slice(0,p)]=kv.slice(p+1);}return {status:r.status,data:await r.json()};};}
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
 let running;const runningDeadline=Date.now()+180000;while(Date.now()<runningDeadline){running=sql("SELECT id::text||'|'||fence::text||'|'||generation::text FROM app.jobs WHERE state='RUNNING' ORDER BY updated_at DESC LIMIT 1");if(running)break;await sleep(2000);}assert.ok(running,'a real worker job must be running');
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
 const succeeded=sql("SELECT id::text||'|'||fence::text FROM app.jobs WHERE state='SUCCEEDED' LIMIT 1");assert.ok(succeeded);const [done,doneFence]=succeeded.split('|');
 assert.equal(sql(`BEGIN; SET LOCAL ROLE edxso_worker; SELECT app.worker_complete('${done}',${doneFence}); ROLLBACK;`),'f');
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${done}' AND event='SETTLE'`),'1');pass('duplicate_settlement_rejected');
 assert.equal(sql("SELECT count(*) FROM app.credit_accounts a WHERE reserved<>(SELECT coalesce(sum(amount),0) FROM app.reservations r WHERE r.user_id=a.user_id AND r.state='ACTIVE') OR balance<reserved OR reserved<0"),'0');pass('credit_invariants_after_failures');
} finally {try{docker('start','redis');}catch{}try{docker('up','-d','worker');}catch{}}
console.log(JSON.stringify({result:'PASS',scope:'local crash and outage checks'}));
