#!/usr/bin/env bash
# Verify prerequisites before recording Lesson 8 (08-mcp-tools).
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

step "Checking CLI tools"
for cmd in kubectl kagent jq; do
  need_cmd "$cmd"
  ok "$cmd found"
done

step "Checking cluster & namespace ($NS)"
kubectl get namespace "$NS" >/dev/null 2>&1 || die "Namespace '$NS' not reachable. Check your kubeconfig."
ok "namespace $NS reachable"

step "Checking prerequisites from Lesson 1"
kubectl get harness "$HARNESS_NAME" -n "$NS" >/dev/null 2>&1 \
  || die "Harness '$HARNESS_NAME' not found in '$NS'. Complete Lesson 1 first."
ok "Harness $HARNESS_NAME exists"

kubectl get modelconfig "$MODEL_CONFIG" -n "$NS" >/dev/null 2>&1 \
  || die "ModelConfig '$MODEL_CONFIG' not found in '$NS'."
ok "ModelConfig $MODEL_CONFIG exists"

step "Checking built-in RemoteMCPServer ($MCP_SERVER)"
kubectl get remotemcpserver "$MCP_SERVER" -n "$NS" >/dev/null 2>&1 \
  || die "RemoteMCPServer '$MCP_SERVER' not found in '$NS'. Reinstall with kagent-tools.enabled=true."

accepted="$(kubectl get remotemcpserver "$MCP_SERVER" -n "$NS" \
  -o jsonpath='{.status.conditions[?(@.type=="Accepted")].status}' 2>/dev/null || true)"
if [[ "$accepted" != "True" ]]; then
  die "RemoteMCPServer '$MCP_SERVER' Accepted condition is '${accepted:-missing}' (expected True)."
fi
ok "$MCP_SERVER Accepted=True"

tools="$(kubectl get remotemcpserver "$MCP_SERVER" -n "$NS" \
  -o jsonpath='{range .status.discoveredTools[*]}{.name}{"\n"}{end}')"

for req in k8s_get_resources k8s_get_pod_logs; do
  if ! printf "%s\n" "$tools" | grep -qx "$req"; then
    die "Tool '$req' not found in $MCP_SERVER status.discoveredTools."
  fi
  ok "discovered tool: $req"
done

if kubectl get agent "$AGENT_NAME" -n "$NS" >/dev/null 2>&1; then
  warn "Agent '$AGENT_NAME' already exists in '$NS'. Run ./reset.sh before recording a fresh take."
fi

printf "\n%sPreflight passed.%s\n" "$C_GREEN" "$C_RESET"
