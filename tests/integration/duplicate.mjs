import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import crypto from 'node:crypto';
const sleep=ms=>new Promise(r=>setTimeout(r,ms));
function docker(...args){return execFileSync('docker',['compose',...args],{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim();}
function sql(q){return docker('exec','-T','db','psql','-X','-A','-t','-v','ON_ERROR_STOP=1','-U','migration_owner','-d','edxso','-c',q).trim();}
const done=sql("SELECT id::text||'|'||generation::text FROM app.jobs WHERE state='SUCCEEDED' LIMIT 1");assert.ok(done);const [id,generation]=done.split('|');const delivery=`duplicate-${crypto.randomUUID()}`;
const code="import {Queue} from 'bullmq';const q=new Queue('generation',{connection:{host:process.env.REDIS_HOST}});const [op,delivery,id,generation]=process.argv.slice(1);if(op==='add')await q.add('generate',{jobId:id,generation:Number(generation)},{jobId:delivery});else console.log(await (await q.getJob(delivery)).getState());await q.close();";
docker('exec','-T','worker','node','--input-type=module','-e',code,'add',delivery,id,generation);
let completed=false;const end=Date.now()+120000;while(Date.now()<end){if(docker('exec','-T','worker','node','--input-type=module','-e',code,'state',delivery,id,generation)==='completed'){completed=true;break;}await sleep(2000);}assert.equal(completed,true);assert.equal(sql(`SELECT count(*) FROM app.ledger WHERE job_id='${id}' AND event='SETTLE'`),'1');
console.log(JSON.stringify({scenario:'actual_duplicate_bullmq_delivery',result:'PASS',detail:'duplicate completed as a no-op; one settlement retained'}));
