# Requirements traceability — implementation and planned evidence

Source: EDXSO Assignment 1, pages 1–5. G1 and G2 have independent technical PASS verdicts; candidate verification remains pending. Code and real-service evidence are in `apps/`, `packages/db/`, `compose.yaml`, `tests/integration/`, and `docs/evidence/`. The table maps completed artifacts and remaining verification; consult the checkpoint for their current status. Consult checkpoint.md for observed results and limitations.

| Requirement | Planned artifact | Concrete verification |
|---|---|---|
| 1: async generate, ID, separate 30–90s worker, status, retry and safe credits | API, worker, SQL migrations, Redis/queue, recovery design in decisions/0001 | Real HTTP 202 before completion; time real worker; query DB for contention, duplicate delivery, crash, failure and abandoned-job recovery |
| 2: IaC, network, secret references, reproducibility, setup/deployment/rollback | compose.yaml, scripts, .env.example, runbooks | Clean clone, startup/health, restore prior image, configuration and secret scan; no public deployment without approval |
| 3: metrics, dashboard, >=3 actionable alerts, <=5m incident detection, correlated JSON logs | infra monitoring and browser probe, dashboard, alert rules, runbooks | Live dashboard and alert screenshots; record broken frontend activation, firing and recovery timestamps with healthy API; correlate real request/job logs |
| 4: 50 concurrent users, throughput/latency/failures/queue, bottleneck and before/after | tests/load; docs/evidence/g4/report/performance.md and queue-comparison.png; sanitized baseline/tuned evidence | Two measured 50-VU finite private-API bursts on fresh volumes, 2 versus 10 worker slots; exact DB drain and credit invariants; phase4 resilience/security regression. G4 local technical assessment passed; formal G4 remains blocked on G3. |
| 5: fictional incident postmortem, five owner/prioritized actions, reconciliation | docs/reports/incident-postmortem.md and .pdf | Review 2–4 pages against PDF timeline, impact, root cause, detection gap, controls, refund procedure and actions |
| 6: surface, bundle/network, auth, DB/storage, edge, scraping, findings | docs/security, scripts/security, attack surface, findings register | Owned two-user HTTP and restricted-role DB tests; bundle/network review; WAF/rate/challenge and scraping baseline/mitigated runs; fix and retest genuine findings |
| 7: dependency/secret/image scans, CI release policy, >=2 security alerts, IR | CI workflow, scan configuration, alert rules, response runbook | Run tools and demonstrate gates; fire and inspect security alerts; review triage, containment, evidence, remediation, recovery and communication |
| Part A visual | system diagram; live dashboard + alert screenshots | Render/read diagram; inspect timestamps and screenshot source |
| Part B visual | separate trust-boundary diagram; visual asset/threat/control/evidence assessment; two remediations | Render/read map; before/after sanitized evidence and retests for two actual findings |
| Part C submission | repository, visuals, reports, postmortem and runbooks | Candidate clean-clone rehearsal, secret review, link visibility and explicit approval before public publication/submission |
| Safety and disclosure | docs/ai-disclosure.md, evidence index, checkpoint | Candidate records independent verification; only authorized local fictional targets; no secrets, invented results or paid resources |

## Ambiguities and gaps
- PDF permits equivalent edge controls; local WAF and challenge have been exercised, but they are not equivalent to a globally distributed managed edge. WAF/challenge were exercised locally; accessibility and distributed deployment remain unverified.
- PDF says report what broke first; if no failure occurs within the declared workload, report observed limiting factor and no failure honestly, rather than manufacture one.
- Incident reports 312 failed generations, not unique customers or refund amount. Identify actual affected users from ledger data in the fictional response plan.
- PDF permits editable diagram sources; PNG/PDF exports are optional in the PDF, although the planning documents propose exports. Receipt timestamp and submission deadline are unknown.
- A simulated metadata artifact is proposed as the result; assignment requires a simulated job, not a real video. Free credits/cost are implementation choices.

Current actual evidence: [submission index](reports/submission-index.md), [AI disclosure](ai-disclosure.md), [security methodology](security/attack-surface.md) and [findings](security/findings.md), [G5 final scan and clone evidence](evidence/g5/). Formal gates and candidate verification remain pending as recorded in checkpoint.md.
