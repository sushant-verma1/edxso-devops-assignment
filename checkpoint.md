# Checkpoint register — EDXSO Assignment 1

**Project:** Simulated AI video generation / DevSecOps demo  
**Initial status:** NOT STARTED. Planning documents drafted; no implementation, tests, scans, deployment, or assignment evidence verified.  
**Receipt timestamp (IST):** TBD by candidate  
**Submission deadline (IST):** Receipt + 72h, TBD  
**Current phase:** Phase 3 — IN PROGRESS; candidate approved G2 and authorized Phase 3
**Working branch / commit:** Git initialized on master; initial commit and review recorded in the latest report below.  
**Next action:** Implement and verify local monitoring, alerts, browser synthetic incident detection and recovery, then obtain a fresh independent GPT-6.3 Astra High G3 review. Candidate independent verification remains pending; Phase 4 requires separate approval.

## Status conventions
- **NOT STARTED** — work not yet performed.
- **IN PROGRESS** — actively implementing or validating.
- **PASS** — gate criteria met with reproducible evidence and actual observed results.
- **FAIL** — gate test executed and unmet; specify corrective action.
- **BLOCKED** — cannot proceed due to missing access/resource/decision; specify dependency and fallback.
- **PARTIAL** — some criteria met; cannot be called PASS.

## Mandatory independent review at every phase gate

Before any G0–G5 gate is passed, and whenever an architectural review, security review, implementation verification or checkpoint approval is needed, the primary agent must check model and effort availability and spawn a dedicated **GPT-6.3 Astra with High reasoning effort** assessment reviewer, explicitly setting both. The reviewer acts as a strict EDXSO evaluator, independently reads the assignment and applicable repository, implementation, test results and evidence, challenges assumptions and unsupported claims, assesses the official weighted criteria, ranks findings Critical/High/Medium/Low, and issues PASS/PARTIAL/FAIL/BLOCKED with reasons and actionable remediation. The reviewer does not modify implementation files.

Record reviewer model and reasoning effort, scope, verdict, findings, remediation and supporting evidence in each gate report. The primary agent resolves findings and requests a fresh independent review before passing the gate. If GPT-6.3 Astra or High effort is unavailable, inform the candidate and mark the review and gate BLOCKED; do not silently substitute either. Unresolved findings or unmet criteria prevent a gate PASS. Candidate approval of major architecture, external deployment and final submission remains separate, as does independent candidate verification.

### G0 independent review register
- Reviewer: GPT-6.3 Astra, dedicated assessment reviewer; spawned for G0.
- First verdict: **PARTIAL**. Reviewer independently inspected the PDF and repository, reproduced the missing Docker engine and missing Git repository, and assessed all seven weighted EDXSO criteria; no runtime evidence exists. No Critical findings.
- High: (1) published-outbox Redis loss recovery unspecified; (2) Docker/toolchain, supported versions, lockfile and image pins unverified. Medium: unstable fingerprint across changed prices/defaults; insufficient route/role/ownership inventory; probe timeout, funding, alert budgets and concealed-denial metrics insufficiently specific. Low: stale handoff/evidence wording, disclosure of review, and diagram rendering before submission.
- Primary remediation: DB watchdog, generation and due-time fencing and loss/race tests added to design and verification plan; fingerprint now covers stable client intent and retry parent with original effective terms persisted; concrete route/exposure matrix, ownership constraints and function ownership design added; probe timing, funding and denial metrics specified. Stale handoff and evidence wording updated; review disclosed. Diagram rendering remains a pre-submission verification task.
- Still open: Docker Linux engine unavailable; package-manager discrepancy; exact supported package/image/connector versions, lockfile and image digests not verified; no runtime verification. These cannot honestly be marked resolved by design edits. G0 remains PARTIAL. Fresh independent review of the changes and remaining blockers: PENDING.
- Fresh GPT-6.3 Astra review: **PARTIAL**; confirmed first-review design remediation for idempotency, routes, ownership, function privileges and denial metrics. High: environment, version pins and Git history still blocked/unverified. Medium: watchdog could churn a healthy backlog; probe timing omitted one scrape/evaluation interval and funding budget. Low: diagram rendering and exact-command evidence remain. Primary added queue-aware watchdog/backlog tests, explicit job fields, corrected 200-second pre-jitter budget and fictional credit budget. These are proposed, not tested. Another fresh review of those changes is pending; G0 remains PARTIAL.
- Third GPT-6.3 Astra review: **PARTIAL**, no Critical findings. High environment/toolchain/Git blockage remains. Medium: distinguish expired claim replay from generation change and bound outage deferral; primary specified same-generation replay, absolute-age release and tests. Low: align 404 denial alert and record receiver timestamp; primary updated both. Diagram rendering and sanitized exact-command output remain open. All changes remain proposed and untested; fresh review requested. Candidate approval remains separate.
- Fourth, fresh GPT-6.3 Astra review: **PARTIAL**, no Critical findings. The reviewer found the prior design findings addressed at design level; none is runtime-verified. High remains: unavailable Docker engine, inconsistent npm selection, unverified supported versions, lockfile and image digests, and absent Git history. Low remains: render diagrams and retain sanitized exact-command evidence. These must be resolved and independently reviewed again before G0 PASS. Candidate approval remains pending.
- Candidate architectural approval and independent verification: PENDING.

Never check off a gate because files merely exist, static code appears plausible, or tests are written but unrun. Record severity/impact of any limitation. Preserve failed baseline results rather than erasing them.

## Phase gates

| Gate | Target window | Initial status | Required verified result | Evidence / commit |
|---|---|---|---|---|
| G0 | 0–8h | PASS (technical) | Requirements traceability, architecture and attack surface, decisions, test and evidence plans, verified dev environment, review of assumptions. | Independent GPT-6.3 Astra High PASS on 382fc260a643b7a719e9f49ad8293e9fc8371b1d; candidate approved Phase 1 |
| G1 | 8–24h | PASS (technical) | Clean stack start, real generation workflow, actual configured delay, transactional balance and idempotency, crash/outage recovery tests. | GPT-6.3 Astra High PASS on `e93424262742ef54253f479fe11064773068ddfe`; human verification pending |
| G2 | 24–38h | PASS (technical) | Auth/RBAC/RLS/storage checks, bundle/network audit, WAF/rate/challenge controls, scraping, 2 remediated findings, CI check results. | Independent GPT-6.3 Astra High PASS on `0cf4b38254fdf8b162f0aa03c577d2ea5bb62afb`; human verification pending |
| G3 | 38–48h | IN PROGRESS | Real metrics/dashboard, 3 operational + 2 security alerts, captured firing, measured wrong-frontend incident detection <=5 min. | Candidate authorized Phase 3; evidence and independent review pending |
| G4 | 48–64h | NOT STARTED | Two measured 50-concurrent-user runs, comparable controls, bottleneck analysis, resilience/credit invariants and security retests. | Pending |
| G5 | 64–72h | NOT STARTED | Postmortem, diagrams, reports, runbooks, disclosure, clean clone rehearsal, no leaks, candidate review and submission approval. | Pending |

