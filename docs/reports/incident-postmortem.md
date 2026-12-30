# Fictional incident postmortem: failed generation and credit deductions

**Scope:** assignment scenario; times below are IST. The timeline and 312 failed generations are supplied facts, not observations from our local application. The local drill is separate evidence. No incident date, unique customer count, credit amount or actual refund total is supplied.

## Impact and timeline

At 10:05 on a Friday morning a frontend release was deployed manually. At 10:20 sign-ups continued while every Generate Video click failed and credits continued to be deducted. The first customer complaint arrived by WhatsApp at 12:40. At 13:30 a developer identified that the production frontend called `http://localhost:8000/api`. At 14:10 the old version was restored manually. The scenario reports 312 failed generations and says refunds were still outstanding.

The interval from the reported onset to rollback was approximately 3 hours 50 minutes. This is a time-window calculation; the evidence does not establish the number of distinct users, the total credits lost, the root cause of the deduction path, or whether every affected attempt was charged. Those require reconciliation. Customer reports and ledger records would determine actual scope.

## What happened and the detection gap

A production frontend contained a loopback API URL. A browser interprets localhost as the user's own device, so generation requests did not reach the intended production backend. The timeline separately says credits were deducted; it does not explain which component performed those deductions. Treat the missing transactional details as an investigation item, not a proven code-level causal chain. The first complaint arrived 2 hours 20 minutes after the reported onset. The scenario does not establish whether the team detected the issue earlier; limited monitoring and the later diagnosis indicate a detection and response gap that requires investigation.

This is a system and process finding, not an individual blame assignment. A deployment path permitted incorrect client configuration to reach production. The scenario does not establish whether an end-to-end alert fired. The fictional timeline does not establish which particular check or person failed.

## Containment and evidence

The old frontend was restored at 14:10. The scenario does not establish exactly when user impact ended; verify recovery before declaring the incident over. For an actual incident, freeze the implicated frontend artifact and deployment metadata; preserve sanitized configuration, request/job IDs, ledger entries, queue state, timestamps and release logs. Avoid collecting passwords, session tokens, prompts or customer content. Keep the previous artifact and migration compatibility information for investigation. Verify the restored frontend's same-origin API URL, authenticated generation, reservation, terminal result and alert recovery before declaring service restored.

In our separate local simulation, an intentionally incorrect frontend URL triggered the synthetic journey alert: the receiver recorded firing after 90.84 seconds and resolution after correction. This measured drill supports the local monitoring design; it does not prove the historical fictional incident was detected at that speed. See `docs/evidence/g3/dashboard-drill-attempt-4/attempt-4.txt`.

## Credit reconciliation and refund plan

1. Begin with charge-ledger debits in the incident window and identify candidate attempts from the job/attempt ledger and affected frontend release; include adjacent windows if evidence warrants. Reconcile in both directions, including charged records with no matching request, attempt or job, because a loopback browser request may never have reached the backend. Join user, generation attempt, job ID when available, state, reservation, settlement, release and any existing refund/adjustment. Preserve a snapshot and record query version, cutoff and operator.
2. Classify each candidate as successful, failed, abandoned/pending, already compensated, or ambiguous. Confirm which failed attempts actually produced a net debit. Do not assume all 312 failed generations correspond to unique users or 312 chargeable debits. Exclude successful jobs, uncharged attempts and prior adjustments; investigate missing or contradictory records.
3. Produce a dry-run list with original transaction IDs and proposed compensating amounts. A separate authorized reviewer reconciles totals to ledger balances and approves a bounded batch. Do not manually overwrite balances or mutate historical ledger rows.
4. Apply a transactional compensating entry keyed uniquely to the original debit and compensation purpose. Lock the account and recheck the original debit, job outcome and absence of prior compensation in the same transaction. Make retries return the prior outcome, record operator/reason/time and audit the changes. The current demo does not implement an incident refund endpoint; this is a proposed operational procedure requiring implementation and testing before use.
5. Reconcile post-batch balances and adjustment counts against the approved dry run, inspect exceptions, and rerun safely to prove no duplicates. Communicate confirmed impact and resolution through an approved channel; do not disclose private content. Track unresolved cases to closure.

## Corrective actions

| Priority | Owner | Action and evidence of completion |
|---|---|---|
| P0 | Release owner | Reject non-approved frontend API origins in the build/release check; run an authenticated generation smoke test against the deployed artifact before promotion. |
| P0 | Credits owner | Implement and test the approved idempotent compensation workflow with double-refund prevention and audit records; reconcile the incident ledger. |
| P0 | Platform on-call | Run a synthetic generation journey and page on failure within five minutes; test firing, delivery and recovery after changes. |
| P1 | Application owner | Reserve credits atomically, settle only after durable success and release on terminal failure; test concurrency, crash and replay invariants. |
| P1 | Release engineering | Use versioned deployment/rollback instructions, health checks and migration-compatibility checks; rehearse rollback on an isolated environment. |
| P1 | Observability owner | Correlate sanitized request, synthetic journey and job IDs; monitor queue age, worker health, error rate and credit reconciliation. |
| P2 | Incident lead | Maintain an impact ledger, response ownership, customer communication plan and a tested escalation route; review alert thresholds after exercises. |

## Follow-up and limitations

The PDF preserves the original exercise and historical gate snapshot. See the [current register](../findings-register.md) for subsequent verification. Owners are roles for this exercise, not assigned people. Set real dates and owners during incident review. Local screenshots, load tests and security retests are evidence of the demo only. G3 and G4 later passed. The [subsequent drill](../evidence/g3/minifier-retest/README.md) is separate from this exercise.
