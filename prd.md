# PRD — EDXSO DevSecOps & Product Security Assignment 1

**Status:** Proposed, not implemented  
**Deadline:** 72 hours from receipt (confirm actual submission time)  
**Source of truth:** EDXSO Assignment 1, pages 1–5. Where this PRD is more specific, those details are proposed implementation decisions, not additional company requirements.

## 1. Purpose

Create a small, production-oriented video-generation demo that proves reliable asynchronous processing, consistent credit accounting, application and database isolation, sensible bot controls, operational visibility, automated security checks, and honest communication of results.

The assignment evaluates engineering and evidence, not AI video quality. The generation process is simulated; no paid API, real payments, real customer data, school data, or actual EDXSO integration is needed.

### Success

- A reviewer can clone the public repository, configure placeholders, start the stack, and reproduce the documented tests.
- API requests do not wait for the 30–90-second generation.
- Concurrent requests, retries, failures and crashes cannot double-charge or expose another user's records.
- A broken frontend-to-API journey triggers an actionable alert within five minutes in a real controlled test.
- Operational and security metrics, tests, fixes and limitations are supported by saved evidence.

## 2. Users and workflows

| Actor | Permissions |
|---|---|
| Visitor | Register/login and view explicitly public pages/demo content. No access to user jobs, credits, or results. |
| Authenticated user | Create jobs, list/view own jobs and balance, view own results, retry an eligible failed job. |
| Demo administrator | Restricted inspection of system/job summaries; no arbitrary credit manipulation endpoint. |
| Worker/reconciler | Privileged service-only operations on queued jobs and reservations, with least-privilege DB access. |
| Operator | Local/private metrics, alert evaluation, logs and operational procedures; never exposed publicly. |

### Primary journey

1. User registers or logs in and receives a fictional starting balance of 100 credits once.
2. User submits a short video prompt with a client-generated idempotency key.
3. Server validates the input, checks available credit, and atomically reserves the configured generation cost (proposed: 10 credits).
4. Server returns HTTP 202 with a job ID, without waiting for rendering. Queue delivery is recoverable.
5. Worker simulates work for 30–90 seconds; UI polls the owned job endpoint.
6. On successful persisted result, settle the reservation exactly once. On terminal failure/abandonment, release it; retries alone never charge.
7. User can view their own simulated result (a private metadata/result artifact, not an actual video).

### UI scope
- Minimal login/register, available and reserved credit display, prompt form, status/history and result view.
- Handle loading, validation, network failure and pending jobs. Reuse an idempotency key when retrying the same submission.
- Public demo catalog: fictional content only, useful for controlled scraping tests.
- No payment, model integration, actual video rendering/upload, elaborate editor, mobile app, SaaS billing, or production customer workflow.

## 3. Functional requirements and API

Names are proposed except the required generation and status routes. Keep OpenAPI or equivalent route documentation current.

| Method / route | Behavior |
|---|---|
| POST /api/auth/register | Validate, hash password, create account and initial credits once. No client-selected role. |
| POST /api/auth/login | Authenticate with rate limits; issue scoped session. |
| POST /api/auth/logout | Revoke session and clear cookie. |
| GET /api/me | Current user and balances. |
| POST /api/generate | Authenticated; validate prompt and Idempotency-Key; reserve credits + persist job + outbox intent in one transaction; HTTP 202 and job ID. Identical retry returns same job; different payload reusing key creates no job and is rejected. |
| GET /api/jobs | Owned, bounded, paginated job list. |
| GET /api/jobs/{id} | Owned status, attempt data, safe failure code, and result availability. Unknown/non-owned -> consistent 404. |
| GET /api/jobs/{id}/result | Owner-only authorized private result access, never an unrestricted bucket/file URL. |
| POST /api/jobs/{id}/retry | Only eligible terminally failed owned jobs; creates a new linked execution with separate reservation and fresh key; old job remains immutable. |
| GET /api/demo-content | Bounded public fictional dataset; subject to edge scraping controls. |
| GET /api/admin/summary | Server-enforced admin role; summary only. |
| GET /health/live, /health/ready | Minimal health information; no sensitive diagnostics. |
| GET /metrics | Private network only; not publicly routed. |

