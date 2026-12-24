#!/usr/bin/env bash
# Shared helpers for the Lesson 16 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

NS="${NS:-kagent}"
AGENT="${AGENT:-my-first-agent}"
CONTROLLER_SVC="${CONTROLLER_SVC:-kagent-controller}"
CONTROLLER_HOST="${CONTROLLER_HOST:-127.0.0.1}"
CONTROLLER_PORT="${CONTROLLER_PORT:-8083}"
BASE_URL="http://${CONTROLLER_HOST}:${CONTROLLER_PORT}"

if [[ -t 1 && -z "${DEMO_PLAIN:-}" ]]; then
  C_PURPLE=$'\033[38;5;99m'; C_GREEN=$'\033[38;5;35m'; C_RED=$'\033[38;5;167m'
  C_DIM=$'\033[2m'; C_BOLD=$'\033[1m'; C_OFF=$'\033[0m'
else
  C_PURPLE=''; C_GREEN=''; C_RED=''; C_DIM=''; C_BOLD=''; C_OFF=''
fi

say()  { printf '%s\n' "$*"; }
step() { printf '\n%s▸ %s%s\n' "$C_PURPLE$C_BOLD" "$*" "$C_OFF"; }
ok()   { printf '  %s✓%s %s\n' "$C_GREEN" "$C_OFF" "$*"; }
warn() { printf '  %s!%s %s\n' "$C_RED" "$C_OFF" "$*"; }
fail() { printf '  %s✗%s %s\n' "$C_RED" "$C_OFF" "$*"; }
cmd()  { printf '%s$%s %s\n' "$C_PURPLE" "$C_OFF" "$*"; }

# Print a command, then run it, so the viewer sees exactly what ran.
run() { cmd "$*"; "$@"; }

need() {
  local missing=0 t
  for t in "$@"; do
    if command -v "$t" >/dev/null 2>&1; then ok "$t found"; else fail "$t is not on PATH"; missing=1; fi
  done
  return $missing
}

agent_ready() {
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

port_forward_reachable() {
  curl -sf --max-time 2 "${BASE_URL}/agents/${NS}/${AGENT}/.well-known/agent-card.json" >/dev/null 2>&1
}

# Extract JSON payload from either a plain JSON response or an SSE data: line.
extract_sse_or_json() {
  local raw="$1"
  if printf '%s\n' "$raw" | grep -q '^data:'; then
    printf '%s\n' "$raw" | sed -n 's/^data:[[:space:]]*//p' | head -n 1
  else
    printf '%s\n' "$raw"
  fi
}
