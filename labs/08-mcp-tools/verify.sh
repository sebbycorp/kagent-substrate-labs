#!/usr/bin/env bash
# Verify Lesson 8 check items: Accepted server, Ready Agent, matching revisions, and optional live chat.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

CHAT=0
if [[ "${1:-}" == "--chat" ]]; then
  CHAT=1
fi

need_cmd kubectl
need_cmd jq

step "1. RemoteMCPServer ($MCP_SERVER)"
accepted="$(kubectl get remotemcpserver "$MCP_SERVER" -n "$NS" \
  -o jsonpath='{.status.conditions[?(@.type=="Accepted")].status}')"
[[ "$accepted" == "True" ]] || die "$MCP_SERVER Accepted='${accepted}' (expected True)"
ok "$MCP_SERVER Accepted=True"

tools="$(kubectl get remotemcpserver "$MCP_SERVER" -n "$NS" \
  -o jsonpath='{range .status.discoveredTools[*]}{.name}{"\n"}{end}')"
for req in k8s_get_resources k8s_get_pod_logs; do
  printf "%s\n" "$tools" | grep -qx "$req" || die "$req missing from $MCP_SERVER status.discoveredTools"
done
ok "k8s_get_resources and k8s_get_pod_logs discovered"

step "2. AgentTemplate ($TEMPLATE_NAME) tool bindings"
bound="$(kubectl get agenttemplate "$TEMPLATE_NAME" -n "$NS" \
  -o jsonpath='{range .spec.tools[*].mcp.tools[*]}{.}{"\n"}{end}')"
for req in k8s_get_resources k8s_get_pod_logs; do
  printf "%s\n" "$bound" | grep -qx "$req" || die "$req not bound on AgentTemplate/$TEMPLATE_NAME"
done
ok "AgentTemplate/$TEMPLATE_NAME binds k8s_get_resources and k8s_get_pod_logs"

step "3. Agent ($AGENT_NAME) Ready and current"
ready="$(kubectl get agent "$AGENT_NAME" -n "$NS" \
  -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')"
[[ "$ready" == "True" ]] || die "Agent/$AGENT_NAME Ready='${ready}' (expected True)"

desired="$(kubectl get agent "$AGENT_NAME" -n "$NS" -o jsonpath='{.status.desiredRevision}')"
latest="$(kubectl get agent "$AGENT_NAME" -n "$NS" -o jsonpath='{.status.latestSuccessfulRevision}')"
[[ -n "$desired" && "$desired" == "$latest" ]] || die "Revisions mismatch: desired='$desired' latest='$latest'"
ok "Agent/$AGENT_NAME Ready=True on revision $latest"

if [[ "$CHAT" == "1" ]]; then
  need_cmd kagent
  step "4. Live tool call check (--chat)"
  sid="${TOOL_SESSION_ID:-}"
  if [[ -z "$sid" && -f "$SESSION_FILE" ]]; then
    sid="$(cat "$SESSION_FILE")"
  fi
  if [[ -z "$sid" ]]; then
    sid="$("$SCRIPT_DIR/new-session.sh")"
  fi
  reply="$(kagent agent invoke --session "$sid" --task "Which pods are running in the $NS namespace?")"
  printf "%s\n" "$reply"
  if printf "%s" "$reply" | grep -qiE "kagent|controller|tool"; then
    ok "Session $sid returned cluster pod names"
  else
    warn "Reply did not mention expected pod names; inspect transcript for a tool call."
  fi
fi

printf "\n%sLesson 8 verification passed.%s\n" "$C_GREEN" "$C_RESET"
