# Lab 16: callers

Call `my-first-agent` from outside the CLI: read its A2A agent card, send it one A2A message, and initialize the kagent MCP server.

## Prerequisites

The kagent OSS 1.1.0 cluster, a Ready `my-first-agent` in namespace `kagent`, `curl`, and `jq`.

From this folder:

```bash
./preflight.sh
```

## Steps

Use two terminals.

### 1. Port-forward the controller

Terminal 1, leave this running:

```bash
kubectl port-forward -n kagent svc/kagent-controller 8083:8083 --address 127.0.0.1
```

`./port-forward.sh` does the same. Keep port `8083` bound to `127.0.0.1`. Do not expose it on a shared network while auth mode is `insecure`.

### 2. Read the agent card and send one A2A message

Terminal 2:

```bash
curl -s localhost:8083/agents/kagent/my-first-agent/.well-known/agent-card.json | jq .

curl -s -X POST localhost:8083/agents/kagent/my-first-agent \
  -H 'Content-Type: application/json' \
  -H 'A2A-Version: 1.0' \
  -d '{
        "jsonrpc": "2.0",
        "id": "request-1",
        "method": "SendMessage",
        "params": {
          "message": {
            "messageId": "course-a2a-1",
            "role": "ROLE_USER",
            "parts": [{"text": "What is 7 times 6? Answer with just the number."}]
          }
        }
      }' | jq .
```

`./agent-card.sh` and `./a2a-send.sh` run these requests and check the results. `./a2a-send.sh --no-version` leaves out `A2A-Version: 1.0`, which returns `this version is not supported`.

### 3. Initialize the MCP server

```bash
curl -s -X POST http://localhost:8083/mcp \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"0"}}}'
```

`./mcp-init.sh` sends the same request.

## Verify

```bash
./verify.sh
```

- Agent card: JSON describing `my-first-agent`.
- A2A reply: contains `42` in the reply artifacts and a `contextId`, which is the Session id.
- MCP initialize: returns an `initialize` JSON-RPC result, often on an SSE `data:` line.

`./verify.sh --card-only` skips the model call. If a request fails, see [troubleshooting.md](troubleshooting.md).

## Reset

```bash
./reset.sh
```

This removes the local scratch files (`.context-id`, `.last-a2a.json`, `.last-mcp.txt`). `./reset.sh --kill-pf` also stops a leftover port-forward. Stop the port-forward in terminal 1 with `Ctrl-C`.

Next: [Lab 17. Harnesses, the UI, and observability](../17-harnesses-ui-observability/)
