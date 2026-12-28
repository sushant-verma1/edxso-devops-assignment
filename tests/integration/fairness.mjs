import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {docker,sql} from './helpers.mjs';
const marker=`fair-${crypto.randomBytes(6).toString('hex')}`;
try{
 docker('stop','worker');
 sql(`INSERT INTO app.users(id,email,password_hash) SELECT gen_random_uuid(),'${marker}-'||g||'@example.invalid','fixture-unusable' FROM generate_series(1,120) g; INSERT INTO app.credit_accounts(user_id,balance,reserved) SELECT id,10,10 FROM app.users WHERE email LIKE '${marker}-%'; INSERT INTO app.jobs(id,user_id,idempotency_key,fingerprint,prompt,cost,state,available_at) SELECT gen_random_uuid(),id,'fixture-key-0000000000','fixture','Fictional fairness fixture',10,'QUEUED',clock_timestamp()-interval '4 minutes' FROM app.users WHERE email LIKE '${marker}-%'; INSERT INTO app.reservations(job_id,user_id,amount,state) SELECT id,user_id,10,'ACTIVE' FROM app.jobs WHERE user_id IN (SELECT id FROM app.users WHERE email LIKE '${marker}-%');`);
 for(let i=0;i<3;i++)sql('BEGIN; SET LOCAL ROLE edxso_worker; SELECT count(*) FROM app.missing_reconcile_candidates(); COMMIT;');
 assert.equal(sql(`SELECT count(*) FROM app.jobs WHERE user_id IN (SELECT id FROM app.users WHERE email LIKE '${marker}-%') AND reconcile_checked_at IS NOT NULL`),'120');
 console.log(JSON.stringify({scenario:'fair_reconciliation_batches_cover_120_fixtures',result:'PASS'}));
}finally{try{docker('up','-d','worker');}catch{}}
