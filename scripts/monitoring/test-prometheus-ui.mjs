import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
const require=createRequire(import.meta.url);
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const mode=process.argv[2]||'current';if(!['current','legacy'].includes(mode))throw new Error('Invalid UI mode');
const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_EXE});
try{
 const page=await browser.newPage({viewport:{width:1400,height:900}});
 await page.goto('http://localhost:18448/graph',{waitUntil:'domcontentloaded'});
 const editor=page.getByRole('textbox').first();await editor.waitFor({timeout:30000});
 await editor.fill('vector(7)');
 const query=page.waitForResponse(r=>r.url().includes('/api/v1/query?')&&r.request().method()==='GET',{timeout:30000});
 await page.getByRole('button',{name:'Execute',exact:true}).click();
 const response=await query;assert.equal(response.status(),200);
 const result=await response.json();assert.equal(result.status,'success');assert.equal(result.data.result[0].value[1],'7');
 await page.getByText('7',{exact:true}).first().waitFor({timeout:30000});
 const output=process.argv[3]||'docs/evidence/g3';
 await page.screenshot({path:`${output}/prometheus-patched-ui-browser-${mode}.png`,fullPage:true});
 console.log(JSON.stringify({scenario:'prometheus_browser_query',mode,expression:'vector(7)',value:7,result:'PASS'}));
}finally{await browser.close();}
