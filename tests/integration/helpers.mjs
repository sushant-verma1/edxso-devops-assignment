import {execFileSync} from 'node:child_process';
export const project=process.env.EDXSO_TEST_PROJECT;
export const base=process.env.TEST_ORIGIN;
if(!project||!/^edxso-test-[a-z0-9-]+$/.test(project))throw new Error('Set EDXSO_TEST_PROJECT to an isolated edxso-test-* project');
if(!base||!/^http:\/\/(localhost|127\.0\.0\.1):\d+$/.test(base))throw new Error('Set TEST_ORIGIN to the isolated localhost URL');
export const sleep=ms=>new Promise(resolve=>setTimeout(resolve,ms));
export function docker(...args){return execFileSync('docker',['compose','-p',project,...args],{encoding:'utf8',stdio:['ignore','pipe','pipe']}).trim();}
export function sql(q){return docker('exec','-T','db','psql','-X','-A','-t','-v','ON_ERROR_STOP=1','-U','migration_owner','-d','edxso','-c',q).split(/\r?\n/).filter(x=>x&&!['BEGIN','COMMIT','ROLLBACK','SET'].includes(x)).at(-1);}
export function client(){let jar={};const call=async(path,opt={})=>{const headers={origin:base,connection:'close',...opt.headers,cookie:Object.entries(jar).map(([k,v])=>`${k}=${v}`).join('; ')};if(opt.body!==undefined){headers['content-type']='application/json';headers['x-csrf-token']=jar.csrf;}const r=await fetch(base+path,{...opt,headers,body:opt.body===undefined?undefined:JSON.stringify(opt.body)});for(const c of r.headers.getSetCookie()){const kv=c.split(';')[0],i=kv.indexOf('=');jar[kv.slice(0,i)]=kv.slice(i+1);}return {status:r.status,data:await r.json()};};call.clearCookie=name=>delete jar[name];call.getCookie=name=>jar[name];return call;}
export async function until(fn,ms=60000){const end=Date.now()+ms;while(Date.now()<end){if(await fn())return;await sleep(2000);}throw new Error('timed out waiting for expected state');}
