# Lab 8: MCP tools

Bind two read-only cluster tools from the built-in kagent MCP server to a new Agent, then ask that Agent about the pods and logs in your cluster.

## Prerequisites

The kagent OSS 1.1.0 cluster, `my-first-harness` from Lab 1, and the default `kagent-tool-server` (installed when `kagent-tools.enabled=true`). This lab creates its own `cluster-reader` AgentTemplate and Agent, and leaves `my-first-agent` from Labs 1 and 2 untouched.

From this folder:

```bash
./preflight.sh
```

It checks `kubectl`, `kagent`, `jq`, `my-first-harness`, `default-model-config`, `kagent-tool-server` (`ACCEPTED=True`), and both read tools in `status.discoveredTools`. It must end with "Preflight passed."

## Steps

### 1. Inspect the built-in MCP server

```bash
kubectl get remotemcpserver -n kagent
./tools.sh
```

Confirm `kagent-tool-server` shows `ACCEPTED True` and both `k8s_get_resources` and `k8s_get_pod_logs` appear in `status.discoveredTools`.

### 2. Apply `cluster-reader` and wait for Ready

```bash
cat agenttemplate.yaml
cat agent.yaml
kubectl apply -f agenttemplate.yaml
kubectl apply -f agent.yaml
./wait-ready.sh
```

Wait until `Ready: True` and `desiredRevision` matches `latestSuccessfulRevision`.

### 3. Ask the agent about your cluster

```bash
export TOOL_SESSION_ID=$(./new-session.sh)
echo "$TOOL_SESSION_ID"
kagent agent invoke --session "$TOOL_SESSION_ID" \
  --task "Which pods are running in the kagent namespace?"
kagent agent invoke --session "$TOOL_SESSION_ID" \
  --task "Show me the last few log lines from the kagent controller pod."
```

`./new-session.sh` creates a Session for `cluster-reader` and saves its id to `.tool-session-id`.

## Verify

```bash
./verify.sh
./verify.sh --chat
```

The first reply should name real pods running in `kagent`. The second reply should quote recent log lines from the kagent controller pod. If a reply skipped the tool, ask again and name the `kagent` namespace, or create a fresh Session. Other failures are listed in [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
unset TOOL_SESSION_ID
```

This deletes the `cluster-reader` Agent and AgentTemplate and `.tool-session-id`. It leaves `kagent-tool-server`, `my-first-harness`, and `my-first-agent` in place. Leave `cluster-reader` in place if you continue, because Lab 10 compares against it.

Next: [Lab 9. Subagents](../09-subagents/)
