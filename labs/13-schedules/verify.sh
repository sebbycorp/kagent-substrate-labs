#!/usr/bin/env bash
# Read-only verification for Lesson 13 (Schedules).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

SCHEDULE_ID="${1:-$(read_state "$STATE_SCHEDULE")}"
EXECUTION_ID="${2:-$(read_state "$STATE_EXECUTION")}"
SESSION_ID="${3:-$(read_state "$STATE_SESSION")}"

FAIL=0

step "1. Verifying schedule exists in kagent DB"
if [[ -z "$SCHEDULE_ID" ]]; then
  fail "Missing SCHEDULE_ID (pass as arg 1 or run ./create-schedule.sh)"
  FAIL=1
else
  LIST_JSON="$(grpc_call kagent.api.v1.ScheduledRunService/ListScheduledRuns '{}')"
  if printf '%s' "$LIST_JSON" | jq -e --arg id "$SCHEDULE_ID" '.scheduledRuns[]? | select(.id == $id)' >/dev/null 2>&1; then
    ok "Schedule $SCHEDULE_ID exists"
  else
    fail "Schedule $SCHEDULE_ID not found in ListScheduledRuns (check X-User-Id / caller identity)"
    FAIL=1
  fi
fi

step "2. Verifying manual execution has a Session ID"
if [[ -z "$EXECUTION_ID" ]]; then
  fail "Missing EXECUTION_ID (pass as arg 2 or run ./trigger-run.sh)"
  FAIL=1
else
  EXEC_JSON="$(grpc_call kagent.api.v1.ScheduledRunService/GetScheduledRunExecution "$(jq -nc --arg id "$EXECUTION_ID" '{execution_id: $id}')")"
  STATUS="$(printf '%s' "$EXEC_JSON" | jq -r '.execution.status // .status // "UNKNOWN"')"
  FOUND_SID="$(printf '%s' "$EXEC_JSON" | jq -r '.execution.sessionId // .execution.session_id // .sessionId // .session_id // empty')"
  if [[ -n "$FOUND_SID" && "$STATUS" != *"FAILED"* && "$STATUS" != *"TIMED_OUT"* ]]; then
    ok "Execution $EXECUTION_ID is $STATUS with sessionId=$FOUND_SID"
    SESSION_ID="${SESSION_ID:-$FOUND_SID}"
  else
    fail "Execution $EXECUTION_ID status=$STATUS sessionId='${FOUND_SID:-none}'"
    FAIL=1
  fi
fi

step "3. Verifying Session transcript contains the fixed prompt"
if [[ -z "$SESSION_ID" ]]; then
  fail "Missing SESSION_ID"
  FAIL=1
else
  TRANSCRIPT="$(kagent agent session get "$SESSION_ID" 2>&1 || true)"
  if printf '%s' "$TRANSCRIPT" | grep -Fq "$SCHEDULE_PROMPT"; then
    ok "Session $SESSION_ID contains the fixed prompt"
  else
    fail "Session $SESSION_ID transcript did not contain: $SCHEDULE_PROMPT"
    FAIL=1
  fi
fi

if [[ $FAIL -ne 0 ]]; then
  fail "Verification failed."
  exit 1
fi
ok "Lesson 13 check passed."
