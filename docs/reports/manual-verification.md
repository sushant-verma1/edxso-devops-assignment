# Candidate independent verification

These are instructions, not a claim that you have performed them. Run them from a PowerShell 7 terminal in `C:\Users\user\Downloads\assesment` on the local machine. Use fictional accounts only. Do not share `.env`, `.env.monitoring`, session cookies, or passwords. Never use `--volumes` with the regular project; preserve `edxso-local_pg_data`.

## 1. Check the source and tools

```powershell
Set-Location 'C:\Users\user\Downloads\assesment'
git status --short
git log -1 --oneline
node --version
docker version --format '{{.Server.Version}}'
docker compose version
```

Expected: `git status --short` is empty at a clean release revision; the other commands print a commit and versions. Docker Desktop must be running. A clean status does not prove the application is correct.

## 2. Start and inspect the local stack

Create the ignored configuration only if it does not exist; do not use `-Force` on an existing volume.

```powershell
if (-not (Test-Path .env)) { ./scripts/setup-local.ps1 }
if (-not (Test-Path .env.monitoring)) { ./scripts/setup-monitoring.ps1 }
docker compose --env-file .env --env-file .env.monitoring -f compose.yaml -f compose.monitoring.yaml up -d --build
docker compose --env-file .env --env-file .env.monitoring -f compose.yaml -f compose.monitoring.yaml ps
Invoke-RestMethod 'http://localhost:18431/health/ready'
(Invoke-WebRequest 'http://localhost:18431/metrics' -SkipHttpErrorCheck).StatusCode
docker volume inspect edxso-local_pg_data --format '{{.Name}}'
```

Expected: API, edge, database, Redis and worker are healthy; the monitoring services are running. Readiness prints `ok : True`, the public metrics request returns `404`, and the last command prints `edxso-local_pg_data` if the legacy volume exists on this machine. A missing legacy volume on a different clean machine is not a reason to create or delete one.

## 3. Verify the generation journey

Open `http://localhost:18431`. Register a new fictional account and note its initial balance. Submit a fictional prompt. Expect an accepted job without waiting for generation; while it runs, ten credits are reserved. After at least 30 seconds, expect a completed job and accessible fictional result, with the reservation cleared and ten credits settled once. Do not reuse real credentials or customer prompts.

After an ambiguous network failure or reload, resume the **same unconfirmed intent** using the stored key. A deliberate new submission after a confirmed response is a new intent. Clearing browser data or switching profiles is outside the demonstrated recovery boundary.

## 4. Verify monitoring access

Open `http://localhost:18432` in a private browser window. Expect an authentication prompt. The username is `admin`; open `.env.monitoring` locally in a text editor to read the `GRAFANA_ADMIN_PASSWORD` value. Do not paste the value into a terminal, chat or screenshot. After signing in, expect dashboard cards, an observation timestamp and alert status. The screenshot and measured alert drill are linked from `docs/reports/submission-index.md`; a dashboard page by itself does not prove the incident drill was rerun.

## 5. Run an isolated real-service regression

The test creates its own disposable project and volumes. It needs a working local Node, Playwright and Chrome. On this machine, the following uses the installed Codex Playwright and Google Chrome:

```powershell
$env:PLAYWRIGHT_MODULE = Join-Path $env:USERPROFILE '.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright'
$env:BROWSER_EXE = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
Test-Path $env:PLAYWRIGHT_MODULE
Test-Path $env:BROWSER_EXE
./tests/integration/run-isolated.ps1 -Group surface -Concurrency 10
```

Expected: both `Test-Path` commands return `True`, the output includes `release_bundle_generation_same_origin` and the surface scenarios as `PASS`, then `GROUP surface PASS` and `ENVIRONMENT_RESTORED PASS`. If either path is absent, install the pinned probe dependency with `npm ci --prefix apps/probe --ignore-scripts --no-audit --no-fund`, set `PLAYWRIGHT_MODULE` to `(Resolve-Path './apps/probe/node_modules/playwright').Path`, and point `BROWSER_EXE` to an installed compatible Chrome/Chromium executable. The install needs network access.

If Docker reports address-pool exhaustion, free the regular project's networks without deleting its data, rerun the test, and restore it:

```powershell
docker compose --env-file .env --env-file .env.monitoring -f compose.yaml -f compose.monitoring.yaml down
./tests/integration/run-isolated.ps1 -Group surface -Concurrency 10
docker compose --env-file .env --env-file .env.monitoring -f compose.yaml -f compose.monitoring.yaml up -d --no-build
```

## 6. Review evidence and record your own result

```powershell
Start-Process './docs/reports/incident-postmortem.pdf'
Start-Process './docs/architecture/system.png'
Start-Process './docs/architecture/security.png'
notepad './docs/reports/submission-index.md'
notepad './docs/evidence/g4/report/performance.md'
notepad './docs/security/findings.md'
notepad './docs/ai-disclosure.md'
notepad './checkpoint.md'
```

Expected: the postmortem is two pages, both diagrams are readable, and the performance report discloses the measured submission-p95 increase. Check the linked alert and security retest evidence. Record the date, revision, commands, observed results and any failures you personally saw; tell the agent what you verified before the disclosure is changed.

G3 remains blocked until the actual post-expiry check at or after `2026-12-30T18:29:25.212Z` and an appropriate independent review. The scheduled follow-up is not proof that either occurred. Prometheus UI audits, hosted GitHub Actions and branch protection remain unverified. Publication and submission require your explicit approval.
