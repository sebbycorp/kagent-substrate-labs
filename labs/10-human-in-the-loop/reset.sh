#!/usr/bin/env bash
# Lesson 10 reset. Removes cluster-reader-approved (Agent + AgentTemplate)
# while keeping Lesson 8's cluster-reader, kagent-tool-server, and my-first-harness.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

CHECK_ONLY=0
[[ "${1:-}" == "--check" ]] && CHECK_ONLY=1

step "Current Lesson 10 resources"
a_exists=0; t_exists=0
kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1 && a_exists=1
kubectl get agenttemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1 && t_exists=1

if [[ $a_exists -eq 1 ]]; then warn "agent/$AGENT exists"; else ok "agent/$AGENT absent"; fi
if [[ $t_exists -eq 1 ]]; then warn "agenttemplate/$TEMPLATE exists"; else ok "agenttemplate/$TEMPLATE absent"; fi

if [[ $CHECK_ONLY -eq 1 ]]; then
  exit 0
fi

step "Removing Lesson 10 resources"
if [[ $a_exists -eq 1 ]]; then
  run_cmd kubectl delete agent "$AGENT" -n "$NS" --ignore-not-found
fi
if [[ $t_exists -eq 1 ]]; then
  run_cmd kubectl delete agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found
fi

ok "Reset complete. Lesson 8's $UNAPPROVED_AGENT and $TOOL_SERVER were not touched."
