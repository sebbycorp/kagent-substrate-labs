#!/usr/bin/env bash
# Read-only preflight check for Lesson 13 (Schedules).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

FAIL=0

step "Checking required CLI tools"
need kubectl kagent grpcurl jq || FAIL=1

step "Checking cluster and Agent ($NS/$AGENT)"
if kubectl cluster-info >/dev/null 2>&1; then
  ok "Cluster is reachable"
else
  fail "Cannot reach cluster via kubectl"
  FAIL=1
fi

READY="$(agent_ready_status || true)"
if [[ "$READY" == "True" ]]; then
  ok "Agent $NS/$AGENT is Ready=True"
else
  fail "Agent $NS/$AGENT is not Ready (status='${READY:-missing}'). Ensure my-first-agent is Ready before recording."
  FAIL=1
fi

if kubectl get svc "$CONTROLLER_SVC" -n "$NS" >/dev/null 2>&1; then
  ok "Service $NS/$CONTROLLER_SVC exists"
else
  fail "Service $NS/$CONTROLLER_SVC not found"
  FAIL=1
fi

step "Checking controller gRPC port-forward ($CONTROLLER_ADDR)"
if SERVICES="$(grpc_list kagent.api.v1.ScheduledRunService 2>/dev/null)"; then
  if printf '%s\n' "$SERVICES" | grep -q "CreateScheduledRun"; then
    ok "ScheduledRunService reflection reachable at $CONTROLLER_ADDR"
  else
    fail "ScheduledRunService responded without CreateScheduledRun"
    FAIL=1
  fi
else
  fail "Cannot reach $CONTROLLER_ADDR. Start in Terminal 1: kubectl port-forward -n $NS svc/$CONTROLLER_SVC 8083:8083"
  FAIL=1
fi

step "Checking for leftover lab schedules"
if [[ $FAIL -eq 0 ]]; then
  EXISTING="$(grpc_call kagent.api.v1.ScheduledRunService/ListScheduledRuns '{}' 2>/dev/null | jq -r --arg name "$SCHEDULE_NAME" '[.scheduledRuns[]? | select((.config.name // .name) == $name)] | length' 2>/dev/null || echo 0)"
  if [[ "$EXISTING" -gt 0 ]]; then
    warn "Found $EXISTING existing schedule(s) named '$SCHEDULE_NAME'. Run ./reset.sh before recording."
  else
    ok "No leftover '$SCHEDULE_NAME' schedules"
  fi
fi

if [[ $FAIL -ne 0 ]]; then
  fail "Preflight failed."
  exit 1
fi
ok "Preflight passed."
