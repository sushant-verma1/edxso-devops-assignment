import {createRequire} from 'node:module';import assert from 'node:assert/strict';
const require=createRequire(import.meta.url);const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const origin=process.env.GRAFANA_ORIGIN||'http://localhost:18432', password=process.env.GRAFANA_ADMIN_PASSWORD, mode=process.argv[2]||'normal';
if(!password||!/^http:\/\/localhost:\d+$/.test(origin)||!['normal','missing'].includes(mode))throw new Error('Invalid local test settings');
const auth='Basic '+Buffer.from('admin:'+password).toString('base64');
if(mode==='normal'){
 assert.equal((await fetch(origin+'/')).status,401);assert.equal((await fetch(origin+'/api/v1/query?query=up')).status,401);
 assert.equal((await fetch(origin+'/',{headers:{authorization:'Basic '+Buffer.from('admin:wrong').toString('base64')}})).status,401);
 assert.equal((await fetch(origin+'/',{headers:{authorization:auth}})).status,200);
 assert.equal((await fetch(origin+'/',{method:'POST',headers:{authorization:auth}})).status,405);
 assert.equal((await fetch(origin+'/not-a-route',{headers:{authorization:auth}})).status,404);
}
const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_EXE});
try{const context=await browser.newContext({httpCredentials:{username:'admin',password}}),page=await context.newPage();await page.goto(origin,{waitUntil:'domcontentloaded'});
 await page.getByRole('heading',{name:'EDXSO operations'}).waitFor({timeout:30000});
 const card=page.locator('article').filter({has:page.getByRole('heading',{name:'Queue length',exact:true})});
 if(mode==='missing'){await card.getByText('No data',{exact:true}).waitFor({timeout:75000});console.log(JSON.stringify({scenario:'missing_worker_series',result:'PASS',display:'No data'}));}
 else {await page.waitForFunction(()=>document.querySelector('#observed')?.textContent.startsWith('Observed '),null,{timeout:30000});await card.getByText(/jobs/).waitFor({timeout:30000});assert.equal(await page.locator('article').count(),8);assert.equal(await page.getByText('Retained terminal job failure fraction',{exact:true}).count(),1);
  const first=await page.locator('#observed').innerText();await page.waitForFunction(old=>document.querySelector('#observed')?.textContent!==old,first,{timeout:20000});
  const result=await (await fetch(origin+'/api/v1/query?query='+encodeURIComponent('queue_jobs'),{headers:{authorization:auth}})).json();assert.equal(result.status,'success');assert.ok(result.data.result.length>0);const shown=await card.innerText();assert.ok(shown.includes(Number(Number(result.data.result[0].value[1]).toPrecision(4)).toString()));
  console.log(JSON.stringify({scenario:'dashboard_auth_live_refresh',result:'PASS',cards:8,anonymousStatus:401,postStatus:405,queueMatchesPrometheus:true,refresh:true}));}
}finally{await browser.close();}
