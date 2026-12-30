$ErrorActionPreference='Stop'
$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'
$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'
$image=docker inspect --format '{{.Image}}' edxso-test-monitoring-4b2ac404c1-prometheus-1
if($image -notmatch '^sha256:[a-f0-9]{64}$'){throw 'Missing image'}
"IMAGE_ID=$image"
foreach($test in @('alerts.test.yml','dashboard-boundaries.test.yml')){
 docker run --rm -v "${PWD}/infra/prometheus:/etc/prometheus:ro" --entrypoint /bin/promtool $image test rules "/etc/prometheus/$test"
 if($LASTEXITCODE){throw "Rule suite failed $test"}
}
foreach($mode in @('current','legacy')){
 $flags=@('--config.file=/etc/prometheus/prometheus.yml','--storage.tsdb.path=/prometheus')
 if($mode -eq 'legacy'){$flags+='--enable-feature=old-ui'}
 $id=docker run -d --rm -p 127.0.0.1:18448:9090 $image @flags
 if($LASTEXITCODE -or $id -notmatch '^[a-f0-9]{64}$'){throw 'Failed to start isolated UI'}
 try{
  $until=[datetime]::UtcNow.AddSeconds(50)
  do {Start-Sleep -Seconds 1
    try{$ready=(Invoke-WebRequest 'http://127.0.0.1:18448/-/ready' -TimeoutSec 3).StatusCode -eq 200}catch{$ready=$false}
  }until($ready -or [datetime]::UtcNow -gt $until)
  if(!$ready){throw 'Readiness timeout'}
  $page=(Invoke-WebRequest 'http://127.0.0.1:18448/graph' -TimeoutSec 5).Content
  $legacy=$page.Contains('/static/js/main.')
  if(($mode -eq 'legacy') -ne $legacy){throw "Unexpected UI for $mode"}
  "MODE=$mode legacy_marker=$legacy"
  node scripts/monitoring/test-prometheus-ui.mjs $mode docs/evidence/g3/minifier-retest/drill
  if($LASTEXITCODE){throw "Browser regression failed $mode"}
 }finally{docker stop $id | Out-Null}
}
