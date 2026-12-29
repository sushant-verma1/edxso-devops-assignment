param([Parameter(Mandatory=$true)][string]$Project,[Parameter(Mandatory=$true)][string]$EvidenceDir)
$ErrorActionPreference='Stop';if($Project -notmatch '^edxso-test-load-[a-f0-9]+$'){throw 'Unsafe project'}
$query="SELECT json_build_object('jobs',count(*),'succeeded',count(*) FILTER(WHERE state='SUCCEEDED'),'first_created',min(created_at),'last_created',max(created_at),'last_updated',max(updated_at),'submit_span_seconds',extract(epoch from max(created_at)-min(created_at)),'db_drain_seconds',extract(epoch from max(updated_at)-min(created_at)),'total_attempts',sum(attempt),'max_generation',max(generation),'results',(SELECT count(*) FROM app.results),'bad_job_ledger',(SELECT count(*) FROM app.jobs j WHERE NOT EXISTS(SELECT 1 FROM app.reservations r WHERE r.job_id=j.id AND r.state='SETTLED' AND r.amount=j.cost) OR (SELECT count(*) FROM app.ledger l WHERE l.job_id=j.id AND l.event='SETTLE' AND l.amount=j.cost)<>1 OR NOT EXISTS(SELECT 1 FROM app.results r WHERE r.job_id=j.id AND r.user_id=j.user_id))) FROM app.jobs"
$deadline=[DateTimeOffset]::UtcNow.AddMinutes(20)
do{
 $snapshot=docker compose -p $Project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c $query
 if($LASTEXITCODE -ne 0){throw 'Snapshot query failed'}
 $snapshot | Set-Content "$EvidenceDir/detailed-snapshot.json"
 $metrics=docker compose -p $Project exec -T worker node -e 'fetch("http://127.0.0.1:9092/metrics").then(r=>r.text()).then(console.log)'
 if($LASTEXITCODE -ne 0){throw 'Worker metrics failed'}
 $metrics | Set-Content "$EvidenceDir/worker-metrics.txt"
 if(($snapshot|ConvertFrom-Json).succeeded -eq 50){'FINAL_DETAILED_SNAPSHOT_CAPTURED';break}
 Start-Sleep 3
}while([DateTimeOffset]::UtcNow -lt $deadline)
