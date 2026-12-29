# Run in PowerShell from repository root; requires the pinned local Gitleaks image.
$ErrorActionPreference = 'Stop'
$fixture = Join-Path (Resolve-Path 'docs/evidence/private') ('g5-positive-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $fixture | Out-Null
try {
  $bytes = New-Object byte[] 27
  [System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
  $token = 'ghp_' + [Convert]::ToBase64String($bytes).Replace('+','A').Replace('/','B')
  Set-Content -LiteralPath (Join-Path $fixture 'input.txt') -Value ("github_token = '" + $token + "'")
  docker run --rm -v "${fixture}:/fixture:ro" -w /fixture ghcr.io/gitleaks/gitleaks:v8.30.1@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f dir /fixture --redact --no-banner --exit-code 1
  if ($LASTEXITCODE -ne 1) { throw "Expected synthetic credential detection (exit 1), got $LASTEXITCODE" }
  'POSITIVE_CONTROL=PASS'
} finally {
  Remove-Item -LiteralPath $fixture -Recurse -Force
}
