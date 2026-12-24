#!/usr/bin/env bash
# Demo 1 (part 2): apply the new AgentTemplate, verify old revision, upgrade Session, verify history.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid="$(load_session_id)"
if [[ -z "$sid" ]]; then
  fail "No UPGRADE_SESSION_ID found. Run ./create-and-seed.sh first (or export UPGRADE_SESSION_ID)."
  exit 1
fi

step "Apply updated agenttemplate.yaml and wait for $AGENT Ready"
run kubectl apply -f agenttemplate.yaml
run kubectl wait "agent/$AGENT" -n "$NS" --for=condition=Ready --timeout=5m
ok "revisions: desired=$(desired_rev "$AGENT") latest=$(latest_rev "$AGENT")"

step "Ask the old Session BEFORE upgrade (still on earlier revision)"
run kagent agent invoke --session "$sid" --task "What is the course word?"

step "Upgrade the idle Session to the newer revision"
run kagent agent session upgrade "$sid"

step "Ask the upgraded Session AFTER upgrade (history stays)"
run kagent agent invoke --session "$sid" --task "What is the course word?"
