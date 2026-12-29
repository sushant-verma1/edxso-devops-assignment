# Early independent Phase 4 methodology review

Reviewer: GPT-6.3 Astra, High reasoning; read-only review of `f7b41af` and the live baseline. Verdict **PARTIAL**; G4 remains BLOCKED. No disruptive commands or file edits performed.

- **High:** Full k6 summary serialization can include setup cookies/CSRF. Pinned-version exposure not yet confirmed. Keep raw output private, inspect field names only, restrict retained summary to metrics/state and verify sanitization before publishing.
- **Medium:** Capture retry/reconciliation/attempt/generation metrics, exact DB submission span and drain timestamps, per-job result/reservation/ledger integrity and sanitized API/worker events before cleanup.
- **Medium:** Shared iterations do not alone prove one iteration per VU. Use the observed 50 outstanding jobs before first completion and request timing evidence; distinguish initial submits, replays and whole-run HTTP rate. Completion measurements include polling lag and follow-up requests. The scenario deadline is 18 minutes and per-job timeout 1000 seconds.
- **Low:** Record invocation, host resources, fresh-volume/warmup/sampling policy and check cleanup exit codes.

Observed 48 queued/two running and later completed jobs support increasing worker slots as a controlled simulation experiment, not a claim of public-edge capacity or a service failure. Complete comparison, resilience/security retests and a fresh independent review are still required. G3 remains formally blocked pending the actual post-expiry verification and review.
