$ErrorActionPreference='Stop'
$tag=[guid]::NewGuid().ToString('N').Substring(0,10);$name="edxso-test-backup-$tag";$network="edxso-test-backup-$tag";$password=[Convert]::ToHexString([Security.Cryptography.RandomNumberGenerator]::GetBytes(24));$created=$false
try{
 "UTC=$([DateTimeOffset]::UtcNow.ToString('o')) SCENARIO=disposable_database_dump_restore"
 docker network create --internal $network | Out-Null;if($LASTEXITCODE -ne 0){throw 'network failed'};$created=$true
 docker run -d --name $name --network $network -e POSTGRES_USER=migration_owner -e "POSTGRES_PASSWORD=$password" -e POSTGRES_DB=fixture edxso-phase2-db | Out-Null;if($LASTEXITCODE -ne 0){throw 'container failed'}
 $deadline=[DateTimeOffset]::UtcNow.AddSeconds(90);do{docker exec $name pg_isready -U migration_owner -d fixture *> $null;if($LASTEXITCODE -eq 0){break};Start-Sleep 2}while([DateTimeOffset]::UtcNow -lt $deadline);if($LASTEXITCODE -ne 0){throw 'database not ready'}
 docker exec $name psql -X -v ON_ERROR_STOP=1 -U migration_owner -d fixture -c "CREATE TABLE fixture_ledger (id integer PRIMARY KEY, balance integer NOT NULL); INSERT INTO fixture_ledger VALUES (1,90),(2,100);" | Out-Null;if($LASTEXITCODE -ne 0){throw 'fixture failed'}
 docker exec $name sh -c 'pg_dump -U migration_owner -Fc -f /tmp/fixture.dump fixture && createdb -U migration_owner fixture_restored && pg_restore -U migration_owner -d fixture_restored /tmp/fixture.dump' | Out-Null;if($LASTEXITCODE -ne 0){throw 'restore failed'}
 $r=docker exec $name psql -X -A -t -F '|' -U migration_owner -d fixture_restored -c 'SELECT count(*),sum(balance) FROM fixture_ledger';if($LASTEXITCODE -ne 0 -or $r -ne '2|190'){throw 'restored data mismatch'}
 $rows=@(docker exec $name psql -X -A -t -F '|' -U migration_owner -d fixture_restored -c 'SELECT id,balance FROM fixture_ledger ORDER BY id');if($LASTEXITCODE -ne 0 -or $rows.Count -ne 2 -or $rows[0] -cne '1|90' -or $rows[1] -cne '2|100'){throw 'restored fixture row identity mismatch'}
 'RESTORED_EXACT_FIXTURE_ROWS PASS count=2'
 'BACKUP_RESTORE_FIXTURE PASS rows=2 sum=190; scope=single-disposable-postgres-image; full-app-rollback=NOT_TESTED'
}finally{if($created){docker rm -f $name 2>$null | Out-Null;docker network rm $network | Out-Null};$password=$null}
