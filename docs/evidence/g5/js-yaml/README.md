# Hosted release repair on December 31, 2026

[Run 52857637596](https://github.com/sushant-verma1/edxso-devops-assignment/actions/runs/52857637596) at f2f49c9 and [run 52858659771](https://github.com/sushant-verma1/edxso-devops-assignment/actions/runs/52858659771) at 596ec85 both started after a queue delay. The [job and step records with sanitized excerpts](hosted-596ec85-f2f49c9.json) show the same failure in the checks job, during Install, syntax and build. Both frozen installs and the minifier absence assertion passed. The first pnpm audit inside the Prometheus build exited 1 with one High, 11 Moderate and one Low advisory. The later dependency, history, integration and runtime image steps were skipped. The release-gate job correctly rejected both failed checks.

The build dependency @eslint/eslintrc 3.3.7 resolved js-yaml 4.3.2 in Mantine and CodeMirror. [CVE-2026-162278](https://github.com/advisories/GHSA-2xrw-5p2q-h55j) reports uncontrolled resource consumption. These logs show an audit failure. They do not demonstrate runtime exploitation. The [npm registry](https://registry.npmjs.org/js-yaml) published 4.3.3 on December 6 at 17:38:35.506 UTC, so the 72-hour minimum elapsed December 9. The patch is within the parent's ^4.3.2 range and uses the registry integrity digest. Both workspaces already used patched 3.15.3 where version 3 was needed.

## Verification

The working tree based on 596ec85 changed only four lines of the root Prometheus UI lockfile before these tests. The dry audit, install policy, build and release thresholds remain unchanged.

- [Docker build](build.txt) ran with `docker build --progress plain -t edxso-prometheus:yaml433 -f infra/prometheus/Dockerfile .`. Both frozen-lockfile policies passed and both UIs compiled. Docker reused the downstream layers for identical assets. The age-policy test also passed.
- [Independent Git Bash audit](audit.txt) ran `bash scripts/security/audit-prometheus-ui.sh`. Root reported 2 Low and 11 Moderate. React reported 3 Low and 25 Moderate. Neither had a High or Critical finding. The npm High gates for the [application](npm-0.txt), [probe](npm-1.txt) and [Alertmanager UI](npm-2.txt) each reported zero vulnerabilities.
- [Rule and browser checks](regression.txt) used the [previous caller](../../g3/minifier-retest/drill/browser-caller.ps1) with the image ID resolved from edxso-prometheus:yaml433 and a private screenshot directory. Promtool passed both suites. Both browser modes returned 7 for vector(7).
- [Pinned Trivy](trivy.txt) scanned that same image ID with the workflow's HIGH,CRITICAL threshold and exit code 1 on findings. Neither binary had a finding at these severities. The [layer comparison](yaml433-layers.json) shows identical ordered filesystem layers to the approved G3 incident image. Configuration differed only by three Compose labels. The earlier drill and G4 performance results remain historical measurements.
- [Protection readback](yaml433-protection.json) verifies strict up-to-date checks and release-gate tied to GitHub Actions app 15368 on master. Administrators are included. Deletions and force pushes are blocked. The captured SHA predates the fix. [Hosted results](https://github.com/sushant-verma1/edxso-devops-assignment/actions/workflows/security.yml) are specific to each revision.

## Targeted assessment

On December 31 an independent GPT-6.3 Astra High reviewer passed the local High finding G5-06. The reviewer retained Medium HOSTED-01 pending both jobs on the corrected SHA. G3 and G4 remain approved. The requested Low evidence clarification maps the logs to these equivalent commands, using the pinned Trivy 0.77.0 scanner from the [workflow](../../../../.github/workflows/security.yml).

| Record | Command |
| --- | --- |
| npm-0.txt | `npm audit --audit-level=high` |
| npm-1.txt | `npm --prefix apps/probe audit --audit-level=high` |
| npm-2.txt | `npm --prefix infra/alertmanager/ui-build audit --audit-level=high` |
| trivy.txt | `trivy image --image-src docker --no-progress --scanners vuln --severity HIGH,CRITICAL --exit-code 1 sha256:a791081ecd7718e836ef6d7d4332da9e2c90116fde23f7d5ccdfb9671aeb37e6` |
