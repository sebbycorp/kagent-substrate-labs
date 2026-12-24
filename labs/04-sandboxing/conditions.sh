#!/usr/bin/env bash
# Lesson 4, demo 2: print the Agent conditions, and point at EgressPoliciesApplied.
# Read-only.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Conditions on agent/$AGENT"
cmd 'kubectl get agent my-first-agent -n kagent \'
printf '    %s\n' "-o jsonpath='{range .status.conditions[*]}{.type}{\"=\"}{.status}{\"  \"}{.reason}{\": \"}{.message}{\"\\n\"}{end}'"
kubectl get agent "$AGENT" -n "$NS" \
  -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}'

epa=$(kubectl get agent "$AGENT" -n "$NS" \
  -o jsonpath='{range .status.conditions[?(@.type=="EgressPoliciesApplied")]}{.status}{" "}{.reason}{end}' 2>/dev/null)
echo
case "$epa" in
  "True Applied") ok "EgressPoliciesApplied=True Applied. This lab selects no extra EgressPolicy." ;;
  "") warn "EgressPoliciesApplied is not on the Agent yet." ;;
  *) warn "EgressPoliciesApplied=$epa. See troubleshooting.md." ;;
esac
say "  ${C_DIM}Ready does not vouch for EgressPoliciesApplied. Read it on its own.${C_OFF}"
