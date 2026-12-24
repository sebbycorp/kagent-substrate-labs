#!/usr/bin/env bash
# Print the RemoteMCPServer catalog and highlight the two tools bound in Lesson 8.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

need_cmd kubectl

step "RemoteMCPServer status ($NS)"
kubectl get remotemcpserver -n "$NS"

step "Discovered tools on $MCP_SERVER"
tools="$(kubectl get remotemcpserver "$MCP_SERVER" -n "$NS" \
  -o jsonpath='{range .status.discoveredTools[*]}{.name}{"\n"}{end}')"

if [[ -z "$tools" ]]; then
  die "No discovered tools on $MCP_SERVER. Describe the RemoteMCPServer and check the tools Service."
fi

while IFS= read -r t; do
  [[ -z "$t" ]] && continue
  if [[ "$t" == "k8s_get_resources" || "$t" == "k8s_get_pod_logs" ]]; then
    printf "  %s* %s%s  (bound in Lesson 8)\n" "$C_GREEN" "$t" "$C_RESET"
  else
    printf "    %s\n" "$t"
  fi
done <<< "$tools"
