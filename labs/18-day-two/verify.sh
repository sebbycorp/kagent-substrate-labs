#!/usr/bin/env bash
# Verify Lesson 18 checks: Agent Ready, revisions aligned, upgraded Session remembers CEDAR-18, WorkerPool intact.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

bad=0

step "Checking agent/$AGENT status and revisions"
st="$(ready_status "$AGENT")"
drev="$(desired_rev "$AGENT")"
lrev="$(latest_rev "$AGENT")"
if [[ "$st" == "True" ]]; then
  ok "agent/$AGENT Ready=True"
else
  fail "agent/$AGENT Ready=$st"
  bad=1
fi

if [[ -n "$drev" && "$drev" == "$lrev" ]]; then
  ok "desiredRevision ($drev) == latestSuccessfulRevision ($lrev)"
else
  fail "revisions not aligned: desired=$drev latest=$lrev"
  bad=1
fi

step "Checking upgraded Session remembers $COURSE_WORD"
sid="$(load_session_id)"
if [[ -z "$sid" ]]; then
  fail "No UPGRADE_SESSION_ID found (export UPGRADE_SESSION_ID or run ./create-and-seed.sh)"
  bad=1
else
  reply="$(kagent agent invoke --session "$sid" --task "What is the course word?" 2>&1 || true)"
  say "  reply: $reply"
  if [[ "$reply" == *"$COURSE_WORD"* ]]; then
    ok "Session $sid answered with $COURSE_WORD"
  else
    fail "Session $sid did not include $COURSE_WORD (check you upgraded and invoked the same Session id)"
    bad=1
  fi
fi

step "Checking WorkerPool $POOL remains in place"
if exists workerpool "$POOL"; then
  ok "workerpool/$POOL is intact"
else
  warn "workerpool/$POOL not found in $NS"
fi

if [[ $bad -ne 0 ]]; then
  fail "Verification failed. See troubleshooting.md."
  exit 1
fi

ok "Lesson 18 verification passed."
