#!/usr/bin/env bash
# Terminal A: poll kubectl ate get actors to catch ACTOR_STATE_RUNNING and the return to SUSPENDED.
# Usage: ./watch-actor.sh [--once] [--timeout 30] [--interval 0.5]
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

once=0
timeout=30
interval=0.5
while [[ $# -gt 0 ]]; do
  case "$1" in
    --once) once=1; shift ;;
    --timeout) timeout="$2"; shift 2 ;;
    --interval) interval="$2"; shift 2 ;;
    *) shift ;;
  esac
done

sid=$(resolve_session_id) || { fail "No LAB_SESSION_ID found. Export LAB_SESSION_ID first."; exit 1; }
export LAB_SESSION_ID="$sid"

if [[ $once -eq 1 ]]; then
  run kubectl ate get actors --atespace "$ATESPACE"
  exit 0
fi

step "Watching Actor session-$LAB_SESSION_ID (timeout ${timeout}s, Ctrl-C to stop)"
say "  Start ./invoke.sh in Terminal B now..."

start_ts=$(date +%s)
last_row=""
saw_running=0

while true; do
  row=$(actor_row "$LAB_SESSION_ID" || true)
  if [[ -n "$row" && "$row" != "$last_row" ]]; then
    printf '  [%s] %s\n' "$(date +%H:%M:%S)" "$row"
    last_row="$row"
    if [[ "$row" == *ACTOR_STATE_RUNNING* ]]; then
      saw_running=1
      ok "Caught ACTOR_STATE_RUNNING!"
    elif [[ $saw_running -eq 1 && "$row" == *ACTOR_STATE_SUSPENDED* ]]; then
      ok "Actor suspended again after the turn."
      break
    fi
  fi
  now_ts=$(date +%s)
  if (( now_ts - start_ts >= timeout )); then
    if [[ $saw_running -eq 0 ]]; then
      warn "Timed out after ${timeout}s without seeing ACTOR_STATE_RUNNING (turn may have finished too fast)."
    fi
    break
  fi
  sleep "$interval"
done
