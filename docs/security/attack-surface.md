# Proposed attack-surface inventory

| Surface / asset | Threat | Planned control and evidence |
|---|---|---|
| Browser bundles, network, public config | leaked secrets, internal URLs, private prompts/rules | Inspect built assets, source maps and requests; public URL/config is not a secret |
| Public edge and demo routes | high-rate scraping, abusive input, origin bypass | WAF rules, body limits, IP/account quotas, real challenge; direct-port and controlled scraping tests |
| Auth/session/API mutations | brute force, stolen sessions, CSRF, input abuse | Hashes, session rotation/revocation, cookies, origin+CSRF, bounded inputs and auth limits; real HTTP tests |
| Job, result, admin routes | IDOR or privilege escalation | Server ownership/RBAC, consistent 404, cross-user/admin tests |
| API credentials and PostgreSQL | role escalation, SQL injection, pool identity leakage | parameterization, RLS, grants, local identity, separate migration/worker roles and direct role tests; custom identity is forgeable with DB credential |
| Queue, dispatcher, worker | forged delivery, replay, stale worker, stranded credits | private network, DB validation, fence, uniqueness, reconciliation and crash tests |
| Private result data | public access, traversal, unauthorized reads | DB-only result storage and owner-authorized endpoint; direct route/cross-user tests |
| Metrics/logs/alerting | secrets, private-data disclosure | private access, redaction, low-cardinality metrics; inspect logs and routes |
| CI/dependencies/images | malicious dependency, leaked token, vulnerable image | least-privilege actions, lockfiles, dependency/secret/image scans, release gates; verify actual CI output |
| External services | unintended testing or disclosure | none required; hosted edge only with explicit domain approval; fictional data only |

Finding register: no findings investigated yet; do not fill with hypothetical defects. Two real findings must be captured before fix and retested.

## Proposed exposure and route inventory

All bindings and paths are proposals, not deployed endpoints. Local browser origin is `http://localhost:<edge-port>`; production origin requires HTTPS and explicit approval. No public application port except edge; Grafana binds localhost on a separate configured port; database 5432, Redis 6379, API, worker, Prometheus and alert receiver are internal only. Exact port assignments and container network rules await Compose and direct-connect tests. No external API or hosted integration is required; GitHub Actions is a future CI integration, not an authorized publishing destination.

| Method / path | Principal and object scope | Exposure |
|---|---|---|
| GET `/` and static assets | Visitor; public frontend | Edge |
| GET `/api/demo-content` | Visitor; bounded fictional catalog | Edge, WAF/rate/challenge |
| POST `/api/auth/register`, `/api/auth/login` | Visitor; pre-auth CSRF/origin checks, rate limits | Edge |
| POST `/api/auth/logout` | Authenticated session; own session | Edge |
| GET `/api/me` | User; own account | Edge |
| POST `/api/generate` | User; own reservation/job | Edge |
| GET `/api/jobs`, `/api/jobs/{id}`, `/api/jobs/{id}/result` | User; own objects only | Edge |
| POST `/api/jobs/{id}/retry` | User; own failed job, new linked job | Edge |
| GET `/api/admin/summary` | Server-verified admin; aggregate only | Edge, RBAC |
| GET `/health/live`, `/health/ready` | Minimal operational health | Edge only if needed; no internals |
| GET `/metrics` | Prometheus only | Private network, not edge-routed |
| Claim, heartbeat, finish, release, dispatch and reconcile DB functions | Restricted service role, validated job/fence and narrow grants | Private PostgreSQL only |
