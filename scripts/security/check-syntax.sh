#!/usr/bin/env bash
set -euo pipefail
if (($#)); then roots=("$@"); else roots=(apps packages tests); fi
list=$(mktemp)
trap 'rm -f "$list"' EXIT
find "${roots[@]}" -type f -name '*.mjs' -print0 > "$list"
while IFS= read -r -d '' file; do
  node --check "$file" || exit 1
done < "$list"