## Verification checklist

Use actual test cases, commands, commit IDs, output paths and results in the gate reports below.

### Functional and resilience
- [ ] Register/login/logout and one-time initial balance.
- [ ] Valid POST /api/generate returns 202 and job ID promptly, no synchronous generation.
- [ ] Separate worker executes a real configured 30–90-second simulation; GET job/status/result matches actual lifecycle.
- [ ] Concurrent balance reservations cannot overspend, DB invariants verified.
- [ ] Same key & same request returns same job; same key & different payload rejected.
- [ ] Duplicate worker delivery produces one settlement, never double charges.
- [ ] Automatic retry bounded, same reservation; failed manual retry does not charge old job.
- [ ] Terminal failure releases reservation; no failed job deduction.
- [ ] API/dispatcher crash after durable commit, Redis outage and publish replay recover.
- [ ] Worker crash/restart and stale lease/fencing prevent stale settlement.
- [ ] Successful result is durable and authorized; abandoned jobs reconcile and no credit remains stranded.

### Security and IP
- [ ] Unauthenticated, expired and revoked session denied.
- [ ] User A cannot list/get/retry/read result of user B; normal user denied admin endpoint.
- [ ] Mutation CSRF/origin controls, request validation, bounded inputs and pagination exercised.
- [ ] Direct DB restricted roles tested: least privilege, RLS read/write isolation, pool identity reset, scoped worker access.
- [ ] Production bundle/network inspection distinguishes public config from sensitive secrets/IP; no accidental exposure.
- [ ] Storage access controls, traversal and direct-origin/private services inaccessible externally.
- [ ] WAF rules, rate limits and challenge behavior validated; limits documented.
- [ ] Controlled fictional-content scraping baseline and mitigated results retained.
- [ ] At least two actual findings fixed and retested with before/after evidence.
- [ ] Dependency/secret/image scans run; documented release gate demonstrated; no sensitive fixtures shipped.

### Observability
- [ ] Request rate, error rate, latency, queue depth/age, job failure/retry rate and worker health visible.
- [ ] JSON request/job-correlated logs, sensitive details redacted.
- [ ] >=3 actionable operational alerts configured and >=2 security alerts configured.
- [ ] Real live dashboard screenshot and alert firing screenshot/recording.
- [ ] A broken built-frontend API route with healthy backend causes browser synthetic alert within five minutes; recovery verified.
- [ ] Runbooks describe actions and owner role for each alert.

### Performance
- [ ] Baseline run uses 50 concurrent users, documented host/config and valid synthetic accounts.
- [ ] Before/after comparable workload, environment, recorded commits and differences.
- [ ] Throughput, latency, failure split, queue length/peak/drain and job completions reported; raw sanitized output kept.
- [ ] Measured bottleneck/change explanation and credit-invariant checks included.
- [ ] No invented performance numbers, no disguised rate-limit rejection, no confused 202 vs successful generation.

### Final submission
- [ ] Public repo content complete, free-tier/test-only and secret scan checked.
- [ ] System architecture and separate security architecture/trust-boundary diagrams (readable PNG/PDF or editable source).
- [ ] Visual security assessment mapping asset -> threat -> control -> evidence, findings register, >=2 remediations.
- [ ] Load and security reports, exact methodology/environment, scripts and limitations.
- [ ] 2–4 page postmortem: fictional incident timeline, summary, impact/root cause/detection gap, 5+ owner/prioritized actions and credit reconciliation/refund plan.
- [ ] Setup, deployment, rollback and incident response runbooks.
- [ ] AI disclosure records actual tool/task and human-independent verification status.
- [ ] Candidate independently reviews critical flows and evidence, confirms link visibility and approves submission.

## Evidence index (append real artifacts only)

| ID | Gate/task | What was verified | Command / method | Environment / commit | Result | Path |
|---|---|---|---|---|---|---|
| G0-env-1 | G0 | Local executable versions and Docker connection inspected; no application/runtime test | Commands and observations in G0 report below | Local Windows; no Git commit | Docker engine unavailable; environment verification incomplete | checkpoint.md |
| G0-env-2 | G0 | Engine, version pins, image binaries, diagrams and module resolution checked; no application test | See exact commands and sanitized outputs in evidence directory | Windows, Docker Desktop 4.90.0; baseline bdb0bbf plus working-tree remediation | Docker and direct dependency checks successful; fresh review pending | docs/evidence/g0/ |
| G0-review-1 | G0 | Fresh independent assessment of corrected design, pins, environment and diagrams | GPT-6.3 Astra, High reasoning; reviewer inspected assignment, repository and evidence | Reviewed commit 382fc260a643b7a719e9f49ad8293e9fc8371b1d | PASS; no unresolved G0 findings; human verification pending | This gate report and docs/evidence/g0/ |

Recommended evidence naming: docs/evidence/<gate>/<date>-<scenario>.<ext>. Preserve raw sanitized outputs, screenshot timestamps and source chart/diagram files. Never record secrets or real personal data.

## Gate report template (copy for each attempted gate)

### Gx — [Phase] — [date/time IST]
- Status:
- Branch/commit:
- Environment (OS, Node, Docker/Compose, DB/Redis versions; hardware where relevant):
- Work completed:
- Deviations from plan and why:
- Commands and observed results (pass/fail/blocked):
- Evidence artifact paths:
- Remaining risks / requirements not yet demonstrated:
- AI tool/task entries updated:
- Candidate independent verification: PENDING unless actually performed.
- Next action:
- Candidate approval to proceed: PENDING.
- Independent reviewer and model:
- Independent review verdict and severity-ranked findings:
- Remediation, evidence, and fresh-review verdict:

## Decision / blocker log

| ID | Date | Decision or blocker | Impact | Owner | Resolution |
|---|---|---|---|---|---|
| D-001 | Pending | Proposed stack: React, Express, pg + SQL, Redis/BullMQ, Docker Compose. | Avoid unnecessary ORM abstraction for RLS/locks; review at G0. | Candidate | Proposed |
| D-002 | Pending | Edge implementation: local WAF/rate limits/challenge; hosted Cloudflare optional only with authorization. | Must prove equivalent controls if no authorized domain; document limits. | Candidate | Proposed |
| D-003 | Pending | Receipt time / actual deadline not yet supplied. | Time budget cannot be converted into exact calendar schedule. | Candidate | Open |
| D-004 | Pending | Starting credits 100, generation cost 10, both fictional/configurable. | Test fixtures need sufficient credits; company did not mandate these values. | Candidate | Proposed |
| D-005 | Pending | Manual retry is new linked job after failed original; automatic retry reuses reservation. | Keeps failed job immutable and avoids charging it. | Candidate | Proposed |

