#!/usr/bin/env bash
# Print the Session id this lesson looks at, and nothing else, so you can write:
#   export LAB_SESSION_ID=$(./session-id.sh)
# Order: LAB_SESSION_ID, BETA_SESSION_ID, NEW_SESSION_ID, SESSION_ID, then the
# ids saved by lesson 2 (.session-id-beta, .session-id-alpha) and lesson 1
# (.session-id). Status goes to stderr, so it never lands in the variable.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
id=$(lab_session_id)
if [[ -z "$id" ]]; then
  echo "no Session id found. Export BETA_SESSION_ID, NEW_SESSION_ID, or SESSION_ID from lesson 1 or 2." >&2
  exit 1
fi
for v in LAB_SESSION_ID BETA_SESSION_ID NEW_SESSION_ID SESSION_ID; do
  if [[ -n "${!v:-}" ]]; then echo "using $v" >&2; break; fi
done
printf '%s\n' "$id"
