# Attack-surface inventory

| Surface / asset | Threat | Local control and evidence |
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

See [findings and retests](findings.md) and [candidate verification](../evidence/g5/candidate-verification-bec139d.md). Local controls have not been assessed on a production deployment.

| Tested control / actual finding | Before evidence | Successful retest |
|---|---|---|
| Security headers, G2-01 | [Missing CSP/framing/MIME headers](../evidence/g2/headers-before.txt) | [Phase4 browser bundle/header, same-origin and response checks](../evidence/g4/regression-attempt-1.txt) |
| Origin rate controls, G2-02 | [60 unrestricted local requests](../evidence/g2/edge-before-60.txt) | [Phase4 unchanged edge: 41 HTTP200 and19 HTTP429, challenge and WAF checks](../evidence/g4/regression-attempt-1.txt) |
| Auth, ownership, RBAC, RLS, private results and session pool isolation | [Findings register and G1/G2 evidence](findings.md) | [Phase4 real HTTP/role/SQLSTATE/browser tests](../evidence/g4/regression-attempt-1.txt) |
| Monitoring private access and image findings, G3-01/G3-02 | [Original vulnerable Grafana scan](../evidence/g3/immutable-drill/grafana-scan.json) and [G3 dashboard semantic findings](../evidence/g3/independent-dashboard-early-review.md) | [Approved replacement incident/image/privacy test](../evidence/g3/dashboard-drill-attempt-4/attempt-4.txt) |
| Queue/credits, replay, crashes and reconciliation | [G1 findings](findings.md) | [Phase4 crashes, outbox windows, idempotency and invariant tests](../evidence/g4/regression-attempt-1.txt) |
| Minimal logs and secret retention | [G2-05](findings.md) and [early G4 summary finding](../evidence/g4/methodology-review.md) | [Marker-free edge logs](../evidence/g4/regression-attempt-1.txt), [sanitized summary fields](../evidence/g4/baseline/summary-sanitization.json), [evidence secret scan](../evidence/g4/evidence-secrets-final.txt) |

## Local exposure and route inventory

The local browser origin is `http://localhost:<edge-port>`; production origin requires HTTPS and explicit approval. The application edge and authenticated operations dashboard are published on loopback only. Database 5432, Redis 6379, API, worker, Prometheus and alerting remain on private networks. Grafana was removed from the active stack after the approved dashboard replacement. [Hosted security checks](https://github.com/sushant-verma1/edxso-devops-assignment/actions/runs/52625961560) passed at f06235c. See the [register](../findings-register.md) for later revisions.

| Method / path | Principal and object scope | Exposure |
|---|---|---|
| GET `/` and static assets | Visitor; public frontend | Edge |
| GET `/api/demo-content` | Visitor; bounded fictional catalog | Edge, WAF/rate/challenge |
| GET `/api/csrf` | Visitor or user; creates/refreshes a CSRF token | Edge; token is browser-visible and is not a session credential |
| POST `/api/auth/register`, `/api/auth/login` | Visitor; pre-auth CSRF/origin checks, rate limits | Edge |
| POST `/api/auth/logout` | Authenticated session; own session | Edge |
| GET `/api/me` | User; own account | Edge |
| POST `/api/generate` | User; own reservation/job | Edge |
| GET `/api/jobs`, `/api/jobs/{id}`, `/api/jobs/{id}/result` | User; own objects only | Edge |
| POST `/api/jobs/{id}/retry` | User; own failed job, new linked job | Edge |
| GET `/api/admin/summary` | Server-verified admin; aggregate only | Edge, RBAC |
| GET `/health/live`, `/health/ready` | Minimal operational health | Edge only if needed; no internals |
| GET `/metrics` | Prometheus only | Private network, not edge-routed |
| GET dashboard `/`, `/api/v1/query`, `/api/v1/alerts` | Local authenticated operator; fixed Prometheus upstream | Loopback-only dashboard; anonymous requests denied in local tests |
| Claim, heartbeat, finish, release, dispatch and reconcile DB functions | Restricted service role, validated job/fence and narrow grants | Private PostgreSQL only |
