#!/usr/bin/env bash
# Terminal A: show baseline idle Actor + READY Session, and record starting VERSION.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid=$(resolve_session_id) || { fail "No LAB_SESSION_ID found. Export LAB_SESSION_ID first."; exit 1; }
export LAB_SESSION_ID="$sid"

step "Baseline Actor state (session-$LAB_SESSION_ID)"
run kubectl ate get actors --atespace "$ATESPACE"

ver=$(actor_field "$LAB_SESSION_ID" VERSION || true)
state=$(actor_field "$LAB_SESSION_ID" STATE || true)
pod=$(actor_field "$LAB_SESSION_ID" WORKER_POD || true)

if [[ -n "$ver" ]]; then
  printf '%s\n' "$ver" > "$STATE_FILE"
  ok "Recorded baseline VERSION=$ver (STATE=${state:-?}, WORKER POD=${pod:-?})"
fi

step "Baseline Session state"
run kagent agent session list
