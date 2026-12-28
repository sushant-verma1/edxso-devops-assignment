param([ValidateSet('core','recovery','queue','browser','security')][string]$Group='core')
$ErrorActionPreference='Stop'
$suffix=[Guid]::NewGuid().ToString('N').Substring(0,10)
$project="edxso-test-$Group-$suffix"
$port=@{core=18434;recovery=18435;queue=18436;browser=18437;security=18438}[$Group]
$env:EDXSO_TEST_PROJECT=$project
$env:APP_PORT="$port"
$env:PUBLIC_ORIGIN="http://localhost:$port"
$env:TEST_ORIGIN=$env:PUBLIC_ORIGIN
$env:SIMULATION_SECONDS='30'
$env:WORKER_CONCURRENCY='10'
if(-not $env:PLAYWRIGHT_MODULE){$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'}
if(-not $env:BROWSER_EXE){$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'}
$node=if($env:EDXSO_NODE_EXE){$env:EDXSO_NODE_EXE}else{(Get-Command node.exe).Source}
$containers=docker ps -aq --filter "label=com.docker.compose.project=$project"
$volumes=docker volume ls -q --filter "label=com.docker.compose.project=$project"
if($containers -or $volumes){throw 'Test project already exists; refusing to touch it.'}
$scripts=@{core=@('g1.mjs','security.mjs','browser-review.mjs');recovery=@('review-regressions.mjs','exhaustion.mjs');queue=@('outbox.mjs','dispatcher-crash.mjs','duplicate.mjs','fairness.mjs');browser=@('browser-review.mjs');security=@('security.mjs')}[$Group]
Write-Output "TIMESTAMP: $(Get-Date -Format o)"
Write-Output "PROJECT: $project; ORIGIN: $env:TEST_ORIGIN; GROUP: $Group; SIMULATION_SECONDS=$env:SIMULATION_SECONDS; WORKER_CONCURRENCY=$env:WORKER_CONCURRENCY"
try {
 Write-Output "COMMAND: docker compose -p $project up -d --build"
 docker compose -p $project up -d --build
 if($LASTEXITCODE -ne 0){throw 'Isolated stack startup failed'}
 $ready=$false
 for($i=0;$i -lt 30;$i++){try{if((Invoke-RestMethod "$env:TEST_ORIGIN/health/ready").ok){$ready=$true;break}}catch{};Start-Sleep -Seconds 1}
 if(-not $ready){throw 'Isolated API not ready'}
 foreach($script in $scripts){
   Write-Output "COMMAND: node tests/integration/$script"
   & $node "tests/integration/$script"
   if($LASTEXITCODE -ne 0){throw "Test failed: $script"}
 }
 Write-Output "GROUP $Group PASS"
}finally{
 Write-Output "COMMAND: docker compose -p $project down --volumes (only resources created by this run)"
 docker compose -p $project down --volumes
}
