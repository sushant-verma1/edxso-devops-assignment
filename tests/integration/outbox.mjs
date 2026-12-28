import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {docker,sql,client,until} from './helpers.mjs';
function control(op,id=''){const code="import {Queue} from 'bullmq'; const q=new Queue('generation',{connection:{host:process.env.REDIS_HOST}}); const [op,id]=process.argv.slice(1); if(op==='pause')await q.pause(); if(op==='resume')await q.resume(); if(op==='remove'){const j=await q.getJob(id);if(!j)throw Error('missing test job');await j.remove();} await q.close();";return docker('exec','-T','worker','node','--input-type=module','-e',code,op,id);}
function pass(scenario){console.log(JSON.stringify({scenario,result:'PASS'}));}
const c=client();await c('/api/csrf');assert.equal((await c('/api/auth/register',{method:'POST',body:{email:`outbox-${crypto.randomBytes(6).toString('hex')}@example.invalid`,password:`fixture-${crypto.randomBytes(18).toString('hex')}`}})).status,201);
const create=async text=>{const r=await c('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:text}});assert.equal(r.status,202);return r.data.id;};
try{
 docker('kill','-s','SIGKILL','worker');const committed=await create('Fictional API crash after commit');docker('kill','-s','SIGKILL','api');
 assert.equal(sql(`SELECT count(*) FROM app.outbox WHERE job_id='${committed}' AND published_at IS NULL`),'1');
 docker('up','-d','api','worker');await until(async()=>{try{return (await c('/api/me')).status===200;}catch{return false;}});await until(()=>sql(`SELECT count(*) FROM app.outbox WHERE job_id='${committed}' AND published_at IS NOT NULL`)==='1');pass('api_crash_after_commit_outbox_replayed');
 control('pause');const healthy=await create('Fictional healthy backlog');const lost=await create('Fictional lost queue delivery');
 await until(()=>sql(`SELECT count(*) FROM app.outbox WHERE job_id IN ('${healthy}','${lost}') AND published_at IS NOT NULL`)==='2');
 sql(`UPDATE app.jobs SET available_at=now()-interval '4 minutes' WHERE id IN ('${healthy}','${lost}')`);
 control('remove',`job-${lost}-1`);await until(()=>Number(sql(`SELECT generation FROM app.jobs WHERE id='${lost}'`))>1);
 assert.equal(sql(`SELECT generation FROM app.jobs WHERE id='${healthy}'`),'1');pass('published_delivery_loss_recovered_without_backlog_churn');
 control('resume');await until(()=>sql(`SELECT state FROM app.jobs WHERE id='${lost}'`)==='SUCCEEDED',240000);
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${lost}' AND event='SETTLE'`),'1');pass('recovered_delivery_settles_once');
}finally{try{control('resume');}catch{}try{docker('up','-d','api','worker');}catch{}}
