#!/usr/bin/env bash
# Lesson 17 reset. Stops any leftover kagent dashboard port-forward between takes.
# Does NOT modify my-first-harness or my-first-agent (Lesson 17 is read-only on the Harness).
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Stopping any running kagent dashboard process"
if command -v pkill >/dev/null 2>&1 && pkill -f "kagent dashboard" 2>/dev/null; then
  ok "stopped background kagent dashboard"
else
  ok "no running kagent dashboard process found"
fi

step "Confirming course resources are untouched"
if kubectl get harness "$HARNESS" -n "$NS" >/dev/null 2>&1; then
  ok "harness/$HARNESS still present (not modified)"
else
  warn "harness/$HARNESS not found in namespace $NS"
fi

if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  ok "agent/$AGENT still present"
else
  warn "agent/$AGENT not found in namespace $NS"
fi

ok "Reset complete."
