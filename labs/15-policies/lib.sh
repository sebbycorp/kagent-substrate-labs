#!/usr/bin/env bash
# Shared helpers for the Lesson 15 (policies) demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).
# Nothing here prints Secrets, API keys, or tokens.

NS="${NS:-kagent}"
AGENT="github-reader"
TEMPLATE="github-reader"
POLICY="github-api"
MISSING_POLICY="github-api-missing"
HARNESS="my-first-harness"
ORIGIN="https://api.github.com"
EGRESS_NS="${EGRESS_NS:-ate-system}"
EGRESS_DEPLOY="${EGRESS_DEPLOY:-atenet-egress}"
EGRESS_CONTAINER="${EGRESS_CONTAINER:-agentgateway}"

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

# cond <agent> <type>: "status reason", e.g. "True Applied". Empty if the condition is absent.
cond() {
  kubectl get agent "$1" -n "$NS" \
    -o jsonpath="{range .status.conditions[?(@.type==\"$2\")]}{.status} {.reason}{end}" 2>/dev/null
}
ready_status() { cond "$1" Ready | awk '{print $1}'; }
epa()          { cond "$1" EgressPoliciesApplied; }

agent_refs() {
  kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{range .spec.egressPolicyRefs[*]}{.name}{"\n"}{end}' 2>/dev/null | paste -sd' ' - | sed -e 's/[[:space:]]*$//'
}

policy_origins() {
  kubectl get egresspolicy "$POLICY" -n "$NS" -o jsonpath='{range .spec.destinations[*]}{.origin}{"\n"}{end}' 2>/dev/null | paste -sd' ' - | sed -e 's/[[:space:]]*$//'
}

# Print every condition on an Agent, the way the lab jsonpath does.
print_conditions() {
  local a="${1:-$AGENT}"
  kubectl get agent "$a" -n "$NS" \
    -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}' 2>/dev/null \
    | sed 's/^/  /'
}

# Wait up to N seconds for EgressPoliciesApplied on the Agent to equal "<status> <reason>".
wait_epa() {
  local want="$1" secs="${2:-60}" i
  for ((i = 0; i < secs; i++)); do
    [[ "$(epa "$AGENT")" == "$want" ]] && return 0
    sleep 1
  done
  [[ "$(epa "$AGENT")" == "$want" ]]
}

# Explain a False EgressPoliciesApplied, using the reasons from troubleshooting.md.
explain_epa() {
  case "$1" in
    "True Applied") ok "EgressPoliciesApplied=True Applied. Every selected policy was admitted." ;;
    "False EgressPolicyNotFound") warn "False EgressPolicyNotFound: the Agent names a policy that is missing. Apply $POLICY in $NS." ;;
    "False InvalidEgressPolicy") warn "False InvalidEgressPolicy: the origin or a credential reference is invalid. Use $ORIGIN with no path." ;;
    "False EgressGrantConflict") warn "False EgressGrantConflict: the new grant conflicts with one already admitted." ;;
    "") warn "EgressPoliciesApplied is not on the Agent yet. Give it a few seconds and read it again." ;;
    *) warn "EgressPoliciesApplied=$1. See troubleshooting.md." ;;
  esac
}
