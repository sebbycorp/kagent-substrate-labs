#!/usr/bin/env bash
# Reset Lesson 16 local scratch files between retakes.
# Leaves my-first-agent and the cluster untouched.
#
#   ./reset.sh            remove local scratch files (.context-id, .last-a2a.json, .last-mcp.txt)
#   ./reset.sh --check    show local files and whether localhost:8083 is listening
#   ./reset.sh --kill-pf  also stop any local kubectl port-forward on port 8083
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

state() {
  step "Lesson 16 local state"
  for f in .context-id .last-a2a.json .last-mcp.txt; do
    [[ -f "$f" ]] && say "  present: $f" || say "  absent:  $f"
  done
  if port_forward_reachable; then
    say "  port-forward: reachable at $BASE_URL"
  else
    say "  port-forward: not running"
  fi
}

if [[ "${1:-}" == "--check" ]]; then state; exit 0; fi

step "Clean local scratch files"
rm -f .context-id .last-a2a.json .last-mcp.txt
ok "removed .context-id, .last-a2a.json, .last-mcp.txt"

if [[ "${1:-}" == "--kill-pf" ]]; then
  step "Stop local kubectl port-forward on port $CONTROLLER_PORT"
  if pkill -f "kubectl port-forward.*$CONTROLLER_SVC.*$CONTROLLER_PORT" 2>/dev/null; then
    ok "stopped port-forward"
  else
    say "  no matching port-forward process found"
  fi
fi

echo
ok "clean. Ready for a new Lesson 16 take."
say "  ${C_DIM}In your shell, also run: unset CONTEXT_ID; clear${C_OFF}"
