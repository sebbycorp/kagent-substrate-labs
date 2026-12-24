#!/usr/bin/env bash
# Lesson 10 verify. Read-only check after a take.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "AgentTemplate requireApproval"
if kubectl get agenttemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1; then
  summary=$(approval_summary || true)
  say "  $summary"
  if [[ "$summary" == *"requireApproval=true"* && "$summary" == *"$TOOL_SERVER"* ]]; then
    ok "requireApproval=true is configured on $TOOL_SERVER"
  else
    fail "expected requireApproval=true on $TOOL_SERVER"
    rc=1
  fi
else
  fail "agenttemplate/$TEMPLATE not found"
  rc=1
fi

step "Agent status"
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  st=$(ready_status || true)
  harness=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{.spec.harnessRef.name}' 2>/dev/null || true)
  if [[ "$st" == "True" ]]; then ok "agent/$AGENT Ready=True"; else fail "agent/$AGENT Ready=${st:-UNKNOWN}"; rc=1; fi
  if [[ "$harness" == "$HARNESS" ]]; then ok "harnessRef=$harness"; else warn "harnessRef=${harness:-?} (expected $HARNESS)"; fi
else
  fail "agent/$AGENT not found"
  rc=1
fi

step "UI checklist (manual in kagent dashboard)"
say "  1. Open cluster-reader-approved in kagent UI -> New chat."
say "  2. Ask: \"Which pods are running in the kagent namespace?\""
say "  3. Confirm pause at INPUT_REQUIRED -> Click Approve -> pod list returns."
say "  4. Ask again -> Click Reject with a short reason -> replies without tool output."

echo
if [[ $rc -eq 0 ]]; then ok "Cluster verification passed."; else fail "Verification found problems above."; fi
exit $rc
