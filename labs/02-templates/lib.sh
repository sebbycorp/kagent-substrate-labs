#!/usr/bin/env bash
# Shared helpers for the Lesson 2 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

NS="${NS:-kagent}"
AGENT="my-first-agent"
TEMPLATE="my-first-template"
HARNESS="my-first-harness"
PROMPTS="course-prompts"
INLINE_AGENT="course-inline-agent"
L1_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../01-declare-the-agent" && pwd)"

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
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}'
}

condition() { # condition TYPE FIELD (status, reason, or message)
  kubectl get agent "$AGENT" -n "$NS" \
    -o jsonpath="{range .status.conditions[?(@.type==\"$1\")]}{.$2}{end}" 2>/dev/null
}

ready_status() { condition Ready status; }

desired_rev() { kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{.status.desiredRevision}' 2>/dev/null; }
ready_rev()   { kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{.status.latestSuccessfulRevision}' 2>/dev/null; }

revisions() {
  printf 'desired=%s\nready=%s\n' "$(desired_rev)" "$(ready_rev)"
}

short() { local s="$1"; [[ -z "$s" ]] && { printf '(none)'; return; }; printf '%s' "${s:0:12}"; }

# Which template is applied: lesson1 | alpha | beta | broken | missing
template_state() {
  local prompt
  prompt=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.systemPrompt}' 2>/dev/null)
  if [[ -z "$prompt" ]]; then echo missing
  elif [[ "$prompt" == *'course-prompts/missing'* ]]; then echo broken
  elif [[ "$prompt" == *'BETA-19'* ]]; then echo beta
  elif [[ "$prompt" == *'ALPHA-19'* ]]; then echo alpha
  else echo lesson1; fi
}
