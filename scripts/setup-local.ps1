param([switch]$Force)
$ErrorActionPreference='Stop'
$file=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../.env'))
if((Test-Path -LiteralPath $file) -and -not $Force){throw '.env already exists; preserve it or explicitly use -Force.'}
function New-Secret { $b=New-Object byte[] 32; [System.Security.Cryptography.RandomNumberGenerator]::Fill($b); return [Convert]::ToHexString($b).ToLowerInvariant() }
$lines=@("DB_OWNER_PASSWORD=$(New-Secret)","DB_API_PASSWORD=$(New-Secret)","DB_WORKER_PASSWORD=$(New-Secret)",'PUBLIC_ORIGIN=http://localhost:18431','APP_PORT=18431','COOKIE_SECURE=false','SIMULATION_SECONDS=30','WORKER_CONCURRENCY=2')
[IO.File]::WriteAllLines($file,$lines)
Write-Output 'Created local .env with randomly generated values. Do not share it.'
