#!/usr/bin/env bash
# Show whether this kagent install can store long-term memories.
# Read-only. Never prints Secrets or connection strings.
#
#   ./db-check.sh          print the database facts and the recording mode
#   ./db-check.sh --quiet  print only: live | slide-first
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

detect_db

if [[ "${1:-}" == "--quiet" ]]; then echo "$DB_MODE"; exit 0; fi

step "Database check for long-term memory (namespace $NS)"
cmd "kubectl get deployment kagent-postgresql -n $NS"
if [[ "$DB_BUNDLED" == yes ]]; then
  warn "bundled kagent-postgresql is running (the database kagent install deploys)"
else
  ok "no bundled kagent-postgresql Deployment (kagent uses an external database)"
fi

cmd "kubectl get configmap -n $NS -o jsonpath='...controller.yaml' | grep vectorEnabled"
case "$DB_VECTOR_ENABLED" in
  true)  ok "config.database.vectorEnabled: true" ;;
  false) warn "config.database.vectorEnabled: false" ;;
  *)     warn "config.database.vectorEnabled is not set (chart default: false)" ;;
esac
say "    vectorSchema: $DB_VECTOR_SCHEMA"

if [[ "$DB_BUNDLED" == yes ]]; then
  cmd "kubectl exec -n $NS deployment/kagent-postgresql -c postgresql -- psql ... \"SELECT extname FROM pg_extension\""
  case "$DB_PGVECTOR" in
    yes) ok "pgvector extension is installed in the bundled database" ;;
    no)  warn "pgvector extension is NOT installed (stock postgres image)" ;;
    *)   say "    could not read pg_extension (no exec permission?) - relying on vectorEnabled" ;;
  esac
fi

if kubectl get modelconfig "$CHAT_CFG" -n "$NS" >/dev/null 2>&1; then
  prov=$(kubectl get modelconfig "$CHAT_CFG" -n "$NS" -o jsonpath='{.spec.provider}' 2>/dev/null)
  say "    $CHAT_CFG provider: ${prov:-unknown}"
  if [[ "$prov" != "OpenAI" ]]; then
    warn "$CHAT_CFG is not OpenAI: edit embedding-model.yaml for your provider before applying"
  fi
fi

echo
if [[ "$DB_MODE" == live ]]; then
  ok "LIVE MODE: memory can be stored. Continue with ./apply-memory.sh."
else
  slide_first_banner
fi
