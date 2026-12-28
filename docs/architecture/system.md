# Proposed system architecture

All components are proposed; no services are running or verified.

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

Result payloads are proposed as small private PostgreSQL records, avoiding filesystem/DB atomicity issues. Edge is the sole published application port; operator-only Grafana is bound to localhost/private network. Metrics and backend services remain private.
