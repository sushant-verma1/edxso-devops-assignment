$ErrorActionPreference='Stop'
$project='edxso-test-failure-'+[guid]::NewGuid().ToString('N').Substring(0,10)
$legacyWasPresent=!!(docker volume ls -q --filter 'name=^edxso-local_pg_data$')
$env:EDXSO_TEST_PROJECT=$project;$env:TEST_ORIGIN='http://localhost:18449';$env:APP_PORT='18449';$env:PUBLIC_ORIGIN=$env:TEST_ORIGIN;$env:COOKIE_SECURE='false';$env:SIMULATION_SECONDS='30';$env:WORKER_CONCURRENCY='2';$env:FRONTEND_GENERATE_API_BASE='/api'
try {
 Write-Output "TIMESTAMP=$([DateTimeOffset]::UtcNow.ToString('o')) PROJECT=$project"
 Write-Output 'REVISION:';git rev-parse HEAD
 Write-Output 'COMMAND: isolated compose up -d --build';docker compose -p $project up -d --build;if($LASTEXITCODE -ne 0){throw 'Isolated failure fixture startup failed'}
 $edge=docker compose -p $project ps -q edge
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(90)
 do{$health=docker inspect --format '{{.State.Health.Status}}' $edge;if($health -eq 'healthy'){break};Start-Sleep -Seconds 2}while([DateTimeOffset]::UtcNow -lt $deadline)
 if($health -ne 'healthy'){throw 'Edge did not become healthy'}
 Write-Output 'EDGE_HEALTHY=true'
 Write-Output 'COMMAND: failure-correlation.mjs';node tests/integration/failure-correlation.mjs;if($LASTEXITCODE -ne 0){throw 'Failure correlation test failed'}
}finally{
 Write-Output "COMMAND: docker compose -p $project down --volumes (isolated fixture only)";docker compose -p $project down --volumes
 if($legacyWasPresent -and !(docker volume ls -q --filter 'name=^edxso-local_pg_data$')){throw 'Legacy volume missing'}
 Write-Output "LEGACY_VOLUME_PRESENT_AT_START=$legacyWasPresent PRESERVATION_CHECK=PASS"
}
