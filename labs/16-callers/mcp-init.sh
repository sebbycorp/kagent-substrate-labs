#!/usr/bin/env bash
# Send an MCP Streamable HTTP initialize call to the kagent controller at /mcp.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

URL="${BASE_URL}/mcp"
PAYLOAD='{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"0"}}}'

step "POST MCP initialize to /mcp"
cmd "curl -s -X POST $URL -H 'Content-Type: application/json' -H 'Accept: application/json, text/event-stream' -d '...'"

body=$(curl -sS --max-time 15 -X POST "$URL" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d "$PAYLOAD" 2>&1)
rc=$?
if [[ $rc -ne 0 || -z "$body" ]]; then
  fail "MCP initialize failed. Check ./port-forward.sh and the Accept header."
  [[ -n "$body" ]] && say "  $body"
  exit 1
fi

printf '%s\n' "$body" > .last-mcp.txt
say "$body"

json=$(extract_sse_or_json "$body")
if printf '%s' "$json" | jq -e '.result.protocolVersion or .result.serverInfo' >/dev/null 2>&1; then
  proto=$(printf '%s' "$json" | jq -r '.result.protocolVersion // "unknown"')
  srv=$(printf '%s' "$json" | jq -r '.result.serverInfo.name // "kagent"')
  ok "MCP initialize succeeded (server=$srv, protocolVersion=$proto)"
else
  fail "MCP response did not contain an initialize result"
  exit 1
fi
