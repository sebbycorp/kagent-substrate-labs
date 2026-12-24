#!/usr/bin/env bash
# End-to-end automated demo rehearsal for Lesson 5.
# Runs baseline -> background invoke + live watch-actor -> verify.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid=$(resolve_session_id) || { fail "No LAB_SESSION_ID found. Export LAB_SESSION_ID first."; exit 1; }
export LAB_SESSION_ID="$sid"

./baseline.sh

step "Starting invoke in background + watching Actor transitions"
./invoke.sh &
inv_pid=$!
./watch-actor.sh --timeout 30 --interval 0.5
wait "$inv_pid"

./verify.sh
