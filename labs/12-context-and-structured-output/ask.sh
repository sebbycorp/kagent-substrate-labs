#!/usr/bin/env bash
# Invoke structured-answer on $SCHEMA_SESSION_ID, pretty-print the JSON, and validate the schema.
# Usage:
#   ./ask.sh                          # asks "What is 7 times 6?" and checks answer == 42
#   ./ask.sh "What is 9 times 8?"     # asks a custom arithmetic question
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

task="${1:-What is 7 times 6?}"
expected=""
[[ "$task" == "What is 7 times 6?" ]] && expected="42"

sid="${SCHEMA_SESSION_ID:-}"
[[ -z "$sid" && -f .session-id-schema ]] && sid=$(cat .session-id-schema)
if [[ -z "$sid" ]]; then
  fail "SCHEMA_SESSION_ID is not set. Run: export SCHEMA_SESSION_ID=$(./new-session.sh)"
  exit 1
fi

cmd "kagent agent invoke --session \"$SCHEMA_SESSION_ID\" --task \"$task\""
reply=$(kagent agent invoke --session "$sid" --task "$task" 2>&1)
rc=$?
if [[ $rc -ne 0 ]]; then
  fail "kagent agent invoke failed:"
  printf '%s\n' "$reply" | sed 's/^/    /'
  exit $rc
fi

printf '%s\n' "$reply" > .last-reply.json
if printf '%s' "$reply" | jq . >/dev/null 2>&1; then
  printf '%s' "$reply" | jq . | sed 's/^/  /'
else
  printf '%s\n' "$reply" | sed 's/^/  /'
fi

step "Schema check"
validate_json_reply "$reply" "$expected"
