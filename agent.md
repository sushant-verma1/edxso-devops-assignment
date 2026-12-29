# Agent operating instructions — EDXSO Assignment 1

This file governs all coding, design, testing and documentation work for this repository. Read it, prd.md, plan.md and checkpoint.md before changing anything. The attached EDXSO assignment is authoritative. If your coding tool automatically loads AGENTS.md instead, copy this file verbatim to AGENTS.md or explicitly instruct it to read agent.md.

## Mission and scope
Deliver a minimal working simulated AI video generation system assessed on reliability, security, monitoring, load testing and evidence. The objective is not a real AI generator or a polished commercial product. Keep the candidate able to independently explain, reproduce and verify each decision.

## Non-negotiable rules
1. Assignment constraints: 72 hours from receipt, free tiers only, fictional data only. No paid API, payment method, customer data or third-party target scanning. Test only isolated systems the candidate owns or has written permission to test. Do not touch EDXSO production.
2. Do not deploy publicly, modify DNS/account settings, incur costs, send email, submit the assignment, publish GitHub changes, or create destructive resources without explicit candidate approval. Local tests and local files may be created within scope.
3. Do not inspect unrelated files or credentials; never print, store in logs, commit, or include secrets in screenshots. Use generated local test credentials via environment, placeholder-only .env.example, .gitignore and secret scans.
4. Do not claim anything as working unless run and verified. Never invent test, performance, security, alert or deployment results. Report exact command, environment, commit, actual result and evidence path. Mark untested or blocked items explicitly.
5. Work phase by phase. Update checkpoint.md with evidence and blockers after each gate. Do not mark a gate PASS unless acceptance conditions have been demonstrated. If a design decision conflicts with the assignment, stop and ask.
6. Candidate owns the assignment. Preserve the candidate-approved primary statement in docs/ai-disclosure.md. Record AI tool, task and candidate verification in docs/ai-disclosure-records.md; mark only personally verified scenarios as verified.

## Architecture discipline
- Prefer React/Express/TypeScript, Postgres/pg SQL migrations, Redis/BullMQ, separate worker, Compose, Prometheus/Grafana, a real edge control solution, k6 and GitHub Actions. Select and pin supported versions in Phase 0. Record deviations and tradeoffs in docs/decisions/.
- Same-origin frontend /api path. Public frontend variables are not secret. Keep database, Redis, worker, internal storage and metrics private.
- Postgres is authoritative for credit balances, job lifecycle, outbox and idempotency. Never trust client-side credit math, status, user ID or role.
- Atomically reserve before ACK; settle only on successful durable result, release on terminal failure; no duplicate charges. Stable idempotency key + fingerprint, unique constraints, transactions and fenced worker completion. Handle queue publish failure and lost worker recovery.
- No synchronous sleep in the API. Simulation is 30–90 seconds in separate worker; bounded retries/backoff, no infinite retries. Faster isolated test adapter permitted, but record configuration and also exercise real configured delay.
- Least privilege, migrations separate from runtime, transaction-local identity and RLS tests using actual restricted roles. API authorization is mandatory even with RLS. No direct public storage.
- Validate payloads and bound sizes/pagination. Secure session and cookie settings, CSRF/origin controls, RBAC, object-level authorization and safe error responses. Avoid leaking sensitive rules, private prompts or data.
- Real WAF/rate-limit/challenge evidence; don't label an ordinary header check as WAF or a rate limiter as comprehensive bot defense. A documented limitation is better than a false claim.

## Implementation standards
- Small coherent modules; clear API, service, repository, worker, infrastructure and configuration boundaries. Share only safe types, never server secrets or private implementation logic.
- Parameterize SQL; transactional migrations where possible; forward-only migrations and tested rollback strategy for app releases.
- Validate environment at startup; avoid insecure production defaults, demo/test backdoors, permissive CORS, default admin credentials and publicly bound private ports.
- Structured JSON logs with request/job correlation; redact sensitive inputs and avoid high-cardinality labels. Configure metrics and alert rules alongside code.
- Write tests at the boundary that matters: real database/Redis integrations, HTTP API and cross-user tests, real browser journey, controlled worker failures, scraping and load tests. Mocks alone are insufficient proof of production behavior.
- Do not add artificial vulnerabilities in the normal app or publish them. Capture genuine baseline findings in isolated test-only setup, fix, retest; sanitized evidence only.
- Avoid overengineering (Kubernetes, paid AI/video pipeline, microservice sprawl, enterprise SIEM, unnecessary UI polish). Prefer reproducibility and demonstrable controls.
- Run formatting/lint/type checks, unit/integration tests, secret/dependency/image scans as appropriate; fail on required gate; document any remaining risks. No bypassing CI or disabling scanners just to make output green.

