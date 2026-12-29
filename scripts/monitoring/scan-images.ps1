$ErrorActionPreference='Stop'
$scanner='aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36'
$cache='edxso-monitoring-scan-'+[guid]::NewGuid().ToString('N').Substring(0,12)
$dir=Join-Path ([IO.Path]::GetTempPath()) ('edxso-monitoring-scan-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
docker volume create $cache | Out-Null
try {
 Write-Output "TIMESTAMP: $([DateTimeOffset]::UtcNow.ToString('o'))"
 Write-Output 'COMMAND: git rev-parse HEAD'; git rev-parse HEAD
 Write-Output 'COMMAND: docker build dashboard runtime'; docker build -t edxso-dashboard:scan . | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Dashboard image build failed'}
 Write-Output 'COMMAND: docker build probe'; docker build -t edxso-monitoring-probe:scan -f apps/probe/Dockerfile . | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Probe image build failed'}
 Write-Output 'COMMAND: docker build Prometheus'; docker build -t edxso-prometheus:scan -f infra/prometheus/Dockerfile . | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Prometheus image build failed'}
 Write-Output 'COMMAND: docker build Alertmanager'; docker build -t edxso-alertmanager:scan -f infra/alertmanager/Dockerfile . | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Alertmanager image build failed'}
 $targets=@(
  @{Name='probe';Image='edxso-monitoring-probe:scan'},
  @{Name='prometheus';Image='edxso-prometheus:scan'},
  @{Name='dashboard';Image='edxso-dashboard:scan'},
  @{Name='alertmanager';Image='edxso-alertmanager:scan'})
 $failed=$false
 foreach($target in $targets){
  $id=docker image inspect $target.Image --format '{{.Id}}'; if($LASTEXITCODE -ne 0){throw 'Image inspection failed'}
  Write-Output "TARGET: $($target.Name); IMAGE: $($target.Image); IMAGE_ID: $id"
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "${cache}:/root/.cache/" -v "${dir}:/reports" $scanner image --no-progress --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "/reports/$($target.Name).json" $target.Image 2>$null
  $code=$LASTEXITCODE; $path=Join-Path $dir ($target.Name+'.json'); if(!(Test-Path -LiteralPath $path)){throw 'Scanner did not produce a report'}
  $report=Get-Content -Raw -LiteralPath $path | ConvertFrom-Json
  $findings=@($report.Results | ForEach-Object {$_.Vulnerabilities} | Where-Object {$_})
  Write-Output "RESULT: exit=$code; high_critical=$($findings.Count)"
  foreach($finding in $findings){Write-Output "FINDING: $($finding.VulnerabilityID) $($finding.PkgName) $($finding.Severity) $($finding.Status)"}
  if($code -ne 0){$failed=$true}
 }
 docker run --rm -v "${cache}:/root/.cache/" $scanner --version
 if($failed){throw 'One or more monitoring image gates failed'}
 Write-Output 'ALL MONITORING IMAGE GATES PASS'
} finally {
 docker volume rm $cache | Out-Null
 $resolved=[IO.Path]::GetFullPath($dir)
 $tempRoot=[IO.Path]::GetFullPath([IO.Path]::GetTempPath())
 if(!$resolved.StartsWith($tempRoot,[StringComparison]::OrdinalIgnoreCase) -or (Split-Path -Leaf $resolved) -notlike 'edxso-monitoring-scan-*'){throw 'Refusing unsafe temporary cleanup path'}
 Remove-Item -LiteralPath $resolved -Recurse -Force
}
