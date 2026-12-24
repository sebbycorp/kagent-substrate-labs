#!/usr/bin/env bash
# Create the Lesson 13 weekday schedule via ScheduledRunService/CreateScheduledRun.
# Prints SCHEDULE_ID on stdout; human summary on stderr.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

REQUEST_ID="${REQUEST_ID:-course-schedule-1}"

PAYLOAD="$(jq -nc \
  --arg ns "$NS" \
  --arg agent "$AGENT" \
  --arg req "$REQUEST_ID" \
  --arg name "$SCHEDULE_NAME" \
  --arg cron "$SCHEDULE_CRON" \
  --arg tz "$SCHEDULE_TZ" \
  --arg prompt "$SCHEDULE_PROMPT" \
  --arg timeout "$EXECUTION_TIMEOUT" \
  '{
    agent: {namespace: $ns, name: $agent},
    request_id: $req,
    config: {
      name: $name,
      schedule: $cron,
      time_zone: $tz,
      prompt: $prompt,
      execution_timeout: $timeout
    }
  }')"

RESP="$(grpc_call kagent.api.v1.ScheduledRunService/CreateScheduledRun "$PAYLOAD")"
SCHEDULE_ID="$(printf '%s' "$RESP" | jq -r '.id // .scheduledRun.id // empty')"
if [[ -z "$SCHEDULE_ID" ]]; then
  fail "CreateScheduledRun did not return an id:"
  printf '%s\n' "$RESP" >&2
  exit 1
fi

printf '%s\n' "$SCHEDULE_ID" > "$STATE_SCHEDULE"
ok "Created schedule '$SCHEDULE_NAME' ($SCHEDULE_CRON $SCHEDULE_TZ) -> $SCHEDULE_ID"
printf '%s\n' "$SCHEDULE_ID"
