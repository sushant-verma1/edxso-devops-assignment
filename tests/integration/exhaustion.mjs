import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {docker,sql,client,sleep,until} from './helpers.mjs';
const c=client();await c('/api/csrf');assert.equal((await c('/api/auth/register',{method:'POST',body:{email:`exhaust-${crypto.randomBytes(6).toString('hex')}@example.invalid`,password:`fixture-${crypto.randomBytes(18).toString('hex')}`}})).status,201);
const created=await c('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:'Fictional three-crash fixture'}});assert.equal(created.status,202);const id=created.data.id;
try{
 for(let attempt=1;attempt<=3;attempt++){
  await until(()=>sql(`SELECT count(*) FROM app.jobs WHERE id='${id}' AND state='RUNNING' AND attempt=${attempt}`)==='1',240000);
  docker('kill','-s','SIGKILL','worker');try{docker('stop','worker');}catch{}
  await sleep(22000);docker('up','-d','worker');
 }
 await until(()=>sql(`SELECT state FROM app.jobs WHERE id='${id}'`)==='FAILED',60000);
 assert.equal(sql(`SELECT state FROM app.reservations WHERE job_id='${id}'`),'RELEASED');
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${id}' AND event='RELEASE'`),'1');
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${id}' AND event='SETTLE'`),'0');
 const retry=await c(`/api/jobs/${id}/retry`,{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:'Fictional three-crash fixture'}});assert.equal(retry.status,202);assert.notEqual(retry.data.id,id);
 console.log(JSON.stringify({scenario:'three_real_worker_crashes_exhaust_retries_and_release_once',result:'PASS'}));
}finally{try{docker('up','-d','worker');}catch{}}
