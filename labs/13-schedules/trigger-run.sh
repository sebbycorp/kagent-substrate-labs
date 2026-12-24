#!/usr/bin/env bash
# Trigger one manual execution of a schedule via ScheduledRunService/TriggerScheduledRun.
# Prints EXECUTION_ID on stdout; human summary on stderr.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

SCHEDULE_ID="${1:-$(read_state "$STATE_SCHEDULE")}"
if [[ -z "$SCHEDULE_ID" ]]; then
  fail "Usage: ./trigger-run.sh <SCHEDULE_ID> (or run ./create-schedule.sh first)"
  exit 1
fi

REQUEST_ID="${REQUEST_ID:-course-schedule-run-1}"
PAYLOAD="$(jq -nc --arg sid "$SCHEDULE_ID" --arg req "$REQUEST_ID" '{
  scheduled_run_id: $sid,
  request_id: $req
}')"

RESP="$(grpc_call kagent.api.v1.ScheduledRunService/TriggerScheduledRun "$PAYLOAD")"
EXECUTION_ID="$(printf '%s' "$RESP" | jq -r '.execution.id // .id // empty')"
if [[ -z "$EXECUTION_ID" ]]; then
  fail "TriggerScheduledRun did not return execution.id:"
  printf '%s\n' "$RESP" >&2
  exit 1
fi

printf '%s\n' "$EXECUTION_ID" > "$STATE_EXECUTION"
ok "Triggered manual run for schedule $SCHEDULE_ID -> execution $EXECUTION_ID"
printf '%s\n' "$EXECUTION_ID"
