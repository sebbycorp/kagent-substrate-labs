#!/usr/bin/env bash
# Create MEMORY_SESSION_B on memory-agent (empty transcript) and ask about the fact from Session A.
# Passes when the answer mentions Friday.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

detect_db
if [[ "$DB_MODE" != live ]]; then slide_first_banner; exit 2; fi

a=$(load_state session-a || true)
if [[ -z "$a" ]]; then fail "Session A not found. Run ./session-a.sh first."; exit 1; fi
say "  MEMORY_SESSION_A=$a"

step "Create a second Session on $AGENT (it never saw Session A)"
cmd "export MEMORY_SESSION_B=\$(kagent agent session create --agent $AGENT -o json | jq -r '.session.id')"
id=$(kagent agent session create --agent "$AGENT" -o json | jq -r '.session.id')
if [[ -z "$id" || "$id" == null ]]; then fail "could not create Session B"; exit 1; fi
save_state session-b "$id"
printf '%s\n' "$id" >> "$STATE_DIR/session-ids-created"
ok "MEMORY_SESSION_B=$id"

step "Ask Session B about the fact"
task="When do I deploy to staging?"
cmd "kagent agent invoke --session \"$id\" --task \"$task\""
out=$(kagent agent invoke --session "$id" --task "$task" 2>&1)
printf '%s\n' "$out"
save_state session-b-answer "$out"

echo
if printf '%s' "$out" | grep -qi 'friday'; then
  ok "Session B answered with Friday. The fact came from long-term memory."
  exit 0
fi
fail "Session B did not mention Friday."
say "  Memory may be off, the Session may be on an old revision, or the fact was never saved."
say "  Confirm harness/$HARNESS has memory.modelConfigRef, and that both Sessions were created after the Agent was Ready."
exit 1
