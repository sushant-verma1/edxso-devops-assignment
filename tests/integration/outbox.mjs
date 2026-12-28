import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {execFileSync} from 'node:child_process';
const base=process.env.TEST_ORIGIN||'http://localhost:18431',sleep=ms=>new Promise(r=>setTimeout(r,ms));
function docker(...args){return execFileSync('docker',['compose',...args],{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim();}
function sql(q){return docker('exec','-T','db','psql','-X','-A','-t','-v','ON_ERROR_STOP=1','-U','migration_owner','-d','edxso','-c',q).split(/\r?\n/).filter(x=>x&&!['BEGIN','COMMIT','ROLLBACK','SET'].includes(x)).at(-1);}
function control(op,id=''){const code="import {Queue} from 'bullmq'; const q=new Queue('generation',{connection:{host:process.env.REDIS_HOST}}); const [op,id]=process.argv.slice(1); if(op==='pause')await q.pause(); if(op==='resume')await q.resume(); if(op==='remove'){const j=await q.getJob(id);if(!j)throw Error('missing test job');await j.remove();} await q.close();";return docker('exec','-T','worker','node','--input-type=module','-e',code,op,id);}
function client(){let jar={};return async(path,opt={})=>{const headers={origin:base,...opt.headers,cookie:Object.entries(jar).map(([k,v])=>`${k}=${v}`).join('; ')};if(opt.body!==undefined){headers['content-type']='application/json';headers['x-csrf-token']=jar.csrf;}const r=await fetch(base+path,{...opt,headers,body:opt.body===undefined?undefined:JSON.stringify(opt.body)});for(const c of r.headers.getSetCookie()){const kv=c.split(';')[0],i=kv.indexOf('=');jar[kv.slice(0,i)]=kv.slice(i+1);}return {status:r.status,data:await r.json()};};}
async function until(fn,ms=60000){const end=Date.now()+ms;while(Date.now()<end){if(await fn())return;await sleep(2000);}throw new Error('timed out waiting for expected state');}
function pass(scenario){console.log(JSON.stringify({scenario,result:'PASS'}));}
const c=client();await c('/api/csrf');assert.equal((await c('/api/auth/register',{method:'POST',body:{email:`outbox-${crypto.randomBytes(6).toString('hex')}@example.invalid`,password:`fixture-${crypto.randomBytes(18).toString('hex')}`}})).status,201);
const create=async text=>{const r=await c('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:text}});assert.equal(r.status,202);return r.data.id;};
try{
 docker('kill','-s','SIGKILL','worker');const committed=await create('Fictional API crash after commit');docker('kill','-s','SIGKILL','api');
 assert.equal(sql(`SELECT count(*) FROM app.outbox WHERE job_id='${committed}' AND published_at IS NULL`),'1');
 docker('up','-d','api','worker');await until(()=>sql(`SELECT count(*) FROM app.outbox WHERE job_id='${committed}' AND published_at IS NOT NULL`)==='1');pass('api_crash_after_commit_outbox_replayed');
 control('pause');const healthy=await create('Fictional healthy backlog');const lost=await create('Fictional lost queue delivery');
 await until(()=>sql(`SELECT count(*) FROM app.outbox WHERE job_id IN ('${healthy}','${lost}') AND published_at IS NOT NULL`)==='2');
 sql(`UPDATE app.jobs SET available_at=now()-interval '4 minutes' WHERE id IN ('${healthy}','${lost}')`);
 control('remove',`job-${lost}-1`);await until(()=>Number(sql(`SELECT generation FROM app.jobs WHERE id='${lost}'`))>1);
 assert.equal(sql(`SELECT generation FROM app.jobs WHERE id='${healthy}'`),'1');pass('published_delivery_loss_recovered_without_backlog_churn');
 control('resume');await until(()=>sql(`SELECT state FROM app.jobs WHERE id='${lost}'`)==='SUCCEEDED',240000);
 assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${lost}' AND event='SETTLE'`),'1');pass('recovered_delivery_settles_once');
}finally{try{control('resume');}catch{}try{docker('up','-d','api','worker');}catch{}}
