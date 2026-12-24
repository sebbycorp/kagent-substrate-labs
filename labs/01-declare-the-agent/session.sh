#!/usr/bin/env bash
# Create a Session for my-first-agent and save its id to .session-id.
# Then in your shell:  export SESSION_ID=$(cat .session-id)
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if [[ "$(ready_status || true)" != "True" ]]; then
  fail "$AGENT is not Ready yet. Run ./wait-ready.sh first."; exit 1
fi

step "Create a Session"
cmd "kagent agent session create --agent $AGENT -o json | jq -r '.session.id'"
out=$(kagent agent session create --agent "$AGENT" -o json 2>&1) || { fail "$out"; exit 1; }
id=$(printf '%s' "$out" | jq -r '.session.id // empty' 2>/dev/null)
if [[ -z "$id" ]]; then fail "no .session.id in the response:"; printf '%s\n' "$out"; exit 1; fi
printf '%s\n' "$id" > .session-id
ok "Session id: ${C_BOLD}$id${C_OFF}"
say "  ${C_DIM}Now run: export SESSION_ID=$id${C_OFF}"
