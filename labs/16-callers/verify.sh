#!/usr/bin/env bash
# Check that Lesson 16 passes all three lab checks:
#   1. Agent card names my-first-agent
#   2. A2A SendMessage (7 x 6) returns 42 (with A2A-Version: 1.0)
#   3. MCP initialize on /mcp returns a valid initialize result
#
#   ./verify.sh              run all three checks against localhost:8083
#   ./verify.sh --card-only  skip the LLM call; check card + MCP initialize only
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
CARD_ONLY=0; [[ "${1:-}" == "--card-only" ]] && CARD_ONLY=1

step "1. Agent card check"
card=$(curl -sS --max-time 10 "${BASE_URL}/agents/${NS}/${AGENT}/.well-known/agent-card.json" 2>/dev/null || true)
name=$(printf '%s' "$card" | jq -r '.name // empty' 2>/dev/null || true)
if [[ "$name" == *"$AGENT"* ]]; then
  ok "agent-card.json names '$name'"
else
  fail "agent-card.json check failed (got '${name:-empty}'). Is ./port-forward.sh running?"
  rc=1
fi

if [[ $CARD_ONLY -eq 0 ]]; then
  step "2. A2A SendMessage check (7 x 6 = 42)"
  a2a_body=$(curl -sS --max-time 60 -X POST "${BASE_URL}/agents/${NS}/${AGENT}" \
    -H 'Content-Type: application/json' \
    -H 'A2A-Version: 1.0' \
    -d '{
      "jsonrpc": "2.0",
      "id": "verify-1",
      "method": "SendMessage",
      "params": {
        "message": {
          "messageId": "course-a2a-verify",
          "role": "ROLE_USER",
          "parts": [{"text": "What is 7 times 6? Answer with just the number."}]
        }
      }
    }' 2>/dev/null || true)
  if printf '%s' "$a2a_body" | grep -q '42'; then
    ok "A2A SendMessage reply contains 42"
  else
    fail "A2A SendMessage reply did not contain 42"
    rc=1
  fi
  ctx=$(printf '%s' "$a2a_body" | jq -r '.result.contextId // .result.status.message.contextId // empty' 2>/dev/null || true)
  if [[ -n "$ctx" ]]; then
    ok "A2A reply returned contextId: $ctx"
  else
    warn "A2A reply did not expose a top-level contextId"
  fi
fi

step "3. MCP initialize check (/mcp)"
mcp_raw=$(curl -sS --max-time 15 -X POST "${BASE_URL}/mcp" \
  -H 'Content-Type: application/json' \
  -H 'Accept: application/json, text/event-stream' \
  -d '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"curl","version":"0"}}}' 2>/dev/null || true)
mcp_json=$(extract_sse_or_json "$mcp_raw")
if printf '%s' "$mcp_json" | jq -e '.result.protocolVersion or .result.serverInfo' >/dev/null 2>&1; then
  ok "MCP initialize on /mcp succeeded"
else
  fail "MCP initialize on /mcp failed"
  rc=1
fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 16 checks passed."; else fail "Some checks failed."; fi
exit $rc
