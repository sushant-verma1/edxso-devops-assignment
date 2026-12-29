# Phase 4 measured performance comparison

Status: local measurement completed; the real-service resilience/security regression group passed and independent G4 reassessment returned local technical PASS; formal G4 remains BLOCKED until G3 verification and review resolve. G3 remains formally blocked and G4 cannot pass yet.

Both runs used 50 authenticated fictional user workflows, one generation each with a stable-key replay, real PostgreSQL/Redis, 30-second simulated work, fresh volumes and the same host. The change was worker concurrency 2 to 10. The actual measured job-iteration body hash is identical; randomized setup passwords and summary sanitization changed between runs. Runtime filesystem layers match; image labels differ by disposable Compose project.

| Measure | Baseline: 2 slots | Tuned: 10 slots |
|---|---:|---:|
| Submission p50 (ms) | 115.829 | 161.782 |
| Submission p95 (ms) | 177.734 | 237.541 |
| Submission p99 (ms) | 180.298 | 244.023 |
| Workflow completion p50 (s) | 395.495 | 95.358 |
| Workflow completion p95 (s) | 720.739 | 155.459 |
| Workflow completion p99 (s) | 750.791 | 155.467 |
| DB first create to last completion (s) | 750.701 | 150.475 |
| Sampled peak queue | 48.000 | 40.000 |
| Sampled peak running jobs | 2.000 | 10.000 |
| Max acceptance-to-worker-start (s) | 720.526 | 120.245 |

Both runs completed 50/50 jobs with 50 durable results, 50 settlements, zero active reservations, zero releases, zero per-job result/ledger mismatches and zero credit-account mismatches. Both recorded 100 generation HTTP 202 responses: 50 distinct initial jobs plus 50 idempotent replays. k6 HTTP failure rate was zero. Worker counters reported 50 attempts and zero retry deliveries, failed deliveries and reconciliations in each load run. These load runs do not demonstrate retry recovery; that is tested separately.

The two-slot worker was continuously occupied while the backlog drained and CPU was generally low after setup. This supports increasing slots for this wait-based simulation. Ten slots reduced measured DB drain by 80.0%. Submission p95 increased by 33.6%. No single cause for that increase is established by this pair. More worker slots can add DB pressure; the regression is retained rather than hidden.

## Scope and limitations

The k6 container used the private API inside its isolated origin network. This is API/queue capacity evidence, not public-edge throughput. The real edge policies remain unchanged and are exercised in separate regressions. Fifty configured VUs had 50 distinct jobs outstanding before any completed job; server-estimated peak overlap of initial HTTP requests was 29 and 27 respectively, using millisecond-rounded server durations. Do not call this 50 simultaneous requests executing inside the API. Initial request windows were 0.182s and 0.251s.

Whole-run HTTP rates include registration, replays, polling and result/balance reads: 5.62 and 7.89 requests/s. They are not generation submission throughput. Polling every five seconds and result/balance reads are included in workflow completion latency. Exact DB drain is reported separately. Queue/resource peaks are sampled lower bounds.

This is one cold finite-burst pair with no completed-job warmup, not a sustained capacity or statistical-significance study. Docker Desktop had 12 CPUs and 8,154,394,624 bytes of configured memory on a 16 GB Windows host; free host memory was roughly 1.1–1.2 GB at startup. The load generator and services shared the host. Host noise, cache and scheduling can affect comparisons. A real CPU/GPU video workload could behave very differently. The regular stack was paused without deleting volumes during measurement.

## Evidence privacy and reproduction

See tests/load/README.md and run-load.ps1 for commands and timing. The initial baseline summary included setup_data; an ignored local watcher removed it immediately before retaining only metrics/state. Raw session/CSRF setup data was never displayed or staged, and the disposable user database was destroyed. Future runs write only the allowlisted summary directly and use random fixture passwords. The sanitization record lists field names only. Failed verification attempts and scope limitations are retained.

![Measured queue comparison](queue-comparison.png)

## Resilience and security retest

`docs/evidence/g4/regression-attempt-1.txt` records the `phase4` group passing at ten worker slots with real services and 30-second work. It includes constrained-balance concurrency, stable-key replay/conflict, role/ownership/RLS, Redis cold-start and prolonged-outage reconciliation, database restart, post-lock lease checks, three worker kills with one reservation release, outbox crash windows, duplicate delivery, session/CSRF isolation, result access, WAF/rate/challenge and audit-redaction checks. The controlled fictional scrape retained 20 distinct items versus 150 in its isolated baseline, with 26 HTTP429 responses. Sixty rapid health requests produced 41 HTTP200 and 19 HTTP429. These are local finite controls, not proof against distributed bots. Cleanup removed only the disposable project.

## Sampled resources

Peaks include fixture setup, including password hashing; they are not steady-state CPU measurements.

| Service | Baseline CPU peak (% of one core) | Tuned CPU peak | Baseline memory peak (MiB) | Tuned memory peak |
|---|---:|---:|---:|---:|
| api | 98.13 | 107.97 | 41.29 | 32.17 |
| worker | 26.42 | 22.87 | 54.42 | 34.36 |
| db | 17.50 | 11.38 | 67.36 | 77.26 |

The finite-burst completion rates, calculated as 50 completed jobs divided by the exact DB drain, were 0.0666 jobs/s (two slots) and 0.3323 jobs/s (ten slots). These are average drain rates for this finite workload, not sustained arrival capacity or the mixed HTTP request rate.

Evidence privacy qualification: the sanitization and no-leak claims describe observed agent actions and retained artifacts. Those artifacts cannot independently establish every transient copy or display; the initial private full-summary issue remains disclosed.
