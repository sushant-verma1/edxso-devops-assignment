param([string]$EvidenceDir='docs/evidence/g3')
$ErrorActionPreference='Stop'
$names=@('APP_PORT','PUBLIC_ORIGIN','GRAFANA_PORT','DB_OWNER_PASSWORD','DB_API_PASSWORD','DB_WORKER_PASSWORD','DB_PROBE_PASSWORD','GRAFANA_ADMIN_PASSWORD','COOKIE_SECURE','SIMULATION_SECONDS','WORKER_CONCURRENCY','FRONTEND_GENERATE_API_BASE','GRAFANA_ORIGIN','PLAYWRIGHT_MODULE','BROWSER_EXE')
$prior=@{};foreach($name in $names){$prior[$name]=[Environment]::GetEnvironmentVariable($name,'Process')}
$project='edxso-test-monitoring-'+[guid]::NewGuid().ToString('N').Substring(0,10)
$argsCompose=@('-p',$project,'-f','compose.yaml','-f','compose.monitoring.yaml')
$created=$false
$proofCache='edxso-trivy-'+[guid]::NewGuid().ToString('N').Substring(0,12)
$proofCacheCreated=$false
$proofImages=@{}
$mountHashes=@{}
$scanGateFailed=$false
$scanner='aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36'
function Scan-Image([string]$name,[string]$id){
 if($id -notmatch '^sha256:[a-f0-9]{64}$'){throw "Invalid image ID for $name"}
 $dir=(Resolve-Path -LiteralPath $EvidenceDir).Path
 $report="$name-scan.json"
 if(Test-Path -LiteralPath (Join-Path $dir $report)){throw "Refusing existing scan report for $name"}
 Write-Output "SCAN_TARGET: $name IMAGE_ID=$id; severity=HIGH,CRITICAL; exit-code=1"
 docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "${proofCache}:/root/.cache/" -v "${dir}:/reports" $scanner image --no-progress --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "/reports/$report" $id
 $code=$LASTEXITCODE
 if(!(Test-Path -LiteralPath (Join-Path $dir $report))){throw "Scan report missing for $name; exit=$code"}
 $data=Get-Content -Raw -LiteralPath (Join-Path $dir $report) | ConvertFrom-Json
 if($data.Metadata.ImageID -cne $id){throw "Scanner report image identity mismatch for $name"}
 $findings=@($data.Results | ForEach-Object {$_.Vulnerabilities} | Where-Object {$_})
 Write-Output "SCAN_RESULT: $name IMAGE_ID=$id exit=$code high_critical=$($findings.Count)"
 if($code -notin @(0,1) -or ($code -eq 1 -and $findings.Count -eq 0) -or ($code -eq 0 -and $findings.Count -gt 0)){throw "Inconsistent scan for $name"}
 if($code -ne 0){$script:scanGateFailed=$true;Write-Output "RELEASE_GATE_FAILURE: $name; drill is evidence only and does not waive the gate"}
}
function Assert-Image([string]$service,[string]$id){
 $container=docker compose @argsCompose ps -q $service
 if(!$container){throw "Missing container for $service"}
 $running=docker inspect --format '{{.Image}}' $container
 Write-Output "IMAGE_ASSERT: $service expected=$id actual=$running"
 if($running -cne $id){throw "Running image differs from scanned image for $service"}
}
function Assert-MonitoringImages {foreach($s in @('prometheus','alertmanager','dashboard','synthetic','worker','alert-receiver','db','redis','edge')){Assert-Image $s $proofImages[$s]}}

