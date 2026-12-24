#!/usr/bin/env bash
# Lesson 15 reset. Removes github-reader (Agent + AgentTemplate) and the
# github-api EgressPolicy. Never touches my-first-harness or Agents from earlier lessons.
#
#   ./reset.sh          delete this lesson's resources
#   ./reset.sh --check  only show what exists
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

CHECK_ONLY=0
[[ "${1:-}" == "--check" ]] && CHECK_ONLY=1

step "Current Lesson 15 resources"
a=0; t=0; p=0
exists agent "$AGENT" && a=1
exists agenttemplate "$TEMPLATE" && t=1
exists egresspolicy "$POLICY" && p=1
[[ $a -eq 1 ]] && warn "agent/$AGENT exists" || ok "agent/$AGENT absent"
[[ $t -eq 1 ]] && warn "agenttemplate/$TEMPLATE exists" || ok "agenttemplate/$TEMPLATE absent"
[[ $p -eq 1 ]] && warn "egresspolicy/$POLICY exists" || ok "egresspolicy/$POLICY absent"
if [[ $a -eq 1 ]]; then
  refs=$(agent_refs || true)
  [[ "$refs" == "$MISSING_POLICY" ]] && warn "agent/$AGENT still points at $MISSING_POLICY (broken grant from demo 2)"
fi
[[ $CHECK_ONLY -eq 1 ]] && exit 0

step "Removing Lesson 15 resources"
run kubectl delete agent "$AGENT" -n "$NS" --ignore-not-found
run kubectl delete agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found
run kubectl delete egresspolicy "$POLICY" -n "$NS" --ignore-not-found

echo
ok "Reset complete. $HARNESS and earlier lessons were not touched."
