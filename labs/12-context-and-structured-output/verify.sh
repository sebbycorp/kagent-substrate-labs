#!/usr/bin/env bash
# Check that Lesson 12 ended in the state the recap slide describes.
# Read-only on the cluster, except --chat invokes $SCHEMA_SESSION_ID.
#
#   ./verify.sh          AgentTemplate schema, Agent Ready/Compatible, matching revisions
#   ./verify.sh --chat   also invoke $SCHEMA_SESSION_ID with "What is 7 times 6?" and check JSON
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
CHAT=0; [[ "${1:-}" == "--chat" ]] && CHAT=1

step "AgentTemplate/$TEMPLATE"
if kubectl get agenttemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1; then
  ok "agenttemplate/$TEMPLATE exists"
  schema_type=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.outputSchema.type}' 2>/dev/null)
  add_props=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.outputSchema.additionalProperties}' 2>/dev/null)
  [[ "$schema_type" == "object" ]] && ok "spec.outputSchema.type=object" || { fail "spec.outputSchema.type is '${schema_type:-missing}', expected object"; rc=1; }
  [[ "$add_props" == "false" ]] && ok "spec.outputSchema.additionalProperties=false" || { fail "additionalProperties is '${add_props:-missing}', expected false"; rc=1; }
else
  fail "agenttemplate/$TEMPLATE is missing. Apply agenttemplate.yaml."; rc=1
fi

step "Agent/$AGENT"
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  conditions | sed 's/^/  /'
  [[ "$(ready_status || true)" == "True" ]] && ok "Ready=True" || { fail "Ready is not True"; rc=1; }
  comp=$(compatible_status || true)
  if [[ "$comp" == "False" ]]; then
    fail "Compatible=False — pair structured-answer with my-first-harness (kagent runtime)"; rc=1
  elif [[ "$comp" == "True" ]]; then
    ok "Compatible=True"
  else
    warn "Compatible condition not reported (Ready=$(ready_status || true))"
  fi
  revisions | sed 's/^/  /'
  d=$(desired_rev); r=$(ready_rev)
  if [[ -n "$d" && "$d" == "$r" ]]; then ok "desiredRevision and latestSuccessfulRevision match"; else fail "desired and ready revisions differ"; rc=1; fi
else
  fail "agent/$AGENT is missing. Apply agent.yaml."; rc=1
fi

if [[ $CHAT -eq 1 ]]; then
  step "Structured JSON invoke check"
  sid="${SCHEMA_SESSION_ID:-}"
  [[ -z "$sid" && -f .session-id-schema ]] && sid=$(cat .session-id-schema)
  if [[ -z "$sid" ]]; then
    fail "SCHEMA_SESSION_ID is not set. Run: export SCHEMA_SESSION_ID=$(./new-session.sh)"; rc=1
  else
    cmd 'kagent agent invoke --session "$SCHEMA_SESSION_ID" --task "What is 7 times 6?"'
    reply=$(kagent agent invoke --session "$sid" --task "What is 7 times 6?" 2>&1)
    printf '%s\n' "$reply" | sed 's/^/    /'
    validate_json_reply "$reply" "42" || rc=1
  fi
fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 12 checks passed."; else fail "Some checks failed."; fi
exit $rc
