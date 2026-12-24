#!/usr/bin/env bash
# Create a new Session for cluster-reader, save it to .tool-session-id, and print the ID.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

need_cmd kagent
need_cmd jq

sid="$(kagent agent session create --agent "$AGENT_NAME" -o json | jq -r '.session.id // empty')"
[[ -n "$sid" && "$sid" != "null" ]] || die "Failed to parse session ID from 'kagent agent session create'."

printf "%s\n" "$sid" > "$SESSION_FILE"
printf "%s\n" "$sid"
