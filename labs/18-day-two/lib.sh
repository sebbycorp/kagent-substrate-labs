#!/usr/bin/env bash
# Shared helpers for the Lesson 18 (day-two Sessions) demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).
# Nothing here prints Secrets, API keys, or tokens.

NS="${NS:-kagent}"
AGENT="my-first-agent"
TEMPLATE="my-first-template"
HARNESS="my-first-harness"
POOL="kagent-default"
COURSE_WORD="CEDAR-18"
SESSION_FILE=".upgrade-session-id"

COURSE_AGENTS=(
  my-first-agent
  course-inline-agent
  release-writer
  cluster-reader
  cluster-reader-approved
  incident-coordinator
  memory-agent
  structured-answer
  github-reader
  workspace-agent
)

COURSE_TEMPLATES=(
  my-first-template
  release-writer
  cluster-reader
  cluster-reader-approved
  incident-coordinator
  incident-researcher
  incident-reviewer
  memory-agent
  structured-answer
  github-reader
)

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

exists() { kubectl get "$1" "$2" -n "$NS" >/dev/null 2>&1; }

ready_status() {
  kubectl get agent "${1:-$AGENT}" -n "$NS" \
    -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null
}

desired_rev() {
  kubectl get agent "${1:-$AGENT}" -n "$NS" -o jsonpath='{.status.desiredRevision}' 2>/dev/null
}

latest_rev() {
  kubectl get agent "${1:-$AGENT}" -n "$NS" -o jsonpath='{.status.latestSuccessfulRevision}' 2>/dev/null
}

load_session_id() {
  if [[ -n "${UPGRADE_SESSION_ID:-}" ]]; then
    printf '%s' "$UPGRADE_SESSION_ID"
  elif [[ -f "$SESSION_FILE" ]]; then
    tr -d '[:space:]' < "$SESSION_FILE"
  fi
}

save_session_id() {
  printf '%s\n' "$1" > "$SESSION_FILE"
}
