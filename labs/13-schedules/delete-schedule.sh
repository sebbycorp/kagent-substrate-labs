#!/usr/bin/env bash
# Delete a schedule via ScheduledRunService/DeleteScheduledRun.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

SCHEDULE_ID="${1:-$(read_state "$STATE_SCHEDULE")}"
if [[ -z "$SCHEDULE_ID" ]]; then
  fail "Usage: ./delete-schedule.sh <SCHEDULE_ID> (or run ./create-schedule.sh first)"
  exit 1
fi

PAYLOAD="$(jq -nc --arg sid "$SCHEDULE_ID" '{scheduled_run_id: $sid}')"
grpc_call kagent.api.v1.ScheduledRunService/DeleteScheduledRun "$PAYLOAD" >/dev/null
rm -f "$STATE_SCHEDULE"
ok "Deleted schedule $SCHEDULE_ID (past execution history and Sessions remain readable)"
