#!/usr/bin/env bash
# Create a new Session on structured-answer, record it for ./reset.sh, and print its ID.
# Usage: export SCHEMA_SESSION_ID=$(./new-session.sh)
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

out=$(kagent agent session create --agent "$AGENT" -o json)
id=$(printf '%s' "$out" | jq -r '.session.id // .id // empty')
if [[ -z "$id" ]]; then
  fail "could not parse session id from: $out" >&2
  exit 1
fi

printf '%s\n' "$id" >> .session-ids-created
printf '%s\n' "$id" > .session-id-schema
printf '%s\n' "$id"
