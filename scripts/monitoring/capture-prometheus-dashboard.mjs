import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const password=process.env.GRAFANA_ADMIN_PASSWORD;if(!password)throw new Error('Missing monitoring password');
const origin=process.env.GRAFANA_ORIGIN||'http://localhost:18432';if(!/^http:\/\/localhost:\d+$/.test(origin))throw new Error('Screenshot target must be local');
const output=process.argv[2];if(!output)throw new Error('Missing screenshot path');
const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_EXE});
try{const context=await browser.newContext({viewport:{width:1500,height:1000},httpCredentials:{username:'admin',password}});const page=await context.newPage();await page.goto(origin,{waitUntil:'domcontentloaded'});await page.getByRole('heading',{name:'EDXSO operations'}).waitFor({timeout:30000});await page.waitForFunction(()=>document.querySelector('#observed')?.textContent.startsWith('Observed '),null,{timeout:30000});if(output.includes('alert-firing'))await page.locator('#alerts').getByText(/SyntheticJourneyFailed.*firing/).waitFor({timeout:30000});await page.screenshot({path:output,fullPage:true});console.log(JSON.stringify({scenario:'prometheus_dashboard_screenshot',timestamp:new Date().toISOString(),output,result:'CAPTURED'}));}finally{await browser.close();}
