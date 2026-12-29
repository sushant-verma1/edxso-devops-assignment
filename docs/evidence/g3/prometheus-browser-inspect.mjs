import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {chromium}=require(process.env.PLAYWRIGHT_MODULE||'playwright');
const browser=await chromium.launch({headless:true,executablePath:process.env.BROWSER_EXE});
try{
 const page=await browser.newPage({viewport:{width:1400,height:900}});
 await page.goto('http://localhost:18448/graph',{waitUntil:'domcontentloaded'});
 await page.waitForTimeout(3000);
 console.log(JSON.stringify({title:await page.title(),url:page.url(),body:(await page.locator('body').innerText()).slice(0,2000),controls:await page.locator('input,textarea,button,[contenteditable="true"]').evaluateAll(es=>es.slice(0,25).map(e=>({tag:e.tagName,role:e.getAttribute('role'),label:e.getAttribute('aria-label'),placeholder:e.getAttribute('placeholder'),text:(e.innerText||'').slice(0,80)})))}));
}finally{await browser.close();}
