param([ValidateRange(1,10)][int]$Concurrency=2,[Parameter(Mandatory=$true)][string]$EvidenceDir)
$ErrorActionPreference='Stop'
$project='edxso-test-load-'+[guid]::NewGuid().ToString('N').Substring(0,10)
$created=$false;$loadName="$project-k6"
$names=@('APP_PORT','PUBLIC_ORIGIN','SIMULATION_SECONDS','WORKER_CONCURRENCY','FRONTEND_GENERATE_API_BASE');$prior=@{};foreach($n in $names){$prior[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
function Sql([string]$q){$r=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c $q;if($LASTEXITCODE -ne 0){throw 'SQL verification failed'};return $r}
$legacy=!!(docker volume ls -q --filter 'name=^edxso-local_pg_data$')
try{
 if(Test-Path "$EvidenceDir/k6-summary.json"){throw 'Refusing reused evidence'}
 $null=New-Item -ItemType Directory -Force $EvidenceDir;$evidence=(Resolve-Path $EvidenceDir).Path;$scripts=(Resolve-Path tests/load).Path
 $env:APP_PORT='18450';$env:PUBLIC_ORIGIN='http://localhost:18450';$env:SIMULATION_SECONDS='30';$env:WORKER_CONCURRENCY="$Concurrency";$env:FRONTEND_GENERATE_API_BASE='/api'
 "UTC=$([DateTimeOffset]::UtcNow.ToString('o')) PROJECT=$project CONCURRENCY=$Concurrency SIMULATION_SECONDS=30 PROFILE=50-VU-one-job-plus-idempotent-replay PRIVATE_API=true"
 git rev-parse HEAD;git status --short
 docker info --format 'CPUS={{.NCPU}} MEMORY={{.MemTotal}} OS={{.OperatingSystem}}'
 docker version --format '{{.Server.Version}} {{.Server.Arch}}';docker compose version
 Get-CimInstance Win32_OperatingSystem | Select-Object Caption,TotalVisibleMemorySize,FreePhysicalMemory | ConvertTo-Json -Compress
 $created=$true;docker compose -p $project up -d --build
 if($LASTEXITCODE -ne 0){throw 'Startup failed'}
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);do{$id=docker compose -p $project ps -q edge;$health=docker inspect --format '{{.State.Health.Status}}' $id;if($health -eq 'healthy'){break};Start-Sleep 2}while([DateTimeOffset]::UtcNow -lt $deadline)
 if($health -ne 'healthy'){throw 'Edge not healthy'}
 foreach($s in @('api','worker','db','redis','edge')){$id=docker compose -p $project ps -q $s;"IMAGE $s $(docker inspect --format '{{.Image}}' $id)"}
 $source=Get-FileHash tests/load/burst.js -Algorithm SHA256;"LOAD_SOURCE_SHA256=$($source.Hash)"
 docker run -d --name $loadName --network "${project}_origin" -v "${scripts}:/scripts:ro" -v "${evidence}:/evidence" grafana/k6:2.4.0@sha256:d41bb79cd8de5a7ad619b53570e3712633e8bff0937010a5c6c57a4747e7a276 run --no-color --quiet /scripts/burst.js
 if($LASTEXITCODE -ne 0){throw 'k6 start failed'}
 $deadline=[DateTimeOffset]::UtcNow.AddMinutes(20)
 do{
  $state=docker inspect --format '{{.State.Status}}' $loadName
  $sample=Sql "SELECT json_build_object('queued',count(*) FILTER (WHERE state='QUEUED'),'running',count(*) FILTER (WHERE state='RUNNING'),'succeeded',count(*) FILTER (WHERE state='SUCCEEDED'),'failed',count(*) FILTER (WHERE state='FAILED'),'oldest_queued_seconds',coalesce(extract(epoch from now()-min(created_at) FILTER (WHERE state='QUEUED')),0)) FROM app.jobs"
  "SAMPLE $([DateTimeOffset]::UtcNow.ToString('o')) $sample"
  docker stats --no-stream --format '{{.Name}} CPU={{.CPUPerc}} MEM={{.MemUsage}}' "${project}-api-1" "${project}-worker-1" "${project}-db-1"
  if($state -eq 'exited'){break};if([DateTimeOffset]::UtcNow -gt $deadline){throw 'Load run timed out'};Start-Sleep 12
 }while($true)
 docker logs $loadName
 $exitCode=docker inspect --format '{{.State.ExitCode}}' $loadName;"K6_EXIT=$exitCode"
 $result=Sql "SELECT json_build_object('jobs',(SELECT count(*) FROM app.jobs),'succeeded',(SELECT count(*) FROM app.jobs WHERE state='SUCCEEDED'),'active',(SELECT count(*) FROM app.reservations WHERE state='ACTIVE'),'settlements',(SELECT count(*) FROM app.ledger WHERE event='SETTLE'),'releases',(SELECT count(*) FROM app.ledger WHERE event='RELEASE'),'credit_errors',(SELECT count(*) FROM app.credit_accounts a WHERE a.reserved<>0 OR a.balance<>90 OR a.balance<>(SELECT sum(CASE WHEN event='GRANT' THEN amount WHEN event='SETTLE' THEN -amount ELSE 0 END) FROM app.ledger l WHERE l.user_id=a.user_id)))"
 $detail=Sql "SELECT json_build_object('jobs',count(*),'succeeded',count(*) FILTER(WHERE state='SUCCEEDED'),'first_created',min(created_at),'last_created',max(created_at),'last_updated',max(updated_at),'submit_span_seconds',extract(epoch from max(created_at)-min(created_at)),'db_drain_seconds',extract(epoch from max(updated_at)-min(created_at)),'total_attempts',sum(attempt),'max_generation',max(generation),'results',(SELECT count(*) FROM app.results),'bad_job_ledger',(SELECT count(*) FROM app.jobs j WHERE NOT EXISTS(SELECT 1 FROM app.reservations r WHERE r.job_id=j.id AND r.state='SETTLED' AND r.amount=j.cost) OR (SELECT count(*) FROM app.ledger l WHERE l.job_id=j.id AND l.event='SETTLE' AND l.amount=j.cost)<>1 OR NOT EXISTS(SELECT 1 FROM app.results r WHERE r.job_id=j.id AND r.user_id=j.user_id))) FROM app.jobs"
 $detail | Set-Content "$EvidenceDir/detailed-snapshot.json"
 docker compose -p $project exec -T worker node -e 'fetch("http://127.0.0.1:9092/metrics").then(r=>r.text()).then(console.log)' | Set-Content "$EvidenceDir/worker-metrics.txt"
 if($LASTEXITCODE -ne 0){throw 'Worker metric capture failed'}
 foreach($service in @('api','worker')){docker compose -p $project logs --no-color --no-log-prefix $service | Set-Content "$EvidenceDir/$service-events.jsonl";if($LASTEXITCODE -ne 0){throw 'Event capture failed'}}
 "FINAL_INVARIANTS $result";$result | Set-Content "$EvidenceDir/invariants.json"
 $v=$result|ConvertFrom-Json
 if($exitCode -ne '0' -or $v.jobs -ne 50 -or $v.succeeded -ne 50 -or $v.active -ne 0 -or $v.settlements -ne 50 -or $v.releases -ne 0 -or $v.credit_errors -ne 0){throw 'Load or credit invariant failed'}
 'LOAD_RUN PASS'
}finally{
 docker rm -f $loadName 2>$null | Out-Null
 if($created){docker compose -p $project down --volumes;if($LASTEXITCODE -ne 0){throw 'Disposable project cleanup failed'}}
 foreach($n in $names){[Environment]::SetEnvironmentVariable($n,$prior[$n],'Process')}
 if($legacy -and !(docker volume ls -q --filter 'name=^edxso-local_pg_data$')){throw 'Legacy volume missing'}
 "CLEANUP_COMPLETE LEGACY_PRESERVED=$legacy"
}
