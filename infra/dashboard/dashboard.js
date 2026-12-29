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
const metrics=document.querySelector('#metrics'), observed=document.querySelector('#observed'), alerts=document.querySelector('#alerts');
const cards=definitions.map(([name])=>{const card=document.createElement('article'),heading=document.createElement('h3'),value=document.createElement('p');heading.textContent=name;value.textContent='Waiting for data…';card.append(heading,value);metrics.append(card);return value;});
async function getJson(url){const response=await fetch(url,{cache:'no-store',signal:AbortSignal.timeout(5000)});if(!response.ok)throw new Error('request failed');const json=await response.json();if(json.status!=='success')throw new Error('query failed');return json.data;}
function renderMetric(node,data,unit){node.replaceChildren();if(!Array.isArray(data.result)||!data.result.length){node.textContent='No data';node.className='error';return;}node.className='';for(const item of data.result){const line=document.createElement('span');const v=Number(item.value?.[1]);const label=item.metric?.status_class?`${item.metric.status_class}: `:'';line.textContent=`${label}${Number.isFinite(v)?Number(v.toPrecision(4)):'Unavailable'} ${unit}`;node.append(line,document.createElement('br'));}}
let running=false;
async function refresh(){if(running)return;running=true;let errors=0;await Promise.all(definitions.map(async([,query,unit],i)=>{try{renderMetric(cards[i],await getJson('/api/v1/query?query='+encodeURIComponent(query)),unit);}catch{errors++;cards[i].textContent='Unavailable';cards[i].className='error';}}));
 try{const data=await getJson('/api/v1/alerts');if(!Array.isArray(data.alerts))throw new Error('invalid alerts');const active=data.alerts.filter(a=>a.state==='firing');alerts.replaceChildren();if(!active.length){alerts.textContent='No firing alerts';alerts.className='';}else{alerts.className='firing';for(const a of active){const p=document.createElement('p');p.textContent=`${a.labels.alertname||'Unnamed alert'} — firing; active since ${a.activeAt||'unknown'}`;alerts.append(p);}}}catch{errors++;alerts.textContent='Alert status unavailable';alerts.className='error';}
 observed.textContent=`Observed ${new Date().toISOString()}${errors?` — ${errors} unavailable`:' UTC'}`;running=false;}
refresh();setInterval(refresh,10000);
