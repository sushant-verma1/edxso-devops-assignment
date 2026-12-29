param([string]$Image='edxso-grafana:plugin-candidate')
$ErrorActionPreference='Stop'
$name='edxso-test-grafana-'+[guid]::NewGuid().ToString('N').Substring(0,10)
$names=@('GF_SECURITY_ADMIN_PASSWORD','GRAFANA_ADMIN_PASSWORD','GRAFANA_ORIGIN','PLAYWRIGHT_MODULE','BROWSER_EXE')
$prior=@{};foreach($n in $names){$prior[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
try {
 $bytes=New-Object byte[] 32;[Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
 $env:GF_SECURITY_ADMIN_PASSWORD=[Convert]::ToHexString($bytes);$env:GRAFANA_ADMIN_PASSWORD=$env:GF_SECURITY_ADMIN_PASSWORD
 $env:GRAFANA_ORIGIN='http://localhost:18448'
 if(-not $env:PLAYWRIGHT_MODULE){$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'}
 if(-not $env:BROWSER_EXE){$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'}
 Write-Output "TIMESTAMP: $([DateTimeOffset]::UtcNow.ToString('o')); IMAGE: $Image"
 docker run -d --name $name --network edxso-phase2_ops -p 127.0.0.1:18448:3000 -e GF_SECURITY_ADMIN_PASSWORD -e GF_SERVER_ROOT_URL=http://localhost:18448/ -v "${PWD}/infra/grafana/provisioning:/etc/grafana/provisioning:ro" -v "${PWD}/infra/grafana/dashboards:/var/lib/grafana/dashboards:ro" $Image | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Candidate startup failed'}
 docker network connect edxso-phase2_monitor $name
 if($LASTEXITCODE -ne 0){throw 'Candidate monitoring network connection failed'}
 $ready=$false;for($i=0;$i -lt 40;$i++){try{$response=Invoke-WebRequest 'http://127.0.0.1:18448/api/health' -TimeoutSec 2;if($response.StatusCode -eq 200){$ready=$true;break}}catch{};Start-Sleep -Seconds 1}
 if(!$ready){throw 'Candidate readiness failed'}
 $token=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes('admin:'+$env:GRAFANA_ADMIN_PASSWORD))
 $health=Invoke-RestMethod 'http://127.0.0.1:18448/api/datasources/uid/prometheus/health' -Headers @{Authorization="Basic $token"} -TimeoutSec 15
 Write-Output "DATASOURCE_HEALTH: status=$($health.status)"
 if($health.status -ne 'OK'){throw 'Datasource health failed'}
 node scripts/monitoring/capture-dashboard.mjs docs/evidence/g3/grafana-plugin-candidate-retest.png
 if($LASTEXITCODE -ne 0){throw 'Candidate dashboard capture failed'}
 Write-Output 'GRAFANA_CANDIDATE DATASOURCE AND CAPTURE PASS'
} finally {
 if(docker ps -aq --filter "name=^/$name$"){docker logs $name 2>&1 | Select-String -Pattern 'logger=plugins|plugin.*(error|fail)|signature|integrity' | ForEach-Object {$_ -replace '(?i)(password|authorization|cookie)=[^ ]+','$1=[redacted]'};docker rm -f $name | Out-Null}
 foreach($n in $names){[Environment]::SetEnvironmentVariable($n,$prior[$n],'Process')}
}
