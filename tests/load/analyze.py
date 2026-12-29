import json,re,statistics,datetime,hashlib
from pathlib import Path

def dt(s):return datetime.datetime.fromisoformat(s.replace('Z','+00:00'))
def load(path):
 p=Path(path);summary=json.loads((p/'k6-summary.json').read_text(encoding='utf-8-sig'));detail=json.loads((p/'detailed-snapshot.json').read_text(encoding='utf-8-sig'));text=(p/'run.txt').read_text(encoding='utf-8-sig',errors='replace');samples=[]
 for line in text.splitlines():
  m=re.match(r'SAMPLE (\S+) (\{.*\})',line)
  if m:samples.append({'time':m[1],**json.loads(m[2])})
 def events(name):
  rows=[]
  for line in (p/f'{name}-events.jsonl').read_text(encoding='utf-8-sig',errors='replace').splitlines():
   try:rows.append(json.loads(line))
   except json.JSONDecodeError:pass
  return rows
 api=events('api');worker=events('worker');accepts={}
 for e in api:
  if e.get('event')=='job_accepted':accepts.setdefault(e['jobId'],e)
 requests={e['requestId']:e for e in api if e.get('event')=='request'}
 intervals=[(dt(requests[e['requestId']]['time']).timestamp()-requests[e['requestId']]['durationMs']/1000,dt(requests[e['requestId']]['time']).timestamp()) for e in accepts.values()]
 overlap=[]
 for start,end in intervals:overlap.extend([(start,1),(end,-1)])
 active=peak=0
 for _,n in sorted(overlap):active+=n;peak=max(peak,active)
 starts={e['jobId']:e for e in worker if e.get('event')=='job_started'}
 waits=[(dt(starts[k]['time'])-dt(v['time'])).total_seconds() for k,v in accepts.items() if k in starts]
 codes={}
 for e in requests.values():
  if e.get('route')=='/api/generate':codes[str(e['status'])]=codes.get(str(e['status']),0)+1
 resources={}
 for service,cpu,mem,unit in re.findall(r'-(api|worker|db)-1 CPU=([0-9.]+)% MEM=([0-9.]+)(KiB|MiB|GiB)',text):
  memory=float(mem)*{'KiB':1/1024,'MiB':1,'GiB':1024}[unit];r=resources.setdefault(service,{'sampled_cpu_peak_percent':0,'sampled_memory_peak_mib':0});r['sampled_cpu_peak_percent']=max(r['sampled_cpu_peak_percent'],float(cpu));r['sampled_memory_peak_mib']=max(r['sampled_memory_peak_mib'],memory)
 metrics={k:summary['metrics'][k].get('values',{}) for k in ['submission_ms','completion_ms','accepted_jobs','completed_jobs','http_req_failed','http_reqs','checks']}
 return {'sampled_resources':resources,'finite_burst_completion_jobs_per_second':detail['succeeded']/detail['db_drain_seconds'],'metrics':metrics,'db':detail,'sampled_queue_peak':max(s['queued'] for s in samples),'sampled_running_peak':max(s['running'] for s in samples),'distinct_accepted_jobs':len(accepts),'acceptance_events':sum(e.get('event')=='job_accepted' for e in api),'generate_status_counts':codes,'initial_request_window_seconds':max(e for _,e in intervals)-min(s for s,_ in intervals),'estimated_initial_request_overlap':peak,'acceptance_to_worker_start_max_seconds':max(waits),'samples':samples}

if __name__=='__main__':
 import sys
 before=load(sys.argv[1]);after=load(sys.argv[2]);out=Path(sys.argv[3]);out.mkdir(parents=True,exist_ok=True);(out/'comparison.json').write_text(json.dumps({'baseline':before,'tuned':after},indent=2),encoding='utf8')
 import matplotlib;matplotlib.use('Agg');import matplotlib.pyplot as plt
 fig,ax=plt.subplots(figsize=(9,4.8))
 for label,run in [('2 worker slots',before),('10 worker slots',after)]:
  t0=dt(run['db']['first_created']);x=[(dt(s['time'])-t0).total_seconds() for s in run['samples']];ax.plot(x,[s['queued'] for s in run['samples']],label=label)
 ax.set(xlabel='Seconds since first job creation',ylabel='Queued jobs (sampled)',title='50-user finite burst: measured queue drain');ax.legend();ax.grid(alpha=.2);fig.tight_layout();fig.savefig(out/'queue-comparison.png',dpi=160)
 print(json.dumps({k:{'db_drain_seconds':v['db']['db_drain_seconds'],'queue_peak':v['sampled_queue_peak'],'submission_ms':v['metrics']['submission_ms'],'completion_ms':v['metrics']['completion_ms']} for k,v in [('baseline',before),('tuned',after)]}))
