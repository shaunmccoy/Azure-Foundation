#!/usr/bin/env bash
# List settings still marked TBD: placeholders and integration decisions that have not been made.
# With --fail, exit non-zero when any remain; the release pipeline uses that to stop a
# deployment that still relies on undecided values.
# Usage: scripts/check-tbd.sh [--fail] [file ...]      (default: every environment file)
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

fail=0
if [ "${1:-}" = "--fail" ]; then
  fail=1
  shift
fi

if [ "$#" -gt 0 ]; then
  files=("$@")
else
  files=()
  while IFS= read -r file; do files+=("$file"); done < <(find configs -path '*/environments/*' -name '*.tfvars' | sort)
fi

count=0
for file in "${files[@]}"; do
  [ -f "$file" ] || { echo "check-tbd: no such file: $file" >&2; exit 2; }
  while IFS= read -r line; do
    echo "$file:$line"
    count=$((count + 1))
  done < <(grep -n 'TBD' "$file" || true)
done

echo "TBD markers: $count in ${#files[@]} file(s)"
if [ "$fail" = 1 ] && [ "$count" -gt 0 ]; then
  echo "Resolve the TBD items above, or record the decision and remove the marker, before deploying." >&2
  exit 1
fi
