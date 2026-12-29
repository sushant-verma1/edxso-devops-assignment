# Local system architecture

The frontend static-file server and API share one container; the local loopback edge, worker, PostgreSQL and Redis run separately. The monitoring overlay adds a browser probe, Prometheus, an authenticated local dashboard and alert routing. Consult the checkpoint for tested scope, pending dependency verification and the separate-approval boundary.

```mermaid
flowchart LR
  U[Visitor / user] --> E[Local edge: proxy, WAF, rate limits]
  E --> F[React frontend]
  E --> A[Express API: scoped content challenge]
  A --> P[(PostgreSQL: jobs, credits, outbox, results)]
  D[Outbox dispatcher / reconciler] --> P
  D --> Q[(Redis / BullMQ)]
  Q --> W[Separate worker: 30–90s simulation]
  W --> P
  B[Browser synthetic] --> E
  B -->|restricted probe role| P
  M[Prometheus] -->|scrape| A
  M -->|scrape| W
  M -->|scrape| B
  G[Authenticated loopback dashboard] -->|query| M
  M --> L[Alert routing / operator]
  CI[CI: tests and security scans] -. build and verify .-> F
  CI -. build and verify .-> A
  CI -. build and verify .-> W
```

Result payloads are small private PostgreSQL records. The edge and authenticated dashboard bind to loopback; Prometheus, Alertmanager, the local receiver and backend metrics have no published host ports. The browser probe also has a restricted database credential for fictional account setup and cleanup.

The candidate approved replacing Grafana with the Prometheus-backed dashboard. The recorded [monitoring decision](../evidence/g3/monitoring-decision.md) retains the original Grafana vulnerability analysis and rejected alternatives.

The approved Prometheus-backed dashboard passed the documented local privacy and incident checks; consult `checkpoint.md` for the independent gate status.

The proof-of-work challenge for GET /api/demo-content is enforced by Express, while the edge provides proxying, WAF and rate limiting. It is not a site-wide bot challenge.
