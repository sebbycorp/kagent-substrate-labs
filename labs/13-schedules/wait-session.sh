#!/usr/bin/env bash
# Poll GetScheduledRunExecution until sessionId is populated.
# Prints SESSION_ID on stdout; status updates on stderr.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

EXECUTION_ID="${1:-$(read_state "$STATE_EXECUTION")}"
if [[ -z "$EXECUTION_ID" ]]; then
  fail "Usage: ./wait-session.sh <EXECUTION_ID> (or run ./trigger-run.sh first)"
  exit 1
fi

MAX_ATTEMPTS="${MAX_ATTEMPTS:-30}"
POLL_INTERVAL="${POLL_INTERVAL:-2}"
PAYLOAD="$(jq -nc --arg eid "$EXECUTION_ID" '{execution_id: $eid}')"

LAST_STATUS=""
for ((i=1; i<=MAX_ATTEMPTS; i++)); do
  RESP="$(grpc_call kagent.api.v1.ScheduledRunService/GetScheduledRunExecution "$PAYLOAD")"
  STATUS="$(printf '%s' "$RESP" | jq -r '.execution.status // .status // "UNKNOWN"')"
  SESSION_ID="$(printf '%s' "$RESP" | jq -r '.execution.sessionId // .execution.session_id // .sessionId // .session_id // empty')"
  REASON="$(printf '%s' "$RESP" | jq -r '.execution.failureReason // .execution.failure_reason // .failureReason // .failure_reason // empty')"

  if [[ "$STATUS" != "$LAST_STATUS" ]]; then
    say "  [poll $i/$MAX_ATTEMPTS] execution=$EXECUTION_ID status=$STATUS"
    LAST_STATUS="$STATUS"
  fi

  if [[ -n "$SESSION_ID" ]]; then
    printf '%s\n' "$SESSION_ID" > "$STATE_SESSION"
    ok "Execution $EXECUTION_ID attached Session $SESSION_ID (status=$STATUS)"
    printf '%s\n' "$SESSION_ID"
    exit 0
  fi

  if [[ "$STATUS" == *"FAILED"* || "$STATUS" == *"TIMED_OUT"* ]]; then
    fail "Execution ended in $STATUS without a sessionId (reason: ${REASON:-none})"
    exit 1
  fi

  sleep "$POLL_INTERVAL"
done

fail "Timed out waiting for sessionId on execution $EXECUTION_ID (last status: $LAST_STATUS)"
exit 1
