# G3 monitoring decision: Grafana finding and alternative

Status: **candidate approved the replacement** on 2026-12-29 UTC; implementation and verification are in progress. The assignment Task 3 explicitly accepts "Prometheus/Grafana, Grafana Cloud, Uptime Kuma, Better Stack or similar" and requires the six metric categories, a working dashboard, at least three actionable alerts, an incident alert within five minutes, and correlated JSON logs. The candidate-approved plan and Phase 3 request specifically chose Grafana, so changing that architecture requires candidate approval.

## Findings and exposure

The exact official Grafana 13.4.1 image (`sha256:5733544633c2af3000acf7cb689848aaa9a87f8562d15e3f27b3f0f1341263a7`) generated 98 HIGH and zero CRITICAL scanner occurrences across 12 unique CVE IDs (`immutable-drill/grafana-scan.json`). These are package/binary occurrences, not 98 demonstrated exploits. The bundled, configured Prometheus datasource binary alone has six findings representing five CVEs: `CVE-2026-97044` in Go 1.27.3 and x/net 0.63.0 (excess CPU with invalid Unicode DNS labels), `CVE-2026-97048` and `CVE-2026-97049` (malicious MIME header resource consumption), `CVE-2026-97050` (JSON decoding CPU/memory amplification under legacy error semantics), and `CVE-2026-97053` (conditional HTTPS proxy request disclosure). NVD descriptions are recorded in `official-source-check.txt`; their presence in a binary does not establish an exploitable call path.

Grafana binds `127.0.0.1:18432`, disables anonymous access and signup, and its Prometheus datasource points to the internal Prometheus service. The restored Grafana container has no HTTP(S) or ALL proxy environment entries and its provisioned datasource targets `http://prometheus:9090` (`grafana-exposure-check.txt`); this check does not rule out every other proxy configuration. That limits the conditions for CVE-2026-97053. Network isolation and authenticated access limit exposure, but local host users, stolen administrator credentials, a compromised service or future configuration changes remain relevant. No exploit or complete reachability analysis was demonstrated. Other unused signed plugins remain present and scan positive; the scan applies to the whole image. Do not describe the image as fixed or the risk as zero.

The scanner lists fixes in Go 1.27.5 and x/net 0.64.0. Those library fixes do **not** supply Grafana's signature: substituting a locally rebuilt datasource binary failed Grafana's integrity check. Official release metadata reports Grafana `v13.4.1` latest, and the official `prometheus` plugin registry lists `13.3.2` latest (`official-source-check.txt`, `plugin-version-recheck.txt`). The first lookup accidentally used the nonexistent `grafana-prometheus-datasource` registry ID and returned an empty list; the recorded recheck uses the correct `prometheus` ID. No compatible patched vendor-signed release was identified in these checks. No claim is made about unexamined releases.

## Evaluated alternative: Prometheus's existing multi-query UI

Retain the scanned source-rebuilt Prometheus, Alertmanager, alert receiver and synthetic browser. Replace Grafana with the Prometheus built-in UI, served only through a loopback-bound authenticated operations path. Store the six existing PromQL expressions as a version-controlled saved UI link; preserve status-class grouping and avoid substituting zero for missing time series. Show alert status in the Prometheus alert view. Update the diagram, setup and runbook, and scan every resulting image with the existing unmodified HIGH/CRITICAL gate.

A temporary loopback-only test proxy was removed after evaluation. The real browser executed all six expressions against the isolated Prometheus instance; `prometheus-alternative-evaluate-attempt-3.txt` records the actual Prometheus responses and resulting multi-query URL. The screenshot `prometheus-alternative-dashboard.png` is real, but its sticky navigation overlaps part of the second query. A later real browser test verified that all six query expressions survive a URL reload and captured the readable `prometheus-alternative-dashboard-reload.png` (`prometheus-alternative-evaluate-attempt-5.txt`). This still is not a final submission screenshot. Earlier attempts failed due to the local command sandbox, an internal-only Docker network, and a test harness using inputValue on a contenteditable control. The latter two failures are retained; the sandbox failure was shown in the session but did not produce an output file. This is a feasibility test, not an authenticated deployment or complete G3 remediation.

Tradeoffs: fewer curated tiles, labels and dashboard presentation features than Grafana; operators see PromQL and must refresh or configure a reliable refresh mechanism. The saved view and alert screenshot, explicit missing-data behavior, authenticated local access, startup and recovery need implementation and real tests before claiming equivalence. Approval of this design is not a G3 PASS, does not waive scans and does not approve Phase 4.

## Alternative if Grafana must remain

Keep Grafana restricted to loopback, authenticated and disposable for the assignment demo; record the exact scanner findings, limitations, owner and a deadline to install a vendor-signed patched version. That would be an explicit acceptance of a known vulnerability exposure, not a clean scan or passing release gate. No exception is currently approved, and deployment beyond this local environment would remain unauthorized. A user acceptance cannot change recorded findings or guarantee an independent G3 PASS. The Prometheus UI proposal avoids accepting the Grafana vulnerability in the replacement architecture and is preferred for evaluation.

## Proposed architecture (not current)

```mermaid
flowchart LR
  U[User] --> E[Loopback application edge]
  E --> A[API]
  S[Synthetic browser] --> E
  W[Worker] --> D[(Private database and queue)]
  P[Private Prometheus] -->|scrape| A
  P -->|scrape| W
  P -->|scrape| S
  P --> AM[Private Alertmanager] --> R[Local alert receiver]
  O[Operator] --> AUTH[Proposed authenticated loopback access] --> P
```

The current architecture remains `docs/architecture/system.md`; this proposal does not imply the access path has been implemented or verified.

## Approved implementation under verification

The actual replacement is a small version-controlled dashboard served from `infra/dashboard`, querying the same private Prometheus and Alertmanager path. It provides labeled metrics, units, refresh and alert status with a fixed upstream and authenticated loopback access. It is distinct from the exploratory built-in multi-query screenshot above. The old Grafana image is no longer a Compose service; its historical scanner findings and data volume remain recorded. The current gate status and tests are in `phase-history.md`.
