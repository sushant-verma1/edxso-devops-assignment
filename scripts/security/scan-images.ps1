param([string]$Project = 'edxso-test-scan')
$ErrorActionPreference='Stop'
if($Project -notmatch '^edxso-test-[a-z0-9-]+$'){throw 'Refusing unsafe image project name'}
$scanner='aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36'
$cache='edxso-trivy-'+[guid]::NewGuid().ToString('N').Substring(0,12)
$dir=Join-Path ([IO.Path]::GetTempPath()) ('edxso-scan-'+[guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $dir | Out-Null
docker volume create $cache | Out-Null
try {
 Write-Output "TIMESTAMP: $(Get-Date -Format o)"
 Write-Output 'COMMAND: git rev-parse HEAD';git rev-parse HEAD
 Write-Output 'COMMAND: git status --short';git status --short
 Write-Output "COMMAND: docker compose -p $Project build api db redis"
 docker compose -p $Project build api db redis | Out-Null
 if($LASTEXITCODE -ne 0){throw 'Image build failed'}
 $targets=@(@{Name='app';Image="${Project}-api:latest"},@{Name='postgres';Image="${Project}-db:latest"},@{Name='redis';Image="${Project}-redis:latest"},@{Name='waf';Image='owasp/modsecurity-crs:4.25.3-nginx-alpine-202612220412-lts@sha256:a382a12313fd81319d83d15450288828a21ef62bfd5247d44a9f9d622a7f1c44'})
 $failed=$false
 foreach($target in $targets){
  $id=docker image inspect $target.Image --format '{{.Id}}';if($LASTEXITCODE -ne 0){throw 'Image inspection failed'}
  Write-Output "TARGET: $($target.Name); IMAGE: $($target.Image); IMAGE_ID: $id"
  Write-Output "COMMAND: trivy image --no-progress --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json $($target.Image)"
  docker run --rm -v /var/run/docker.sock:/var/run/docker.sock -v "${cache}:/root/.cache/" -v "${dir}:/reports" $scanner image --no-progress --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --format json --output "/reports/$($target.Name).json" $target.Image 2>$null
  $code=$LASTEXITCODE;$reportPath=Join-Path $dir ($target.Name+'.json')
  if(!(Test-Path -LiteralPath $reportPath)){throw "Scanner did not produce a report for $($target.Name)"}
  $report=Get-Content -Raw -LiteralPath $reportPath | ConvertFrom-Json
  $findings=@($report.Results | ForEach-Object {$_.Vulnerabilities} | Where-Object {$_})
  Write-Output "RESULT: exit=$code; high_critical=$($findings.Count)"
  foreach($finding in $findings){Write-Output "FINDING: $($finding.VulnerabilityID) $($finding.PkgName) $($finding.Severity) $($finding.Status)"}
  if($code -ne 0){$failed=$true}
 }
 Write-Output 'COMMAND: trivy --version (including downloaded database metadata)'
 docker run --rm -v "${cache}:/root/.cache/" $scanner --version
 if($LASTEXITCODE -ne 0){throw 'Scanner version failed'}
 if($failed){throw 'One or more image vulnerability gates failed'}
 Write-Output 'ALL IMAGE GATES PASS'
}finally{
 docker volume rm $cache | Out-Null
 if((Split-Path -Leaf $dir) -like 'edxso-scan-*'){Remove-Item -LiteralPath $dir -Recurse -Force}
}
