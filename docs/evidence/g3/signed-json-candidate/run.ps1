$ErrorActionPreference='Stop'
$name='edxso-test-signed-json-'+[guid]::NewGuid().ToString('N').Substring(0,8)
$names=@('GF_SECURITY_ADMIN_PASSWORD','GRAFANA_ADMIN_PASSWORD','PLAYWRIGHT_MODULE','BROWSER_EXE')
$prior=@{};foreach($n in $names){$prior[$n]=[Environment]::GetEnvironmentVariable($n,'Process')}
try{
 $bytes=New-Object byte[] 32;[Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
 $env:GF_SECURITY_ADMIN_PASSWORD=[Convert]::ToHexString($bytes);$env:GRAFANA_ADMIN_PASSWORD=$env:GF_SECURITY_ADMIN_PASSWORD
 if(-not $env:PLAYWRIGHT_MODULE){$env:PLAYWRIGHT_MODULE=Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'}
 if(-not $env:BROWSER_EXE){$env:BROWSER_EXE=Join-Path $env:USERPROFILE '.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe'}
 Write-Output "TIMESTAMP: $([DateTimeOffset]::UtcNow.ToString('o')); candidate=vendor-signed-json"
 docker run -d --name $name --network edxso-phase2_ops -p 127.0.0.1:18448:3000 -e GF_SECURITY_ADMIN_PASSWORD -e GF_SERVER_ROOT_URL=http://localhost:18448/ -v "${PWD}/docs/evidence/g3/signed-json-candidate/provisioning:/etc/grafana/provisioning:ro" -v "${PWD}/docs/evidence/g3/signed-json-candidate/dashboards:/var/lib/grafana/dashboards:ro" edxso-grafana:signed-json-candidate | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Candidate startup failed'}
 docker network connect edxso-phase2_monitor $name
 if($LASTEXITCODE -ne 0){throw 'Candidate network connection failed'}
 $ready=$false;for($i=0;$i -lt 40;$i++){try{$r=Invoke-WebRequest 'http://127.0.0.1:18448/api/health' -TimeoutSec 2;if($r.StatusCode -eq 200){$ready=$true;break}}catch{};Start-Sleep -Seconds 1}
 if(!$ready){throw 'Candidate readiness failed'}
 node docs/evidence/g3/signed-json-candidate/test.mjs
 if($LASTEXITCODE -ne 0){throw 'Candidate dashboard failed'}
}finally{
 if(docker ps -aq --filter "name=^/$name$"){docker logs $name 2>&1 | Select-String -Pattern 'plugins.signature|plugin.notRegistered|checksum does not match' | ForEach-Object {$_ -replace '(?i)(password|authorization|cookie)=[^ ]+','$1=[redacted]'};docker rm -f $name | Out-Null}
 foreach($n in $names){[Environment]::SetEnvironmentVariable($n,$prior[$n],'Process')}
}