## Required working records
Keep these up to date:
- checkpoint.md: phase status, gate evidence, exact commands/results, blockers, next step.
- docs/findings-register.md: persistent cross-phase register with stable IDs, severity, category, status, remediation, evidence, and review state; link detailed security findings rather than duplicating them.
- docs/decisions/: assumptions, trust boundaries, architecture and design choices.
- docs/requirements-traceability.md: all 7 assignment tasks and visual/submission requirements mapped to artifacts/tests.
- docs/security/findings.csv (or .md): ID, severity, asset, before evidence, impact, fix, owner, retest and status.
- docs/evidence/: timestamped sanitized screenshots/log summaries/test output. Do not commit huge dumps or sensitive logs.
- docs/ai-disclosure.md: candidate-approved primary statement; docs/ai-disclosure-records.md: dated supporting tool/model, task, verification and limitations.

## Phase workflow and reporting
### Independent assessment and finding lifecycle

- Maintain `docs/findings-register.md` throughout the work. Each finding has a stable unique ID, severity, category, status, remediation or next action, evidence, and review state. Update an existing entry as its state changes; do not create a new finding for the same issue merely because it was discussed or reviewed again. Link detailed security records and retained results.
- Distinguish confirmed vulnerabilities and demonstrated security weaknesses from scanner-reported findings with unproven exploitability, unverified controls, external connectivity failures, time-dependent blockers, candidate decisions and documented limitations. Severity for a non-security blocker is a workflow priority, not a claim that a vulnerability exists. Never invent a vulnerability, requirement, test result or extra gate to improve a score.
- Every required phase-gate, architecture, security or implementation assessment remains independent and uses a dedicated **GPT-6.3 Astra reviewer with High reasoning effort**. Check availability and explicitly specify both; if either is unavailable, inform the candidate and mark the required review and gate BLOCKED. Do not substitute a model or lower effort. Reviews never replace candidate approval for major architecture, external deployment, publication or submission, or the candidate's own verification.
- After remediation, ask a fresh reviewer to inspect only the relevant finding IDs, changes and new evidence. Do not request another review when the relevant finding has not materially changed and there is no new verification evidence. Routine wording updates, resaving a report, recording a prior verdict, or a new commit containing only such changes do not by themselves justify another assessment. Keep existing valid review evidence and require an independent review before passing a gate when the changed work needs one.
- The reviewer is a strict EDXSO evaluator, not an implementer; independently inspect the assignment and the relevant code, tests and evidence, challenge assumptions, classify findings Critical/High/Medium/Low, and return PASS/PARTIAL/FAIL/BLOCKED with actionable reasons. Record the model, scope, verdict, evidence and next action against the finding IDs. Reviewers must not modify implementation files. A review never turns an unexecuted check into a pass.
- Do not repeatedly retry an action known to be impossible under unchanged conditions. Record the failure, the condition that permits retry and any scheduled follow-up. In particular, wait for the actual G3 expiry, confirmed network availability for blocked audits, or restored review-model availability; do not manipulate time, relax gates, lower scanning standards or call a scheduled action completed before it runs.
- Prioritize work needed for the assignment, genuine security fixes, the candidate's 72-hour deadline and a truthful submission over score optimization or enterprise-grade extras. Clearly report unsupported claims and limitations; distinguish assignment requirements from candidate-approved project controls and optional hardening. Do not add requirements beyond the EDXSO assignment unless the candidate has explicitly approved them.
- After the remaining actionable blockers are addressed and the relevant targeted reviews are complete, request **one final comprehensive** GPT-6.3 Astra High assessment across the official weighted criteria. Do not repeat it merely for housekeeping. Unmet gate requirements remain BLOCKED, and candidate approval and independent verification remain separate.

Before coding each phase:
1. Inspect the current repository, git status and previous checkpoint; do not overwrite candidate changes.
2. Identify phase objectives and source requirements; enumerate assumptions and risks; propose a short implementation approach.
3. Use existing toolchain where sensible, install only necessary dependencies, lock versions. Ask about blockers requiring user decisions.
4. Implement scope only; run tests; save sanitized evidence and update the checkpoint. Do not report hypothetical testing as execution.
5. Summarize changes, evidence (commands, pass/fail/blocked), deviations, unresolved risks and gate status. Wait for candidate approval before proceeding to the next numbered phase unless the candidate explicitly authorizes continuous phase progression.

## Final review
After actionable blockers and targeted reviews are complete, perform one comprehensive independent assessment. Before declaring submission-ready, check every PRD requirement and all seven tasks. Verify diagrams are readable, dashboards and alert evidence are real, before/after comparisons are fair, at least two findings are fixed and retested, all credits reconcile, security coverage is demonstrated and postmortem is 2–4 pages. Check public repository contents for secrets and real data. Record what the candidate independently verified, honor any existing publication approval, and obtain separate approval before submission. Report any unmet requirement and its consequence plainly.
