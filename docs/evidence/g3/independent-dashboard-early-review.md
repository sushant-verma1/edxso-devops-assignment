# Independent early G3 dashboard implementation review

Reviewer: GPT-6.3 Astra, High reasoning; read-only at source `6f08cd2`. Verdict: **PARTIAL** for the replacement architecture; **G3 and release BLOCKED**. No Critical findings; final incident regression was pending.

- **High:** The firing screenshot assertion used an incorrectly encoded character and could not match the alert text. Match the alert name and firing state within the alerts region and rerun the full drill.
- **Medium:** Zero retained terminal jobs could appear as a zero failure fraction; synthetic success could appear as a failure before a run; Prometheus `activeAt` was mislabeled as the time firing began. Filter zero denominators and uncompleted runs, label the retained-job fraction and active time accurately, and test boundary behavior.
- **Medium:** Add dashboard restart, repeat authentication and live data checks, verify missing data and recovery, and correlate the synthetic browser failure as an other-origin failure after activation. Exercise a separately accepted job failure with API/worker correlation.
- **Medium:** Document safe migration from the old orphaned Grafana container and rollback without deleting volumes or reintroducing a vulnerable image. Compare mounted-source hashes throughout the drill; the shared runtime image scan does not scan mounted dashboard source. Require all image scans to pass as a separate release condition.
- **Low:** Update records and distinguish the deployed custom Prometheus-backed dashboard from the earlier exploratory built-in query UI; document test prerequisites and retained evidence tags.

The assignment permits comparable monitoring tools. Loopback binding, authentication, the fixed internal upstream, read-only mounts and unchanged HIGH/CRITICAL CI threshold support the approved approach. Weighted criteria affected: infrastructure 20%, application/API security 20%, monitoring 10%, CI/CD 10% and visual communication 10%. Database and bot protection were not reassessed. A fresh independent review is required after remediation.
