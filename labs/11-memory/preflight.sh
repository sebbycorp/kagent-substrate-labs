#!/usr/bin/env bash
# Check everything Lesson 11 needs before rolling camera.
# Exit 0 = ready for the LIVE lab. Exit 2 = record SLIDE-FIRST (database cannot store memories).
# Exit 1 = something else is broken (tools, cluster, manifests).
# Never prints Secrets or API keys.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0

step "Required CLI tools"
need kubectl kagent jq || rc=1

step "Cluster"
if kubectl cluster-info >/dev/null 2>&1; then
  ok "kubectl reaches cluster ($(kubectl config current-context 2>/dev/null || echo unknown))"
else
  fail "kubectl cannot reach the cluster"
  rc=1
fi

if kubectl get namespace "$NS" >/dev/null 2>&1; then ok "namespace $NS exists"; else fail "namespace $NS not found"; rc=1; fi

if kubectl get workerpool kagent-default -n "$NS" >/dev/null 2>&1; then
  ok "WorkerPool kagent-default present"
else
  warn "WorkerPool kagent-default not found (memory-harness references it)"
fi

if kubectl get modelconfig "$CHAT_CFG" -n "$NS" >/dev/null 2>&1; then
  ok "ModelConfig $CHAT_CFG present"
else
  warn "ModelConfig $CHAT_CFG not found"
fi

if kubectl get harness my-first-harness -n "$NS" >/dev/null 2>&1; then
  ref=$(kubectl get harness my-first-harness -n "$NS" -o jsonpath='{.spec.kagent.memory.modelConfigRef.name}' 2>/dev/null)
  if [[ -n "$ref" ]]; then warn "my-first-harness has a memory block ($ref). This lesson never touches it."; else ok "my-first-harness present, no memory block (leave it that way)"; fi
fi

step "Lesson 11 manifests"
for f in embedding-model.yaml harness.yaml agenttemplate.yaml agent.yaml; do
  if [[ -f "$f" ]]; then ok "$f"; else fail "missing $f"; rc=1; fi
done

step "Memory prerequisite: PostgreSQL with pgvector"
detect_db
if [[ "$DB_BUNDLED" == yes ]]; then
  warn "bundled database: deployment/kagent-postgresql (deployed by kagent install)"
else
  ok "no bundled kagent-postgresql Deployment (external database)"
fi
if [[ "$DB_VECTOR_ENABLED" == true ]]; then
  ok "config.database.vectorEnabled: true"
else
  warn "config.database.vectorEnabled: $DB_VECTOR_ENABLED - memory needs it set to true"
fi
if [[ "$DB_BUNDLED" == yes ]]; then
  case "$DB_PGVECTOR" in
    yes) ok "pgvector extension installed" ;;
    no)  warn "pgvector extension NOT installed - the default database cannot store memories" ;;
    *)   say "    pgvector extension: could not check" ;;
  esac
elif [[ "$DB_VECTOR_ENABLED" == true ]]; then
  say "    pgvector extension lives in your external database; confirm it there if memory tools fail"
fi

echo
if [[ $rc -ne 0 ]]; then
  fail "Preflight found issues above. Fix them before recording."
  exit 1
fi
if [[ "$DB_MODE" == live ]]; then
  ok "Preflight passed. LIVE MODE: record the terminal demos."
  exit 0
fi
slide_first_banner
say  "    Preflight exit code 2 means slide-first, not a broken cluster."
exit 2
