# Phase 4 load protocol

Each run uses fresh disposable PostgreSQL and Redis volumes, the same application source, 50 authenticated fictional users, one distinct job each plus one idempotent replay, a real 30-second worker simulation, a five-second polling interval and up to 18 minutes to drain. Setup registration occurs before the synchronized 50-VU scenario. Report custom submission and completion distributions separately from all-request summaries, which also include setup and polling.

The k6 container accesses the private API on an isolated Docker origin network. This measures authenticated API/queue capacity without the shared-source-IP WAF masking that workload. This is not public edge throughput. The unmodified real edge is tested independently with the existing edge, authorization and surface regressions. No production policy or security gate is disabled.

Baseline uses the deployed two worker slots. Select tuning only after observing baseline queue and resource evidence. Repeat with fresh data and the same workload. Record immutable image identities, workload hash, host resources, source revision and all failed attempts. Compare 202 acceptance against completed jobs and exactly-once settlement, never equate them.

This is a finite burst, not a steady-state capacity claim. One before/after pair cannot establish statistical significance. Docker Desktop and the load generator share this host.

The summary writer allowlists metric and run-state fields. k6 setup sessions must never be retained as evidence; keep raw outputs ignored and sanitize before copying. The first baseline started before this hardening: a watcher replaces any full summary with the same allowlist before evidence publication. Record whether setup_data was present, without displaying credentials.

Baseline and tuned measured iteration bodies have identical SHA-256 hashes; the setup fixture password and summary handling were hardened between runs. Detailed diagnostic sampling every three seconds is performed in both runs, with Docker/job samples roughly every fourteen seconds (12-second pause plus command overhead). Sampling peaks are lower bounds. Registration is fixture setup; there is no completed generation warmup, and each run begins with fresh volumes and empty queues. This is a cold finite-burst comparison.

Example invocations from the repository root (use a new evidence directory for each run):

```powershell
# PowerShell 7: use fresh directories and retain all command/sample streams.
New-Item -ItemType Directory -Force docs/evidence/private/g4/new-baseline | Out-Null
./tests/load/run-load.ps1 -Concurrency 2 -EvidenceDir docs/evidence/private/g4/new-baseline *>&1 | Tee-Object docs/evidence/private/g4/new-baseline/run.txt
New-Item -ItemType Directory -Force docs/evidence/private/g4/new-tuned | Out-Null
./tests/load/run-load.ps1 -Concurrency 10 -EvidenceDir docs/evidence/private/g4/new-tuned *>&1 | Tee-Object docs/evidence/private/g4/new-tuned/run.txt
./tests/integration/run-isolated.ps1 -Group phase4 -Concurrency 10
python tests/load/analyze.py docs/evidence/private/g4/new-baseline docs/evidence/private/g4/new-tuned docs/evidence/private/g4/new-report
```

The analyzer requires Python with Matplotlib. During the original baseline a separate read-only supplemental collector and sanitized log followers preserved detail before cleanup; `docs/evidence/g4/capture-detail.ps1` records that collector. The updated load runner captures that detail directly, and the tuned run also used the supplemental collector to match diagnostic sampling. Both retained run logs' `IMAGE api` labels was changed to `IMAGE application` in retained output to avoid a false-positive generic-key match on its public image digest; the digest bytes are unchanged.

The scripts keep disposable image tags for provenance but delete only their own containers, networks and volumes. Do not prune unrelated images or remove the preserved legacy database volume. Restore the ordinary monitoring stack using the README command after tests. G4 remains provisional until G3 and the independent G4 review pass.

Verify the original measured job-iteration source equivalence with `python tests/load/verify-equivalence.py f7b41af c89b005`. It loads the two committed workload files, normalizes line endings, extracts the text between `export default function` and `export function handleSummary`, strips surrounding whitespace and compares SHA-256. This is a measured-iteration equality claim, not whole-script equality: setup credentials and summary handling changed. Raw full-file checksums in run.txt retain actual file-byte provenance.
