#!/usr/bin/env bash
# Show what each party saw. Usage: inspect.sh [destinations|sts|store|gateway|all]
set -euo pipefail
source "$(dirname "$0")/../env.sh"

proxy() { kc get --raw "/api/v1/namespaces/${POC_NS}/services/http:$1/proxy/$2"; }

destinations() {
  log "What each destination received"
  for dest in plain passthrough obo; do
    echo "--- whoami-${dest}"
    proxy "whoami-${dest}:admin" _reports | jq -r '.[-8:][] |
      "\(.time[11:19])  \((.rpc // .method) // "-")  \(.authorization)" +
      (if .iss then "  verified=\(.verified)  user=\(.preferred_username // "-")  aud=\(.aud | tostring)" else "" end) +
      (if .act then "  act=\(.act | tojson)" else "" end) +
      (if .verifyError then "  error=\(.verifyError)" else "" end)'
  done
}

sts() {
  log "Token exchange requests at the STS"
  kc -n "${AGW_NS}" logs deploy/enterprise-agentgateway --since=10m \
    | grep '"path":"/oauth2/token"' | tail -10 \
    || echo "(none: no OBO call in the last 10 minutes)"
}

store() {
  log "Caller tokens held by the kagent controller"
  kc -n "${KAGENT_NS}" exec deploy/kagent-postgresql -c postgresql -- sh -c '
    schema=$(psql -U "$POSTGRES_USER" -d kagent -Atc "select table_schema from information_schema.tables where table_name = '"'"'caller_token'"'"' limit 1")
    if [ -z "$schema" ]; then echo "no caller_token table yet"; exit 0; fi
    psql -U "$POSTGRES_USER" -d kagent -c "select session_id, expires_at, length(ciphertext) as ciphertext_bytes from \"$schema\".caller_token order by expires_at desc"'
}

gateway() {
  log "Egress gateway lines about credentials and token exchange"
  kc -n ate-system logs deploy/atenet-egress -c agentgateway --since=10m \
    | grep -iE 'exchange|credential|caller-token|whoami|oauth2/token|denied|403' | tail -40 \
    || echo "(no matching lines)"
}

case "${1:-all}" in
  destinations) destinations ;;
  sts) sts ;;
  store) store ;;
  gateway) gateway ;;
  all) destinations; sts; store ;;
  *) echo "usage: $0 [destinations|sts|store|gateway|all]" >&2; exit 1 ;;
esac
