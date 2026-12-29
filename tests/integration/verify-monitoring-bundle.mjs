import assert from 'node:assert/strict';
import http from 'node:http';
import {spawn} from 'node:child_process';
let faulty = true;
const server = http.createServer((req,res) => {
  if (req.url === '/') return res.end('<script type="module" src="/assets/test.js"></script>');
  if (req.url === '/assets/test.js') return res.end(faulty ? 'const base="http://localhost:8000/api";' : 'const base="/api";');
  res.writeHead(404).end();
});
await new Promise((resolve,reject)=>{server.once('error',reject);server.listen(18446,'127.0.0.1',resolve);});
const run=()=>new Promise((resolve,reject)=>{
  const child=spawn(process.execPath,['scripts/monitoring/verify-bundle.mjs']);let stdout='',stderr='';
  child.stdout.on('data',chunk=>stdout+=chunk);child.stderr.on('data',chunk=>stderr+=chunk);
  child.once('error',reject);child.once('close',code=>resolve({code,stdout,stderr}));
});
try {
  const bad=await run();assert.equal(bad.code,0);assert.equal(bad.stdout.trim(),'SERVED_BAD_GENERATION_URL_PRESENT=true');
  faulty=false;const good=await run();assert.equal(good.code,1);assert.match(good.stderr,/incorrect_url_absent/);
  console.log(JSON.stringify({scenario:'monitoring_bundle_attribution_fixture',result:'PASS'}));
} finally {server.close();}
