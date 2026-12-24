#!/usr/bin/env bash
# Lesson 15 verify. Read-only check after a take: the policy exists, the grant
# was admitted, and the Agent is Ready.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "1 · The policy exists"
if exists egresspolicy "$POLICY"; then
  o=$(policy_origins || true)
  ok "egresspolicy/$POLICY exists, origins: ${o:-none}"
  [[ "$o" == "$ORIGIN" ]] || { fail "expected only $ORIGIN"; rc=1; }
else
  fail "egresspolicy/$POLICY not found"; rc=1
fi

step "2 · The grant was admitted"
if exists agent "$AGENT"; then
  refs=$(agent_refs || true)
  [[ "$refs" == "$POLICY" ]] && ok "egressPolicyRefs: $POLICY" || { fail "egressPolicyRefs: ${refs:-none} (expected $POLICY)"; rc=1; }
  e=$(epa "$AGENT" || true)
  explain_epa "$e"
  [[ "$e" == "True Applied" ]] || rc=1
else
  fail "agent/$AGENT not found"; rc=1
fi

step "3 · The Agent is Ready"
r=$(ready_status "$AGENT" || true)
if [[ "$r" == "True" ]]; then ok "$AGENT Ready=True"; else fail "$AGENT Ready=${r:-unknown}"; rc=1; fi

step "Earlier lessons untouched"
if exists harness "$HARNESS"; then ok "harness/$HARNESS still exists"; else fail "harness/$HARNESS is missing"; rc=1; fi

echo
if [[ $rc -eq 0 ]]; then
  ok "Lesson 15 verification passed: $POLICY exists, $AGENT reports EgressPoliciesApplied=True Applied, and the Agent is Ready."
else
  fail "Lesson 15 verification failed. See troubleshooting.md."
fi
exit $rc
