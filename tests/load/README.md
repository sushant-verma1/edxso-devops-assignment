# Phase 4 load protocol

Each run uses fresh disposable PostgreSQL and Redis volumes, the same application source, 50 authenticated fictional users, one distinct job each plus one idempotent replay, a real 30-second worker simulation, a five-second polling interval and up to 18 minutes to drain. Setup registration occurs before the synchronized 50-VU scenario. Report custom submission and completion distributions separately from all-request summaries, which also include setup and polling.

The k6 container accesses the private API on an isolated Docker origin network. This measures authenticated API/queue capacity without the shared-source-IP WAF masking that workload. This is not public edge throughput. The unmodified real edge is tested independently with the existing edge, authorization and surface regressions. No production policy or security gate is disabled.

Baseline uses the deployed two worker slots. Select tuning only after observing baseline queue and resource evidence. Repeat with fresh data and the same workload. Record immutable image identities, workload hash, host resources, source revision and all failed attempts. Compare 202 acceptance against completed jobs and exactly-once settlement, never equate them.

This is a finite burst, not a steady-state capacity claim. One before/after pair cannot establish statistical significance. Docker Desktop and the load generator share this host.

The summary writer allowlists metric and run-state fields. k6 setup sessions must never be retained as evidence; keep raw outputs ignored and sanitize before copying. The first baseline started before this hardening: a watcher replaces any full summary with the same allowlist before evidence publication. Record whether setup_data was present, without displaying credentials.

Baseline and tuned measured iteration bodies have identical SHA-256 hashes; the setup fixture password and summary handling were hardened between runs. Detailed diagnostic sampling every three seconds is performed in both runs, with Docker/job samples roughly every fourteen seconds (12-second pause plus command overhead). Sampling peaks are lower bounds. Registration is fixture setup; there is no completed generation warmup, and each run begins with fresh volumes and empty queues. This is a cold finite-burst comparison.
