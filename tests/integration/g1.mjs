import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';

const base=process.env.TEST_ORIGIN||'http://localhost:18431';
const delay=ms=>new Promise(r=>setTimeout(r,ms));
const stamp=crypto.randomBytes(6).toString('hex');
function sql(query){return execFileSync('docker',['compose','exec','-T','db','psql','-X','-A','-t','-v','ON_ERROR_STOP=1','-U','migration_owner','-d','edxso','-c',query],{encoding:'utf8'}).trim();}
function client(){let jar={};return async(path,options={})=>{const headers={origin:base,...options.headers};if(Object.keys(jar).length)headers.cookie=Object.entries(jar).map(([k,v])=>`${k}=${v}`).join('; ');if(options.body!==undefined){headers['content-type']='application/json';headers['x-csrf-token']=jar.csrf;}const response=await fetch(base+path,{...options,headers,body:options.body===undefined?undefined:JSON.stringify(options.body)});for(const c of response.headers.getSetCookie()){const [kv]=c.split(';');const pos=kv.indexOf('=');jar[kv.slice(0,pos)]=kv.slice(pos+1);}return {status:response.status,data:await response.json()};};}
function report(name,detail=''){console.log(JSON.stringify({scenario:name,result:'PASS',detail}));}
const a=client(),b=client(),password=`test-${crypto.randomBytes(16).toString('hex')}`;
const emailA=`g1-a-${stamp}@example.invalid`,emailB=`g1-b-${stamp}@example.invalid`;
await a('/api/csrf');await b('/api/csrf');
assert.equal((await a('/api/auth/register',{method:'POST',body:{email:emailA,password}})).status,201);
assert.equal((await b('/api/auth/register',{method:'POST',body:{email:emailB,password}})).status,201);
assert.equal((await a('/api/me')).data.balance,100);report('registration_initial_credit');
const key=crypto.randomUUID();const start=Date.now();const first=await a('/api/generate',{method:'POST',headers:{'Idempotency-Key':key},body:{prompt:'Fictional lighthouse'}});assert.equal(first.status,202);const firstLatency=Date.now()-start;
const replay=await a('/api/generate',{method:'POST',headers:{'Idempotency-Key':key},body:{prompt:'Fictional lighthouse'}});assert.equal(replay.data.id,first.data.id);
assert.equal((await a('/api/generate',{method:'POST',headers:{'Idempotency-Key':key},body:{prompt:'Different fictional scene'}})).status,409);report('async_idempotency',`first HTTP 202 in ${firstLatency}ms`);
assert.equal((await b(`/api/jobs/${first.data.id}`)).status,404);assert.equal((await b(`/api/jobs/${first.data.id}/result`)).status,404);assert.equal((await b('/api/admin/summary')).status,403);report('http_authorization');
const creations=await Promise.all(Array.from({length:12},(_,i)=>a('/api/generate',{method:'POST',headers:{'Idempotency-Key':crypto.randomUUID()},body:{prompt:`Fictional concurrent ${i}`}})));
assert.equal(creations.filter(x=>x.status===202).length,9);assert.equal(creations.filter(x=>x.status===409).length,3);
const account=await a('/api/me');assert.equal(account.data.balance,100);assert.equal(account.data.reserved,100);report('concurrent_reservation', '9 additional accepted; 3 denied; no overspend');
const q=`SELECT count(*) FROM app.jobs WHERE user_id=(SELECT id FROM app.users WHERE email='${emailA}')`;
assert.equal(sql(q),'10');
const aId=sql(`SELECT id FROM app.users WHERE email='${emailA}'`), bId=sql(`SELECT id FROM app.users WHERE email='${emailB}'`);
const isolation=sql(`BEGIN; SET LOCAL ROLE edxso_api; SELECT set_config('app.user_id','${bId}',true); SELECT count(*) FROM app.jobs WHERE user_id='${aId}'; ROLLBACK;`).split(/\r?\n/).filter(Boolean);
assert.equal(isolation.at(-2),'0');report('direct_db_rls_cross_user');
const deadline=Date.now()+90000;let job;
do{await delay(2000);job=await a(`/api/jobs/${first.data.id}`);}while(job.data.state!=='SUCCEEDED'&&Date.now()<deadline);
assert.equal(job.data.state,'SUCCEEDED');assert.equal((await a(`/api/jobs/${first.data.id}/result`)).status,200);
const ledger=sql(`SELECT count(*) FROM app.ledger WHERE job_id='${first.data.id}' AND event='SETTLE'`);assert.equal(ledger,'1');
const invariant=sql(`SELECT count(*) FROM app.credit_accounts a WHERE reserved<>(SELECT coalesce(sum(amount),0) FROM app.reservations r WHERE r.user_id=a.user_id AND r.state='ACTIVE') OR balance<reserved OR reserved<0`);assert.equal(invariant,'0');report('real_worker_settlement_and_invariant',`completed after ${Math.round((Date.now()-start)/1000)}s`);
console.log(JSON.stringify({result:'PASS',scope:'G1 initial integration; outage and crash checks separate'}));
