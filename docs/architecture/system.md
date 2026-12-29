# Proposed system architecture

This is the target architecture. The frontend static-file server and API share one container; the local loopback edge, worker, PostgreSQL and Redis run separately. The WAF and CI configuration have local test evidence; dashboard, synthetic probe and alerts remain proposed. Consult the checkpoint for tested scope and the separate-approval boundary.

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
  A --> M[Prometheus]
  W --> M
  B --> M
  M --> G[Grafana dashboard]
  M --> L[Alert routing / operator]
  CI[CI: tests and security scans] -. build and verify .-> F
  CI -. build and verify .-> A
  CI -. build and verify .-> W
```

Result payloads are small private PostgreSQL records, avoiding filesystem/DB atomicity issues. The edge is the sole published application port. Operator-only Grafana and alerting are planned; metrics and backend services remain private.
