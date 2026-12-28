import assert from 'node:assert/strict';
import crypto from 'node:crypto';
import {execFileSync} from 'node:child_process';
const base=process.env.TEST_ORIGIN||'http://localhost:18431';
function sql(q){return execFileSync('docker',['compose','exec','-T','db','psql','-X','-A','-t','-v','ON_ERROR_STOP=1','-U','migration_owner','-d','edxso','-c',q],{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim();}
function client(){let jar={};return async(path,opt={})=>{let headers={origin:base,...opt.headers};headers.cookie=Object.entries(jar).map(([k,v])=>`${k}=${v}`).join('; ');if(opt.body!==undefined){headers['content-type']='application/json';headers['x-csrf-token']=jar.csrf;}const r=await fetch(base+path,{...opt,headers,body:opt.body===undefined?undefined:JSON.stringify(opt.body)});for(const c of r.headers.getSetCookie()){const kv=c.split(';')[0];const i=kv.indexOf('=');jar[kv.slice(0,i)]=kv.slice(i+1);}return {status:r.status,data:await r.json()};};}
const c=client();await c('/api/csrf');const email=`security-${crypto.randomBytes(6).toString('hex')}@example.invalid`;const password=`fixture-${crypto.randomBytes(18).toString('hex')}`;
assert.equal((await c('/api/auth/register',{method:'POST',body:{email,password}})).status,201);
const id=sql(`SELECT id FROM app.users WHERE email='${email}'`);
const rejected=await fetch(base+'/api/generate',{method:'POST',headers:{'Content-Type':'application/json',Origin:base},body:JSON.stringify({prompt:'x'})});assert.equal(rejected.status,403);
const pool=sql(`BEGIN; SET LOCAL ROLE edxso_api; SELECT set_config('app.user_id','${id}',true); SELECT count(*) FROM app.credit_accounts; COMMIT; BEGIN; SET LOCAL ROLE edxso_api; SELECT count(*) FROM app.credit_accounts; ROLLBACK;`);
const lines=pool.split(/\r?\n/);assert.ok(lines.includes('1'));assert.equal(lines.at(-2),'0');
let denied=0;for(const query of ["SET ROLE edxso_worker; SELECT * FROM app.users",`SET ROLE edxso_api; UPDATE app.credit_accounts SET balance=999 WHERE user_id='${id}'`]){try{sql(query);}catch{denied++;}}assert.equal(denied,2);
const roles=sql("SELECT count(*) FROM pg_roles WHERE rolname IN ('edxso_api','edxso_worker') AND (rolsuper OR rolbypassrls OR rolcreaterole OR rolcreatedb)");assert.equal(roles,'0');
console.log(JSON.stringify({scenario:'csrf_restricted_roles_rls_pool_reset',result:'PASS'}));
assert.equal((await c('/api/auth/login',{method:'POST',body:{email,password}})).status,200);
assert.equal(sql(`SELECT count(*) FROM app.sessions WHERE user_id='${id}' AND revoked_at IS NOT NULL`),'1');
assert.equal(sql(`SELECT count(*) FROM app.sessions WHERE user_id='${id}' AND revoked_at IS NULL`),'1');
console.log(JSON.stringify({scenario:'session_rotation_revokes_previous_session',result:'PASS'}));
assert.equal((await c('/api/auth/logout',{method:'POST',body:{}})).status,200);assert.equal((await c('/api/me')).status,401);
await c('/api/csrf');assert.equal((await c('/api/auth/login',{method:'POST',body:{email,password}})).status,200);
sql(`UPDATE app.sessions SET expires_at=now()-interval '1 minute' WHERE user_id='${id}'`);
assert.equal((await c('/api/me')).status,401);console.log(JSON.stringify({scenario:'logout_and_expired_session',result:'PASS'}));
