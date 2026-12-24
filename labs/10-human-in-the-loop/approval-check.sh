#!/usr/bin/env bash
# Lesson 10 helper: show the requireApproval binding and Agent Ready status.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "AgentTemplate MCP binding"
printf '%s$ kubectl get agenttemplate %s -n %s -o json | jq ...%s\n' "$C_DIM" "$TEMPLATE" "$NS" "$C_RESET"
summary=$(approval_summary || true)
if [[ -n "$summary" ]]; then
  say "  $summary"
else
  fail "no MCP tool binding found on agenttemplate/$TEMPLATE"
  exit 1
fi

step "Agent Ready condition & revisions"
run_cmd kubectl get agent "$AGENT" -n "$NS"   -o jsonpath='desired={.status.desiredRevision}{"\n"}ready={.status.latestSuccessfulRevision}{"\n"}'
st=$(ready_status || true)
if [[ "$st" == "True" ]]; then
  ok "agent/$AGENT Ready=True"
else
  warn "agent/$AGENT Ready=${st:-UNKNOWN}"
fi
