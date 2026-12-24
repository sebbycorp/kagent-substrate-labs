#!/usr/bin/env bash
# Lesson 5 reset for retakes. Non-destructive: Lesson 5 creates no cluster resources.
# Clears local baseline scratch file and verifies the Actor is idle before rolling camera.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rm -f "$STATE_FILE"
ok "Cleared local baseline scratch file"

sid=$(resolve_session_id) || { warn "No LAB_SESSION_ID resolved yet; export LAB_SESSION_ID before recording."; exit 0; }
state=$(actor_field "$sid" STATE || true)
if [[ "$state" == "ACTOR_STATE_SUSPENDED" ]]; then
  ok "Actor session-$sid is idle (ACTOR_STATE_SUSPENDED) and ready for a fresh take."
else
  warn "Actor session-$sid is currently ${state:-UNKNOWN}. Wait a few seconds for any running turn to finish."
fi
say "Note: leave my-first-agent and its Sessions in place for lesson 7 (cleanup is at the end of lesson 18)."