## Handoff
No application code or runtime verification has been performed. Phase 0 design and limited host checks are recorded below. Do not proceed beyond G0 until independent review requirements and candidate review/approval are satisfied.


## G0 report — Phase 0
- Status: PARTIAL. Design and traceability drafted; candidate review, runnable environment and pinned supported dependencies are not verified. No implementation was started.
- Repository: initially empty; `git status --short --branch` and `git rev-parse --show-toplevel` both reported not a Git repository. No branch or commit. Git init not performed; `.git` is outside the writable permissions in this session.
- Environment observed: Windows NT 10.0.26300.0; 12 logical processors as reported by .NET; .NET total available memory 16,831,897,600 bytes (not necessarily physical RAM); C: free 32,617,144,320 bytes at inspection. CIM hardware queries denied. Node v22.14.0; `npm.cmd --version` 11.10.0; `npm --version` returned 10.9.2 while its PowerShell wrapper also emitted an access-denied pipe error. Recheck package-manager resolution before use. Git 2.49.0.windows.1; Python 3.14.9. Docker CLI 29.7.2 build a7dcaa6; Compose v5.5.1; `docker info --format` failed: Linux engine named pipe missing. DB/Redis versions not installed or verified, and no containers started. No reliable actual receipt timestamp; deadline TBD.
- PDF: `pdftotext` missing; normal Python lacks pypdf/pdfplumber/fitz; pip install attempt found no distribution from available index. Bundled Codex Python and pypdf successfully extracted all five pages. PDF visual rendering was not performed.
- Work: source documents copied locally, proposed traceability, system and security Mermaid diagrams, design, attack surface, findings placeholder, verification plan, disclosure, README, .gitignore and placeholder env created. No tests, scans, dashboard, app or deployment exist. Official docs consulted for BullMQ IDs, Postgres transaction-local config/RLS, Node release lifecycle and Coraza connectors; concrete version compatibility remains unverified.
- Blockers: Docker engine unavailable; dependency/image versions and image digests unresolved; npm discrepancies; Git initialization unavailable under current sandbox; independent candidate review and approval pending. No claim of runtime security or operational readiness.
- Candidate decisions: approve credit cost/initial credit proposal (10/100), manual retry new job, DB result storage, local WAF/challenge approach and architecture; supply receipt time if known; approve Phase 1 separately. Hosted domain/deployment requires separate explicit approval.
- Candidate independent verification: PENDING. Evidence consists only of commands and observed outputs described above, not runtime tests.
- Next: candidate review; restore Docker engine and verify actual toolchain/version support, pin dependencies and digests, then with approval implement Phase 1 as specified in plan.md.

## G0 environment remediation — current status

The earlier G0 report and review entries are historical; the results below supersede their Docker, npm and Git observations. The later fresh review recorded below grants a technical G0 PASS; candidate approval remains separate.

- Docker Desktop was started by the candidate. Sandboxed `docker version` got named-pipe permission denied; outside the sandbox Docker Desktop 4.90.0 / engine 29.7.2 linux/amd64 and Compose v5.5.1 responded. No manual startup remains necessary. A disposable pinned Node container reported v24.24.0.
- Host `C:\Program Files\nodejs\node.exe` reports v22.14.0; direct `C:\Program Files\nodejs\node_modules\npm\bin\npm-cli.js` reports 10.9.2. Unqualified PowerShell/npm.cmd wrappers may follow a prefix into the separately installed roaming npm 11.10.0; the PowerShell wrapper also saw a sandbox pipe denial. Use the explicit executable and CLI path in stack-versions.md. No system-wide installation or account configuration was changed.
- Exact direct package selections and a transitive lockfile now exist; `npm install --ignore-scripts` succeeded and `npm ls --depth=0` reported the selected versions. Official metadata, supported engine ranges, selected image tags and immutable OCI index digests are in stack-versions.md and evidence. This verifies metadata/install, not application interoperability or security. The edge design substitutes the official bundled OWASP ModSecurity/CRS Nginx image for the unvalidated proposed Coraza connector; challenge integration and actual WAF rules remain future work.
- Git initialization succeeded outside the sandbox; initial commit is created after the staged-content check. No remote or publication was created. Obtain its ID using `git log -1 --oneline`; later review records may be uncommitted until the next authorized local commit.
- Both Mermaid sources rendered to SVG and 3200px-wide PNGs with pinned Mermaid and local Chromium; both were visually inspected at full resolution. Render using `docs/architecture/render.cjs`, with `PLAYWRIGHT_MODULE=C:\Users\user\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\node_modules\playwright` and `BROWSER_EXE=C:\Users\user\.cache\puppeteer\chrome\win64-152.0.7977.75\chrome-win64\chrome.exe`; outputs are in docs/architecture. They remain proposed architecture, not deployment evidence.
- Sanitized check outputs: docs/evidence/g0/environment-output.txt, npm-metadata.txt and image-version-output.txt. Commands are documented in the output and verify-environment.ps1. Evidence covers versions and manifests, not application tests, scans or security claims.
- Required review: spawn a fresh GPT-6.3 Astra with High reasoning after these changes and record its verdict; candidate independent verification remains PENDING. No Phase 1 without G0 PASS and separate candidate approval.

### GPT-6.3 Astra High assessment and remediation — 2026-12-29 IST

- Reviewed commit `bdb0bbfd0d252a4d2d467dbc81644ac98b1f5eeb`; verdict **PARTIAL**, no Critical findings. High: missing BullMQ Redis client; unsupported/outdated Grafana, Prometheus, Redis and k6 image selections. Low: stale status/evidence wording and incomplete review timestamps. Reviewer independently verified prior diagrams readable, Docker connectivity, npm paths, Git and weighted criteria. Later-phase implementation remains unverified and is not a G0 result.
- Primary correction: pinned `ioredis@6.2.0` using explicit `node.exe npm-cli.js install ioredis@6.2.0 --save-exact --ignore-scripts --offline=false --fetch-retries=0 --fetch-timeout=20000 --cache .npm-cache --no-audit --no-fund`; the lockfile now includes it. `docs/evidence/g0/bullmq-client-check.txt` shows BullMQ resolves it. Sandboxed process denial is retained separately as `bullmq-client-sandbox.txt`.
- Replaced Grafana, Prometheus, Redis and k6 selections with maintained versions and digest-pinned manifests, documented in stack-versions.md; fresh registry outputs are in `monitoring-refresh.txt`. Old evidence remains historical and does not represent the new pins. Status and evidence index clarified; older review timestamps unavailable rather than invented. The latest review began after initial local commit bdb0bbf and reported by 03:50 IST; subsequent corrections are in the working tree pending commit and fresh review.
- Outstanding: fresh independent GPT-6.3 Astra High review of corrections and separate candidate approval. No app, queue, WAF controls, dashboard, workload or security results have been claimed.

