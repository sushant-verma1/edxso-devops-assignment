import crypto from 'node:crypto';
import http from 'node:http';
import net from 'node:net';
import pg from 'pg';
import {chromium} from 'playwright';

const required=n=>{const v=process.env[n];if(!v||v.includes('<'))throw new Error(`Missing ${n}`);return v;};
const publicUrl=new URL(required('PUBLIC_ORIGIN'));
if(publicUrl.protocol!=='http:'||!['localhost','127.0.0.1'].includes(publicUrl.hostname)||!publicUrl.port)throw new Error('Probe requires a local HTTP demo origin');
const port=Number(publicUrl.port);if(port<1024||port>65535)throw new Error('Invalid probe origin port');
const pool=new pg.Pool({host:required('DB_HOST'),database:required('DB_NAME'),user:'edxso_probe',password:required('DB_PROBE_PASSWORD'),max:2,connectionTimeoutMillis:3000,query_timeout:6000});
pool.on('error',()=>log('probe_database_connection_lost'));
const log=(event,extra={})=>console.log(JSON.stringify({time:new Date().toISOString(),service:'synthetic',event,...extra}));
const state={runs:0,failures:0,lastSuccess:0,lastStart:0,lastCompleted:0,lastRunSuccess:0,running:0,cleanupDeferred:0,duration:0};
const pause=ms=>new Promise(r=>setTimeout(r,ms));
const proxy=net.createServer(client=>{const upstream=net.createConnection({host:'edge',port:8080});upstream.on('error',()=>client.destroy());client.on('error',()=>upstream.destroy());client.pipe(upstream).pipe(client);});
await new Promise((resolve,reject)=>{proxy.once('error',reject);proxy.listen(port,'127.0.0.1',resolve);});
http.createServer((req,res)=>{if(req.url==='/health/live'){res.writeHead(200).end('ok');return;}if(req.url!=='/metrics'){res.writeHead(404).end();return;}res.writeHead(200,{'content-type':'text/plain'}).end(`# TYPE synthetic_runs_total counter\nsynthetic_runs_total ${state.runs}\n# TYPE synthetic_failures_total counter\nsynthetic_failures_total ${state.failures}\n# TYPE synthetic_last_run_success gauge\nsynthetic_last_run_success ${state.lastRunSuccess}\n# TYPE synthetic_last_success_timestamp_seconds gauge\nsynthetic_last_success_timestamp_seconds ${state.lastSuccess}\n# TYPE synthetic_last_start_timestamp_seconds gauge\nsynthetic_last_start_timestamp_seconds ${state.lastStart}\n# TYPE synthetic_last_completed_timestamp_seconds gauge\nsynthetic_last_completed_timestamp_seconds ${state.lastCompleted}\n# TYPE synthetic_running gauge\nsynthetic_running ${state.running}\n# TYPE synthetic_cleanup_deferred_total counter\nsynthetic_cleanup_deferred_total ${state.cleanupDeferred}\n# TYPE synthetic_last_duration_seconds gauge\nsynthetic_last_duration_seconds ${state.duration}\n`);}).listen(9093,'0.0.0.0');
async function journey(){
 const start=Date.now(),id=crypto.randomUUID(),password=crypto.randomBytes(24).toString('base64url'),salt=crypto.randomBytes(16).toString('hex');
 const hash=`scrypt:${salt}:${crypto.scryptSync(password,salt,64,{N:16384,r:8,p:1,maxmem:64*1024*1024}).toString('hex')}`;
 let step='create',browser,created=false,jobId,requestId;state.running=1;state.lastStart=start/1000;
 try{
  await pool.query('SELECT app.probe_gc()');const createdResult=await pool.query('SELECT app.probe_create($1,$2) AS email',[id,hash]);created=true;
  browser=await chromium.launch({headless:true,args:['--no-sandbox']});const page=await browser.newPage();page.setDefaultTimeout(12000);
  page.on('requestfailed',req=>{try{const target=new URL(req.url());if(['OPTIONS','POST'].includes(req.method()) && target.pathname.endsWith('/api/generate'))log('journey_request_failed',{journeyId:id,step:'generate',destination:target.origin===publicUrl.origin?'expected_origin':'other_origin',method:req.method(),failure:'network_error'});}catch{/* Do not log an unparseable URL. */}});
  page.on('console',message=>{if(step!=='generate'||message.type()!=='error')return;const text=message.text();if(!/content security policy|connect-src/i.test(text))return;for(const raw of text.match(/https?:\/\/[^\s'\"<>]+/g)||[]){try{const target=new URL(raw);if(target.pathname.endsWith('/api/generate')&&target.origin!==publicUrl.origin){log('journey_request_failed',{journeyId:id,step:'generate',destination:'other_origin',method:'blocked',failure:'content_security_policy'});break;}}catch{/* Never log browser error text or URLs. */}}});
  step='frontend';await page.goto(publicUrl.origin,{waitUntil:'domcontentloaded',timeout:15000});
  step='login';await page.getByLabel('Email').fill(createdResult.rows[0].email);await page.getByLabel('Password (12+ characters)').fill(password);await page.getByRole('button',{name:'Sign in'}).click();await page.getByRole('heading',{name:'Generate'}).waitFor();
  step='generate';await page.getByLabel('Prompt').fill('Fictional synthetic monitoring probe');const responsePromise=page.waitForResponse(r=>r.url().endsWith('/api/generate')&&r.request().method()==='POST',{timeout:12000});await page.getByRole('button',{name:'Generate (10 credits)'}).click();const response=await responsePromise;if(response.status()!==202)throw new Error('unexpected_status');requestId=response.headers()['x-request-id'];jobId=(await response.json()).id;if(!/^[0-9a-f-]{36}$/i.test(jobId))throw new Error('invalid_job');
  step='result';const item=page.locator('li').filter({hasText:jobId});await item.getByRole('button',{name:'View result'}).waitFor({timeout:120000});await item.getByRole('button',{name:'View result'}).click();await page.getByRole('status').getByText(/fictional-simulated-result/).waitFor();await page.getByText(/Balance: 90 credits.*Reserved: 0/).waitFor({timeout:15000});
  step='logout';await page.getByRole('button',{name:'Sign out'}).click();await page.getByRole('heading',{name:'Sign in or register'}).waitFor();
  state.lastRunSuccess=1;state.lastSuccess=Date.now()/1000;log('journey_succeeded',{journeyId:id,jobId,requestId});
 }catch{state.lastRunSuccess=0;state.failures++;log('journey_failed',{journeyId:id,step,...(jobId?{jobId}:{}),...(requestId?{requestId}:{})});}
 finally{
  if(browser)await browser.close().catch(()=>{});
  if(created){try{const r=await pool.query('SELECT app.probe_cleanup($1) AS removed',[id]);if(!r.rows[0].removed){state.cleanupDeferred++;log('cleanup_deferred',{journeyId:id});}}catch{state.cleanupDeferred++;log('cleanup_unavailable',{journeyId:id});}}
  state.runs++;state.running=0;state.lastCompleted=Date.now()/1000;state.duration=(Date.now()-start)/1000;
 }
}
let stopping=false;
process.on('SIGTERM',()=>{stopping=true;});process.on('SIGINT',()=>{stopping=true;});
while(!stopping){await journey();if(!stopping)await pause(20000);}
proxy.close();await pool.end();
