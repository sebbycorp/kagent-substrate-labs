#!/usr/bin/env bash
# Verify end-of-lesson state: Actor suspended with <none> Pod, higher VERSION, Session READY.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

sid=$(resolve_session_id) || { fail "No LAB_SESSION_ID found. Export LAB_SESSION_ID first."; exit 1; }
export LAB_SESSION_ID="$sid"

rc=0
step "Actor check (session-$LAB_SESSION_ID)"
run kubectl ate get actors --atespace "$ATESPACE"

state=$(actor_field "$LAB_SESSION_ID" STATE || true)
pod=$(actor_field "$LAB_SESSION_ID" WORKER_POD || true)
ver=$(actor_field "$LAB_SESSION_ID" VERSION || true)

if [[ "$state" == "ACTOR_STATE_SUSPENDED" ]]; then
  ok "STATE is ACTOR_STATE_SUSPENDED"
else
  fail "Expected ACTOR_STATE_SUSPENDED, got ${state:-MISSING}"; rc=1
fi

if [[ "$pod" == "<none>" || -z "$pod" ]]; then
  ok "WORKER POD is <none>"
else
  fail "Expected WORKER POD <none>, got $pod"; rc=1
fi

if [[ -f "$STATE_FILE" && -n "$ver" ]]; then
  base_ver=$(cat "$STATE_FILE")
  if [[ "$ver" =~ ^[0-9]+$ && "$base_ver" =~ ^[0-9]+$ && "$ver" -gt "$base_ver" ]]; then
    ok "VERSION advanced: $base_ver -> $ver"
  else
    warn "VERSION is $ver (baseline was $base_ver)"
  fi
fi

step "Session check"
run kagent agent session list
if kagent agent session list 2>/dev/null | grep "$LAB_SESSION_ID" | grep -q "READY"; then
  ok "Session $LAB_SESSION_ID is READY"
else
  fail "Session $LAB_SESSION_ID is not READY"; rc=1
fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 5 verification passed."; else fail "Lesson 5 verification failed."; fi
exit $rc
