#!/usr/bin/env bash
# Every Function App that an API Management environment file routes to must have a private
# endpoint declared in an API spoke environment file. Catches a route added without its
# network path. Usage: scripts/check-private-backends.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"

endpoints="$(grep -hoE 'resource_id[[:space:]]*=[[:space:]]*"[^"]+"' configs/spoke/environments/API/*.tfvars | sed -E 's/.*"([^"]+)"/\1/' | tr '[:upper:]' '[:lower:]' | sort -u)"

failed=0
for file in configs/apim/environments/*.tfvars; do
  while read -r app_id; do
    [ -n "$app_id" ] || continue
    if ! printf '%s\n' "$endpoints" | grep -qxF "$(printf '%s' "$app_id" | tr '[:upper:]' '[:lower:]')"; then
      echo "$file: no private endpoint in configs/spoke/environments/API for $app_id"
      failed=1
    fi
  done < <(grep -hoE 'function_app_id[[:space:]]*=[[:space:]]*"[^"]+"' "$file" | sed -E 's/.*"([^"]+)"/\1/')
done

[ "$failed" = 0 ] && echo "private backends: every Function App behind the gateway has a private endpoint"
exit "$failed"
