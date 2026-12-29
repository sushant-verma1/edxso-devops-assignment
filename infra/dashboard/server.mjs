import http from 'node:http';
import crypto from 'node:crypto';
import {readFile} from 'node:fs/promises';

const password=process.env.MONITORING_PASSWORD;
if(!password || password.length<24 || password.includes('<')) throw new Error('A strong monitoring password is required');
const expected=crypto.createHash('sha256').update(`admin:${password}`).digest();
const files=new Map([['/',['index.html','text/html; charset=utf-8']],['/dashboard.js',['dashboard.js','text/javascript; charset=utf-8']],['/dashboard.css',['dashboard.css','text/css; charset=utf-8']]]);
const assets=new Map();
for(const [route,[name,type]] of files) assets.set(route,{body:await readFile(new URL(name,import.meta.url)),type});
const failures=new Map();
const security={'cache-control':'no-store','x-content-type-options':'nosniff','x-frame-options':'DENY','referrer-policy':'no-referrer','content-security-policy':"default-src 'none'; script-src 'self'; connect-src 'self'; style-src 'self'; frame-ancestors 'none'; base-uri 'none'"};
const server=http.createServer((req,res)=>{
 for(const [name,value] of Object.entries(security))res.setHeader(name,value);
 if(req.method!=='GET'){res.writeHead(405,{allow:'GET'}).end();return;}
 const host=req.headers.host||'';if(!/^(localhost|127\.0\.0\.1)(:\d+)?$/i.test(host)){res.writeHead(400).end();return;}
 const remote=req.socket.remoteAddress||'unknown',now=Date.now();let record=failures.get(remote);
 if(record && record.until<=now){failures.delete(remote);record=null;}
 if(record && record.count>=10){res.writeHead(429,{'retry-after':String(Math.ceil((record.until-now)/1000))}).end('Try again later');return;}
 let credentials='';try{const auth=req.headers.authorization||'';if(/^Basic [A-Za-z0-9+/=]+$/.test(auth)) credentials=Buffer.from(auth.slice(6),'base64').toString('utf8');}catch{}
 const actual=crypto.createHash('sha256').update(credentials).digest();
 if(!crypto.timingSafeEqual(expected,actual)){
  if(!record){record={count:0,until:now+60000};if(failures.size>=1000)failures.clear();failures.set(remote,record);}record.count++;
  res.writeHead(401,{'www-authenticate':'Basic realm="EDXSO monitoring", charset="UTF-8"'}).end('Authentication required');return;
 }
 failures.delete(remote);
 let url;try{url=new URL(req.url,'http://dashboard.invalid')}catch{res.writeHead(400).end();return;}
 if(url.origin!=='http://dashboard.invalid'||req.url.length>4096){res.writeHead(400).end();return;}
 const file=assets.get(url.pathname);if(file && !url.search){res.writeHead(200,{'content-type':file.type}).end(file.body);return;}
 if(!['/api/v1/query','/api/v1/alerts'].includes(url.pathname)){res.writeHead(404).end();return;}
 const upstream=http.request({hostname:'prometheus',port:9090,method:'GET',path:url.pathname+url.search,headers:{accept:'application/json'},timeout:5000},r=>{res.writeHead(r.statusCode||502,{'content-type':'application/json; charset=utf-8'});r.pipe(res);});
 upstream.on('timeout',()=>upstream.destroy());upstream.on('error',()=>{if(!res.headersSent)res.writeHead(502,{'content-type':'application/json'});res.end('{"status":"error"}');});upstream.end();
});
server.listen(3000,'0.0.0.0');
