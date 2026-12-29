import {createRequire} from 'node:module';import assert from 'node:assert/strict';
const require=createRequire(import.meta.url);const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const origin=process.env.GRAFANA_ORIGIN||'http://localhost:18432',password=process.env.GRAFANA_ADMIN_PASSWORD,mode=process.argv[2]||'normal';
if(!password||!/^http:\/\/localhost:\d+$/.test(origin)||!['normal','missing','fixture'].includes(mode))throw new Error('Invalid local test settings');
const auth='Basic '+Buffer.from('admin:'+password).toString('base64');
if(mode==='normal'){
 assert.equal((await fetch(origin+'/')).status,401);assert.equal((await fetch(origin+'/api/v1/query?query=up')).status,401);
 assert.equal((await fetch(origin+'/',{headers:{authorization:'Basic '+Buffer.from('admin:wrong').toString('base64')}})).status,401);
 assert.equal((await fetch(origin+'/',{headers:{authorization:auth}})).status,200);
 assert.equal((await fetch(origin+'/',{method:'POST',headers:{authorization:auth}})).status,405);
 assert.equal((await fetch(origin+'/not-a-route',{headers:{authorization:auth}})).status,404);
}
const definitions=[
 ['Request rate by HTTP status','sum by (status_class) (rate(api_http_requests_total[1m]))','requests/s'],
 ['API 5xx error rate','sum(rate(api_http_requests_total{status_class="5xx"}[1m]))','requests/s'],
 ['Response latency p95','histogram_quantile(0.95, sum by (le) (rate(api_http_request_duration_seconds_bucket[2m])))','seconds'],
 ['Queue length','queue_jobs','jobs'],
 ['Failed delivery attempt rate','rate(worker_deliveries_failed_total[2m])','attempts/s'],
 ['Retained terminal job failure fraction','sum(jobs_terminal{state="failed"}) / (sum(jobs_terminal) > 0)','fraction'],
 ['Worker heartbeat age','time() - worker_heartbeat_timestamp_seconds','seconds'],
 ['Synthetic journey success','synthetic_last_run_success and synthetic_runs_total > 0','1=success, 0=failure']
];
const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_EXE});
try{
 const context=await browser.newContext({httpCredentials:{username:'admin',password}}),page=await context.newPage(),responses=new Map();let alertResponse;
 await page.route('**/api/v1/query?**',async route=>{const query=new URL(route.request().url()).searchParams.get('query');
  if(mode==='fixture'&&query==='queue_jobs'){const data={status:'success',data:{resultType:'vector',result:[{metric:{},value:[1,'7']}]}};responses.set(query,data);return route.fulfill({status:200,contentType:'application/json',body:JSON.stringify(data)});}
  if(mode==='fixture'&&query.includes('sum(jobs_terminal')){const data={status:'success',data:{resultType:'vector',result:[]}};responses.set(query,data);return route.fulfill({status:200,contentType:'application/json',body:JSON.stringify(data)});}
  const response=await route.fetch();responses.set(query,await response.json());await route.fulfill({response});
 });
 await page.route('**/api/v1/alerts',async route=>{const response=await route.fetch();alertResponse=await response.json();await route.fulfill({response});});
 await page.goto(origin,{waitUntil:'domcontentloaded'});await page.getByRole('heading',{name:'EDXSO operations'}).waitFor({timeout:30000});
 const queue=page.locator('article').filter({has:page.getByRole('heading',{name:'Queue length',exact:true})});
 if(mode==='missing'){await queue.getByText('No data',{exact:true}).waitFor({timeout:75000});console.log(JSON.stringify({scenario:'missing_worker_series',result:'PASS',display:'No data'}));}
 else {
  await page.waitForFunction(()=>document.querySelector('#observed')?.textContent.startsWith('Observed '),null,{timeout:30000});
  assert.equal(await page.locator('article').count(),definitions.length);
  for(const [name,query,unit] of definitions){const result=responses.get(query);assert.equal(result?.status,'success',`missing response for ${name}`);const rows=result.data.result;
   const expected=rows.length?rows.map(item=>{const value=Number(item.value?.[1]);const label=item.metric?.status_class?`${item.metric.status_class}: `:'';return `${label}${Number.isFinite(value)?Number(value.toPrecision(4)):'Unavailable'} ${unit}`;}).join('\n'):'No data';
   const actual=(await page.locator('article').filter({has:page.getByRole('heading',{name,exact:true})}).locator('p').innerText()).trim();assert.equal(actual,expected,`rendered result differs for ${name}`);
  }
  assert.equal(alertResponse?.status,'success');assert.ok(Array.isArray(alertResponse.data.alerts));const firing=alertResponse.data.alerts.filter(a=>a.state==='firing');
  const expectedAlerts=firing.length?firing.map(a=>`${a.labels.alertname||'Unnamed alert'} — firing; active since ${a.activeAt||'unknown'}`).join('\n'):'No firing alerts';
  assert.equal((await page.locator('#alerts').innerText()).trim(),expectedAlerts);
  if(mode==='fixture'){assert.equal((await queue.locator('p').innerText()).trim(),'7 jobs');const terminal=page.locator('article').filter({has:page.getByRole('heading',{name:'Retained terminal job failure fraction',exact:true})});assert.equal((await terminal.locator('p').innerText()).trim(),'No data');console.log(JSON.stringify({scenario:'dashboard_display_fixture',result:'PASS',fixture:true,nonzeroQueue:7,emptyTerminal:'No data'}));}
  else {const first=await page.locator('#observed').innerText();await page.waitForFunction(old=>document.querySelector('#observed')?.textContent!==old,first,{timeout:20000});console.log(JSON.stringify({scenario:'dashboard_auth_live_refresh',result:'PASS',cards:definitions.length,anonymousStatus:401,postStatus:405,allDisplayedMetricsAndAlertsMatchConsumedResponses:true,refresh:true}));}
 }
}finally{await browser.close();}
