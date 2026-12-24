#!/usr/bin/env bash
# Lesson 17 verify. Read-only check after a take.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Harness health (read-only)"
if hj=$(harness_json); then
  has_kagent=$(printf '%s' "$hj" | jq -r '.spec.kagent != null')
  img=$(printf '%s' "$hj" | jq -r '.spec.image // .spec.workloadImage // ""')
  wp=$(printf '%s' "$hj" | jq -r '.spec.workerPool // .spec.workerPoolRef.name // ""')
  if [[ "$has_kagent" == "true" ]]; then
    ok "harness/$HARNESS shows spec.kagent"
  else
    fail "harness/$HARNESS does not show spec.kagent"
    rc=1
  fi
  if [[ "$img" == *"@sha256:"* ]]; then
    ok "workload image is digest-pinned ($img)"
  else
    warn "workload image is not digest-pinned: ${img:-<unset>}"
  fi
  if [[ "$wp" == "$WORKER_POOL" ]]; then
    ok "workerPool=$wp"
  else
    warn "workerPool=${wp:-<unset>} (expected $WORKER_POOL)"
  fi
else
  fail "harness/$HARNESS not found"
  rc=1
fi

step "Agent health"
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  st=$(agent_ready_status || true)
  if [[ "$st" == "True" ]]; then
    ok "agent/$AGENT Ready=True"
  else
    fail "agent/$AGENT Ready=${st:-UNKNOWN}"
    rc=1
  fi
else
  fail "agent/$AGENT not found"
  rc=1
fi

step "Manual UI & telemetry checklist"
say "  1. Ran kagent dashboard -> opened http://localhost:$DASHBOARD_PORT"
say "  2. Selected namespace $NS -> Agents -> $AGENT"
say "  3. Sent a chat message -> confirmed it creates a Session"
say "  4. Confirmed telemetry stays off unless both controller & runtime OTLP endpoints are set"

echo
if [[ $rc -eq 0 ]]; then
  ok "Lesson 17 verification passed."
else
  fail "Lesson 17 verification found problems above."
fi
exit $rc
