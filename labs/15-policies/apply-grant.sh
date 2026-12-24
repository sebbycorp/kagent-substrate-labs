#!/usr/bin/env bash
# Lesson 15, demo 1: apply the policy, the template, and the Agent, in order,
# then read EgressPoliciesApplied and wait for Ready.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "1 · The EgressPolicy: one origin, $ORIGIN"
run cat egresspolicy.yaml
echo
run kubectl apply -f egresspolicy.yaml || exit 1

step "2 · The AgentTemplate: $TEMPLATE"
run kubectl apply -f agenttemplate.yaml || exit 1

step "3 · The Agent: $AGENT selects $POLICY"
run cat agent.yaml
echo
run kubectl apply -f agent.yaml || exit 1

step "Read EgressPoliciesApplied"
cmd "kubectl get agent $AGENT -n $NS \\"
printf '    %s\n' "-o jsonpath='{range .status.conditions[?(@.type==\"EgressPoliciesApplied\")]}{.status} {.reason}: {.message}{\"\\n\"}{end}'"
wait_epa "True Applied" 60 || true
kubectl get agent "$AGENT" -n "$NS" \
  -o jsonpath='{range .status.conditions[?(@.type=="EgressPoliciesApplied")]}{.status} {.reason}: {.message}{"\n"}{end}' | sed 's/^/  /'
echo
explain_epa "$(epa "$AGENT")"

step "Confirm the Agent is Ready"
run kubectl wait "agent/$AGENT" -n "$NS" --for=condition=Ready --timeout=5m || true
r=$(ready_status "$AGENT" || true)
[[ "$r" == "True" ]] && ok "$AGENT Ready=True" || warn "$AGENT Ready=${r:-unknown}"

echo
say "  ${C_DIM}Grant admission does not block Ready. Read both conditions: ./conditions.sh${C_OFF}"
