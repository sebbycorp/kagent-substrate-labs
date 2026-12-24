#!/usr/bin/env bash
# Lesson 13 rehearsal runner. Pauses for Enter between steps (--auto skips pauses, --keep skips delete).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

AUTO=0
KEEP=0
for arg in "$@"; do
  case "$arg" in
    --auto) AUTO=1 ;;
    --keep) KEEP=1 ;;
  esac
done

pause() {
  if [[ $AUTO -eq 0 ]]; then
    printf '%s[Enter to continue]%s ' "$C_DIM" "$C_RESET" >&2
    read -r _
  fi
}

step "Demo 1 · Create and list the weekday schedule"
SCHEDULE_ID="$(./create-schedule.sh)"
./list-schedules.sh
pause

step "Demo 2 · Trigger one manual run and read its Session"
EXECUTION_ID="$(./trigger-run.sh "$SCHEDULE_ID")"
SESSION_ID="$(./wait-session.sh "$EXECUTION_ID")"
run_cmd kagent agent session get "$SESSION_ID"
pause

step "Demo 3 · Verify and clean up the schedule"
./verify.sh "$SCHEDULE_ID" "$EXECUTION_ID" "$SESSION_ID"
if [[ $KEEP -eq 0 ]]; then
  ./delete-schedule.sh "$SCHEDULE_ID"
else
  warn "--keep set: leaving schedule $SCHEDULE_ID in place"
fi
