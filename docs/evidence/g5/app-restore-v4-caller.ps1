$ErrorActionPreference='Stop'
$project='edxso-test-restore-'+[guid]::NewGuid().ToString('N').Substring(0,10);$created=$false
$names=@('EDXSO_TEST_PROJECT','APP_PORT','PUBLIC_ORIGIN','TEST_ORIGIN','SIMULATION_SECONDS','WORKER_CONCURRENCY')
$prior=@{};foreach($name in $names){$prior[$name]=[Environment]::GetEnvironmentVariable($name,'Process')}
$env:EDXSO_TEST_PROJECT=$project;$env:APP_PORT='18452';$env:PUBLIC_ORIGIN='http://localhost:18452';$env:TEST_ORIGIN=$env:PUBLIC_ORIGIN;$env:SIMULATION_SECONDS='30';$env:WORKER_CONCURRENCY='10'
try{
 "UTC=$([DateTimeOffset]::UtcNow.ToString('o')) PROJECT=$project";git rev-parse HEAD
 "CALLER_SHA256=$((Get-FileHash -Algorithm SHA256 -LiteralPath 'docs/evidence/g5/app-restore-v4-caller.ps1').Hash)"
 "COMPARISON_SHA256=$((Get-FileHash -Algorithm SHA256 -LiteralPath 'docs/evidence/g5/independent-cluster-compare-v4.sh').Hash)"
 $created=$true;docker compose -p $project up -d --build;if($LASTEXITCODE -ne 0){throw 'startup failed'}
 $edge=docker compose -p $project ps -q edge;$deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);do{$health=docker inspect --format '{{.State.Health.Status}}' $edge;if($health -eq 'healthy'){break};Start-Sleep 2}while([DateTimeOffset]::UtcNow -lt $deadline);if($health -ne 'healthy'){throw 'edge not ready'}
 node tests/integration/g1.mjs;if($LASTEXITCODE -ne 0){throw 'pre-backup app fixture failed'}
 docker compose -p $project stop worker api | Out-Null;if($LASTEXITCODE -ne 0){throw 'quiesce failed'}
 $q="SELECT (SELECT count(*) FROM app.jobs)::text||','||(SELECT count(*) FROM app.ledger)::text||','||(SELECT coalesce(sum(balance),0) FROM app.credit_accounts)::text||','||(SELECT coalesce(sum(reserved),0) FROM app.credit_accounts)::text"
 $before=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c $q;if($LASTEXITCODE -ne 0){throw 'source query failed'}
 docker compose -p $project exec -T db sh -c 'pg_dump -U migration_owner -Fc -f /tmp/edxso-test.dump edxso && createdb -U migration_owner edxso_restored && pg_restore -U migration_owner -d edxso_restored /tmp/edxso-test.dump';if($LASTEXITCODE -ne 0){throw 'database restore failed'}
 $after=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso_restored -c $q;if($LASTEXITCODE -ne 0 -or $after -cne $before){throw 'restored aggregate mismatch'}
 "DATABASE_AGGREGATES_MATCH=$before"
 docker cp docs/evidence/g5/independent-cluster-compare-v4.sh "${project}-db-1:/tmp/independent-restore.sh";if($LASTEXITCODE -ne 0){throw 'copy independent-cluster test failed'}
 docker compose -p $project exec -T -u postgres db sh /tmp/independent-restore.sh;if($LASTEXITCODE -ne 0){throw 'independent-cluster restore comparison failed'}
 foreach($table in @('jobs','ledger','credit_accounts','reservations')){
  $fingerprint="SELECT md5(coalesce(string_agg(row_to_json(t)::text, '' ORDER BY row_to_json(t)::text),'')) FROM app.$table t"
  $a=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c $fingerprint
  $b=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso_restored -c $fingerprint
  if($LASTEXITCODE -ne 0 -or $a -cne $b){throw "Data mismatch: $table"}; "ROW_CONTENT_MATCH=$table"
 }
 $policy="SELECT schemaname,tablename,policyname,permissive,roles,cmd,qual,with_check FROM pg_policies WHERE schemaname='app' ORDER BY 1,2,3"
 $a=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso -c $policy
 $b=docker compose -p $project exec -T db psql -X -A -t -v ON_ERROR_STOP=1 -U migration_owner -d edxso_restored -c $policy
 if($LASTEXITCODE -ne 0 -or (Compare-Object $a $b)){throw 'RLS policy mismatch'}; "RLS_POLICY_DEFINITIONS_MATCH=$($a.Count)"
 'ROLES_SCOPE=existing_cluster_roles_not_independently_restored' 
 docker compose -p $project exec -T db psql -X -v ON_ERROR_STOP=1 -U migration_owner -d postgres -c 'ALTER DATABASE edxso RENAME TO edxso_original';if($LASTEXITCODE -ne 0){throw 'rename original failed'}
 docker compose -p $project exec -T db psql -X -v ON_ERROR_STOP=1 -U migration_owner -d postgres -c 'ALTER DATABASE edxso_restored RENAME TO edxso';if($LASTEXITCODE -ne 0){throw 'rename restored failed'}
 docker compose -p $project up -d --no-deps api worker;if($LASTEXITCODE -ne 0){throw 'app restart failed'}
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);do{try{$v=Invoke-RestMethod "$env:TEST_ORIGIN/health/ready";if($v.ok){break}}catch{};Start-Sleep 2}while([DateTimeOffset]::UtcNow -lt $deadline);if(!$v.ok){throw 'restored app not ready'}
 node tests/integration/g1.mjs;if($LASTEXITCODE -ne 0){throw 'post-restore app fixture failed'}
 'RESTORE_SAME_REVISION_APP_PASS; earlier_image_migration_compatibility=NOT_TESTED'
}finally{
 try{if($created){docker compose -p $project down --volumes;if($LASTEXITCODE -ne 0){throw 'disposable fixture cleanup failed'}};'DISPOSABLE_FIXTURE_CLEANUP_COMPLETE'}
 finally{foreach($name in $names){[Environment]::SetEnvironmentVariable($name,$prior[$name],'Process')};'ENVIRONMENT_RESTORED'}
}
