#!/usr/bin/env bash
# Lesson 10 rehearsal runner. Pauses for Enter between steps (--auto skips pauses).
# Pass --dashboard to launch `kagent dashboard` at the end.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

AUTO=0
DASH=0
for arg in "$@"; do
  case "$arg" in
    --auto) AUTO=1 ;;
    --dashboard) DASH=1 ;;
  esac
done

pause() {
  if [[ $AUTO -eq 0 ]]; then
    printf '%s[Enter to continue]%s ' "$C_DIM" "$C_RESET"
    read -r _
  fi
}

step "Demo 1 · Inspect and apply cluster-reader-approved"
run_cmd cat agenttemplate.yaml
pause
run_cmd kubectl apply -f agenttemplate.yaml
run_cmd kubectl apply -f agent.yaml
run_cmd kubectl wait "agent/$AGENT" -n "$NS" --for=condition=Ready --timeout=5m
./approval-check.sh
pause

step "Demo 2 · Approve and reject in the kagent UI"
say "  In the browser (kagent dashboard):"
say "  1. Open $AGENT -> New chat"
say "  2. Ask: Which pods are running in the kagent namespace?"
say "  3. Click Approve -> pod list returns"
say "  4. Ask again -> Click Reject with a short reason -> continues without tool result"

if [[ $DASH -eq 1 ]]; then
  run_cmd kagent dashboard
else
  say "  (Run 'kagent dashboard' now, or re-run with --dashboard.)"
fi
