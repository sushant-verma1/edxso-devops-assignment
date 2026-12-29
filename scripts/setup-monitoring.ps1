$ErrorActionPreference='Stop'
$file=[IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../.env.monitoring'))
if(Test-Path -LiteralPath $file){throw '.env.monitoring already exists; preserve it.'}
function New-Secret { $b=New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Fill($b); return [Convert]::ToHexString($b).ToLowerInvariant() }
[IO.File]::WriteAllLines($file,@("DB_PROBE_PASSWORD=$(New-Secret)","GRAFANA_ADMIN_PASSWORD=$(New-Secret)"))
Write-Output 'Created ignored local monitoring credentials. Do not share this file.'
