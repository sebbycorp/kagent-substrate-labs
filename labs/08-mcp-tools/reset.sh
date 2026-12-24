#!/usr/bin/env bash
# Reset Lesson 8 resources so you can record a clean retake.
# Leaves kagent-tool-server, my-first-harness, and Lesson 2's my-first-agent untouched.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

need_cmd kubectl

step "Removing Lesson 8 resources in namespace '$NS'"
kubectl delete agent "$AGENT_NAME" -n "$NS" --ignore-not-found
kubectl delete agenttemplate "$TEMPLATE_NAME" -n "$NS" --ignore-not-found
rm -f "$SESSION_FILE"

ok "Removed $AGENT_NAME Agent and AgentTemplate."
ok "Left $MCP_SERVER, $HARNESS_NAME, and Lesson 2's my-first-agent in place."
