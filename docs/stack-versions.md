# Selected Phase 0 stack and verification limits

Exact direct npm versions and the resolved dependency tree are in [package.json](../package.json) and [package-lock.json](../package-lock.json). Official registry metadata checks reported Node engine requirements satisfied by both host Node 22.14.0 and selected Node 24.24.0 for the direct packages; React DOM 19.3.1 declares React ^19.3.1. `npm install --ignore-scripts` completed on the host. This is metadata/install compatibility only; it is not an integration test or a vulnerability assessment. Use the explicit local npm CLI below to avoid wrapper ambiguity.

Host command: `& 'C:\Program Files\nodejs\node.exe' 'C:\Program Files\nodejs\node_modules\npm\bin\npm-cli.js'` (Node 22.14.0, npm 10.9.2). The PowerShell wrapper and npm.cmd may select the roaming global npm 11.10.0 depending on prefix/pipe access; do not use unqualified npm for this project. The pinned Node 24.24.0 image bundles npm 11.21.3, and the Phase 1 Docker build uses that npm to run `npm ci` against the npm 10.9.2-generated lockfile. The clean local builds succeeded; this confirms the observed lockfile install, not production dependency safety.

The following OCI index digests were retrieved with `docker buildx imagetools inspect`; architecture-specific manifests are selected by the engine. They pin candidate image bytes, not an implemented Compose stack. Update only with review and rescan.

| Component | Image reference |
|---|---|
| Node | `node:24.24.0-bookworm-slim@sha256:57701ab7c5e907b8a28c043c4ae5dad66156fc2016bc05602f07d688cf2c0202` |
| PostgreSQL | `postgres:17.12-bookworm@sha256:b05ed042e6779f57c6a9b67eb475035c254a7ac8b6dfb1280491aa5bd83da3b8` |
| Redis | `redis:8.2.13-bookworm@sha256:af882a19a8c1a631440473ac3442aa399d0c3440a8f2634e74f3e8926d8038a8` |
| Prometheus | `prom/prometheus:v3.13.7@sha256:51c6c8c4b7866c76507995b1a16559e32ea8e96a75f77aba60d681ff40a973b9` |
| Grafana | `grafana/grafana:13.3.4@sha256:c6919b5b2ffb5faddc76c9080460a7048ae24b88978458248756841e510121b5` |
| k6 | `grafana/k6:2.4.0@sha256:d41bb79cd8de5a7ad619b53570e3712633e8bff0937010a5c6c57a4747e7a276` |
| WAF / Nginx | `owasp/modsecurity-crs:4.25.3-nginx-202612220412-lts@sha256:c304e1dcd7f64a910090df174f05cac7db7ecdd53d7571d4d59589353f8e3f0f` |

Sources: [Node 24.24.0 release](https://nodejs.org/en/download/archive/v24.24.0), [BullMQ Redis 6.2+ requirement](https://docs.bullmq.io/quick-start), [Express engine requirement](https://www.npmjs.com/package/express), [OWASP official image and stable tag format](https://hub.docker.com/r/owasp/modsecurity-crs/), and [CRS engine and connector guidance](https://coreruleset.org/docs/1-getting-started/1-3-using-containers/). Registry npm package metadata and image manifest outputs are captured in `docs/evidence/g0/`. Disposable containers returned PostgreSQL 17.12 and Nginx 1.30.9; the former Redis 8.4.0 image was also checked but has been superseded. Redis 8.2 meets BullMQ's published minimum, but WAF behavior, challenge integration, all image configuration, application interoperability, image security and reproducibility from a clean clone require later live tests. The separate challenge has not yet been selected or pinned.

The original monitoring, Redis and k6 choices were superseded after independent review: Grafana 13.3.4, Prometheus 3.13.7, Redis 8.2.13 and k6 2.4.0 were selected against their published [Grafana support schedule](https://grafana.com/docs/grafana/latest/upgrade-guide/when-to-upgrade/), [Prometheus LTS cycle](https://prometheus.io/docs/introduction/release-cycle/), [Redis lifecycle](https://redis.io/docs/latest/operate/oss_and_stack/install/version-mgmt/) and [k6 release policy](https://grafana.com/docs/k6/latest/reference/versioning-and-stability-guarantees/). See `monitoring-refresh.txt`, `prometheus-refresh.txt` and `k6-refresh.txt` for updated manifest outputs; older output preserves the originally inspected, superseded tags. BullMQ's default Redis adapter requires a client, so ioredis 6.2.0 is explicitly pinned and locked; module resolution is not an end-to-end queue test.
