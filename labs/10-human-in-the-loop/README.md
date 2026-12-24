# Lab 10: human in the loop

Create an Agent whose cluster tool call needs approval, then approve one call and reject another in the kagent UI.

## Prerequisites

Lab 8's `kagent-tool-server` and `my-first-harness`. Lab 8's `cluster-reader` stays untouched as your unapproved agent. The approval buttons live in the kagent UI; `kagent agent invoke` does not show Approve and Reject.

From this folder:

```bash
./preflight.sh
```

## Steps

### 1. Apply the approved agent

```bash
cat agenttemplate.yaml
kubectl apply -f agenttemplate.yaml
kubectl apply -f agent.yaml
kubectl wait agent/cluster-reader-approved -n kagent --for=condition=Ready --timeout=5m
./approval-check.sh
```

`./approval-check.sh` prints the `requireApproval` MCP binding from `agenttemplate/cluster-reader-approved`, plus the Agent's revisions and `Ready` status.

### 2. Approve and reject in the UI

```bash
kagent dashboard
```

Open the agent `cluster-reader-approved` and start a new chat.

1. Ask: `Which pods are running in the kagent namespace?`
2. The chat should pause and ask permission to run `k8s_get_resources`. Click **Approve**. The reply should list pods.
3. Ask the same question again. Click **Reject** and send a short reason. The agent should continue without that tool result.

Press `Ctrl-C` in the terminal to stop the dashboard port-forward when you are done.

## Verify

```bash
./verify.sh
```

It checks `requireApproval=true` on `kagent-tool-server` and `Ready=True`, and prints the UI checklist. If the approval prompt never appears, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
```

This deletes `agent/cluster-reader-approved` and `agenttemplate/cluster-reader-approved` and leaves Lab 8's resources intact. `./reset.sh --check` only shows the state.

Next: [Lab 11. Long-term memory](../11-memory/)