### Fresh GPT-6.3 Astra High review — 2026-12-29 IST

- Reviewed `b70481fb54c4f7d931afdcb0ce554c021e0ff495`: **PARTIAL**, no Critical findings. High: Prometheus 3.13.5 predates security fixes. Medium: k6 2.3.0 is superseded under the upstream release policy. Low: update review history. All other previous High findings were resolved at G0, per reviewer; no application behavior was verified.
- Primary pinned Prometheus 3.13.7 and k6 2.4.0, updated the repeatable environment script and recorded official registry digest output in `prometheus-refresh.txt` and `k6-refresh.txt`. Earlier evidence is retained as historical. A fresh independent High review of the corrected revision is required; candidate approval remains separate.

### Final independent G0 assessment — 2026-12-29 IST

- Reviewer: GPT-6.3 Astra, High reasoning; dedicated fresh assessment, no file changes. Reviewed commit `382fc260a643b7a719e9f49ad8293e9fc8371b1d` and the original five-page assignment.
- Verdict: **PASS for G0 technical criteria**. No unresolved Critical, High, Medium or Low G0 findings. Reviewer verified the prior dependency and supported-image findings, nine direct installed/locked package versions, BullMQ resolving ioredis 6.2.0, seven image digests against recorded manifests, Docker 29.7.2, Compose v5.5.1, and both diagrams' legibility. Reviewer assessed all official weighted criteria and found no unresolved G0 design conflict in credits, authentication, queue recovery or the detector budget.
- Scope limit: this is a design and environment gate only. No application behavior, WAF effectiveness, scans, monitoring/alert timings or load results were demonstrated. The challenge remains a future implementation decision and must be validated in its phase.
- Candidate independent verification: **PENDING**. Candidate approval to begin Phase 1: **PENDING**. No external deployment, publication or submission is authorized by this verdict. The review-record-only update after the reviewed commit does not change the assessed design or stack.

## Phase 1 authorization

Candidate approved G0 and explicitly authorized Phase 1. Independent candidate verification remains **PENDING**. Phase 2, external deployment, publication and submission remain unauthorized. G1 requires actual end-to-end and resilience evidence and a fresh GPT-6.3 Astra High assessment before PASS.

## G1 implementation and first verification — 2026-12-29 IST

- Status: **IN PROGRESS**. Independent G1 review has not yet occurred; no G1 PASS. Base commit e7826c0; new code and evidence are in the working tree at the time of these tests. Human verification remains **PENDING**.
- Implemented local Docker Compose, PostgreSQL migrations and restricted API/worker roles with RLS, server-side session/CSRF authentication, ownership checks, outbox dispatch and BullMQ worker, credit reservation/settlement/release, lease/fence recovery, minimal React frontend, JSON logs and initial private metrics. Application modules are Node ES modules/JSX rather than the preferred TypeScript; no static type-check result is claimed.
- Initial `docker compose up -d --build` built and migrated successfully but failed binding localhost port 8080. Port 18431 was selected; a subsequent initial HTTP attempt failed because the API was attached only to an internal Docker network. The API was attached to a separate frontend network while its host port remains loopback-only; PostgreSQL/Redis remain internal. The failure is retained in `docs/evidence/g1/integration-attempt-1.txt`.
- `node tests/integration/g1.mjs`: actual HTTP, DB and worker test passed registration and initial credits, immediate 202 (11ms observed once), identical replay and conflict, cross-user denial, 12 concurrent requests (9 accepted, 3 denied after one previous reservation), direct restricted-role cross-user RLS, result persistence and one settlement after 34 seconds, and database credit invariant. See `integration-attempt-2.txt`.
- `node tests/integration/browser.cjs` with local Playwright/Chromium: built frontend registration and generate passed (`browser-attempt-1.txt`).
- `node tests/integration/security.mjs`: CSRF rejection, restricted role permissions, RLS identity reset on the same connection, session rotation, logout and expiry passed (`security-regression-2.txt`).
- `node tests/integration/resilience.mjs`: Redis stopped and 202/outbox reservation remained durable; publication resumed on Redis restart; worker SIGKILL, expired-lease recovery and stale fencing passed; controlled aged-job reconciliation released credits and new manual retry was created; duplicate settlement was rejected (`resilience-attempt-1.txt`).
- `node tests/integration/outbox.mjs`: API kill after commit before dispatch, outbox replay, removal of a published local Redis delivery, healthy paused backlog without generation churn and recovered job settlement passed (`outbox-attempt-1.txt`). `node tests/integration/duplicate.mjs` injected an actual duplicate BullMQ delivery and observed one settlement (`duplicate-attempt-1.txt`).
- `tests/integration/clean-start.ps1` created a fresh isolated Compose project, started it and verified readiness, then removed only that rehearsal project's containers and volumes (`clean-start-attempt-1.txt`). Initial API/worker private metrics were queried (`metrics-attempt-1.txt`); no Prometheus/Grafana dashboard or alert has been claimed.
- `node tests/integration/g1.mjs` was rerun after the session and watchdog changes: the HTTP/RLS/concurrency checks passed and one job completed after 32 seconds (`integration-regression-1.txt`). Security session rotation was separately retested (`security-regression-2.txt`).
- Remaining before G1: obtain a fresh GPT-6.3 Astra High independent assessment, resolve every finding, run regression tests and obtain another fresh review before any gate PASS. Security hardening, WAF, automated scans, dashboard and Phase 2+ work remain future scope.

### First independent G1 assessment — 2026-12-29 IST

- Reviewer: GPT-6.3 Astra, High reasoning; reviewed commit `edb8682d69531a2f05828af87f264ab0587ec9d7`; verdict **PARTIAL**. No Critical findings. Candidate verification remains PENDING.
- High: Redis inspection could indefinitely block all reconciliation and fixed-limit batches could starve jobs; nullable fencing inputs and transaction-start clock could admit invalid completion; unhandled idle PostgreSQL pool errors and absent restart policy could strand work after DB restart; frontend retry keys, overlapping requests and private state across logout/session changes were unsafe.
- Medium: application queries relied entirely on DB ownership checks and a single function owner had excessive grants; tests interrupted a shared project, selected arbitrary fixtures and did not prove actual automatic release, retry exhaustion or dispatcher crash window; setup/test prerequisites and evidence provenance needed improvement. Low: architecture and checkpoint descriptions needed updating.
- Remediation in progress: forward migrations add strict input handling, wall-clock fence checks, separate narrow non-login function owners, independent DB-only urgent reconciliation and fair bounded Redis inspection; runtime pool errors, timeouts and restart/health settings are addressed; API ownership checks and frontend session/retry protections added. Tests now require unique disposable `edxso-test-*` projects and include actual outage release, DB restart, lock-delay fencing, repeated worker crashes, lost response, logout races and dispatcher failure. Targeted test runs and any failures are retained in `docs/evidence/g1/`. The next reviewer must assess the final revision and all remaining failures before G1 PASS.

