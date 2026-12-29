param([ValidateSet('core','recovery','queue','browser','security','durable','edge','surface','audit','authz','probe-db','phase4')][string]$Group='core',[ValidateRange(1,10)][int]$Concurrency=2)
$ErrorActionPreference='Stop'
$names=@('EDXSO_TEST_PROJECT','APP_PORT','PUBLIC_ORIGIN','TEST_ORIGIN','SIMULATION_SECONDS','WORKER_CONCURRENCY','PLAYWRIGHT_MODULE','BROWSER_EXE')
$prior=@{};foreach($name in $names){$prior[$name]=[Environment]::GetEnvironmentVariable($name,'Process')}
$project="edxso-test-$Group-$([Guid]::NewGuid().ToString('N').Substring(0,10))"
$created=$false
try {
 $port=@{core=18434;recovery=18435;queue=18436;browser=18437;security=18438;durable=18439;edge=18440;surface=18441;audit=18443;authz=18444;'probe-db'=18445;phase4=18451}[$Group]
 $env:EDXSO_TEST_PROJECT=$project;$env:APP_PORT="$port";$env:PUBLIC_ORIGIN="http://localhost:$port";$env:TEST_ORIGIN=$env:PUBLIC_ORIGIN
 $env:SIMULATION_SECONDS='30';$env:WORKER_CONCURRENCY="$Concurrency"
 if(-not $env:PLAYWRIGHT_MODULE){$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'}
 if(-not $env:BROWSER_EXE){$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'}
 $node=if($env:EDXSO_NODE_EXE){$env:EDXSO_NODE_EXE}else{(Get-Command node.exe).Source}
 $containers=docker ps -aq --filter "label=com.docker.compose.project=$project"
 $volumes=docker volume ls -q --filter "label=com.docker.compose.project=$project"
 if($containers -or $volumes){throw 'Test project already exists; refusing to touch it.'}
 $scripts=@{core=@('g1.mjs','security.mjs','browser-review.mjs');recovery=@('review-regressions.mjs','exhaustion.mjs');queue=@('outbox.mjs','dispatcher-crash.mjs','duplicate.mjs','fairness.mjs');browser=@('browser-review.mjs');security=@('security.mjs');durable=@('durable-submission.mjs');edge=@('edge.mjs');surface=@('release-origin.mjs','surface.mjs');audit=@('audit-logging.mjs');authz=@('authorization-review.mjs');'probe-db'=@('probe-db.mjs');phase4=@('g1.mjs','security.mjs','review-regressions.mjs','exhaustion.mjs','outbox.mjs','dispatcher-crash.mjs','duplicate.mjs','authorization-review.mjs','edge.mjs','surface.mjs','audit-logging.mjs')}[$Group]
 Write-Output "TIMESTAMP: $(Get-Date -Format o)"
 Write-Output "PROJECT: $project; ORIGIN: $env:TEST_ORIGIN; GROUP: $Group; SIMULATION_SECONDS=$env:SIMULATION_SECONDS; WORKER_CONCURRENCY=$env:WORKER_CONCURRENCY"
 Write-Output 'COMMAND: git rev-parse HEAD';git rev-parse HEAD
 Write-Output 'COMMAND: git status --short';git status --short
 Write-Output 'COMMAND: node --version'; & $node --version
 Write-Output 'COMMAND: docker version --format server';docker version --format '{{.Server.Version}} {{.Server.Os}}/{{.Server.Arch}}'
 Write-Output 'COMMAND: docker compose version';docker compose version
 Write-Output "COMMAND: docker compose -p $project up -d --build"
 $created=$true;docker compose -p $project up -d --build
 if($LASTEXITCODE -ne 0){throw 'Isolated stack startup failed'}
 $ready=$false
 for($i=0;$i -lt 30;$i++){try{if((Invoke-RestMethod "$env:TEST_ORIGIN/health/ready").ok){$ready=$true;break}}catch{};Start-Sleep -Seconds 1}
 if(-not $ready){throw 'Isolated API not ready'}
 foreach($script in $scripts){Write-Output "COMMAND: node tests/integration/$script";& $node "tests/integration/$script";if($LASTEXITCODE -ne 0){throw "Test failed: $script"}}
 Write-Output "GROUP $Group PASS"
}finally{
 try{if($created){Write-Output "COMMAND: docker compose -p $project down --volumes (only resources created by this run)";docker compose -p $project down --volumes}}
 finally{foreach($name in $names){if($null -eq $prior[$name]){Remove-Item -LiteralPath "Env:$name" -ErrorAction SilentlyContinue}else{[Environment]::SetEnvironmentVariable($name,$prior[$name],'Process')}};foreach($name in $names){if([Environment]::GetEnvironmentVariable($name,'Process') -cne $prior[$name]){throw "Environment restoration failed: $name"}};Write-Output 'ENVIRONMENT_RESTORED PASS'}
}
