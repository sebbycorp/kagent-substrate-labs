#!/usr/bin/env bash
# Apply the Lesson 11 memory resources and wait for memory-agent to be Ready.
# Refuses to run when the database cannot store memories (slide-first mode),
# unless you pass --force.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

detect_db
if [[ "$DB_MODE" != live && "${1:-}" != "--force" ]]; then
  slide_first_banner
  say "    Nothing was applied."
  exit 2
fi

prov=$(kubectl get modelconfig "$CHAT_CFG" -n "$NS" -o jsonpath='{.spec.provider}' 2>/dev/null)
if [[ -n "$prov" && "$prov" != OpenAI ]]; then
  warn "$CHAT_CFG provider is $prov. embedding-model.yaml is written for OpenAI; edit it for $prov first."
fi

step "Apply the embedding ModelConfig, memory Harness, AgentTemplate, and Agent"
for f in embedding-model.yaml harness.yaml agenttemplate.yaml agent.yaml; do
  run kubectl apply -f "$f" || exit 1
done

step "Wait for agent/$AGENT to be Ready"
cmd "kubectl wait agent/$AGENT -n $NS --for=condition=Ready --timeout=5m"
if kubectl wait "agent/$AGENT" -n "$NS" --for=condition=Ready --timeout=5m; then
  ok "agent/$AGENT Ready=True"
else
  fail "agent/$AGENT did not become Ready"
  kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{range .status.conditions[*]}  {.type}={.status} {.reason}: {.message}{"\n"}{end}' 2>/dev/null
  say "  If memory tools fail or the Agent never becomes Ready, the database has no pgvector or vectorEnabled is off."
  exit 1
fi

ref=$(harness_memory_ref)
if [[ "$ref" == "$EMBED_CFG" ]]; then ok "harness/$HARNESS memory.modelConfigRef = $ref"; else warn "harness/$HARNESS memory.modelConfigRef = ${ref:-missing}"; fi
