import pg from 'pg';
import { Queue, Worker } from 'bullmq';
import crypto from 'node:crypto';
import http from 'node:http';

const required=n=>{const v=process.env[n];if(!v||v.includes('<'))throw new Error(`Missing ${n}`);return v;};
const seconds=Number(process.env.SIMULATION_SECONDS||30), concurrency=Number(process.env.WORKER_CONCURRENCY||2);
if(!Number.isInteger(seconds)||seconds<30||seconds>90||!Number.isInteger(concurrency)||concurrency<1||concurrency>10)throw new Error('Invalid worker configuration');
const pool=new pg.Pool({host:required('DB_HOST'),database:required('DB_NAME'),user:'edxso_worker',password:required('DB_WORKER_PASSWORD'),max:10,connectionTimeoutMillis:3000,statement_timeout:5000,query_timeout:6000});
pool.on('error',()=>console.error(JSON.stringify({service:'worker',event:'idle_database_connection_lost'})));
const connection={host:required('REDIS_HOST'),port:6379,maxRetriesPerRequest:null};
const queue=new Queue('generation',{connection});
const inspectionQueue=new Queue('generation',{connection:{host:required('REDIS_HOST'),port:6379,maxRetriesPerRequest:1,enableOfflineQueue:false,connectTimeout:1000,commandTimeout:1500}});
const log=(event,extra={})=>console.log(JSON.stringify({time:new Date().toISOString(),service:'worker',event,...extra}));
const delay=ms=>new Promise(resolve=>setTimeout(resolve,ms));
let completed=0,failed=0,attempts=0,retryAttempts=0,reconciled=0,lastHeartbeat=Date.now();
const worker=new Worker('generation',async task=>{
 const {jobId,generation}=task.data;
 const claim=await pool.query('SELECT * FROM app.worker_claim($1,$2)',[jobId,generation]);
 if(!claim.rowCount){log('delivery_skipped',{jobId,generation});return;}
 attempts++;if(generation>1)retryAttempts++;const fence=claim.rows[0].fence;log('job_started',{jobId,generation,fence});
 let leaseValid=true,heartbeatBusy=false;
 const heartbeat=setInterval(async()=>{if(heartbeatBusy)return;heartbeatBusy=true;try{const r=await pool.query('SELECT app.worker_heartbeat($1,$2) AS ok',[jobId,fence]);if(!r.rows[0].ok)leaseValid=false;}catch{leaseValid=false;}finally{heartbeatBusy=false;}},5000);
 try {await delay(seconds*1000);if(!leaseValid)throw new Error('lease_lost');const result=await pool.query('SELECT app.worker_complete($1,$2) AS ok',[jobId,fence]);if(!result.rows[0].ok)throw new Error('fence_rejected');completed++;log('job_completed',{jobId,generation,fence});}
 finally {clearInterval(heartbeat);}
},{connection,concurrency});
worker.on('failed',(job,err)=>{failed++;log('job_delivery_failed',{jobId:job?.data?.jobId,code:err.message==='lease_lost'?'LEASE_LOST':'WORKER_ERROR'});});
worker.on('error',()=>log('queue_error'));
queue.on('error',()=>log('dispatch_queue_error'));
inspectionQueue.on('error',()=>log('inspection_queue_error'));
let dispatching=false;
async function dispatch(){if(dispatching)return;dispatching=true;try{const claim=crypto.randomUUID();const rows=await pool.query('SELECT * FROM app.outbox_claim($1)',[claim]);for(const row of rows.rows){const id=`job-${row.job_id}-${row.generation}`;await queue.add('generate',{jobId:row.job_id,generation:row.generation},{jobId:id,removeOnComplete:{age:86400,count:5000},removeOnFail:{age:86400,count:5000}});await pool.query('SELECT app.outbox_published($1,$2,$3)',[row.job_id,row.generation,claim]);}}catch{log('dispatch_unavailable');}finally{dispatching=false;}}
let urgentBusy=false,missingBusy=false;
async function reconcileUrgent(){if(urgentBusy)return;urgentBusy=true;try{const rows=await pool.query('SELECT * FROM app.urgent_reconcile_candidates()');for(const j of rows.rows){const r=await pool.query('SELECT app.worker_recover($1,$2,$3) AS changed',[j.id,j.generation,j.mode]);if(r.rows[0].changed){reconciled++;log('job_reconciled',{jobId:j.id,mode:j.mode});}}}catch{log('urgent_reconcile_unavailable');}finally{urgentBusy=false;}}
async function reconcileMissing(){if(missingBusy)return;missingBusy=true;try{const rows=await pool.query('SELECT * FROM app.missing_reconcile_candidates()');for(const j of rows.rows){const queued=await inspectionQueue.getJob(`job-${j.id}-${j.generation}`);if(queued){const state=await queued.getState();if(['waiting','paused','active','delayed','waiting-children','prioritized'].includes(state))continue;}const r=await pool.query('SELECT app.worker_recover($1,$2,$3) AS changed',[j.id,j.generation,'missing']);if(r.rows[0].changed){reconciled++;log('job_reconciled',{jobId:j.id,mode:'missing'});}}}catch{log('missing_inspection_unavailable');}finally{missingBusy=false;}}
setInterval(()=>{lastHeartbeat=Date.now();void dispatch();},2000);setInterval(()=>void reconcileUrgent(),5000);setInterval(()=>void reconcileMissing(),5000);void dispatch();void reconcileUrgent();void reconcileMissing();
http.createServer(async(req,res)=>{if(req.url==='/health/live'){res.writeHead(200).end('ok');return;}if(req.url!=='/metrics'){res.writeHead(404).end();return;}try{const q=await pool.query('SELECT * FROM app.worker_metrics()');const totals=await pool.query('SELECT * FROM app.worker_job_totals()');const reservations=await pool.query('SELECT * FROM app.worker_reservation_metrics()');const m=q.rows[0],t=totals.rows[0],r=reservations.rows[0];res.writeHead(200,{'content-type':'text/plain'});res.end(`# TYPE worker_heartbeat_timestamp_seconds gauge\nworker_heartbeat_timestamp_seconds ${lastHeartbeat/1000}\n# TYPE worker_jobs_completed_total counter\nworker_jobs_completed_total ${completed}\n# TYPE worker_deliveries_failed_total counter\nworker_deliveries_failed_total ${failed}\n# TYPE worker_attempts_total counter\nworker_attempts_total ${attempts}\n# TYPE worker_retry_attempts_total counter\nworker_retry_attempts_total ${retryAttempts}\n# TYPE worker_reconciliations_total counter\nworker_reconciliations_total ${reconciled}\n# TYPE reservations_active gauge\nreservations_active ${r.active}\n# TYPE reservations_aged gauge\nreservations_aged ${r.aged}\n# TYPE queue_jobs gauge\nqueue_jobs ${m.queued}\n# TYPE worker_running_jobs gauge\nworker_running_jobs ${m.running}\n# TYPE queue_oldest_seconds gauge\nqueue_oldest_seconds ${m.oldest_seconds}\n# TYPE jobs_terminal gauge\njobs_terminal{state="succeeded"} ${t.succeeded}\njobs_terminal{state="failed"} ${t.failed}\n`);}catch{res.writeHead(503).end();}}).listen(9092,'0.0.0.0');
async function shutdown(){await worker.close();await queue.close();await inspectionQueue.close();await pool.end();process.exit(0);}process.on('SIGTERM',()=>void shutdown());process.on('SIGINT',()=>void shutdown());
