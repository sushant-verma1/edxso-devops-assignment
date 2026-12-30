# Prometheus legacy UI dependency retest

G5-02 and GATE-AGE-01, 2026-12-30 UTC. The original [uncached build](../g3-post-expiry-ui-build-attempt-1.txt) and [audit](../g3-post-expiry-prometheus-ui-audit-attempt-1.txt) ran after the exception expired at revision `f06235c`. They found two High advisories on one package. The [original lockfile](https://github.com/sushant-verma1/edxso-devops-assignment/blob/f06235c/infra/prometheus/ui-patch/react-app/pnpm-lock.yaml#L10535) resolved `react-scripts@5.0.1 → html-webpack-plugin@5.6.7 → html-minifier-terser@6.1.0`. The path through `react-app-rewired@2.2.1` converged on the same dependency.

| GitHub advisory | First advisory publication | Impact | First fixed release of the separate html-minifier package (UTC) |
|---|---|---|---|
| [CVE-2026-162110 / GHSA-8hjf-fpv2-qp3w](https://github.com/advisories/GHSA-8hjf-fpv2-qp3w) | Dec 22, 2026 | Excessive CPU consumption on crafted HTML | 5.6.1, Dec 22 at 18:32:15.351 |
| [CVE-2026-162103 / GHSA-fqqw-8w82-9whr](https://github.com/advisories/GHSA-fqqw-8w82-9whr) | Dec 28, 2026 | Untrusted text may become template syntax during later processing | 5.6.4, Dec 28 at 12:50:47.842 |

Both advisories were updated Dec 30. They cover `html-minifier-terser` through 8.0.0. npm published 6.1.0 on Nov 22, 2021 and 8.0.0 on Dec 26, 2026. The audit's inferred lower bound 8.0.1 had no published artifact. A future release would need another 72 hours, past the Jan 1, 02:00 IST deadline. The newest `html-minifier-next` (9.1.4) was also affected. The latest Webpack plugin 5.6.8 still depends on the vulnerable line.

The earliest separate-package candidate addressing both issues was `html-minifier@5.6.4`, eligible Dec 31 at 18:20:47.842 IST. Its module interface and behavior would require compatibility testing. No such substitution was installed. See [npm publication metadata](../minifier-publications.json) and [npm advisory response](../minifier-npm-advisories.json), queried for html-minifier 5.6.4, 5.6.5, 5.7.0, 5.8.3 and html-minifier-terser 6.1.0, 8.0.0.

The minifier processed the pinned legacy [HTML template](https://github.com/prometheus/prometheus/blob/09044a3c117f4690a75518ae0ef591a9c7181939/web/ui/react-app/public/index.html) at build time. The runtime embeds generated assets. No path from submitted prompts to this build input or demonstrated runtime exploitation was established.

## Resolution and reproduction

The legacy overlay preserves upstream configuration and selects the [Webpack plugin's supported unminified HTML output](https://github.com/jantimon/html-webpack-plugin#minification). A version-scoped pnpm dependency removal eliminates the unused implementation. Type declarations and optional peer metadata can still contain its name. The Docker build checks both pnpm stores and module resolution from the actual plugin. No dependency was added, no audit result was ignored, and the existing release-age checks and scanner thresholds remain in force.

Run from the repository root with Docker and Git Bash. The retest used the working tree based on `f06235c` with the changes accompanying this report.

```sh
node tests/integration/prometheus-age-policy.mjs
bash scripts/security/audit-prometheus-ui.sh
docker build --no-cache --target ui --progress plain -t edxso-minifier-free-ui:verification -f infra/prometheus/Dockerfile .
docker build --progress plain -t edxso-minifier-free:verification -f infra/prometheus/Dockerfile .
```

The [separate audit](g3-no-minifier-audit-1.txt) returned zero. The root retained 1 Low and 10 Moderate findings. React went from 3 Low, 31 Moderate and 2 High to 3 Low and 25 Moderate. These counts describe the registry at test time.

## Runtime checks at 56ba160

The [uncached build](g3-no-minifier-ui-1.txt) verified 725 root and 1,382 legacy entries. The [image inspection](age-policy.txt) checked the actual React workspace inside the resulting UI image. The [standalone runtime build](g3-no-minifier-full-1.txt) and [its browser and rule checks](g3-no-minifier-browser-1.txt) passed. The UI compile emitted warnings, including upstream lint and bundle size warnings.

The [first drill](g3-no-minifier-drill-1.txt) stopped before scanning because Docker had exhausted its default pools. For the next run, the only change to a temporary copy of [the drill](../../../../scripts/monitoring/incident-drill-immutable.ps1) was appending `'-f','docs/evidence/g3/minifier-retest/drill-subnets.yaml'` to `$argsCompose`. The [override](drill-subnets.yaml) selects five unused subnets while preserving network isolation. The temporary copy ran with `pwsh -NoProfile -File docs/evidence/private/drill-subnets.ps1 -EvidenceDir docs/evidence/private/minifier-drill-2`. Only the disposable project was torn down by the script.

Compose generated a distinct image ID. The [second browser and rule run](g3-no-minifier-browser-2.txt) used the [running container's image ID](drill/browser-caller.ps1). The [Prometheus Trivy report](drill/prometheus-scan.json) identifies the same image. Both promtool suites succeeded and both [current](drill/prometheus-patched-ui-browser-current.png) and [legacy](drill/prometheus-patched-ui-browser-legacy.png) UIs displayed the expected query result. The legacy page served the unminified HTML with its JavaScript bundle injected.

## Incident drill history

Attempt 2 passed [12 immutable image scans](drill/scan-summary.json) and the authenticated baseline. The [log](g3-no-minifier-drill-2.txt) records a fetch timeout after activating the fault. This attempt did not establish detection or recovery. The [independent assessment](targeted-review.md) accepted GATE-AGE-01 and G5-02 and kept G3 blocked on G3-02.

Attempt 3 used the same 12 images. The [caller difference](drill/retest-caller.diff) shows the temporary adjustments to the original drill. It selected the built images without a rebuild, verified their identities before fresh scans and kept the original alert clock and delivery assertions. The invocation was `pwsh -NoProfile -File docs/evidence/private/drill-pinned.ps1 -EvidenceDir docs/evidence/private/minifier-drill-3`. The repository revision in its log precedes the working-tree edit to `scripts/monitoring/verify-bundle.mjs`, which limits each of two requests to 15 seconds and retries a timeout once per request. No other error is retried. The five-minute limit includes those fetches.

The [healthy baseline](g3-no-minifier-negative.txt) was correctly rejected for lacking the incorrect URL. Run `node docs/evidence/g3/minifier-retest/bundle-fixtures.mjs` for [isolated timeout, origin and URL tests](bundle-fixtures.txt). The first sandboxed fixture invocation could not start its child process. The recorded run succeeded with child processes available. These fixtures do not measure incident detection.

The [third run](g3-no-minifier-drill-3.txt) passed all 12 scans again and failed while fetching the HTML after edge recreation. It did not prove alert timing or recovery. The failure was a fetch error and the precise transport cause is unknown.

For attempt 4 the drill explicitly waits for health after both edge recreations, using Compose `--wait --wait-timeout 60`. The 300-second timer still starts before deploying the incorrect URL. The same [temporary caller changes](drill/retest-caller.diff) and subnet override apply. The invocation was `pwsh -NoProfile -File docs/evidence/private/drill-pinned-ready.ps1 -EvidenceDir docs/evidence/private/minifier-drill-4`. The base revision was fdaa94e plus the included edge health waits and sanitized fetch error code. The API, UI and monitoring images did not change.

All 12 High/Critical scans passed in [attempt 3](drill/scan-summary-3.json) and [attempt 4](drill/scan-summary-4.json). For each service the scanner's Metadata.ImageID matched the attempt 2 ID, the scan log and the live image assertion. The JSON summaries retain the original report hashes. The full Prometheus report from attempt 2 is included. The other raw reports remain local.

Attempt 4 confirmed the served bad URL. The isolated deployment started at 22:49:41.948 UTC on Dec 30. The synthetic browser recorded a generation failure against another origin blocked by the content security policy and the API readiness sample passed while the alert was firing. Alert delivery to the local receiver took **92.18 seconds**. The polling check observed the firing alert at **92.26 seconds**. Both intervals start at deployment and include edge readiness. See the [baseline](drill/dashboard-baseline.png) and [firing dashboard](drill/alert-firing.png).

The [complete attempt 4 log](g3-no-minifier-drill-4.txt) records the recovered journey at 22:52:00.537 UTC, matching API and worker events, local resolution delivery at 22:52:24.121 and readiness at 22:52:28.525. The worker absence, return and dashboard recreation checks passed. All scan and behavioral checks passed. The disposable project was removed and the legacy volume was preserved. Exit code 0.
