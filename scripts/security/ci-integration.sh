#!/usr/bin/env bash
set -euo pipefail
project="${EDXSO_TEST_PROJECT:-edxso-test-ci-local}"
[[ "$project" =~ ^edxso-test-ci-[a-z0-9-]+$ ]] || { echo 'Refusing unsafe project name'; exit 1; }
[[ -z "$(docker ps -aq --filter "label=com.docker.compose.project=$project")" && -z "$(docker volume ls -q --filter "label=com.docker.compose.project=$project")" ]] || { echo 'Project already exists'; exit 1; }
export EDXSO_TEST_PROJECT="$project" APP_PORT=18449 PUBLIC_ORIGIN=http://localhost:18449 TEST_ORIGIN=http://localhost:18449
export DB_OWNER_PASSWORD="$(openssl rand -hex 32)" DB_API_PASSWORD="$(openssl rand -hex 32)" DB_WORKER_PASSWORD="$(openssl rand -hex 32)"
export SIMULATION_SECONDS=30 WORKER_CONCURRENCY=10
cleanup(){ docker compose -p "$project" down --volumes; }
trap cleanup EXIT
docker compose -p "$project" up -d --build
ready=0
for _ in {1..60}; do if curl --fail --silent "$TEST_ORIGIN/health/ready" >/dev/null; then ready=1; break; fi; sleep 1; done
[[ "$ready" == 1 ]] || { echo 'Service readiness failed'; exit 1; }
node tests/integration/g1.mjs
sleep 5
PLAYWRIGHT_MODULE="$PWD/apps/probe/node_modules/playwright" node tests/integration/release-origin.mjs
node tests/integration/security.mjs
node tests/integration/edge.mjs
sleep 5
node tests/integration/authorization-review.mjs
sleep 5
node tests/integration/audit-logging.mjs
sleep 5
node tests/integration/probe-db.mjs
echo 'CI real-service integration PASS'
