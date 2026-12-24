#!/usr/bin/env bash
# Create MEMORY_SESSION_A on memory-agent and tell it a fact to remember.
# Prints the Session ID and saves it to .lesson11-state/ for session-b.sh, verify.sh, and reset.sh.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

detect_db
if [[ "$DB_MODE" != live ]]; then slide_first_banner; exit 2; fi

if [[ "$(ready_status)" != True ]]; then
  fail "agent/$AGENT is not Ready. Run ./apply-memory.sh first."
  exit 1
fi

step "Create the first Session on $AGENT"
cmd "export MEMORY_SESSION_A=\$(kagent agent session create --agent $AGENT -o json | jq -r '.session.id')"
id=$(kagent agent session create --agent "$AGENT" -o json | jq -r '.session.id')
if [[ -z "$id" || "$id" == null ]]; then fail "could not create Session A"; exit 1; fi
save_state session-a "$id"
printf '%s\n' "$id" >> "$STATE_DIR/session-ids-created"
ok "MEMORY_SESSION_A=$id"

step "Tell Session A a fact"
task="Remember that I deploy to the staging cluster on Fridays."
run kagent agent invoke --session "$id" --task "$task"

echo
say "  ${C_DIM}Next: ./session-b.sh${C_OFF}"
