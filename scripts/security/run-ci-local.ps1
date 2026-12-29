$ErrorActionPreference='Stop'
Write-Output "TIMESTAMP: $(Get-Date -Format o)"
Write-Output 'COMMAND: git rev-parse HEAD';git rev-parse HEAD
Write-Output 'COMMAND: git status --short';git status --short
Write-Output 'COMMAND: node --version';node --version
Write-Output 'COMMAND: docker version --format server';docker version --format '{{.Server.Version}} {{.Server.Os}}/{{.Server.Arch}}'
Write-Output 'COMMAND: docker compose version';docker compose version
Write-Output 'COMMAND: bash scripts/security/ci-integration.sh'
$bash=if($env:EDXSO_BASH_EXE){$env:EDXSO_BASH_EXE}else{(Get-Command bash).Source}
& $bash scripts/security/ci-integration.sh
if($LASTEXITCODE -ne 0){throw 'CI integration failed'}
