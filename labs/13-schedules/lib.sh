#!/usr/bin/env bash
# Shared helpers for Lesson 13 (Schedules) demo scripts.

NS="${NS:-kagent}"
AGENT="${AGENT:-my-first-agent}"
CONTROLLER_SVC="${CONTROLLER_SVC:-kagent-controller}"
CONTROLLER_ADDR="${CONTROLLER_ADDR:-localhost:8083}"
SCHEDULE_NAME="${SCHEDULE_NAME:-Course weekday hello}"
SCHEDULE_CRON="${SCHEDULE_CRON:-0 9 * * 1-5}"
SCHEDULE_TZ="${SCHEDULE_TZ:-America/Toronto}"
SCHEDULE_PROMPT="${SCHEDULE_PROMPT:-Reply with the single word scheduled.}"
EXECUTION_TIMEOUT="${EXECUTION_TIMEOUT:-900s}"
USER_ID="${USER_ID:-}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STATE_SCHEDULE="$SCRIPT_DIR/.schedule-id"
STATE_EXECUTION="$SCRIPT_DIR/.execution-id"
STATE_SESSION="$SCRIPT_DIR/.session-id"

if [[ -t 1 && -z "${DEMO_PLAIN:-}" ]]; then
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_PURPLE=$'\033[35m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_RED=$'\033[31m'
  C_RESET=$'\033[0m'
else
  C_BOLD="" C_DIM="" C_PURPLE="" C_GREEN="" C_YELLOW="" C_RED="" C_RESET=""
fi

step() { printf '\n%s==> %s%s\n' "$C_BOLD$C_PURPLE" "$*" "$C_RESET" >&2; }
ok()   { printf '  %s[ok]%s %s\n' "$C_GREEN" "$C_RESET" "$*" >&2; }
warn() { printf '  %s[warn]%s %s\n' "$C_YELLOW" "$C_RESET" "$*" >&2; }
fail() { printf '  %s[fail]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; }
say()  { printf '%s\n' "$*" >&2; }

need() {
  local missing=0 cmd
  for cmd in "$@"; do
    if command -v "$cmd" >/dev/null 2>&1; then
      ok "$cmd found ($(command -v "$cmd"))"
    else
      fail "$cmd is not on PATH"
      missing=1
    fi
  done
  return $missing
}

run_cmd() {
  printf '%s$ %s%s\n' "$C_DIM" "$*" "$C_RESET" >&2
  "$@"
}

grpc_call() {
  local method="$1"
  local payload="${2:-{\}}"
  local -a args=(-plaintext)
  if [[ -n "$USER_ID" ]]; then
    args+=(-H "X-User-Id: $USER_ID")
  fi
  args+=(-d "$payload" "$CONTROLLER_ADDR" "$method")
  grpcurl "${args[@]}"
}

grpc_list() {
  local target="${1:-}"
  local -a args=(-plaintext)
  if [[ -n "$USER_ID" ]]; then
    args+=(-H "X-User-Id: $USER_ID")
  fi
  args+=("$CONTROLLER_ADDR" list)
  if [[ -n "$target" ]]; then
    args+=("$target")
  fi
  grpcurl "${args[@]}"
}

agent_ready_status() {
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

read_state() {
  local file="$1"
  if [[ -f "$file" ]]; then
    tr -d '[:space:]' < "$file"
  fi
}
