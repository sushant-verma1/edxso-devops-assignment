$ErrorActionPreference='Stop'
$project='edxso-test-rollback-'+[guid]::NewGuid().ToString('N').Substring(0,10);$created=$false
$env:EDXSO_TEST_PROJECT=$project;$env:APP_PORT='18453';$env:PUBLIC_ORIGIN='http://localhost:18453';$env:TEST_ORIGIN=$env:PUBLIC_ORIGIN;$env:SIMULATION_SECONDS='30';$env:WORKER_CONCURRENCY='10'
try {
 "UTC=$([DateTimeOffset]::UtcNow.ToString('o')) PROJECT=$project CURRENT=$(git rev-parse HEAD) PRIOR=f7b41af2fd909010cfd67ea6fea19ac057403ce1"
 $diff=git diff --name-only f7b41af HEAD -- apps packages/db; if($LASTEXITCODE -ne 0 -or $diff){throw 'application or migration sources differ'}; 'APPLICATION_AND_DB_SOURCE_IDENTICAL_TO_PRIOR=YES'
 $created=$true; docker compose -p $project up -d --build; if($LASTEXITCODE -ne 0){throw 'startup failed'}
 $edge=docker compose -p $project ps -q edge;$deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);do{$health=docker inspect --format '{{.State.Health.Status}}' $edge;if($health -eq 'healthy'){break};Start-Sleep 2}while([DateTimeOffset]::UtcNow -lt $deadline);if($health -ne 'healthy'){throw 'edge not ready'}
 node tests/integration/g1.mjs;if($LASTEXITCODE -ne 0){throw 'before rollback integration failed'}
 docker compose -p $project stop worker api | Out-Null;if($LASTEXITCODE -ne 0){throw 'stop failed'}
 foreach($service in @('api','worker')) { $old="edxso-test-load-0a0427e035-${service}:latest"; docker image inspect $old --format '{{.Id}}'; if($LASTEXITCODE -ne 0){throw 'prior image missing'}; docker tag $old "${project}-${service}:latest";if($LASTEXITCODE -ne 0){throw 'tag failed'} }
 docker compose -p $project up -d --no-build --no-deps --force-recreate api worker;if($LASTEXITCODE -ne 0){throw 'previous images failed to start'}
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);do{try{$v=Invoke-RestMethod "$env:TEST_ORIGIN/health/ready";if($v.ok){break}}catch{};Start-Sleep 2}while([DateTimeOffset]::UtcNow -lt $deadline);if(!$v.ok){throw 'rollback app not ready'}
 node tests/integration/g1.mjs;if($LASTEXITCODE -ne 0){throw 'post rollback integration failed'}
 'PRIOR_IMAGE_ROLLBACK_PASS; source_and_migrations_identical_to_current=YES; cross_migration_rollback=NOT_TESTED'
}finally{if($created){docker compose -p $project down --volumes};'DISPOSABLE_FIXTURE_CLEANUP_COMPLETE'}

