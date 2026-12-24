#!/usr/bin/env bash
# Reset Lesson 13 state between takes. Pass --check to inspect without deleting.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

CHECK_ONLY=0
if [[ "${1:-}" == "--check" ]]; then
  CHECK_ONLY=1
fi

step "Inspecting schedules named '$SCHEDULE_NAME'"
LIST_JSON="$(grpc_call kagent.api.v1.ScheduledRunService/ListScheduledRuns '{}')"
IDS="$(printf '%s' "$LIST_JSON" | jq -r --arg name "$SCHEDULE_NAME" '.scheduledRuns[]? | select((.config.name // .name) == $name) | .id')"

if [[ -z "$IDS" ]]; then
  ok "No '$SCHEDULE_NAME' schedules found in kagent DB"
else
  while IFS= read -r sid; do
    [[ -z "$sid" ]] && continue
    if [[ $CHECK_ONLY -eq 1 ]]; then
      warn "Would delete schedule: $sid ($SCHEDULE_NAME)"
    else
      PAYLOAD="$(jq -nc --arg id "$sid" '{scheduled_run_id: $id}')"
      grpc_call kagent.api.v1.ScheduledRunService/DeleteScheduledRun "$PAYLOAD" >/dev/null
      ok "Deleted schedule $sid"
    fi
  done <<< "$IDS"
fi

if [[ $CHECK_ONLY -eq 0 ]]; then
  rm -f "$STATE_SCHEDULE" "$STATE_EXECUTION" "$STATE_SESSION"
  ok "Cleared local state files (.schedule-id, .execution-id, .session-id)"
else
  for f in "$STATE_SCHEDULE" "$STATE_EXECUTION" "$STATE_SESSION"; do
    if [[ -f "$f" ]]; then
      warn "Local state file present: $(basename "$f")=$(read_state "$f")"
    fi
  done
fi