### G1 review remediation and regression — 2026-12-29 IST

- Applied migrations 002–004: null arguments cannot bypass worker fencing; lease comparisons use wall-clock time after locks; urgent DB-only recovery is independent of bounded Redis inspection; batches rotate fairly. Authentication, credit and worker functions have separate non-login owners with narrower grants. API queries explicitly enforce ownership and admin role in addition to RLS. Pool error handlers, database timeouts, healthchecks and service restart policies were added.
- Frontend keeps a stable key for an ambiguous manual retry, normalizes prompt input, prevents overlapping submits, clears private state on sign-out and discards stale responses. Private API responses use `Cache-Control: no-store`. The built frontend/API are one service, using JS/JSX rather than preferred TypeScript. Login rate limits, WAF and full monitoring remain Phase 2+ limitations; this is localhost-only.
- `./tests/integration/run-isolated.ps1 -Group recovery`: `isolated-recovery-regression-3.txt` records automatic release during an uninterrupted Redis outage, null arguments including a RUNNING job, DB restart during work, completion delayed past its lease lock, and three actual worker kills exhausting retries with one release. For the long-age case, the synthetic job timestamp was intentionally aged to avoid a 15-minute wait; no elapsed 15-minute result is claimed. This run used real 30-second worker simulation and the then-default worker concurrency of 2.
- `-Group queue`: `isolated-queue-regression-3.txt` records API crash after commit, lost published Redis delivery, no healthy-backlog churn, a dispatcher killed after publish before acknowledgement using a temporary isolated fixture trigger, real duplicate delivery, and fair candidate coverage across 120 fictional fixtures. That run used a 30-second simulation and worker concurrency 2.
- `-Group core`: `isolated-core-final-2.txt` records a fresh build and volume, HTTP, same-key conflict/replay, 12 concurrent reservations, bounded pagination, cross-user completed-result denial, admin checks, role/RLS/pool reset and a real 30-second completion, plus browser logout/late-response and lost retry response. The run explicitly used 30 seconds and worker concurrency 10. `isolated-browser-final.txt` independently verifies normalized retry input and one new job; `isolated-security-final.txt` verifies current direct-role/session checks. One earlier core run (`isolated-core-final.txt`) failed because its test script was updated while its older frontend image was still running; the matching fresh-build rerun passed. `isolated-queue-attempt-1.txt` preserves the earlier stale client connection failure after an intentional API kill.
- The isolated harness uses unique `edxso-test-*` projects and removes only the containers and volumes it created. Browser and Node paths are configurable and prerequisites are in README. The main local demo was rebuilt with migrations through 004 and returned readiness true. Actual prompts, passwords and local `.env` contents are not included in evidence.
- Required next step: fresh independent GPT-6.3 Astra High review of the corrected implementation and evidence. G1 remains IN PROGRESS until that review and any required remediation pass. Candidate independent verification remains PENDING; Phase 2 requires separate approval.

### Second independent G1 assessment — 2026-12-29 IST

- GPT-6.3 Astra, High reasoning, assessed `949a42ac520db445000131ee0185d09c9d500923` and returned **PARTIAL**. High: a delayed logout or cross-tab change could restore private state; the DB-only worker could not cold-start with Redis unavailable. Medium: heartbeat and completion needed lease rechecks after additional row locks; tests needed exact materialized debit/release and ledger reconciliation. Low: test harness environment restoration/provenance, restricted image context and stale status documents.
- Remediation is in progress: session transitions suspend polling/authentication, synchronize across tabs and refresh CSRF, with an explicit unconfirmed-sign-out state; worker no longer depends on Redis startup; migrations 005–006 add session CSRF refresh and post-lock fencing. The image copies only application and migration source. Tests are being extended to cover delayed logout across a polling interval, account switches, worker cold start during Redis outage, actual account balances and ledger reconciliation, job/reservation lock waits, isolated source-revision metadata and environment restoration. No claim of passing these new checks is made until their output is captured.
- A fresh independent GPT-6.3 Astra High assessment and candidate independent verification are still required. Phase 2 remains unauthorized.

- Follow-up observations: `round2-recovery.txt` records cold worker start with Redis stopped, automatic aged-job release, null-fence rejection, DB restart, account/job/reservation lock checks and three-crash exhaustion including balance/ledger assertions. `round2-queue.txt` records the queue scenarios and duplicate-delivery balance checks. Both scenario sets printed PASS, but the overall commands exited unsuccessfully because a Windows environment-restoration check treated an unset variable as empty; the harness was corrected and those failed overall attempts are retained.
- `round2-core.txt` passed the delayed-logout check but its cross-tab test failed before exercising the app because Playwright's single-page context could not open another tab. `round2-browser-attempt-2.txt` then exposed a CSRF cookie synchronization race. The test context and CSRF handling were corrected; `round2-browser-attempt-3.txt` passed delayed logout, cross-tab switch, unconfirmed logout/retry and lost retry response, and recorded `ENVIRONMENT_RESTORED PASS`. It was run with additional uncommitted source/test changes, as its own status output shows. Further fresh regressions against a recorded revision are required.

### G1 second-review remediation regression — 2026-12-29 IST

- Source commit `dd144b133f603a56eb4083605af928cba59be0a7`: `round3-core.txt`, `round3-recovery.txt` and `round3-queue.txt` each record the source revision, working-tree status, Node, Docker, Compose, fictional isolated project, runtime parameters, executed commands, scenario results, cleanup and `ENVIRONMENT_RESTORED PASS`. All three commands exited successfully. Core used 30-second simulation and worker concurrency 10; recovery and queue used 30 seconds and concurrency 2.
- Core includes a 33-second completed job, grant-minus-settlement balance reconciliation, direct role and RLS tests, cross-user completed-result denial, CSRF refresh, delayed logout spanning a poll, cross-tab account switch, failed logout/retry, and same-key retry after a lost response. Recovery includes worker cold start with Redis stopped, automatic release of deliberately aged synthetic jobs, null inputs, database restart, account/job/reservation row-lock expiry checks and three actual worker kills with balance 100/reserved 0 before manual retry. Queue includes publish-before-ack crash using a temporary isolated trigger, duplicate delivery with balance 90/reserved 0 and one durable result, and candidate fairness across 120 fixtures (not 120 completed jobs).
- Source commit `54966acd6903b9212f245afe03bf74249327f15d` adds frontend request timeouts only; `round3-browser-final.txt` records a fresh build and successful browser regression on that exact revision. `local-demo-update.txt` records the localhost demo rebuild, migration 006 and readiness. Historical failed test attempts remain in evidence. The ordinary local stack retains fictional test data and is not a public deployment.
- Basic staged key/token pattern checks do not replace the full Phase 2 security scans. No load-test, WAF effectiveness, production deployment, alert timing or human-independent verification is claimed. Next: fresh GPT-6.3 Astra High reviewer assesses the corrected implementation and evidence. G1 remains IN PROGRESS pending its verdict; Phase 2 and final submission remain unapproved.

