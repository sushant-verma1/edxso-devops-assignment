# Implementation plan — 72-hour DevSecOps assignment

**Status:** Proposed. All implementation and test results are pending.  
**Start:** Record actual receipt timestamp and submission deadline in checkpoint.md.  
**Strategy:** Local-first, production-oriented, evidence-first. Use time windows as elapsed assignment time; reserve the final hours for submission. Do not burn the deadline on a hosted platform or decorative frontend.

## Priority
P0: safe credits, durable queue, database/API authorization, reproducible stack, real evidence.  
P1: edge controls, monitoring/alerts, tests and CI security, incident response.  
P2: additional improvements only after mandatory items pass. All 7 assignment tasks remain required; priority determines sequencing, not permission to omit them.

## Target repository layout (proposed)

```text
.
├── agent.md / AGENTS.md (optional auto-load copy)
├── prd.md
├── plan.md
├── checkpoint.md
├── README.md
├── .env.example
├── .gitignore
├── compose.yaml
├── apps/
│   ├── web/
│   ├── api/
│   └── worker/
├── packages/
│   ├── db/             # SQL migrations, role grants, transaction helpers
│   ├── domain/         # job/credit invariants (server only)
│   └── contracts/      # safe shared API types
├── infra/
│   ├── edge/            # proxy, WAF, rate limits, challenge integration
│   ├── prometheus/
│   ├── grafana/
│   └── alerting/
├── scripts/
│   ├── setup/
│   ├── load/
│   ├── security/
│   └── smoke/
├── tests/
│   ├── integration/
│   ├── e2e/
│   └── resilience/
├── .github/workflows/
└── docs/
    ├── architecture/
    ├── decisions/
    ├── security/
    ├── reports/
    ├── runbooks/
    ├── evidence/
    ├── requirements-traceability.md
    └── ai-disclosure.md
```

Directory names may change for an existing repository. Preserve separation and document the final structure.

## Phase 0 — Scope, design and baseline (hours 0–8)

**Goal:** Avoid building the wrong product; make the reliability/security model explicit.

- [ ] Review assignment, map every Task 1–7 to planned artifacts and verification methods.
- [ ] Check repo status, development environment, Docker/Compose, Node/package manager, test tooling and resource availability; record exact versions and baseline environment. Set actual deadline if receipt time is known.
- [ ] Select pinned dependency and base-image versions; use package lock and reproducible builds.
- [ ] Draft initial system diagram and distinct security/trust-boundary diagram, including networks, principal/roles, private storage, DB, worker, monitoring, and CI.
- [ ] Write decisions: async state machine, credit/reservation/settlement invariants, concurrency/lock order, outbox, worker lease/fencing, recovery and idempotent retry; auth/RLS identity and roles; edge/challenge feasibility; alert detection design.
- [ ] Initial attack-surface map (assets, role permissions, domains/routes, public/private endpoints, integrations, storage, trust boundaries).
- [ ] Define acceptance tests, safe synthetic fixtures, performance test method, evidence conventions and AI disclosure template.
- [ ] Create minimal repo scaffold + .gitignore + placeholder-only .env.example; no major feature code yet.

**Gate G0:** Architecture/decisions, requirements traceability, proposed tests and environment check exist; no unresolved design conflict on credit accounting, auth, queue recovery or 5-minute detector. Candidate reviews implementation decisions before Phase 1.

## Phase 1 — Production foundation and async workflow (hours 8–24)

**Goal:** Working stack from a clean clone; correct end-to-end credit flow.

- [ ] Docker Compose with isolated networks, health checks and persistent volumes; separate frontend/API/worker/Postgres/Redis services. Add a reproducible setup script, migrate via separate owner credentials and runtime grants.
- [ ] Build migrations, role grants and RLS foundations. Runtime roles cannot own tables/superuser/BYPASSRLS.
- [ ] Build registration, login/logout, restricted session/CSRF behavior, starting balance and auth tests.
- [ ] Implement generation endpoint, job status/list/retry and private result endpoint. Use transactional reservation and outbox; dispatcher emits stable job IDs.
- [ ] Implement separate BullMQ worker with configured 30–90s simulation, retries, durable result+settlement, lease/fencing, reconciliation and dead-letter/terminal handling.
- [ ] Minimal UI with same-origin requests, idempotency, balance, poll/status and failure feedback.
- [ ] Start JSON logs, correlation IDs, Prometheus instrumentation and baseline metrics.

