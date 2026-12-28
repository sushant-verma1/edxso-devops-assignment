# EDXSO assignment: Phase 0 design

This repository contains a fictional, simulated video-generation service. Phase 1 is under implementation and verification; G1 is not passed. Review [traceability](docs/requirements-traceability.md), [architecture](docs/architecture/system.md), [security boundaries](docs/architecture/security.md), [design](docs/decisions/0001-design.md), [verification plan](docs/verification.md), and [checkpoint](checkpoint.md). Source planning documents are copied from the candidate's supplied files. The assignment PDF is authoritative.

Receipt time and deadline are TBD. The candidate approved Phase 1. Never use real customer data or paid services. Do not expose this development configuration to the public; edge controls, security review and full monitoring are later phases.

## Local startup

Prerequisites: Docker Desktop with Linux containers and Compose; PowerShell for the helper. From the repository root, run `./scripts/setup-local.ps1` once to generate an ignored `.env` with distinct local database passwords. It refuses to overwrite an existing file by default. Run `docker compose up -d --build` and visit `http://localhost:18431`. The frontend/API is bound to loopback; Postgres, Redis and worker have no published host ports. The API joins a separate frontend network as well as the internal private network so Docker can publish its loopback port. Simulation is configured to 30 seconds by default; supported range is 30–90 seconds.

To stop services without deleting data use `docker compose stop`; restart using `docker compose up -d`. Data persists in project volumes. Removing volumes destroys test data and is not part of normal setup. `.env.example` documents keys only; never commit local credentials. A changed `.env` against an existing database does not automatically rotate database role passwords; preserve the original local secrets for that volume.

The API and worker emit JSON event logs. Internal-only metrics listen on ports 9091 and 9092 inside their containers; a monitoring stack and alerts are not yet provisioned. The fictional output is a private JSON result, not a generated video. Results and tests are recorded in `docs/evidence/g1/`; failures and limitations are preserved.

This implementation uses small Node.js ES modules and React JSX instead of the originally preferred TypeScript application code. The preference was not an assignment requirement; this keeps the transaction paths directly inspectable for the time-limited demo. The selected TypeScript dependency remains pinned for later use, and this substitution does not imply static type checking has occurred.
