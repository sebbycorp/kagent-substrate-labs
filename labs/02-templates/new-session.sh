#!/usr/bin/env bash
# Create a Session for my-first-agent and print only its id, so you can write:
#   export NEW_SESSION_ID=$(./new-session.sh)
#   export BETA_SESSION_ID=$(./new-session.sh)
# It runs the lab command:
#   kagent agent session create --agent my-first-agent -o json | jq -r '.session.id'
# Status goes to stderr, so it never lands in the variable.
# Created ids are appended to .session-ids-created so ./reset.sh can delete them.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
out=$(kagent agent session create --agent "$AGENT" -o json 2>/tmp/l2-session.err) || {
  echo "session create failed:" >&2; cat /tmp/l2-session.err >&2; printf '%s\n' "$out" >&2; exit 1; }
id=$(printf '%s' "$out" | jq -r '.session.id // empty' 2>/dev/null)
if [[ -z "$id" ]]; then echo "no .session.id in the response:" >&2; printf '%s\n' "$out" >&2; exit 1; fi
printf '%s\n' "$id" >> .session-ids-created
printf 'new Session on revision %s: %s\n' "$(short "$(ready_rev)")" "$id" >&2
printf '%s\n' "$id"