### Job and credit invariants

Proposed data: users, sessions, credit_accounts, credit_reservations, credit_ledger, jobs, outbox_events, job_results (private storage or private volume), minimal audit_events.

- States: QUEUED -> RUNNING -> SUCCEEDED or FAILED; automatic transient retries return to QUEUED with bounded attempts and backoff. Terminal transitions are immutable.
- Distinguish **reservation** from **deduction**. Available = balance minus active reservations; balance decreases only on success. Use integer credits, constraints and transaction locks/conditional updates. A user's credits may never become negative or be overspent.
- Unique (user_id, idempotency_key) plus request fingerprint; one reservation and one settlement event per job; duplicate worker deliveries and settlement replays are no-ops.
- Keep Postgres authoritative. Redis is delivery infrastructure, not the balance or job source of truth.
- Transactional outbox/job dispatcher retries publishing with stable queue IDs. Reconcile missed/duplicated publishes; acknowledge only after durable work. Recover when API crashes after commit or Redis goes offline.
- Worker uses bounded attempts, execution lease/heartbeat and a fencing token (stale worker cannot finalize after reassignment). A reconciler detects stale queued/running work, requeues eligible jobs or terminally fails and releases the reservation; no unbounded retries.
- Persist successful result and settlement atomically where possible. For private file artifacts, use unique immutable files and finalize metadata + settlement in one DB transaction; clean orphan files safely and never mark success before an available result.
- Automatic retries keep the same reservation; manual retry semantics are intentionally a new execution only after failure with explicit user action and fresh reservation. Failed jobs do not incur charges.

## 4. Proposed architecture

React + TypeScript frontend; Node.js + Express + TypeScript API; PostgreSQL with versioned SQL migrations and parameterized queries via pg; Redis + BullMQ; separate worker process/container; Docker Compose; Prometheus + Grafana + alert delivery; local edge reverse proxy with WAF/rate limiting and demonstrable challenge mechanism; GitHub Actions; k6; Gitleaks, dependency audit and Trivy.

Use direct PostgreSQL transactions rather than an ORM by default because lock behavior, role grants and RLS must be easy to inspect. Choose supported versions during Phase 0, document and lock them. If the candidate prefers Prisma, prove equivalent transaction and RLS behavior before replacing pg.

- Browser -> edge -> frontend/API. Prefer same-origin /api routes; never bundle a localhost production API URL.
- Only edge is publicly published. API, Redis, database, worker, storage and metrics share appropriately isolated internal networks. Grafana access is localhost/private and authenticated.
- Database migration owner, runtime API role, service worker role and optional read-only metrics role have distinct grants. No runtime superuser, schema owner, BYPASSRLS or unrestricted credentials in browser. Enable row-level policies as additional defense on owned data; server role checks still required.
- Set request identity transaction-locally from authenticated server identity and verify no pool leakage; include explicitly scoped worker policies. Database service credentials remain server-only. If using Supabase as a substitution, explicitly test RLS and storage policies.
- Prefer local reproducibility. Any public hosting needs separate approval for resource/account changes, real secrets, or DNS changes. Free tiers and test data only.

## 5. Security requirements

| Requirement | Acceptance evidence |
|---|---|
| Authentication | Password hash not plaintext; session expiration/logout; HttpOnly, Secure when HTTPS, SameSite cookies; CSRF/origin protection for mutations; auth rate limits. Tests for unauthenticated, invalid, expired/revoked sessions. |
| Object and role authorization | User A cannot read/list/retry user B's job/result; user cannot call admin route; backend enforces access regardless of frontend. |
| Database isolation | Direct tests with actual runtime roles for cross-user SELECT/write denial, role grants, worker scoped access, RLS enabled and transaction identity reset. |
| Sensitive logic/IP | Inspect production build and browser network; no credentials, private workflow, internal service URLs or server-only rules. Public configuration/API URLs and browser-visible content are not secrets. |
| Storage | No public file directory/bucket, traversal or direct-origin bypass; authorized access and signed URL expiry if implemented. |
| Edge | Real WAF rules, bounded input/body limits, IP/account request rate limits, bot challenge where supported. Prefer a real Cloudflare demo only if an authorized domain is available; otherwise local equivalent with enforced challenge demonstrated and its limits documented. No third-party protection bypasses. |
| Scraping | Controlled test only against owned public demo data; compare allowed throughput, 429/403/challenge behavior and metrics. Do not claim public displayed content can be made uncopyable. |
| Audit | Findings register with severity, affected asset, evidence, impact, recommendation, owner, retest. At least 2 genuine fixes with actual before/after and retest evidence. |
| CI security | Dependency, secret, container image scans and tests; documented release gates. Critical/high actionable vulnerabilities and confirmed secrets block by default; accepted exceptions explicitly recorded with expiry. |
| Security alerts | At least 2 actionable signals: repeated auth/authorization failures and abnormal API/edge volume; test and record alert evaluation. |

