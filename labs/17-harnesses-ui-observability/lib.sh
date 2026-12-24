#!/usr/bin/env bash
# Shared helpers for Lesson 17 demo scripts.

NS="${NS:-kagent}"
HARNESS="${HARNESS:-my-first-harness}"
AGENT="${AGENT:-my-first-agent}"
WORKER_POOL="${WORKER_POOL:-kagent-default}"
DASHBOARD_PORT="${DASHBOARD_PORT:-8082}"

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

step() { printf '\n%s==> %s%s\n' "$C_BOLD$C_PURPLE" "$*" "$C_RESET"; }
ok()   { printf '  %s[ok]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '  %s[warn]%s %s\n' "$C_YELLOW" "$C_RESET" "$*"; }
fail() { printf '  %s[fail]%s %s\n' "$C_RED" "$C_RESET" "$*"; }
say()  { printf '%s\n' "$*"; }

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
  printf '%s$ %s%s\n' "$C_DIM" "$*" "$C_RESET"
  "$@"
}

agent_ready_status() {
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

harness_json() {
  kubectl get harness "$HARNESS" -n "$NS" -o json 2>/dev/null
}
