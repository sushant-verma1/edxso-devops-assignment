param([Parameter(Mandatory=$true)][string]$OutputDir)
$ErrorActionPreference='Stop'
$revision='cc2a702d3833dcdb115465827b2820cdef8a0a38'
$workspace=Join-Path ([IO.Path]::GetTempPath()) ('edxso-alertmanager-ui-'+[guid]::NewGuid().ToString('N'))
$manifests=Join-Path (Get-Location) 'infra/alertmanager/ui-build'
$prior=[Environment]::GetEnvironmentVariable('ELM_HOME','Process')
if(Test-Path -LiteralPath $OutputDir){throw 'Output directory already exists; select a new directory'}
New-Item -ItemType Directory -Path $workspace | Out-Null
try {
 $env:ELM_HOME=Join-Path $workspace 'elm-home'
 $source=Join-Path $workspace 'source'
 Write-Output "TIMESTAMP: $([DateTimeOffset]::UtcNow.ToString('o')); OFFICIAL_REVISION: $revision"
 git clone --depth 1 --branch v0.35.1 https://github.com/prometheus/alertmanager.git $source
 if($LASTEXITCODE -ne 0){throw 'Official source checkout failed'}
 $actual=git -C $source rev-parse HEAD
 if($LASTEXITCODE -ne 0 -or $actual -ne $revision){throw 'Unexpected source revision'}
 $app=Join-Path $source 'ui/app'
 Copy-Item -LiteralPath (Join-Path $manifests 'package.json'),(Join-Path $manifests 'package-lock.json') -Destination $app -Force
 Push-Location $app
 try {
  npm ci --no-audit --no-fund
  if($LASTEXITCODE -ne 0){throw 'Locked UI install failed'}
  npm audit --audit-level=high
  if($LASTEXITCODE -ne 0){throw 'UI dependency gate failed'}
  npm run build
  if($LASTEXITCODE -ne 0){throw 'UI build failed'}
 } finally {Pop-Location}
 New-Item -ItemType Directory -Path $OutputDir | Out-Null
 Copy-Item -LiteralPath (Join-Path $app 'dist/elm') -Destination $OutputDir -Recurse
 Get-ChildItem -LiteralPath $OutputDir -Recurse -File | Sort-Object FullName | ForEach-Object { $hash=Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256; Write-Output "ASSET: $($_.Name) $($hash.Hash)" }
 Write-Output 'ALERTMANAGER UI BUILD PASS'
} finally {
 [Environment]::SetEnvironmentVariable('ELM_HOME',$prior,'Process')
 Write-Output "TEMP_BUILD_RETAINED: $workspace"
}