## 6. Reliability and observability requirements

- Collect request throughput, error rate, latency (including p50/p95), queue depth/oldest age, job failure/retry count, worker heartbeat/health and useful credit reconciliation counts.
- Structured JSON logs: request ID/trace ID, job ID when applicable, event and service; redact passwords, tokens, cookies, secrets, full prompts and unnecessary user identifiers. Avoid high-cardinality metrics labels.
- Dashboard panels correspond to real metrics. Version-control dashboards, alert rules and instructions.
- **Operational alerts (at least 3):** independent external-style synthetic browser journey failure, worker heartbeat missing/backlog, sustained API errors or job failures. Configure short enough scrape/evaluation/hold periods to observe incident detection within five minutes.
- Synthetic probe must use the built browser frontend and actually submit a test job (not merely check /health or API directly). In an isolated fixture, deploy frontend with incorrect API configuration, measure from broken deployment to alert firing, then restore and verify recovery. Do not use paid credits. If the actual failure involves deducting credits, demonstrate why current reservation semantics prevent incorrect settlement and explain historical refunds separately.
- Alerts need severity, meaning, owner role, threshold/window, notification route and action. At least 1 alert must genuinely fire; preserve timestamped screenshot/recording.

## 7. Validation

| Scenario | Required result |
|---|---|
| 50 simultaneous valid job creates | Report measured throughput, p50/p95 latency, failures, queue peak/drain and worker behavior; compare baseline and changed run on equivalent environment. |
| Credit contention | Multiple concurrent requests cannot overspend; invariant checked from DB. |
| Same request replay/duplicate worker delivery | Same job for same key and one settlement; no second deduction. |
| Redis unavailable / crash windows | Durable job/outbox can recover or fail/release through reconciliation. |
| Worker kill, automatic retry, terminal failure, stale lease | Correct state, bounded attempts, credits reserved/released exactly once, safe recovery. |
| Invalid/expired session, cross-user ID, normal user admin | Denied; logs and metrics do not leak private data. |
| Wrong frontend origin/config | Synthetic journey detects failure within five minutes; recovery verified. |
| Security fix retests | At least two demonstrable before/after fixes; no intentionally vulnerable configuration in final deploy. |

Suggested internal goals (not EDXSO promises): generation-create endpoint p95 under 500ms at 50 concurrent requests on the declared environment, zero unexpected HTTP 5xx, zero credit-invariant violations, bounded polling. If unmet, record real results and root cause; don't adjust evidence or fabricate baseline.

## 8. Deliverables and done criteria

- Public GitHub repository: code, worker, queue, infra, CI workflow, security and load scripts, reproducible setup and env example placeholders.
- Two distinct architecture visuals (system and security trust boundaries); editable diagram source and PNG/PDF export.
- Dashboard screenshot, visible firing alert, operational/security alert configurations.
- Visual assessment mapping assets/threats/controls/evidence; findings register and two retested fixes.
- Load report (comparable before/after, exact environment, scripts and limitations), concise security methodology/results.
- 2–4 page blameless postmortem using the stated fictional incident; include all required elements and refund/reconciliation plan.
- Setup, deployment, rollback, incident response, known limitations; AI usage disclosure including independently verified work.
- No secret, private customer data, fabricated evidence, or unsafe external testing in submission. Verify final links are accessible to anyone with the link before submitting through the original email form.
