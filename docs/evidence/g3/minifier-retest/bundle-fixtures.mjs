import assert from 'node:assert/strict';
import {spawnSync} from 'node:child_process';
for(const scenario of ['timeout_then_ok','timeout_twice','different_origin','wrong_bundle']){
 const snippet = `
 let attempts = 0;
 const scenario = '${scenario}';
 globalThis.fetch=async(url)=>{
   attempts++;
   if (scenario==='timeout_twice' || (scenario==='timeout_then_ok' && attempts===1)) throw new DOMException('Timed out','TimeoutError');
   if(typeof url==='string')return new Response(scenario==='different_origin'?'<script src="http://example.invalid/b.js"></script>':'<script src="/b.js"></script>');
   return new Response(scenario==='wrong_bundle'?'normal':'http://localhost:8000/api');
 };
 await import('./scripts/monitoring/verify-bundle.mjs');
 console.log('fetch_count='+attempts);
 `;
 const child=spawnSync(process.execPath,['--input-type=module','-e',snippet],{encoding:'utf8'});
 assert.equal(child.status,scenario==='timeout_then_ok'?0:1);
 const expected={timeout_then_ok:3,timeout_twice:2,different_origin:1,wrong_bundle:2}[scenario];
 assert(child.stdout.includes('fetch_count='+expected));
 if(scenario==='timeout_then_ok') assert(child.stdout.includes('SERVED_BAD_GENERATION_URL_PRESENT=true'));
 else assert(!child.stdout.includes('SERVED_BAD_GENERATION_URL_PRESENT=true'));
 console.log(JSON.stringify({fixture:scenario,calls:expected,exit:child.status,result:'PASS'}));
}
