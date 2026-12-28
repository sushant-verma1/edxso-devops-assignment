$ErrorActionPreference='Stop'
$project='edxso-g1-rehearsal'
$containers=docker ps -aq --filter "label=com.docker.compose.project=$project"
$volumes=docker volume ls -q --filter "label=com.docker.compose.project=$project"
if($containers -or $volumes){throw 'Rehearsal resources already exist; refusing to replace or delete them.'}
$env:APP_PORT='18432'
$env:PUBLIC_ORIGIN='http://localhost:18432'
try {
  Write-Output "COMMAND: docker compose -p $project up -d --build"
  docker compose -p $project up -d --build
  if($LASTEXITCODE -ne 0){throw 'Compose startup failed'}
  $ready=$false
  for($i=0;$i -lt 20;$i++){try {if((Invoke-RestMethod 'http://localhost:18432/health/ready').ok){$ready=$true;break}}catch{};Start-Sleep -Seconds 1}
  if(-not $ready){throw 'API readiness failed'}
  Write-Output 'CLEAN_START_READY PASS'
} finally {
  Write-Output "COMMAND: docker compose -p $project down --volumes (rehearsal-created resources only)"
  docker compose -p $project down --volumes
}