$legacyWasPresent=!!(docker volume ls -q --filter 'name=^edxso-local_pg_data$')
function New-Secret {$bytes=New-Object byte[] 32;[Security.Cryptography.RandomNumberGenerator]::Fill($bytes);[Convert]::ToHexString($bytes).ToLowerInvariant()}
function Query-Prom([string]$query){
 $js="const q=encodeURIComponent(process.argv[1]);fetch('http://prometheus:9090/api/v1/query?query='+q).then(async r=>{if(!r.ok)throw Error('query');let d=await r.json();console.log(JSON.stringify(d.data.result))}).catch(()=>process.exit(1))"
 $result=docker compose @argsCompose exec -T synthetic node --input-type=module -e $js $query
 if($LASTEXITCODE -ne 0){return $null}
 try{return ,@($result | ConvertFrom-Json)}catch{return $null}
}
function Wait-Series([string]$query,[int]$seconds){$deadline=[DateTimeOffset]::UtcNow.AddSeconds($seconds);do{$values=Query-Prom $query;if($null -ne $values -and $values.Count -gt 0){return $values};Start-Sleep -Seconds 5}while([DateTimeOffset]::UtcNow -lt $deadline);throw "Timed out waiting for $query"}
function Ready-Host {node -e "fetch('http://127.0.0.1:18446/health/ready',{signal:AbortSignal.timeout(3000)}).then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))";return $LASTEXITCODE -eq 0}
function Wait-Receiver([string]$status,[DateTimeOffset]$since,[int]$seconds){$deadline=[DateTimeOffset]::UtcNow.AddSeconds($seconds);do{$records=@(docker compose @argsCompose logs --no-color --no-log-prefix alert-receiver 2>$null | ForEach-Object {try{$_|ConvertFrom-Json}catch{}} | Where-Object {$_.name -eq 'SyntheticJourneyFailed' -and $_.status -eq $status -and [DateTimeOffset]$_.time -ge $since});if($records.Count -gt 0){return $records[0]};Start-Sleep -Seconds 5}while([DateTimeOffset]::UtcNow -lt $deadline);throw "Alert receiver did not observe $status after $since"}
try{
 if((docker ps -aq --filter "label=com.docker.compose.project=$project") -or (docker volume ls -q --filter "label=com.docker.compose.project=$project")){throw 'Refusing existing project'}
 $env:APP_PORT='18446';$env:PUBLIC_ORIGIN='http://localhost:18446';$env:GRAFANA_PORT='18447';$env:GRAFANA_ORIGIN='http://localhost:18447';$env:COOKIE_SECURE='false';$env:SIMULATION_SECONDS='30';$env:WORKER_CONCURRENCY='2';$env:FRONTEND_GENERATE_API_BASE='/api'
 foreach($name in @('DB_OWNER_PASSWORD','DB_API_PASSWORD','DB_WORKER_PASSWORD','DB_PROBE_PASSWORD','GRAFANA_ADMIN_PASSWORD')){[Environment]::SetEnvironmentVariable($name,(New-Secret),'Process')}
 if(-not $env:PLAYWRIGHT_MODULE){$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'}
 if(-not $env:BROWSER_EXE){$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'}
 Write-Output "TIMESTAMP: $(Get-Date -Format o); PROJECT: $project; SIMULATION_SECONDS=30"
 Write-Output 'COMMAND: git rev-parse HEAD';git rev-parse HEAD
 Write-Output 'COMMAND: git status --short';git status --short
 Write-Output 'COMMAND: node --version';node --version
 Write-Output 'COMMAND: docker version --format server';docker version --format '{{.Server.Version}} {{.Server.Os}}/{{.Server.Arch}}'
 Write-Output 'COMMAND: docker compose version';docker compose version
 Write-Output 'COMMAND: isolated monitoring compose up -d --build'
 $null=New-Item -ItemType Directory -Force -Path $EvidenceDir
 $null=docker volume create $proofCache;if($LASTEXITCODE -ne 0){throw 'Scanner cache creation failed'};$proofCacheCreated=$true
 $created=$true;docker compose @argsCompose up -d --build
 if($LASTEXITCODE -ne 0){throw 'Monitoring stack startup failed'}
 $null=Wait-Series 'synthetic_runs_total > 0 and synthetic_last_run_success == 1' 180
 if(-not (Ready-Host)){throw 'Baseline API not ready'}
 Write-Output 'COMMAND: hash mounted monitoring configuration and receiver source'
 foreach($file in @('infra/edge/default.conf.template','infra/prometheus/prometheus.yml','infra/prometheus/alerts.yml','infra/alerting/alertmanager.yml','infra/alerting/receiver.mjs','infra/dashboard/server.mjs','infra/dashboard/index.html','infra/dashboard/dashboard.js','infra/dashboard/dashboard.css')){if(Test-Path -LiteralPath $file){$hash=Get-FileHash -Algorithm SHA256 -LiteralPath $file;$mountHashes[$file]=$hash.Hash;Write-Output "MOUNT_SOURCE_SHA256: $file $($hash.Hash)"}else{throw "Missing monitoring mount source $file"}}
 Write-Output 'COMMAND: scan actual running images by immutable image ID with the unchanged HIGH,CRITICAL failure threshold'
 foreach($s in @('prometheus','alertmanager','dashboard','synthetic','worker','alert-receiver','db','redis','edge','api')){
  $container=docker compose @argsCompose ps -q $s
  if(!$container){throw "Missing $s container"}
  $id=docker inspect --format '{{.Image}}' $container
  $proofImages[$s]=$id
  docker tag $id "${project}-evidence:$s"
  if($LASTEXITCODE -ne 0){throw "Could not retain $s image"}
  Scan-Image $s $id
  Assert-Image $s $id
 }
 $migration=docker compose @argsCompose ps -a -q migrate
 if(!$migration){throw 'Missing migration container'}
 $migrationId=docker inspect --format '{{.Image}}' $migration
 docker tag $migrationId "${project}-evidence:migrate"
 if($LASTEXITCODE -ne 0){throw 'Could not retain migration image'}
 Scan-Image 'migrate' $migrationId
 Write-Output "MIGRATION_IMAGE_ASSERT: scanned=$migrationId actual=$(docker inspect --format '{{.Image}}' $migration)"
 docker run --rm -v "${proofCache}:/root/.cache/" $scanner --version
 if($LASTEXITCODE -ne 0){throw 'Scanner version query failed'}
 Assert-MonitoringImages

 Write-Output 'COMMAND: verify published ports and anonymous endpoint access'
 docker compose @argsCompose ps --format 'table {{.Service}}\t{{.Status}}\t{{.Ports}}'
 node -e "Promise.all([fetch('http://127.0.0.1:18446/metrics'),fetch('http://127.0.0.1:18447/')]).then(([a,b])=>{console.log('PRIVATE_ACCESS edge_metrics='+a.status+' dashboard_anonymous='+b.status);process.exit(a.status===404 && b.status===401?0:1)}).catch(()=>process.exit(1))"
 if($LASTEXITCODE -ne 0){throw 'Monitoring access control verification failed'}
 node scripts/monitoring/test-prometheus-dashboard.mjs normal
 if($LASTEXITCODE -ne 0){throw 'Authenticated dashboard verification failed'}
 Write-Output "BASELINE: browser journey succeeded; api_ready=true; timestamp=$([DateTimeOffset]::UtcNow.ToString('o'))"
 node scripts/monitoring/capture-prometheus-dashboard.mjs "$EvidenceDir/dashboard-baseline.png"
 if($LASTEXITCODE -ne 0){throw 'Baseline screenshot failed'}
 $env:FRONTEND_GENERATE_API_BASE='http://localhost:8000/api'
 Write-Output 'COMMAND: build API frontend with fictional incorrect localhost generation URL'
 docker compose @argsCompose build api
 if($LASTEXITCODE -ne 0){throw 'Fault build failed'}
 $badId=docker image inspect "${project}-api:latest" --format '{{.Id}}'
 docker tag $badId "${project}-evidence:api-fault"
 if($LASTEXITCODE -ne 0){throw 'Could not retain fault image'}
 Scan-Image 'api-fault' $badId
 Assert-MonitoringImages

 $before=Query-Prom 'ALERTS{alertname="SyntheticJourneyFailed"}'
 if($null -eq $before){throw 'Cannot verify pre-fault synthetic alert state'}
 if($before.Count -gt 0){throw 'Synthetic alert already pending or firing before incident'}
 $activation=[DateTimeOffset]::UtcNow
 Write-Output "INCIDENT_ACTIVATION: $($activation.ToString('o')); starting isolated wrong-frontend deployment"
 docker compose @argsCompose up -d --no-deps api
 if($LASTEXITCODE -ne 0){throw 'Fault deployment failed'}
 Assert-Image 'api' $badId; Assert-MonitoringImages
 docker compose @argsCompose up -d --no-deps --force-recreate --wait --wait-timeout 60 edge
 if($LASTEXITCODE -ne 0){throw 'Edge restart failed'}
 Assert-Image 'edge' $proofImages['edge']
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);while(!(Ready-Host)){if([DateTimeOffset]::UtcNow -gt $deadline){throw 'API did not return healthy during fault'};Start-Sleep -Seconds 2}
 $bundleCheck=node scripts/monitoring/verify-bundle.mjs
 if($LASTEXITCODE -ne 0 -or $bundleCheck -cne 'SERVED_BAD_GENERATION_URL_PRESENT=true'){throw 'Bad URL not verified in served frontend bundle'}
 Write-Output $bundleCheck
 $null=Wait-Series 'ALERTS{alertname="SyntheticJourneyFailed",alertstate="firing"}' 300
 $fired=[DateTimeOffset]::UtcNow;$elapsed=($fired-$activation).TotalSeconds
 $logs=@(docker compose @argsCompose logs --no-color --no-log-prefix synthetic 2>$null | ForEach-Object {try{$_|ConvertFrom-Json}catch{}} | Where-Object {$_.event -eq 'journey_failed' -and $_.step -eq 'generate' -and [DateTimeOffset]$_.time -ge $activation})
 if(!$logs){throw 'No generation-step synthetic failure after deployment'}
 if(!$logs[0].journeyId -or $logs[0].journeyId -notmatch '^[0-9a-f-]{36}$'){throw 'Missing synthetic journey correlation ID'}
 $browserFailures=@(docker compose @argsCompose logs --no-color --no-log-prefix synthetic 2>$null | ForEach-Object {try{$_|ConvertFrom-Json}catch{}} | Where-Object {$_.event -eq 'journey_request_failed' -and $_.journeyId -eq $logs[0].journeyId -and $_.step -eq 'generate' -and $_.destination -eq 'other_origin' -and [DateTimeOffset]$_.time -ge $activation})
 if(!$browserFailures){throw 'Missing correlated sanitized browser request failure'}
 Write-Output ('SYNTHETIC_BROWSER_FAILURE: '+($browserFailures[0] | ConvertTo-Json -Compress))
 if(!(Ready-Host)){throw 'API not healthy while alert firing'}
 $delivery=Wait-Receiver 'firing' $activation 60
 $deliveryElapsed=([DateTimeOffset]$delivery.time-$activation).TotalSeconds
 Write-Output ('SYNTHETIC_FAILURE: '+($logs[0] | ConvertTo-Json -Compress))
 Write-Output ('ALERT_DELIVERY: '+($delivery | ConvertTo-Json -Compress)+"; delivery_seconds=$([Math]::Round($deliveryElapsed,2))")
 Write-Output "ALERT_FIRING_OBSERVED: $($fired.ToString('o')); detection_seconds=$([Math]::Round($elapsed,2)); api_ready=true; synthetic_step=generate"
 if($elapsed -gt 300 -or $deliveryElapsed -gt 300){throw 'Firing or local delivery exceeded five minutes'}
 node scripts/monitoring/capture-prometheus-dashboard.mjs "$EvidenceDir/alert-firing.png"
 if($LASTEXITCODE -ne 0){throw 'Firing screenshot failed'}
 $recoveryStart=[DateTimeOffset]::UtcNow
 $env:FRONTEND_GENERATE_API_BASE='/api';Write-Output 'COMMAND: restore the previously scanned baseline API image by immutable ID'
 docker tag $proofImages['api'] "${project}-api:latest"
 if($LASTEXITCODE -ne 0){throw 'Recovery image tag failed'}
 docker compose @argsCompose up -d --no-deps api
 if($LASTEXITCODE -ne 0){throw 'Recovery deployment failed'}
 Assert-Image 'api' $proofImages['api']; Assert-MonitoringImages
 docker compose @argsCompose up -d --no-deps --force-recreate --wait --wait-timeout 60 edge
 if($LASTEXITCODE -ne 0){throw 'Edge recovery failed'}
 Assert-Image 'edge' $proofImages['edge']
 $null=Wait-Series 'synthetic_runs_total > 0 and synthetic_last_run_success == 1' 240
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(120);do{$active=Query-Prom 'ALERTS{alertname="SyntheticJourneyFailed",alertstate="firing"}';if($null -ne $active -and $active.Count -eq 0){break};Start-Sleep -Seconds 5}while([DateTimeOffset]::UtcNow -lt $deadline)
 if($null -eq $active -or $active.Count -gt 0){throw 'Alert did not resolve'}
 $resolved=Wait-Receiver 'resolved' $recoveryStart 60
 Write-Output ('ALERT_RESOLUTION_DELIVERY: '+($resolved | ConvertTo-Json -Compress))
 $journeys=@(docker compose @argsCompose logs --no-color --no-log-prefix synthetic 2>$null | ForEach-Object {try{$_|ConvertFrom-Json}catch{}} | Where-Object {$_.event -eq 'journey_succeeded' -and [DateTimeOffset]$_.time -ge $recoveryStart})
 if(!$journeys){throw 'No successful browser journey after recovery'}
 Write-Output ('RECOVERY_JOURNEY: '+($journeys[-1] | ConvertTo-Json -Compress))
 $jobId=$journeys[-1].jobId
 foreach($service in @('api','worker')){docker compose @argsCompose logs --no-color --no-log-prefix $service 2>$null | ForEach-Object {try{$_|ConvertFrom-Json}catch{}} | Where-Object {$_.jobId -eq $jobId} | ForEach-Object {Write-Output ('CORRELATED_EVENT: '+($_ | ConvertTo-Json -Compress))}}
 if(!(Ready-Host)){throw 'Recovered API not healthy'}
 Write-Output "RECOVERY: $([DateTimeOffset]::UtcNow.ToString('o')); synthetic_success=true; alert_resolved=true; api_ready=true"
 Write-Output 'COMMAND: stop isolated worker to verify missing series is not presented as zero'
 docker compose @argsCompose stop worker;if($LASTEXITCODE -ne 0){throw 'Could not stop worker for missing-data test'}
 node scripts/monitoring/test-prometheus-dashboard.mjs missing;if($LASTEXITCODE -ne 0){throw 'Missing-data dashboard test failed'}
 docker compose @argsCompose up -d --no-deps worker;if($LASTEXITCODE -ne 0){throw 'Worker restart failed'}
 Assert-Image 'worker' $proofImages['worker']
 $null=Wait-Series 'up{job="worker"} == 1 and queue_jobs >= 0' 120
 node scripts/monitoring/test-prometheus-dashboard.mjs normal;if($LASTEXITCODE -ne 0){throw 'Dashboard recovery verification failed'}
 Write-Output 'COMMAND: recreate dashboard and recheck authentication and live data'
 docker compose @argsCompose up -d --no-deps --force-recreate dashboard;if($LASTEXITCODE -ne 0){throw 'Dashboard restart failed'}
 Assert-Image 'dashboard' $proofImages['dashboard']
 node scripts/monitoring/test-prometheus-dashboard.mjs normal;if($LASTEXITCODE -ne 0){throw 'Dashboard restart verification failed'}
 foreach($file in $mountHashes.Keys){$current=(Get-FileHash -Algorithm SHA256 -LiteralPath $file).Hash;if($current -cne $mountHashes[$file]){throw "Mounted source changed during drill: $file"};Write-Output "MOUNT_SOURCE_RECHECK: $file $current"}
 Assert-Image 'api' $proofImages['api']; Assert-MonitoringImages
 Write-Output 'INCIDENT DRILL PASS (behavior)'
 if($scanGateFailed){throw 'Image vulnerability release gate failed'}
 Write-Output 'ALL SCANNED IMAGE GATES PASS'
}finally{
 try{if($created){Write-Output "COMMAND: docker compose -p $project down --volumes (only disposable drill resources)";docker compose @argsCompose down --volumes}}
 finally{if($proofCacheCreated){docker volume rm $proofCache | Out-Null};foreach($name in $names){if($null -eq $prior[$name]){Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue}else{[Environment]::SetEnvironmentVariable($name,$prior[$name],'Process')}};if($legacyWasPresent -and !(docker volume ls -q --filter 'name=^edxso-local_pg_data$')){throw 'Previously present legacy volume missing'};Write-Output "ENVIRONMENT_RESTORED; LEGACY_VOLUME_PRESENT_AT_START=$legacyWasPresent; PRESERVATION_CHECK=PASS"}
}
