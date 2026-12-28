$ErrorActionPreference = 'Stop'
$node = 'C:\Program Files\nodejs\node.exe'
$npm = 'C:\Program Files\nodejs\node_modules\npm\bin\npm-cli.js'
function Run-Checked([string]$label, [scriptblock]$command) {
    Write-Output "`nCOMMAND: $label"
    & $command
    $code = $LASTEXITCODE
    Write-Output "EXIT: $code"
    if ($code -ne 0) { throw "Command failed: $label" }
}
Run-Checked 'node --version (explicit Program Files path)' { & $node --version }
Run-Checked 'npm-cli.js --version (explicit Program Files path)' { & $node $npm --version }
Run-Checked 'npm-cli.js config get prefix' { & $node $npm config get prefix }
Run-Checked 'npm-cli.js ls --depth=0' { & $node $npm ls --depth=0 }
Run-Checked 'docker version --format server' { docker version --format '{{.Server.Version}} {{.Server.Os}}/{{.Server.Arch}}' }
Run-Checked 'docker compose version' { docker compose version }
Run-Checked 'git --version' { git --version }
foreach ($image in @(
  'node:24.24.0-bookworm-slim', 'postgres:17.12-bookworm', 'redis:8.2.13-bookworm',
  'prom/prometheus:v3.13.7', 'grafana/grafana:13.3.4', 'grafana/k6:2.4.0',
  'owasp/modsecurity-crs:4.25.3-nginx-202612220412-lts'
)) {
    Run-Checked "docker buildx imagetools inspect $image" {
        docker buildx imagetools inspect $image | Select-Object -First 3
    }
}
Run-Checked 'docker run pinned node image node --version' {
    docker run --rm 'node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202' node --version
}
Write-Output '`nChecks above verify environment and registry metadata only; no application or security controls were tested.'
