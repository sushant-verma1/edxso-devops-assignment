#!/usr/bin/env bash
set -uo pipefail
repo="$(git rev-parse --show-toplevel)" || exit 1
workdir="$(mktemp -d "${TMPDIR:-/tmp}/edxso-prom-ui-audit.XXXXXXXX")" || exit 1
cleanup() { case "$workdir" in "${TMPDIR:-/tmp}"/edxso-prom-ui-audit.*) rm -rf -- "$workdir";; *) echo 'Unsafe temporary path' >&2; return 1;; esac; }
trap cleanup EXIT
git clone --depth 1 --filter=blob:none --sparse --branch v3.17.0 https://github.com/prometheus/prometheus.git "$workdir/source" || exit 1
test "$(git -C "$workdir/source" rev-parse HEAD)" = 09044a3c117f4690a75518ae0ef591a9c7181939 || exit 1
git -C "$workdir/source" sparse-checkout set web/ui || exit 1
ui="$workdir/source/web/ui"
mv "$ui/react-app/config-overrides.js" "$ui/react-app/config-overrides.upstream.js" || exit 1
cp -R "$repo/infra/prometheus/ui-patch/." "$ui/" || exit 1
node "$ui/retire-age-exception.mjs" || exit 1
npm exec --yes --package=pnpm@11.11.0 -- pnpm --dir "$ui" audit --audit-level high
root_status=$?
npm exec --yes --package=pnpm@11.11.0 -- pnpm --dir "$ui/react-app" audit --audit-level high
react_status=$?
if (( root_status != 0 || react_status != 0 )); then echo "Prometheus UI dependency gate failed: root=$root_status react=$react_status" >&2; exit 1; fi
echo 'Prometheus UI dependency gate PASS'
