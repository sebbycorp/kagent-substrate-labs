#!/usr/bin/env bash
# Lesson 15 helper: print every condition on github-reader and read
# EgressPoliciesApplied next to Ready. Read-only.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if ! exists agent "$AGENT"; then fail "agent/$AGENT not found. Run ./apply-grant.sh first."; exit 1; fi

step "Conditions on agent/$AGENT"
cmd "kubectl get agent $AGENT -n $NS \\"
printf '    %s\n' "-o jsonpath='{range .status.conditions[*]}{.type}{\"=\"}{.status}{\"  \"}{.reason}{\": \"}{.message}{\"\\n\"}{end}'"
print_conditions "$AGENT"

echo
say "  egressPolicyRefs: $(agent_refs || true)"
e=$(epa "$AGENT" || true)
r=$(ready_status "$AGENT" || true)
explain_epa "$e"
[[ "$r" == "True" ]] && ok "Ready=True" || warn "Ready=${r:-unknown}"

echo
if [[ "$e" == "True Applied" && "$r" == "True" ]]; then
  ok "Both True. The grant was admitted, and the Agent is Ready."
elif [[ "$e" == False* && "$r" == "True" ]]; then
  warn "Ready True with the grant False: the Agent looks healthy, but only the inferred destinations apply."
fi
say "  ${C_DIM}Ready alone does not tell you about the grant.${C_OFF}"
