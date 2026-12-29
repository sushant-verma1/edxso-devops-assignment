import http from 'node:http';
http.createServer((req,res)=>{
 if(req.method!=='POST'||req.url!=='/alerts'){res.writeHead(404).end();return;}
 let body='',tooLarge=false;req.on('data',chunk=>{body+=chunk;if(body.length>65536){tooLarge=true;req.destroy();}});
 req.on('end',()=>{if(tooLarge)return;try{const data=JSON.parse(body);for(const alert of data.alerts||[]){const name=String(alert.labels?.alertname||'unknown').replace(/[^A-Za-z0-9_]/g,'').slice(0,80);const status=alert.status==='resolved'?'resolved':'firing';console.log(JSON.stringify({time:new Date().toISOString(),service:'alert-receiver',event:'alert',name,status}));}res.writeHead(200).end('ok');}catch{res.writeHead(400).end();}});
}).listen(9094,'0.0.0.0');