### Third independent G1 assessment — 2026-12-29 IST

- GPT-6.3 Astra, High reasoning, reviewed `4289e32c12cd6e5d8ac15055683317d441390ca2` and returned **PARTIAL**. No unresolved Critical, High or Low G1 findings. One Medium finding: a single pending key for generation and one for retry could be replaced by an intervening different submission; an A/B/A sequence following a lost A response could create two billable jobs. Reviewer reproduced distinct keys in the actual frontend handlers with mocked transport; a live duplicate debit was not claimed.
- Codex remediation in source commit `4f9ec50d1b708b24e8fc103016db867369deb521`: retain bounded unresolved keys separately by normalized generation intent and by retry parent plus normalized intent, clear them on session change, and exercise A/B/A using real local HTTP/DB with the first A response intentionally lost.
- `docs/evidence/g1/round4-core-final.txt` records that revision and a successful isolated core regression, including both A/B/A scenarios, real worker settlement, credit reconciliation, RLS and session security; the test environment was restored. `round4-browser-attempt-1.txt` records the earlier successful browser run with uncommitted changes. `round4-local-demo.txt` records the local demo rebuild and readiness. Fresh independent GPT-6.3 Astra High review is required before G1 PASS. Candidate independent verification remains PENDING; Phase 2 remains unauthorized.

### Fresh independent G1 reassessment — 2026-12-29 IST

- GPT-6.3 Astra with High reasoning independently reviewed `e93424262742ef54253f479fe11064773068ddfe` and returned **PASS for G1 technical criteria**, with no unresolved Critical, High, Medium or Low G1 findings. The reviewer inspected the official assignment, implementation and supporting evidence without modifying files or rerunning disruptive tests. The A/B/A idempotency finding was considered resolved.
- Evidence limits: browser checks observe reused keys and one reservation before final settlement for each interleaved case; a separate duplicate-delivery test verifies one result, one settlement and the corresponding 90/0 balance. Pending frontend keys live in page memory and are cleared on session changes; they do not survive a reload. Deliberately aged fixtures were used in long-outage checks.
- Candidate independent verification is **PENDING**. Phase 2, final submission, and external deployment require the candidate's separate approval. Bot protection, CI security scans, full monitoring and alerts, load testing, and later deliverables are not claimed complete.

### G2 implementation and exploratory verification — 2026-12-29 IST

- Candidate approved G1 and authorized Phase 2. G2 is IN PROGRESS. No Phase 3 work or external deployment is authorized.
- Added browser-persistent, account-scoped unresolved idempotency keys. `docs/evidence/g2/durable-attempt-3.txt` records a full browser restart after a deliberately lost generation response and a reload after a deliberately lost retry response; each replay returned the original job and reached exactly one settlement. The earlier failed harness timing attempts are retained. This run used uncommitted source, as its status output records; a fresh run against a recorded commit is required.
- Added local ModSecurity/OWASP CRS edge with separate connection-IP limits, API-origin isolation, bounded body, a computational catalog challenge, login account limit, and security counters. `edge-attempt-1.txt`, `surface-attempt-1.txt` and `ci-local-attempt-1.txt` record actual local tests. The CI script run compared a disposable fictional-content baseline (30 requests, 90 items) against the protected catalog (30 requests, 12 items, 26 HTTP 429) and tested spoofed forwarding headers. This is a small local experiment, not a distributed attack or proof of bot prevention.
- Added response security headers and reduced runtime image contents. Baseline evidence includes missing security headers and 30 unrestricted local health responses. Initial Trivy scans failed; `trivy-attempt-4.txt` reports zero HIGH/CRITICAL findings in the tested application image, while recording an Alpine support-metadata warning. Full and production npm audits reported zero vulnerabilities; `gitleaks-fixture.txt` demonstrates a synthetic finding blocks; the initial Git-history scan found no leaks. Evidence reflects exploratory working-tree builds, not a GitHub-hosted workflow run.
- See `docs/security/phase2.md` and findings register for scope and limitations. Before a G2 verdict: rerun regressions and scans on a recorded revision, finish evidence and AI disclosure, and obtain a fresh independent GPT-6.3 Astra High review. Candidate verification remains PENDING.
- Follow-up final-run failures are retained: `durable-final-attempt-1.txt` could not create its isolated Docker networks while other independent projects were running because Docker's default address pools were exhausted; no unrelated networks were removed. `core-final-attempt-1.txt` encountered a 429 HTML response during a legitimate burst. Codex increased the general burst allowance, made rate-limit errors JSON and hardened client parsing while retaining pending keys on malformed success; new committed-revision regressions are required. `edge-final-attempt-1.txt` passed the preceding configuration but does not verify the updated rate policy.
- Source revision `014df020905c6c011798f7cdc0d10473847469dd` passed `core-final.txt`, `durable-final.txt`, `edge-final.txt` and `surface-final.txt` with isolated cleanup. Its application image passed `trivy-final.txt` at HIGH/CRITICAL, and `gitleaks-history-final.txt` found no leaks in 15 committed revisions. The final edge run observed a 60-request unprotected health baseline with 60 HTTP 200 versus 41 HTTP 200 and 19 HTTP 429 after mitigation, plus catalog baseline 90 items versus 12 items and 26 HTTP 429.
- Additional scans found HIGH/CRITICAL reports in the old WAF, PostgreSQL and Redis images. Official Alpine variants and fixed packages reduced these findings; `image-waf-alpine-scan.json`, `trivy-db-after-2.txt` and `trivy-redis-after.txt` report zero HIGH/CRITICAL in the examined image builds, with scanner support-metadata warnings retained. The first attempted PostgreSQL helper replacement still scanned positive, so that failure is preserved. New image definitions and all-image CI scanning remain under verification. PostgreSQL's libc changed; the existing local data volume was not touched or migrated and cannot be assumed safe to reuse. Fresh isolated startup, regression and independent review remain required.
- Recorded infrastructure source revision `9f2e4f9e613ffcca4547644c6f62e1c28b668fc9`: `infra-core-final.txt`, `infra-recovery-final.txt` and `infra-queue-final.txt` all passed with real services and disposable volumes. They cover startup, authorization, credit settlement, real 30-second work, Redis outage, DB restart, lease locks, three worker kills, outbox crash windows and duplicate delivery. `ci-local-final.txt` records the local CI integration entry point passing, including the WAF challenge, rate controls, spoofed-header test and fictional scraping comparison; this is not a GitHub-hosted run. `workflow-syntax.txt` records successful YAML and shell syntax checks after a restricted-sandbox signal-pipe failure was retried with elevated execution.
- Four runtime images were scanned locally with Trivy 0.77.0 at HIGH/CRITICAL: application `trivy-final.txt`, PostgreSQL `trivy-db-after-2.txt`, Redis `trivy-redis-after.txt`, and the digest-pinned official Alpine WAF `image-waf-alpine-scan.json`; each reported zero at that threshold. The earlier image scans and failed PostgreSQL alternative remain recorded. The workflow now configures the same severity gate for all four images, but hosted execution and repository branch protection remain unverified. No vulnerability exceptions were approved.
- G2 remains **IN PROGRESS** until a fresh independent GPT-6.3 Astra High reviewer assesses the implementation, findings and evidence; candidate independent verification remains PENDING. Phase 3 remains unauthorized.