**Gate G1:** Clean local setup runs. Real HTTP -> DB/outbox -> Redis -> worker -> status/result succeeds. Failed jobs release credits; simultaneous requests cannot overspend; duplicate request and worker replay do not double charge. Verify outage between persistence/queue delivery and worker restart/recovery in integration tests. Confirm successful result after genuine configured delay. Capture evidence and unresolved issues.

## Phase 2 — Application, database, edge security and CI (hours 24–38)

**Goal:** Demonstrate defenses, not just configuration screenshots.

- [ ] Complete auth and role/object authorization tests on real HTTP endpoints: two users, admin access, guessed IDs, protected lists, retry/results, expired/revoked sessions, and mutation protection.
- [ ] Direct DB tests exercising restricted runtime identity, RLS read/write boundaries, pool reset, role-specific worker access and grants.
- [ ] Inspect production JS bundle, source maps (if published), network requests, configuration and private endpoints. Document public vs secret. Audit result storage and direct access/traversal denial.
- [ ] Deploy local edge WAF with tested rule(s), size/rate limits and real challenge mechanism. If candidate can provide authorized domain and wants Cloudflare, use its free controls after approval; otherwise validate local equivalent and explain challenge limitations. Ensure private origin cannot be reached directly from external client.
- [ ] Controlled scraping baseline and mitigated tests against owned fictional demo content only; document rate, count, blocked/challenged responses and limits.
- [ ] Record genuine findings with before evidence, implement fixes and retest at least two. Don't plant a vulnerable production endpoint to satisfy evidence.
- [ ] Add GitHub Actions with format/type/test gates, dependency vulnerability scan, Gitleaks and Trivy container scan; pin workflow actions where feasible, restrict job permissions, document fail/warn policy. Prove expected failure in a disposable local/CI fixture without real secrets.
- [ ] Establish security alert metrics and audit logging.

**Gate G2:** Cross-user/admin/storage access denied, actual role tests pass, edge controls and controlled scraping evidence captured, at least two fixed findings retested, CI checks run or explicitly blocked with reproducible local evidence. Confirm no exposed secrets or private origin ports.

## Phase 3 — Operational visibility and incident detection (hours 38–48)

- [ ] Prometheus + Grafana and alert routing run as private services; provision dashboard/rules from repo. Metrics cover request rate/errors/latency, queue depth/oldest age, failures/retries, worker health and reconciliation.
- [ ] Configure and test >=3 operational alerts (broken synthetic browser journey, stale worker/backlog, elevated error/failure) and >=2 security alerts (repeated authorization failures, abnormal request volume). Include windows, owner role, severity and runbook link.
- [ ] Build end-to-end browser synthetic probe from frontend page with synthetic account; exercise generation, status and test credits, clean/reconcile probe data. API-only or health-only probe does not satisfy incident objective.
- [ ] In isolated stack, reproduce broken frontend API URL/config; retain API healthy to show probe detects the actual failure. Measure detection from activation to firing, must be <=5 minutes; restore and demonstrate alert recovery.
- [ ] Capture readable dashboard screenshot, firing alert screenshot/recording and timestamps, structured correlated logs.

**Gate G3:** Metrics actually update, dashboard real, all five actionable alert rules present/configured; one actual firing evidenced; fictional failure detection measured at <=5 min or explicitly record failure and fix/retest. No public metrics access.

## Phase 4 — Load, resilience, retest, tuning (hours 48–64)

- [ ] Run baseline k6 50 concurrent users creating jobs with synthetic accounts, valid auth and enough credits. Synchronize start; use distinct keys for distinct jobs and stable keys for retry. Define duration/warmup/drain; record exact commit, host CPU/RAM, OS, containers, worker concurrency, counts and config.
- [ ] Record actual request throughput, p50/p95/p99 latency, non-2xx vs expected 429/4xx, errors, queue depth/peak/drain, completion/failure/retry counts, credit invariants and worker resource behavior. Don't mistake HTTP 202 for completed generation.
- [ ] Identify measured bottleneck; make a reasoned change (e.g. worker concurrency or DB transaction behavior) based on evidence, not a predetermined story. Repeat equivalent workload/environment and compare honestly. If no meaningful regression/bottleneck, report that and the tuning experiment, no fabricated failure.
- [ ] Test simultaneous creates with constrained balance, idempotency conflicts, duplicate delivery, transient retry/terminal failure, Redis outage/publish loss, kill worker during execution, stale worker/lease and eventual reconciliation. Validate DB ledger and no double settlement or abandoned reservation.
- [ ] Retest authorization, RLS, storage, edge/rate/challenge and CI changes; ensure load profile isn't silently blocked by unintended edge rules. Record any isolated test rate policy and separately test real policy.
- [ ] Prepare load report, security methodology/retest report, findings register and visual risk/asset-threat-control-evidence assessment. Update architecture visuals to implemented state.

