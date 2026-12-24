#!/usr/bin/env bash
# Lesson 15, demo 2: point github-reader at a policy that does not exist, so
# EgressPoliciesApplied turns False (EgressPolicyNotFound) while Ready stays True.
# Undo with ./restore-grant.sh.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if ! exists agent "$AGENT"; then fail "agent/$AGENT not found. Run ./apply-grant.sh first."; exit 1; fi

step "Point the Agent at a policy that does not exist"
if exists egresspolicy "$MISSING_POLICY"; then
  fail "egresspolicy/$MISSING_POLICY exists, so this would not break the grant. Delete it first."
  exit 1
fi
ok "egresspolicy/$MISSING_POLICY is absent"
run kubectl patch agent "$AGENT" -n "$NS" --type=merge \
  -p "{\"spec\":{\"egressPolicyRefs\":[{\"name\":\"$MISSING_POLICY\"}]}}" || exit 1

step "Read both conditions"
wait_epa "False EgressPolicyNotFound" 60 || true
cmd "kubectl get agent $AGENT -n $NS \\"
printf '    %s\n' "-o jsonpath='{range .status.conditions[*]}{.type}{\"=\"}{.status}{\"  \"}{.reason}{\"\\n\"}{end}'"
kubectl get agent "$AGENT" -n "$NS" \
  -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{"\n"}{end}' | sed 's/^/  /'

echo
e=$(epa "$AGENT" || true); r=$(ready_status "$AGENT" || true)
explain_epa "$e"
if [[ "$e" == False* && "$r" == "True" ]]; then
  warn "Ready is still True. A failed grant does not block Ready."
  say "  ${C_DIM}Only the inferred destinations apply now: the model and the MCP servers.${C_OFF}"
fi
echo
say "  ${C_DIM}Put it back with ./restore-grant.sh${C_OFF}"