### Independent G2 assessment — 2026-12-29 IST

- GPT-6.3 Astra, High reasoning, independently assessed `87371f9ce0f92658c04c74845a5dcf4380615acd` and returned **PARTIAL**. High: default WAF audit output exposed synthetic cookie and CSRF markers in a disposable test. Medium: case/trailing-slash variants bypass specialized rate zones; scraping experiment counted repeated copies instead of distinct records; several authorization negatives lacked sensitive controls; deterministic client rejections could fill pending-key storage; default Compose project could reuse the old PostgreSQL volume; CI syntax/diff gates did not reliably propagate failures. Low: surface inventory and image-scan provenance were incomplete. No Critical finding was established.
- Codex must remediate all findings, retain sanitized before/after evidence, rerun regressions and request a fresh independent GPT-6.3 Astra High review before G2 PASS. Candidate verification remains PENDING and Phase 3 remains unauthorized.
- Remediation in progress: stopped the old directly exposed `edxso-local` stack without removing volumes, and changed the default Compose project to `edxso-phase2` for separate volumes. Disabled raw WAF audit/error output after an intermediate restricted-parts test still leaked a synthetic URL marker; `review-audit-attempt-3.txt` passed with minimal status metadata and no synthetic credential/body/URL markers. CRS rule-level telemetry is intentionally not retained and remains a production limitation. `review-authz-attempt-2.txt` passed expanded two-user, CSRF, revoked-session, pool and SQLSTATE checks; `review-edge-attempt-1.txt` observed 150 versus 20 unique fictional items in matching one-second windows. `review-durable-attempt-1.txt` passed browser restart, cross-tab account switch and input/rejection checks; further work tightened the distinction between application no-commit responses and ambiguous edge responses, requiring another run.
- `review-durable-attempt-2.txt` passed with the tightened response handling, including a 429 after an ambiguous submission and account switching across tabs. `review-edge-attempt-2.txt` passed portable Docker network inspections and canonical GET/POST route checks; `review-surface-attempt-1.txt` checked representative authenticated response field allowlists and same-origin status/result traffic. Syntax, committed-diff and release-verdict negative fixtures are recorded in `review-*-gate.txt` and `review-verdict-fixture.txt`. All these exploratory runs recorded a dirty working tree; repeat on the committed revision, record image IDs and scanner/database versions, verify a fresh default project without touching the legacy volume, and obtain a fresh independent review.
- Source revision `8344e5bb181ad19a8641719d05387055f75280ab`: `review-ci-final.txt` records the expanded real-service CI entry point passing, including canonical paths, distinct-record scraping, two-user authorization, separate runtime-role pool reuse, alternating HTTP users, SQLSTATE grant denials and marker-free edge logs. `review-durable-final.txt`, `review-browser-final.txt` and `review-surface-final.txt` passed against that revision, with 30-second simulated work and isolated test cleanup. The independent pool test exercises the same pg transaction behavior but is not the API process's own pool; alternating HTTP tests exercise the application pool.
- `review-scan-provenance.txt` records the source revision, immutable image IDs, pinned Trivy version and vulnerability database timestamps: app, PostgreSQL, Redis and WAF each reported zero HIGH/CRITICAL findings for that scan. `review-gitleaks-final.txt` records 18 commits through that revision with no leaks. `review-workflow-final.txt` records YAML/shell syntax checks and the always-running verdict configuration; the negative syntax/diff/verdict fixtures remain separate. A hosted GitHub Actions run and branch protection are not claimed.
- `review-default-smoke.txt` records a fresh `edxso-phase2` default project ready via the loopback edge using `edxso-phase2_pg_data`; the prior stack was stopped and `edxso-local_pg_data` remains present. The prior data was not migrated or tested under the new libc. The old volume must not be attached without the documented backup/migration plan.
- Next: fresh independent GPT-6.3 Astra High assessment of the corrected implementation and evidence. G2 remains **IN PROGRESS**; candidate verification is PENDING and Phase 3 remains unauthorized.

### Fresh G2 reassessment — 2026-12-29 IST

- GPT-6.3 Astra with High reasoning reviewed `52e0eb7f33dc8e5527c9047f618d2cf57f913662` and returned **PARTIAL**. No Critical or High findings remain. Medium: the edge serves requests but its inherited health check probes an unused HTTPS port and reports unhealthy. Low: the CI fallback checks only the last commit when a base SHA is unavailable; the latest CI/default-smoke outputs and gate fixtures need reproducible commands and revision/timestamp provenance.
- Codex must fix and retest all three, then request a fresh independent GPT-6.3 Astra High assessment before passing G2. Candidate verification remains PENDING; Phase 3 remains unauthorized.
- Remediation in progress: override the edge health check to probe its actual local HTTP readiness endpoint. The CI fallback now compares the full submitted source tree with Git's empty tree; raw evidence is excluded from whitespace checks, and Markdown hard-break whitespace is allowed explicitly via `.gitattributes`. `scripts/security/test-release-gates.sh` creates a disposable bad commit followed by a clean commit and verifies the full-tree fallback detects it; it also tests broken syntax and failed/skipped verdicts. `review2-gates-attempt-1.txt` passed on the dirty working tree. Final committed-revision health observations, gate fixture and CI evidence are pending.
- On source revision `d439fc7b373fca801fa88f53170f56db5ba4382e`, `review2-health-final.txt` records three healthy edge observations and successful host readiness checks over more than 22 seconds, as well as the new database mount and preserved stopped legacy stack and volume. `review2-gates-final.txt` records timestamp, revision, environment and a reproducible fixture in which an earlier bad commit followed by a clean commit is detected; `review2-tree-final.txt` records the complete source-tree fallback passing. Raw evidence remains excluded and Markdown hard breaks are intentionally allowed.
- `review2-ci-final.txt` records timestamp, revision, tools and the exact versioned local integration command; all real-service, authorization, edge and synthetic-marker log checks passed. `review2-gitleaks-final.txt` records a scan of 20 commits through that source revision with no leaks. Image contents did not change from the separately recorded four-image scan at `8344e5b`; only Compose health configuration, CI checks and evidence scripts changed. Hosted CI, branch protection and candidate independent verification remain unverified.
- G2 remains **IN PROGRESS** pending a fresh independent GPT-6.3 Astra High assessment. Phase 3 remains unauthorized.

