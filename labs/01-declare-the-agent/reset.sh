#!/usr/bin/env bash
# Reset Lesson 1 between retakes: delete the three lesson resources so the next
# take starts from a clean apply. Leaves the install's own objects alone
# (kagent-default WorkerPool and Harness, default-model-config).
#
#   ./reset.sh          delete Agent, AgentTemplate, Harness from this lesson
#   ./reset.sh --check  only show what exists
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

show() {
  kubectl get harness "$HARNESS" agenttemplate "$TEMPLATE" agent "$AGENT" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
}

if [[ "${1:-}" == "--check" ]]; then
  step "Lesson 1 resources in $NS"
  show
  exit 0
fi

step "Deleting Lesson 1 resources"
run kubectl delete agent "$AGENT" -n "$NS" --ignore-not-found --wait=true
run kubectl delete agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found --wait=true
run kubectl delete harness "$HARNESS" -n "$NS" --ignore-not-found --wait=true

step "Remaining"
left=$(kubectl get agent "$AGENT" -n "$NS" --ignore-not-found -o name; kubectl get agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found -o name; kubectl get harness "$HARNESS" -n "$NS" --ignore-not-found -o name)
if [[ -z "$left" ]]; then ok "clean. Ready for a new take."; else fail "still present: $left"; exit 1; fi

rm -f .session-id
say "  ${C_DIM}In your shell, also run: unset SESSION_ID; clear${C_OFF}"
