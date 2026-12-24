#!/usr/bin/env bash
# Lesson 15 helper (optional): read the egress gateway log from Lesson 4 and
# pull out http.host, http.status, and substrate.connect.authority, so you can
# compare http.host to the policy origin. Read-only.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "The egress gateway log"
run kubectl logs -n "$EGRESS_NS" "deploy/$EGRESS_DEPLOY" -c "$EGRESS_CONTAINER" --tail=100
log=$(kubectl logs -n "$EGRESS_NS" "deploy/$EGRESS_DEPLOY" -c "$EGRESS_CONTAINER" --tail=100 2>&1)

step "Lines that name a host"
rows=$(printf '%s\n' "$log" | grep -E 'http\.host|substrate\.connect\.authority' || true)
if [[ -z "$rows" ]]; then
  warn "no line with http.host in the last 100 lines. Make a call first, then run this again."
  warn "If the container name differs: kubectl get deploy $EGRESS_DEPLOY -n $EGRESS_NS -o jsonpath='{.spec.template.spec.containers[*].name}'"
  exit 0
fi

field() {
  local line=$1 key=$2 v=""
  v=$(printf '%s' "$line" | jq -r --arg k "$key" 'if type == "object" then (.[$k] // empty) else empty end' 2>/dev/null)
  if [[ -z "$v" ]]; then
    v=$(printf '%s\n' "$line" | grep -oE "[ ,\"]${key}=\"?[^ ,\"]+" | head -1 | sed -E "s/.*${key}=\"?//")
  fi
  printf '%s' "${v:--}"
}

printf '  %-48s %-8s %s\n' "http.host" "status" "substrate.connect.authority"
denied=0; github=0
while IFS= read -r line; do
  h=$(field "$line" "http.host")
  st=$(field "$line" "http.status")
  au=$(field "$line" "substrate.connect.authority")
  col=""
  if [[ "$st" == "403" ]]; then col=$C_RED; denied=1; elif [[ "$st" =~ ^2 ]]; then col=$C_GREEN; fi
  [[ "$h" == "api.github.com" ]] && github=1
  printf '  %s%-48s %-8s %s%s\n' "$col" "$h" "$st" "$au" "$C_OFF"
done <<< "$rows"

echo
say "  policy origin: $ORIGIN"
if [[ $github -eq 1 ]]; then ok "api.github.com appears in this window"; else say "  ${C_DIM}api.github.com is not in this window. Calling GitHub is optional.${C_OFF}"; fi
if printf '%s\n' "$rows" | grep -q 'EgressPolicy not found'; then
  warn "a line says 'EgressPolicy not found': that destination had no grant. Compare http.host to the policy origin."
fi
[[ $denied -eq 0 ]] && ok "no 403 in this window"
exit 0
