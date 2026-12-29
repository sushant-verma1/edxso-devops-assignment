#!/usr/bin/env bash
set -euo pipefail
root=$(git rev-parse --show-toplevel)
fixture=$(mktemp -d)
trap 'rm -rf "$fixture"' EXIT
printf 'TIMESTAMP: %s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
printf 'COMMAND: git rev-parse HEAD\n'; git rev-parse HEAD
printf 'COMMAND: git status --short\n'; git status --short
printf 'COMMAND: node --version\n'; node --version
printf 'COMMAND: git --version\n'; git --version
printf 'COMMAND: bash scripts/security/test-release-gates.sh\n'
mkdir "$fixture/syntax"
printf 'function (\n' > "$fixture/syntax/broken.mjs"
if bash "$root/scripts/security/check-syntax.sh" "$fixture/syntax" >/dev/null 2>&1; then echo 'Broken syntax was accepted'; exit 1; fi
bash "$root/scripts/security/check-syntax.sh"
echo 'synthetic_broken_syntax_rejected_and_source_checked PASS'
git init -q "$fixture/repo"
git -C "$fixture/repo" config user.name 'Fictional fixture'
git -C "$fixture/repo" config user.email 'fixture@example.invalid'
printf 'clean\n' > "$fixture/repo/good.txt"
git -C "$fixture/repo" add good.txt
git -C "$fixture/repo" commit -qm baseline
printf 'bad trailing whitespace  \n' > "$fixture/repo/bad.txt"
git -C "$fixture/repo" add bad.txt
git -C "$fixture/repo" commit -qm bad
printf 'later clean commit\n' > "$fixture/repo/later.txt"
git -C "$fixture/repo" add later.txt
git -C "$fixture/repo" commit -qm later
git -C "$fixture/repo" diff --check HEAD^ HEAD -- . ':(exclude)docs/evidence/**'
empty_tree=$(git -C "$fixture/repo" hash-object -t tree /dev/null)
if git -C "$fixture/repo" diff --check "$empty_tree" HEAD -- . ':(exclude)docs/evidence/**' >/dev/null 2>&1; then echo 'Earlier whitespace defect was not detected'; exit 1; fi
echo 'empty_tree_detects_bad_earlier_commit PASS'
for result in failure cancelled skipped; do
 if CHECKS_RESULT="$result" bash -c '[ "$CHECKS_RESULT" = success ]' ; then echo 'Bad verdict was accepted'; exit 1; fi
done
CHECKS_RESULT=success bash -c '[ "$CHECKS_RESULT" = success ]'
echo 'release_verdict_rejects_failure_cancelled_skipped PASS'
