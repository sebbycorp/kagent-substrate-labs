#!/usr/bin/env bash
# Send one A2A JSON-RPC SendMessage request to my-first-agent.
#
#   ./a2a-send.sh                          default prompt: "What is 7 times 6? Answer with just the number."
#   ./a2a-send.sh "Your prompt here"       custom prompt
#   ./a2a-send.sh --no-version             omit A2A-Version: 1.0 (troubleshooting demo)
#   CONTEXT_ID=<id> ./a2a-send.sh "..."    continue an existing Session
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

SEND_VERSION=1
PROMPT="What is 7 times 6? Answer with just the number."
CTX="${CONTEXT_ID:-}"

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-version) SEND_VERSION=0; shift ;;
    --context-id) CTX="$2"; shift 2 ;;
    *) PROMPT="$1"; shift ;;
  esac
done

URL="${BASE_URL}/agents/${NS}/${AGENT}"
MSG_ID="course-a2a-$(date +%s)"

if [[ -n "$CTX" ]]; then
  PAYLOAD=$(jq -n --arg mid "$MSG_ID" --arg text "$PROMPT" --arg ctx "$CTX" '{
    jsonrpc: "2.0",
    id: "request-1",
    method: "SendMessage",
    params: {
      message: {
        messageId: $mid,
        contextId: $ctx,
        role: "ROLE_USER",
        parts: [{text: $text}]
      }
    }
  }')
else
  PAYLOAD=$(jq -n --arg mid "$MSG_ID" --arg text "$PROMPT" '{
    jsonrpc: "2.0",
    id: "request-1",
    method: "SendMessage",
    params: {
      message: {
        messageId: $mid,
        role: "ROLE_USER",
        parts: [{text: $text}]
      }
    }
  }')
fi

step "POST A2A SendMessage"
if [[ $SEND_VERSION -eq 1 ]]; then
  cmd "curl -s -X POST $URL -H 'Content-Type: application/json' -H 'A2A-Version: 1.0' -d '...'"
  body=$(curl -sS --max-time 60 -X POST "$URL" \
    -H 'Content-Type: application/json' \
    -H 'A2A-Version: 1.0' \
    -d "$PAYLOAD" 2>&1)
else
  warn "Omitting A2A-Version: 1.0 header on purpose (expect version error)"
  cmd "curl -s -X POST $URL -H 'Content-Type: application/json' -d '...'"
  body=$(curl -sS --max-time 60 -X POST "$URL" \
    -H 'Content-Type: application/json' \
    -d "$PAYLOAD" 2>&1)
fi

rc=$?
if [[ $rc -ne 0 || -z "$body" ]]; then
  fail "A2A POST failed. Is ./port-forward.sh running?"
  [[ -n "$body" ]] && say "  $body"
  exit 1
fi

printf '%s\n' "$body" > .last-a2a.json

if printf '%s' "$body" | jq -e . >/dev/null 2>&1; then
  printf '%s\n' "$body" | jq .
else
  say "$body"
fi

if [[ $SEND_VERSION -eq 0 ]]; then
  if printf '%s' "$body" | grep -qi 'version.*not supported\|A2A-Version'; then
    ok "Got expected version error when A2A-Version: 1.0 was omitted"
    exit 0
  else
    warn "Did not see the expected version error"
    exit 1
  fi
fi

if printf '%s' "$body" | jq -e '.error' >/dev/null 2>&1; then
  fail "A2A returned JSON-RPC error: $(printf '%s' "$body" | jq -r '.error.message // .error')"
  exit 1
fi

ctx_out=$(printf '%s' "$body" | jq -r '.result.contextId // .result.status.message.contextId // .result.history[0].contextId // empty')
if [[ -n "$ctx_out" ]]; then
  printf '%s\n' "$ctx_out" > .context-id
  ok "Session contextId: $ctx_out (saved to .context-id)"
else
  warn "No contextId found in reply"
fi

reply_text=$(printf '%s' "$body" | jq -r '[.. | objects | .text? // empty] | join(" ")' 2>/dev/null)
if [[ -n "$reply_text" ]]; then
  ok "Reply text: $reply_text"
fi
