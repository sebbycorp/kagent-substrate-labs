#!/usr/bin/env bash
# Create a new Session on release-writer and print ONLY its Session ID on stdout.
# Usage: export SKILL_SESSION_ID=$(./new-session.sh skill)
#        export PLUGIN_SESSION_ID=$(./new-session.sh plugin)
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

tag="${1:-session}"
id=$(kagent agent session create --agent "$AGENT" -o json | jq -r '.session.id')
if [[ -z "$id" || "$id" == "null" ]]; then
  fail "failed to create Session for $AGENT" >&2
  exit 1
fi
printf '%s
' "$id" >> .session-ids-created
printf '%s
' "$id" > ".session-id-$tag"
printf '%s
' "$id"
