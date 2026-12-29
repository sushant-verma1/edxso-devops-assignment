# Independent G4 assessment at 55cf9ef

Reviewer: GPT-6.3 Astra, High reasoning; read-only. **Local technical verdict PARTIAL; formal G4 BLOCKED**. No load or disruptive tests were run by the reviewer. No unresolved Critical/High finding in the reviewed retained evidence.

- **Medium:** README invocations did not capture `run.txt`, required by the analyzer. Correct fresh-run commands and verify analysis reproduction.
- **Low:** Analyzer omitted the published sampled resource fields; automate extraction, document normalized measured-iteration hashing and both clarified image labels.
- **Low:** Report 50/DB-drain completion throughput separately from mixed HTTP request rate.
- **Low:** Link the attack-surface table to tested controls, the two genuine findings and before/after retests.

The earlier High summary issue was real: baseline setup_data contained session material. Retained summaries now contain only metrics/state, the writer is allowlisted and the evidence scan is clean. Retained evidence cannot independently establish every transient handling or that credentials were never displayed or copied elsewhere.

The reviewer independently confirmed 50 registrations, 50 distinct jobs, 100 generation HTTP202 events (including replays), one worker start/finish per job, approximate initial HTTP overlap29/27, source-body equivalence, layer equivalence with label differences, exact DB drains750.701/150.475s, correct50-job settlement and no mismatches. Submission p95 increased33.6%; no cause was established. Resilience, security and edge results were supported. The queue chart was legible and matched samples.

Weighted coverage: infrastructure20%, application/API security20%, database security15%, bot protection15%, monitoring10%, CI/CD10% and visual documentation10%. The evidence supports the relevant local criteria; hosted CI, branch protection and candidate verification remain pending. Correct the record/analyzer findings and obtain a fresh independent review. Formal G4 PASS additionally requires actual post-expiry G3 verification and fresh G3 review. Phase5/submission are unauthorized.
