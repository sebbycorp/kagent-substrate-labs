#!/usr/bin/env bash
# Start the controller port-forward bound to localhost (127.0.0.1) only.
# Keep this running in Ghostty pane 1 during the Lesson 16 demos.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Port-forward svc/$CONTROLLER_SVC on $CONTROLLER_HOST:$CONTROLLER_PORT"
warn "Default auth mode is insecure — binding to $CONTROLLER_HOST only (never expose 8083)."
cmd "kubectl port-forward -n $NS svc/$CONTROLLER_SVC ${CONTROLLER_PORT}:${CONTROLLER_PORT} --address $CONTROLLER_HOST"
exec kubectl port-forward -n "$NS" "svc/$CONTROLLER_SVC" "${CONTROLLER_PORT}:${CONTROLLER_PORT}" --address "$CONTROLLER_HOST"
