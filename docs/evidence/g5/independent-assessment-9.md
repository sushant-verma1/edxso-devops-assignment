# Independent G5 immutable-image and recovery review

Reviewer: GPT-6.3 Astra, High reasoning, read-only; assessed commit 0ab990b and subsequent working-tree provenance/caller corrections. **Estimated 90/100; local PARTIAL; G5 and submission BLOCKED.** This is not an official grade. Weighted estimates: infrastructure 19/20, application/API security 18/20, database 14/15, bot protection 13/15, monitoring 9/10, CI/CD security 8/10, visual communication/documentation 9/10.

- Critical: none established.
- High: both Prometheus UI audits and the actual post-expiry check remain pending; the latter is eligible on or after 2026-12-30T18:29:25.212Z. Fresh G3/G4/G5 reviews, human verification, hosted CI, deadline confirmation and publication/submission approval remain pending.
- Medium: the restored separate cluster has not been used for end-to-end service recovery; ownership/grant comparisons and changed-schema rollback remain unverified. The exact caller and image provenance were supplied after the reviewed commit.
- Low: consolidate current review references, distinguish the three explanatory-prose exceptions from the 302 earlier exceptions, and retain/rescan the actual release history.

The reviewer independently checked all 305 exact fingerprints and confirmed the tested immutable image ID is passed directly to the scanner. Candidate verification remains PENDING. Changes after the assessed commit need fresh review.
