# Local trust boundaries

Local tests cover the API, worker, database, edge, challenge and monitoring. [GitHub Actions](https://github.com/sushant-verma1/edxso-devops-assignment/actions/runs/52625961560) passed at f06235c. See the [register](../findings-register.md) for later release checks.

```mermaid
flowchart LR
  subgraph external[Untrusted browser]
    V[Visitor / authenticated user]
  end
  subgraph edge[Edge boundary]
    E[Proxy, WAF, rate limits]
  end
  subgraph app[Private application network]
    API[API: session, CSRF, RBAC, content challenge]
    DIS[Dispatcher / reconciler]
    W[Worker]
    Q[(Redis)]
  end
  subgraph data[Restricted data boundary]
    DB[(Postgres: RLS and restricted roles; private result)]
  end
  subgraph ops[Private operations boundary]
    SYN[Browser synthetic]
    MON[Private Prometheus, alerts and authenticated loopback dashboard]
    OP[Operator]
  end
  subgraph build[CI boundary]
    CI[Least-privilege CI and scanners]
  end
  V --> E --> API
  API -->|API role; transaction-local identity| DB
  DIS -->|service operations| DB
  DIS --> Q --> W
  W -->|scoped worker operations| DB
  SYN --> E
  SYN -->|scoped probe role: synthetic accounts| DB
  API --> MON
  W --> MON
  SYN --> MON
  OP --> MON
  CI -. checks source; no deployment .-> app
```

No client is trusted to supply identity, balance, job status or role. RLS is defense in depth against application query mistakes, not protection from a compromised API credential that can set arbitrary identity. The DB, queue, worker, result records and metrics have no public route. CI receives only scoped ephemeral credentials where required; external publishing is separately approved.

The original Grafana image failed the vulnerability gate and has been replaced by the candidate-approved Prometheus-backed dashboard. Local tests verified its authenticated loopback operations boundary, including anonymous denial; see `docs/evidence/g3/dashboard-drill-attempt-4/attempt-4.txt`.

The candidate approved the dashboard access design on 2026-12-29 UTC. The [independent G3 follow-up](../evidence/g3/minifier-retest/recovery-review.md) passed.

The GET /api/demo-content proof-of-work challenge runs in Express and applies to that endpoint; the edge independently provides WAF and rate limits.
