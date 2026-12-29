# Local system architecture

The frontend static-file server and API share one container; the local loopback edge, worker, PostgreSQL and Redis run separately. The monitoring overlay adds a browser probe, Prometheus, Grafana and local alert routing. Consult the checkpoint for tested scope, outstanding image findings and the separate-approval boundary.

```mermaid
flowchart LR
  U[Visitor / user] --> E[Local edge: proxy, WAF, limits, challenge]
  E --> F[React frontend]
  E --> A[Express API]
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
  G[Loopback Grafana dashboard] -->|query| M
  M --> L[Alert routing / operator]
  CI[CI: tests and security scans] -. build and verify .-> F
  CI -. build and verify .-> A
  CI -. build and verify .-> W
```

Result payloads are small private PostgreSQL records. The edge and authenticated Grafana bind to loopback; Prometheus, Alertmanager, the local receiver and backend metrics have no published host ports. The browser probe also has a restricted database credential for fictional account setup and cleanup.

The current Grafana dashboard has an unresolved HIGH/CRITICAL image-scan gate. A possible Prometheus UI replacement and its unimplemented authenticated access path are documented separately in [the monitoring decision](../evidence/g3/monitoring-decision.md); the current diagram above remains the deployed design until candidate approval.
