#!/usr/bin/env bash
# Create a new Session on incident-coordinator and print ONLY its id,
# so `export HANDOFF_SESSION_ID=$(./new-session.sh)` works cleanly.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid=$(kagent agent session create --agent "$COORDINATOR" -o json | jq -r '.session.id')
if [[ -z "$sid" || "$sid" == "null" ]]; then
  fail "failed to parse session.id from kagent agent session create" >&2
  exit 1
fi
record_session "$sid"
printf '%s\n' "$sid"
