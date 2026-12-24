#!/usr/bin/env bash
# Lesson 4, demo 2: read the egress gateway log and pull out the fields that
# matter: http.host, http.status, and substrate.connect.authority.
# Read-only.
#
#   ./egress-log.sh            last 100 lines, then a short table
#   ./egress-log.sh --since    only lines since the last ./invoke.sh
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

args=(--tail=100)
if [[ "${1:-}" == "--since" && -s .invoke-start ]]; then
  args=(--since-time="$(cat .invoke-start)")
fi

step "The egress gateway log"
run kubectl logs -n "$EGRESS_NS" "deploy/$EGRESS_DEPLOY" -c "$EGRESS_CONTAINER" "${args[@]}"
log=$(kubectl logs -n "$EGRESS_NS" "deploy/$EGRESS_DEPLOY" -c "$EGRESS_CONTAINER" "${args[@]}" 2>&1)

step "Lines that name a host"
rows=$(printf '%s\n' "$log" | grep -E 'http\.host|substrate\.connect\.authority' || true)
if [[ -z "$rows" ]]; then
  warn "no line with http.host in this window. Invoke once (./invoke.sh), then run this again."
  warn "If the container name differs: kubectl get deploy $EGRESS_DEPLOY -n $EGRESS_NS -o jsonpath='{.spec.template.spec.containers[*].name}'"
  exit 0
fi

# field <line> <key>: the value, whether the log line is JSON or key=value text.
field() {
  local line=$1 key=$2 v=""
  v=$(printf '%s' "$line" | jq -r --arg k "$key" 'if type == "object" then (.[$k] // empty) else empty end' 2>/dev/null)
  if [[ -z "$v" ]]; then
    v=$(printf '%s\n' "$line" | grep -oE "[ ,\"]${key}=\"?[^ ,\"]+" | head -1 | sed -E "s/.*${key}=\"?//")
  fi
  printf '%s' "${v:--}"
}

printf '  %-48s %-8s %s\n' "http.host" "status" "substrate.connect.authority"
denied=0
while IFS= read -r line; do
  h=$(field "$line" "http.host")
  st=$(field "$line" "http.status")
  au=$(field "$line" "substrate.connect.authority")
  col=""
  if [[ "$st" == "403" ]]; then col=$C_RED; denied=1; elif [[ "$st" =~ ^2 ]]; then col=$C_GREEN; fi
  printf '  %s%-48s %-8s %s%s\n' "$col" "$h" "$st" "$au" "$C_OFF"
done <<< "$rows"

echo
if printf '%s\n' "$rows" | grep -q 'EgressPolicy not found'; then
  warn "a line says 'EgressPolicy not found': that destination had no grant. Compare http.host to the template."
fi
if [[ $denied -eq 0 ]]; then ok "no 403 in this window. The model call was allowed."; fi
