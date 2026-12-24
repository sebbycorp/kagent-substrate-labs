#!/usr/bin/env bash
# Lesson 15, demo 2: re-apply agent.yaml so github-reader selects github-api again,
# and wait for EgressPoliciesApplied=True Applied.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if ! exists agent "$AGENT"; then fail "agent/$AGENT not found. Run ./apply-grant.sh first."; exit 1; fi

step "Select $POLICY again"
run kubectl apply -f agent.yaml || exit 1
say "  egressPolicyRefs: $(agent_refs || true)"

step "Read EgressPoliciesApplied"
wait_epa "True Applied" 60 || true
kubectl get agent "$AGENT" -n "$NS" \
  -o jsonpath='{range .status.conditions[?(@.type=="EgressPoliciesApplied")]}{.status} {.reason}: {.message}{"\n"}{end}' | sed 's/^/  /'
echo
explain_epa "$(epa "$AGENT")"
r=$(ready_status "$AGENT" || true)
[[ "$r" == "True" ]] && ok "Ready=True" || warn "Ready=${r:-unknown}"