**Gate G4:** Both measured before/after load runs exist with scripts and exact environment; queue behavior and completed jobs measured, credit invariants pass; resilience/security retests + actual two remediations evidenced. Any missed performance goal or test is described accurately with risk and next action.

## Phase 5 — Incident postmortem, handoff and submission (hours 64–72)

- [ ] Write 2–4 page blameless postmortem from the fictional PDF incident: 10:05 deployment; 10:20 failures/credit deduction; 12:40 complaint; 13:30 wrong localhost API found; 14:10 rollback; 312 failed generations with credits outstanding. Don't invent unique-user count or financial amounts.
- [ ] Explain detection gap and practical identify/reconcile/refund process: correlate generation attempts and ledger; verify failed/charged transactions (exclude successful, already refunded/duplicate); idempotent compensating entries, audit and customer communication; report assumptions. Include at least 5 corrective actions, owners (roles) and priorities.
- [ ] Complete setup/deployment/rollback instructions, environment configuration and short triage -> containment -> evidence preservation -> remediation -> recovery -> communications runbook. Include rollback migration compatibility and health/smoke checks.
- [ ] Export readable system architecture and security trust-boundary visuals; risk assessment; dashboard and firing alert; before/after security and load evidence.
- [ ] Document scan/release gates, known limitations, and AI disclosure with actual independently verified tasks.
- [ ] Final clean-clone rehearsal, check docs links/evidence paths and CI state; verify files don't contain real secrets or customer data.
- [ ] Candidate reviews and approves public repository creation/push and link visibility, then submits via original form with application email. Do not submit autonomously.

**Gate G5:** All seven assignment tasks and all submission artifacts trace to real evidence or honest limitations; postmortem 2–4 pages; candidate independently verifies critical workflows and approves publication/submission. No secrets or unintended vulnerable fixture in deployable artifacts.

## Mandatory evidence matrix

| Source requirement | Intended artifact |
|---|---|
| Task 1 — queue / credit safety | API/worker code, migrations, concurrency + crash tests |
| Task 2 — infra / rollback | Compose, scripts, .env.example, setup/deploy/rollback runbooks |
| Task 3 — observability | Dashboard JSON, alert rules, screenshots + measured incident alert, logs |
| Task 4 — load | k6 scripts + raw sanitized output and before/after measured report |
| Task 5 — postmortem | 2–4 page postmortem + reconciliation plan + 5+ actions |
| Task 6 — security/IP | Attack-surface map, RBAC/RLS/storage/bundle/edge tests, scraping evidence, findings + 2 fixes |
| Task 7 — security automation | CI workflow, scan reports, release gates, two security alerts, response runbook |
| Part A visuals | System architecture, real monitoring screenshot and alert firing |
| Part B visuals | Trust-boundary diagram, visual assessment, before/after security evidence |
| Part C submission | Public repository, reports, evidence, runbooks, AI disclosure |

## Critical risks and fallback

| Risk | Treatment |
|---|---|
| Queue delivery lost between DB and Redis | Transactional outbox + stable IDs + dispatcher/reconciliation tests. |
| Duplicate charge or stale worker | Unique ledger events, DB locks/constraints and fenced execution. Test races, not only sequential paths. |
| Actual frontend failure invisible to healthy API | Independent browser synthetic journey and wrong-config controlled drill. |
| Bot challenge/Cloudflare free availability | Validate equivalent local edge with enforceable challenge and documented limits; do not pretend cloud config exists. |
| Metrics/dashboard works only by opening private ports | Keep monitoring on private network; localhost admin access only. |
| Deadline pressure | Skip UI polish and optional hosted deployment; preserve mandatory evidence. Be explicit about failed/blocked work. |
| Candidate cannot explain agent-generated code | Record decisions and AI usage, use phase reviews, run critical tests personally. |
