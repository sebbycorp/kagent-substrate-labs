#!/usr/bin/env bash
# Lesson 17 guided live demo runner (Ghostty).
# Set DEMO_AUTO=1 to run non-interactively (skips blocking kagent dashboard).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

pause_step() {
  if [[ "${DEMO_AUTO:-0}" == "1" ]]; then
    return 0
  fi
  printf '\n%s[Enter to continue, Ctrl+C to stop]%s ' "$C_DIM" "$C_RESET"
  read -r _
}

step "Demo 1 · Inspect my-first-harness (read-only)"
./harness-inspect.sh
pause_step

run_cmd kubectl get harness "$HARNESS" -n "$NS" -o yaml
pause_step

step "Demo 1b · Check OTLP telemetry state (read-only)"
./telemetry-check.sh
pause_step

step "Demo 2 · Open kagent dashboard & verify UI Session"
if [[ "${DEMO_AUTO:-0}" == "1" ]]; then
  say "  [DEMO_AUTO=1] Skipping interactive 'kagent dashboard' port-forward."
else
  say "  In another Ghostty tab, run:  kagent dashboard"
  say "  Open http://localhost:$DASHBOARD_PORT -> namespace $NS -> Agents -> $AGENT -> send a message."
  pause_step
fi

./ui-session-check.sh
./verify.sh
