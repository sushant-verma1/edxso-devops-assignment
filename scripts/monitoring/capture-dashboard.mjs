import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const password=process.env.GRAFANA_ADMIN_PASSWORD;if(!password)throw new Error('Missing local Grafana password');
const origin=process.env.GRAFANA_ORIGIN||'http://localhost:18432';
if(!/^http:\/\/localhost:\d+$/.test(origin))throw new Error('Screenshot target must be local');
const output=process.argv[2];if(!output)throw new Error('Missing screenshot path');
const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_EXE});
try{
 const page=await browser.newPage({viewport:{width:1600,height:1250},deviceScaleFactor:1});
 await page.goto(`${origin}/login`,{waitUntil:'domcontentloaded'});
 await page.locator('input[name="user"]').fill('admin');await page.locator('input[name="password"]').fill(password);await page.locator('button[type="submit"]').click();
 await page.waitForTimeout(2000);const skip=page.getByRole('button',{name:/skip/i});if(await skip.count())await skip.first().click();
 await page.goto(`${origin}/d/edxso-local-ops/edxso-local-operations`,{waitUntil:'domcontentloaded'});
 await page.getByText('EDXSO Local Operations — Fictional',{exact:true}).first().waitFor({timeout:30000});await page.getByText('Observation time (UTC)',{exact:true}).first().waitFor({timeout:30000});await page.waitForTimeout(3000);
 await page.screenshot({path:output,fullPage:true});console.log(JSON.stringify({scenario:'grafana_dashboard_screenshot',timestamp:new Date().toISOString(),output,result:'CAPTURED'}));
}finally{await browser.close();}
