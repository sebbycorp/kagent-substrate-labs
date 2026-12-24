#!/usr/bin/env bash
# Shared helpers for the Lesson 9 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

NS="${NS:-kagent}"
HARNESS="my-first-harness"
COORDINATOR="incident-coordinator"
RESEARCHER="incident-researcher"
REVIEWER="incident-reviewer"
SESSIONS_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/.sessions-created"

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

conditions() {
  kubectl get agent "$COORDINATOR" -n "$NS" \
    -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}'
}

condition() { # condition TYPE FIELD (status, reason, or message)
  kubectl get agent "$COORDINATOR" -n "$NS" \
    -o jsonpath="{range .status.conditions[?(@.type==\"$1\")]}{.$2}{end}" 2>/dev/null
}

ready_status() { condition Ready status; }

record_session() {
  local sid="$1"
  [[ -n "$sid" ]] || return 0
  touch "$SESSIONS_FILE"
  grep -Fxq "$sid" "$SESSIONS_FILE" 2>/dev/null || printf '%s\n' "$sid" >> "$SESSIONS_FILE"
}
