#!/usr/bin/env bash
# Fetch and inspect the A2A Agent card for my-first-agent.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

URL="${BASE_URL}/agents/${NS}/${AGENT}/.well-known/agent-card.json"

step "Read A2A Agent card"
cmd "curl -s $URL | jq ."

body=$(curl -sS --max-time 10 "$URL" 2>&1)
rc=$?
if [[ $rc -ne 0 || -z "$body" ]]; then
  fail "Agent card request failed. Is ./port-forward.sh running on ${CONTROLLER_HOST}:${CONTROLLER_PORT}?"
  [[ -n "$body" ]] && say "  $body"
  exit 1
fi

if ! printf '%s' "$body" | jq -e 'type == "object"' >/dev/null 2>&1; then
  fail "Response was not valid JSON:"
  say "$body"
  exit 1
fi

printf '%s\n' "$body" | jq .
name=$(printf '%s' "$body" | jq -r '.name // empty')
if [[ "$name" == *"$AGENT"* ]]; then
  ok "Agent card names '$name'"
else
  fail "Agent card .name is '${name:-missing}', expected '$AGENT'"
  exit 1
fi
