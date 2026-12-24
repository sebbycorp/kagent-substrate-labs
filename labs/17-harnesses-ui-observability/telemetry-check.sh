#!/usr/bin/env bash
# Lesson 17 Demo 1: Read-only check of OTLP telemetry settings on the kagent controller.
# Demonstrates why traces, logs, and metrics stay off until both controller and runtime
# endpoints are explicitly configured.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Checking OTLP telemetry env vars on kagent controller (read-only)"
if dep_json=$(kubectl get deploy -n "$NS" -l app.kubernetes.io/name=kagent -o json 2>/dev/null) \
   && [[ $(printf '%s' "$dep_json" | jq '.items | length') -gt 0 ]]; then
  otlp=$(printf '%s' "$dep_json" | jq -r '
    .items[].spec.template.spec.containers[].env[]? |
    select(.name | test("OTEL|OTLP|TELEMETRY"; "i")) |
    "  \(.name)=\(.value // "<from-ref>")"
  ')
  if [[ -n "$otlp" ]]; then
    warn "OTLP/telemetry env vars found on controller:"
    say "$otlp"
  else
    ok "No OTLP endpoint configured on controller (telemetry is OFF by default)."
  fi
else
  warn "Could not inspect controller deployment via label app.kubernetes.io/name=kagent."
  say "  Reminder: telemetry stays off until BOTH config.telemetry and config.runtimeDefaults.telemetry set an OTLP endpoint."
fi

step "Key telemetry rules"
say "  1. Neither kagent nor Agent Substrate exports telemetry by default."
say "  2. Controller settings do NOT propagate to runtimes — set both:"
say "     - config.telemetry"
say "     - config.runtimeDefaults.telemetry"
say "  3. On the kagent runtime, prompts and replies go on spans."
