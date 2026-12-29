$ErrorActionPreference='Stop'
Write-Output "TIMESTAMP: $(Get-Date -Format o)"
Write-Output 'COMMAND: git rev-parse HEAD';git rev-parse HEAD
Write-Output 'COMMAND: git status --short';git status --short
Write-Output 'COMMAND: node --version';node --version
Write-Output 'COMMAND: docker version --format server';docker version --format '{{.Server.Version}} {{.Server.Os}}/{{.Server.Arch}}'
Write-Output 'COMMAND: docker compose version';docker compose version
Write-Output 'COMMAND: powershell scripts/security/check-edge-health.ps1'
$edge=docker compose ps -q edge
if(!$edge){throw 'Default edge is not running'}
$ready=$false
for($i=0;$i -lt 18;$i++){
 $state=docker inspect --format '{{.State.Health.Status}}' $edge
 if($state -eq 'healthy'){$ready=$true;break}
 Start-Sleep -Seconds 5
}
if(!$ready){throw 'Edge did not become healthy'}
for($i=1;$i -le 3;$i++){
 if($i -gt 1){Start-Sleep -Seconds 11}
 $state=docker inspect --format '{{.State.Health.Status}}' $edge
 node -e "fetch('http://127.0.0.1:18431/health/ready',{signal:AbortSignal.timeout(3000)}).then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
 if($state -ne 'healthy' -or $LASTEXITCODE -ne 0){throw "Edge health observation $i failed"}
 Write-Output "OBSERVATION: $i; edge=$state; host_readiness=PASS; timestamp=$(Get-Date -Format o)"
}
$db=docker compose ps -q db
$mounts=docker inspect --format '{{range .Mounts}}{{.Name}} {{end}}' $db
if($mounts -notmatch 'edxso-phase2_pg_data' -or $mounts -match 'edxso-local_pg_data'){throw 'Unexpected default database volume'}
if(!(docker volume ls -q --filter 'name=^edxso-local_pg_data$')){throw 'Legacy database volume missing'}
if(docker ps -q --filter 'label=com.docker.compose.project=edxso-local'){throw 'Legacy stack still running'}
Write-Output 'DEFAULT PROJECT HEALTH AND LEGACY VOLUME CHECK PASS'
