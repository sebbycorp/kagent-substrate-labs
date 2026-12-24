#!/usr/bin/env bash
# Hands-off run of the whole Lesson 16 lab, for rehearsal or a screen capture
# fallback. For the live recording, use two Ghostty panes (see README.md).
#
#   ./demo.sh            run every step, pausing for Enter between steps
#   ./demo.sh --auto     run every step without pausing
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

auto=0
for a in "$@"; do [[ "$a" == "--auto" ]] && auto=1; done
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s' "$C_DIM" "$C_OFF"; read -r _; }

PF_PID=""
cleanup() {
  if [[ -n "$PF_PID" ]]; then
    kill "$PF_PID" >/dev/null 2>&1 || true
    wait "$PF_PID" >/dev/null 2>&1 || true
  fi
}
trap cleanup EXIT

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Demo 1 · Port-forward controller on localhost:$CONTROLLER_PORT"
if port_forward_reachable; then
  ok "port-forward already active at $BASE_URL"
else
  cmd "kubectl port-forward -n $NS svc/$CONTROLLER_SVC ${CONTROLLER_PORT}:${CONTROLLER_PORT} --address $CONTROLLER_HOST &"
  kubectl port-forward -n "$NS" "svc/$CONTROLLER_SVC" "${CONTROLLER_PORT}:${CONTROLLER_PORT}" --address "$CONTROLLER_HOST" >/tmp/l16-pf.log 2>&1 &
  PF_PID=$!
  for _ in $(seq 1 20); do
    if port_forward_reachable; then break; fi
    sleep 0.5
  done
  if port_forward_reachable; then
    ok "port-forward listening at $BASE_URL (pid $PF_PID)"
  else
    fail "port-forward did not become ready. See /tmp/l16-pf.log"; exit 1
  fi
fi
pause

step "Demo 1b · Read the A2A Agent card"
./agent-card.sh || exit 1
pause

step "Demo 1c · Send one A2A SendMessage (7 x 6)"
./a2a-send.sh || exit 1
pause

step "Demo 2 · Initialize the kagent MCP server (/mcp)"
./mcp-init.sh || exit 1
pause

step "Verify all Lesson 16 checks"
./verify.sh
