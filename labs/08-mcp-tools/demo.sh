#!/usr/bin/env bash
# End-to-end rehearsal script for Lesson 8 (08-mcp-tools).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$SCRIPT_DIR"

"$SCRIPT_DIR/preflight.sh"

step "Demo 1 · Inspect kagent-tool-server"
"$SCRIPT_DIR/tools.sh"

step "Demo 2 · Apply cluster-reader template and Agent"
run_cmd kubectl apply -f agenttemplate.yaml
run_cmd kubectl apply -f agent.yaml
"$SCRIPT_DIR/wait-ready.sh"

step "Demo 3 · Create TOOL_SESSION_ID and query the cluster"
TOOL_SESSION_ID="$("$SCRIPT_DIR/new-session.sh")"
export TOOL_SESSION_ID
ok "TOOL_SESSION_ID=$TOOL_SESSION_ID"

run_cmd kagent agent invoke --session "$TOOL_SESSION_ID" \
  --task "Which pods are running in the kagent namespace?"

run_cmd kagent agent invoke --session "$TOOL_SESSION_ID" \
  --task "Show me the last few log lines from the kagent controller pod."

"$SCRIPT_DIR/verify.sh"