### Fresh independent G2 technical assessment — 2026-12-29 IST

- GPT-6.3 Astra with High reasoning independently reviewed `0cf4b38254fdf8b162f0aa03c577d2ea5bb62afb` and returned **PASS for G2 technical criteria**, with no unresolved Critical, High, Medium or Low G2 findings. The reviewer assessed the official weighted criteria, inspected the implementation and evidence, checked live service health and restricted PostgreSQL metadata, and did not modify files or run disruptive tests. The edge health, CI full-tree fallback and evidence-provenance findings from `52e0eb7` were resolved.
- Limits remain: hosted GitHub Actions and branch protection were not verified; CRS rule IDs are intentionally not retained in the privacy-preserving edge log; the computational challenge is reusable until expiry; legacy data remains preserved but has not been migrated or integrity-tested under the new PostgreSQL image. Trivy results are point-in-time and must be rerun before release. Full dashboards, alerts, incident drills, load testing, final visuals and submission remain later-phase work.
- Candidate independent verification is **PENDING**. Phase 3, external deployment and final submission require separate candidate approval.

### G3 monitoring implementation — 2026-12-29 UTC

- Candidate approved G2 and authorized Phase 3. G3 is **IN PROGRESS**; Phase 4 is not authorized. Candidate independent verification remains **PENDING**.
- The private monitoring overlay provisions Prometheus, Grafana, Alertmanager, a local sanitized alert receiver and an isolated synthetic browser. Five rules cover the synthetic journey, worker/backlog, API errors, repeated access denials and abnormal volume. All five rule expressions passed Promtool fixture tests (`docs/evidence/g3/promtool-attempt-1.txt`); this is not a claim that all five fired live. Alerts route locally only, with no external notification channel.
- `docs/evidence/g3/incident-attempt-2.txt` records an actual isolated browser incident on a dirty working tree. The wrong frontend generation URL was activated at 12:48:12 UTC, the synthetic alert was observed firing at 12:49:35 UTC (83.6 seconds, measured from deployment start), and recovery was observed at 12:51:15 UTC with a successful browser journey and resolved alert. The API remained ready. Grafana screenshots show the actual dashboard and firing alert with UTC time. A first attempt failed because Docker's address pools were exhausted; that failure is retained. A final test on a recorded revision is pending.
- `docs/evidence/g3/probe-db-attempt-2.txt` records a real isolated Postgres/Redis regression confirming restricted probe access, preservation of active jobs and sessions and cleanup of terminal synthetic data. `probe-audit-attempt-2.txt` reports zero npm vulnerabilities. Monitoring image scans, final regression and independent review are pending. The local `edxso-local_pg_data` volume is preserved; it has not been migrated or integrity-tested under the Alpine image.
- Hosted GitHub Actions and branch protection remain **PENDING verification** for final submission. A fresh independent GPT-6.3 Astra High reviewer must assess G3 and all findings must be resolved before G3 can pass.
- `image-scan-attempt-1.txt` records a failed HIGH/CRITICAL gate on the new monitoring images: 53 findings in the probe image, 12 in Prometheus, 98 in Grafana and 14 in Alertmanager. Counts are scanner findings, including repeated package/binary occurrences, not necessarily distinct CVEs or confirmed exploitability. Some findings lack a fixed package. The new CI configuration scans these images without exceptions; therefore it is expected to fail until remediated. An independent GPT-6.3 Astra High assessment has been requested with the failures disclosed. G3 must not be marked passed on this evidence.

### Independent G3 assessment — 2026-12-29 UTC

- GPT-6.3 Astra, High reasoning, reviewed `f0e77de014005169f8917b7506a272f13e6dddd3` and returned **PARTIAL; release blocked**. Critical: scanner reported a vulnerable tar package in the probe image. High: the image gate failed on monitoring images and the raw Node alert receiver was outside scan coverage. Medium: incident timing did not prove activation-to-delivery, failed-browser attribution and scoped recovery evidence; retry/reconciliation/aged-reservation metrics and BullMQ retention were incomplete; fresh-host volume handling and private-access verification needed work. Low: historical diagrams, evidence provenance and CI checks needed updating. No claim of demonstrated exploitability was made.
- Remediation in progress: a separately built experimental probe image removes runtime npm and unused GStreamer packages and applies package updates; its actual Trivy scan and a basic Chromium launch passed (`probe-candidate-scan-attempt-1.txt`, `probe-candidate-browser-attempt-1.txt`). That candidate has not yet passed the complete browser journey. The Dockerfile's upstream package updates are not individually pinned; rebuilds can differ. Prometheus, Grafana and Alertmanager scan findings remain unresolved. Receiver now uses the hardened application runtime, subject to fresh verification. Retry/reconciliation/reservation metrics, bounded BullMQ terminal retention, port and anonymous-access checks, and activation-scoped delivery evidence have been added but require regression and a new independent review. `incident-attempt-3.txt` observed firing in 94.61 seconds and recovery; source files changed during its recovery rebuild, so it is not an exact-revision proof.
- Candidate independent verification, hosted GitHub Actions and branch protection remain **PENDING**. Phase 4 remains unauthorized.
- Follow-up on source `05f67a5b785d027163506aa5345d54ad3414992d`: `incident-attempt-4.txt` records a full successful browser journey using the patched probe image, the wrong-URL failure, Prometheus firing at 98.94 seconds and local receiver delivery at 98.1 seconds from activation, followed by successful recovery and a resolved receiver event. The timestamped Grafana firing screenshot was visually inspected. Loopback port inspection, edge `/metrics` 404 and anonymous Grafana 401 are in the same record. The command intended to print a served-bundle attribution line did not appear in the output; its check was tightened and a retest is pending. `probe-db-attempt-4.txt` passed the real PostgreSQL/Redis regression with worker metrics and job retention settings; the only tracked dirty file during that run was the drill script.
- Grafana OS-package updates alone removed the operating-system findings in an experimental image, but `grafana-candidate-scan-attempt-1.txt` still reports vulnerable compiled Go datasource plugins; it is not adopted or considered a passing fix. The exact current release gate remains failed for the three unresolved upstream monitoring images. Official release metadata is retained in `upstream-release-check.txt`. Another GPT-6.3 Astra High review is required after findings are resolved.
