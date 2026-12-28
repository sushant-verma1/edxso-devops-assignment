# Findings register

The independent G1 assessments identified the following real design/implementation findings. These entries are not a completed Task 6 security assessment; the candidate must decide which supported remediations satisfy its before/after evidence requirement.

| ID / severity | Asset and impact | Before evidence | Remediation / owner | Retest and status |
|---|---|---|---|---|
| G1-01 High | Worker fencing: null input or expired lease after a lock wait could permit stale settlement. | Reviewer assessment of commit edb8682 and 949a42a; checkpoint G1 reports. | Codex: strict functions and wall-clock checks after all relevant locks in migrations 002–006. | `docs/evidence/g1/round3-recovery.txt`: null, account, job and reservation lock tests passed. Independent re-review PENDING. |
| G1-02 High | Frontend session privacy: delayed logout or cross-tab switch could display a previous user's private state. | Reviewer reproduced delayed logout with actual handlers at commit 949a42a. | Codex: suspend transitions/polling, invalidate stale responses, identify sessions and synchronize tabs. | `docs/evidence/g1/round3-browser-final.txt`: delayed logout, two-tab switch and unconfirmed logout/retry passed. Independent re-review PENDING. |
| G1-03 High | Worker availability: Redis outage could block age reconciliation or prevent worker startup, stranding reservations. | G1 reviews of edb8682 and 949a42a. | Codex: independent DB sweep, bounded Redis inspection and no Redis startup dependency. | `docs/evidence/g1/round3-recovery.txt`: worker cold start and automatic release with Redis stopped passed using an aged fixture. Independent re-review PENDING. |

For additional findings record severity, affected asset, business impact, recommended fix, owner and before/after retest evidence. No production-target testing is authorized.
