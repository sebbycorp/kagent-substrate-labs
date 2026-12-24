#!/usr/bin/env bash
# Terminal B: send a turn long enough to catch ACTOR_STATE_RUNNING in Terminal A.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid=$(resolve_session_id) || { fail "No LAB_SESSION_ID found. Export LAB_SESSION_ID first."; exit 1; }
export LAB_SESSION_ID="$sid"
task="${1:-Count slowly to 5, one number per line, then stop.}"

step "Invoking Session $LAB_SESSION_ID"
run kagent agent invoke --session "$LAB_SESSION_ID" --task "$task"
