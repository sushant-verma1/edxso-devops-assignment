param([string]$Image='edxso-prometheus:g3-reviewed',[ValidateSet('current','legacy')][string]$Mode='current')
$ErrorActionPreference='Stop'
$name='edxso-test-prom-ui-'+[guid]::NewGuid().ToString('N').Substring(0,8)
$names=@('PLAYWRIGHT_MODULE','BROWSER_EXE');$prior=@{}
foreach($n in $names){$prior[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
try{
 if(-not $env:PLAYWRIGHT_MODULE){$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'}
 if(-not $env:BROWSER_EXE){$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'}
 Write-Output "TIMESTAMP: $([DateTimeOffset]::UtcNow.ToString('o')); IMAGE: $Image; MODE: $Mode"
 Write-Output 'COMMAND: git rev-parse HEAD';git rev-parse HEAD
 Write-Output 'COMMAND: git status --short';git status --short
 $id=docker image inspect $Image --format '{{.Id}}';if($LASTEXITCODE -ne 0){throw 'Image missing'};Write-Output "IMAGE_ID: $id"
 $serviceArgs=@('--config.file=/etc/prometheus/prometheus.yml','--storage.tsdb.path=/prometheus')
 if($Mode -eq 'legacy'){$serviceArgs+='--enable-feature=old-ui'}
 docker run -d --name $name -p 127.0.0.1:18448:9090 $Image @serviceArgs | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Candidate startup failed'}
 $ready=$false;for($i=0;$i -lt 30;$i++){try{$r=Invoke-WebRequest 'http://127.0.0.1:18448/-/ready' -TimeoutSec 2;if($r.StatusCode -eq 200){$ready=$true;break}}catch{};Start-Sleep -Seconds 1}
 if(!$ready){throw 'Candidate readiness failed'}
 node scripts/monitoring/test-prometheus-ui.mjs $Mode
 if($LASTEXITCODE -ne 0){throw 'Prometheus UI browser test failed'}
}finally{
 if(docker ps -aq --filter "name=^/$name$"){docker rm -f $name | Out-Null}
 foreach($n in $names){[Environment]::SetEnvironmentVariable($n,$prior[$n],'Process')}
}
