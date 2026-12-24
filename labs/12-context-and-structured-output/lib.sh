#!/usr/bin/env bash
# Shared helpers for the Lesson 12 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

NS="${NS:-kagent}"
AGENT="structured-answer"
TEMPLATE="structured-answer"
HARNESS="my-first-harness"
MODEL_CONFIG="default-model-config"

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
compatible_status() { condition Compatible status; }

desired_rev() { kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{.status.desiredRevision}' 2>/dev/null; }
ready_rev()   { kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{.status.latestSuccessfulRevision}' 2>/dev/null; }

revisions() {
  printf 'desired=%s\nready=%s\n' "$(desired_rev)" "$(ready_rev)"
}

# Validate a JSON reply against the Lesson 12 schema:
# object with integer .answer, non-empty string .explanation, and no other keys.
# Optional $2: expected integer answer (e.g. 42).
validate_json_reply() {
  local raw="$1" expected="${2:-}"
  if ! printf '%s' "$raw" | jq -e 'type == "object"' >/dev/null 2>&1; then
    fail "reply did not parse as a JSON object"
    return 1
  fi
  local rc=0
  if printf '%s' "$raw" | jq -e '(.answer | type == "number") and (.answer == (.answer | floor))' >/dev/null 2>&1; then
    local ans
    ans=$(printf '%s' "$raw" | jq -r '.answer')
    if [[ -n "$expected" && "$ans" != "$expected" ]]; then
      fail "answer is $ans, expected $expected"; rc=1
    else
      ok "answer is integer ($ans)"
    fi
  else
    fail "answer is missing or not an integer"; rc=1
  fi

  if printf '%s' "$raw" | jq -e '(.explanation | type == "string") and (.explanation | length > 0)' >/dev/null 2>&1; then
    ok "explanation is a non-empty string"
  else
    fail "explanation is missing or not a non-empty string"; rc=1
  fi

  local extras
  extras=$(printf '%s' "$raw" | jq -r 'keys - ["answer", "explanation"] | join(", ")')
  if [[ -z "$extras" ]]; then
    ok "no extra properties (additionalProperties: false)"
  else
    fail "unexpected extra properties: $extras"; rc=1
  fi
  return $rc
}
