#!/usr/bin/env bash
# List schedules stored in kagent's database via ScheduledRunService/ListScheduledRuns.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

RESP="$(grpc_call kagent.api.v1.ScheduledRunService/ListScheduledRuns '{}')"
COUNT="$(printf '%s' "$RESP" | jq -r '(.scheduledRuns // []) | length')"

if [[ "$COUNT" -eq 0 ]]; then
  say "No schedules found."
  exit 0
fi

printf '%-18s  %-22s  %-13s  %-16s  %-6s  %s\n' "ID" "NAME" "CRON" "TZ" "PAUSED" "NEXT_RUN"
printf '%s' "$RESP" | jq -r '
  .scheduledRuns[]? | [
    (.id // "-"),
    (.config.name // .name // "-"),
    (.config.schedule // .schedule // "-"),
    (.config.timeZone // .config.time_zone // .timeZone // "UTC"),
    ((.paused // .status.paused // false) | tostring),
    (.nextRunTime // .status.nextRunTime // "-")
  ] | @tsv
' | while IFS=$'\t' read -r id name cron tz paused next_run; do
  printf '%-18s  %-22s  %-13s  %-16s  %-6s  %s\n' "$id" "$name" "$cron" "$tz" "$paused" "$next_run"
done
