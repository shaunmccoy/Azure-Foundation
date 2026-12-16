#!/usr/bin/env bash
# Deployment check for APIs published on the API Management gateway. Run it after
# `terraform apply` in configs/apim, from a machine inside the network (the gateway and the
# Function Apps have private addresses only).
#
# Usage: scripts/validate-api-routes.sh [--dry-run] <outputs.json>
#   <outputs.json> is the result of:  terraform output -json > outputs.json   (in configs/apim)
#
# Checks, in order:
#   1. the gateway answers its built-in status endpoint
#   2. every route refuses a call that carries no subscription key (401)
#   3. every Function App host name resolves to a private address
#   4. with APIM_VALIDATION_SUBSCRIPTION_KEY set: every GET route reaches its function
#      (any answer except 401, 403, 404 and 5xx). Without it, this check is reported as skipped.
# The key is read from the environment only and is never printed.
set -euo pipefail

dry_run=0
if [ "${1:-}" = "--dry-run" ]; then
  dry_run=1
  shift
fi
outputs="${1:?usage: validate-api-routes.sh [--dry-run] <outputs.json>}"
[ -f "$outputs" ] || { echo "no such file: $outputs" >&2; exit 2; }

# Flatten the Terraform outputs to: base URL on line 1, then "api<TAB>operation<TAB>method<TAB>gateway_path<TAB>backend_host".
plan="$(python3 - "$outputs" <<'PY'
import json, sys
from urllib.parse import urlparse
out = json.load(open(sys.argv[1]))
print(out["gateway_base_url"]["value"].rstrip("/"))
for api, routes in sorted(out["api_routes"]["value"].items()):
    for operation, route in sorted(routes.items()):
        print("\t".join([api, operation, route["method"], route["gateway_path"], urlparse(route["backend_url"]).hostname or ""]))
PY
)"

base_url="$(printf '%s\n' "$plan" | head -n 1)"
routes="$(printf '%s\n' "$plan" | tail -n +2)"
[ -n "$routes" ] || { echo "no API routes in $outputs" >&2; exit 2; }

failed=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1"; failed=1; }
skip() { echo "SKIP  $1"; }

status_of() { # method url [header]
  local code
  if [ "$#" -eq 3 ]; then
    code="$(curl -sS -o /dev/null -m 20 -w '%{http_code}' -X "$1" -H "$3" "$2" 2>/dev/null)" || code="000"
  else
    code="$(curl -sS -o /dev/null -m 20 -w '%{http_code}' -X "$1" "$2" 2>/dev/null)" || code="000"
  fi
  echo "$code"
}

is_private() { # RFC 1918
  case "$1" in
    10.*|192.168.*|172.1[6-9].*|172.2[0-9].*|172.3[0-1].*) return 0 ;;
    *) return 1 ;;
  esac
}

echo "Gateway: $base_url"
if [ "$dry_run" = 1 ]; then
  echo "DRY RUN: checks that would run"
  echo "  GET  $base_url/status-0123456789abcdef  expect 200"
  while IFS=$'\t' read -r api operation method path host; do
    echo "  $method  $base_url$path  without key: expect 401   [$api/$operation]"
    echo "  resolve  $host  expect a private address"
    [ "$method" = "GET" ] && echo "  GET  $base_url$path  with key: expect not 401/403/404/5xx"
  done <<<"$routes"
  exit 0
fi

code="$(status_of GET "$base_url/status-0123456789abcdef")"
if [ "$code" = "200" ]; then pass "gateway status endpoint (200)"; else fail "gateway status endpoint returned $code"; fi

checked_hosts=" "
while IFS=$'\t' read -r api operation method path host; do
  code="$(status_of "$method" "$base_url$path")"
  if [ "$code" = "401" ]; then pass "$api/$operation refuses a call without a key (401)"; else fail "$api/$operation without a key returned $code, expected 401"; fi

  case "$checked_hosts" in
    *" $host "*) ;;
    *)
      checked_hosts="$checked_hosts$host "
      address="$(getent hosts "$host" | awk '{print $1; exit}' || true)"
      if [ -z "$address" ]; then
        fail "$host does not resolve"
      elif is_private "$address"; then
        pass "$host resolves to a private address ($address)"
      else
        fail "$host resolves to a public address ($address): the private endpoint or its DNS record is missing"
      fi
      ;;
  esac

  if [ -z "${APIM_VALIDATION_SUBSCRIPTION_KEY:-}" ]; then
    skip "$api/$operation with a key: APIM_VALIDATION_SUBSCRIPTION_KEY is not set"
  elif [ "$method" != "GET" ]; then
    skip "$api/$operation with a key: only GET routes are called"
  else
    code="$(status_of GET "$base_url$path" "Ocp-Apim-Subscription-Key: $APIM_VALIDATION_SUBSCRIPTION_KEY")"
    case "$code" in
      401|403|404|5*|000) fail "$api/$operation with a key returned $code" ;;
      *) pass "$api/$operation reaches its function ($code)" ;;
    esac
  fi
done <<<"$routes"

exit "$failed"
