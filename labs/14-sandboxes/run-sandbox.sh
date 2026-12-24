#!/usr/bin/env bash
# Helper to create a Sandbox with --request-id, run python --version, and delete it.
# Flags:
#   --retry   call create a second time with the same --request-id to show idempotency
#   --keep    do not delete the Sandbox at the end (saves ID to .sandbox-id)
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

RETRY=0
KEEP=0
for arg in "$@"; do
  case "$arg" in
    --retry) RETRY=1 ;;
    --keep) KEEP=1 ;;
    *) fail "unknown flag: $arg"; exit 2 ;;
  esac
done

step "Create Sandbox from template '$TEMPLATE' (request-id: $REQUEST_ID)"
SANDBOX_ID=$(kagent sandbox create "$TEMPLATE" --request-id "$REQUEST_ID" -o json | jq -r .id)
if [[ -z "$SANDBOX_ID" || "$SANDBOX_ID" == "null" ]]; then
  fail "kagent sandbox create did not return an id"
  exit 1
fi
printf '%s\n' "$SANDBOX_ID" > "$STATE_FILE"
ok "SANDBOX_ID=$SANDBOX_ID"

if [[ $RETRY -eq 1 ]]; then
  step "Retry create with the same --request-id"
  RETRY_ID=$(kagent sandbox create "$TEMPLATE" --request-id "$REQUEST_ID" -o json | jq -r .id)
  if [[ "$RETRY_ID" == "$SANDBOX_ID" ]]; then
    ok "retry returned the exact same ID: $RETRY_ID"
  else
    warn "retry returned a different ID: $RETRY_ID"
  fi
fi

step "Exec python --version inside Sandbox"
run_cmd kagent sandbox exec "$SANDBOX_ID" -- python --version

if [[ $KEEP -eq 1 ]]; then
  warn "--keep passed: leaving Sandbox $SANDBOX_ID running (saved in $STATE_FILE)"
else
  step "Delete Sandbox"
  run_cmd kagent sandbox delete "$SANDBOX_ID"
  rm -f "$STATE_FILE"
  ok "deleted $SANDBOX_ID; sandboxtemplate/$TEMPLATE stays Ready"
fi
