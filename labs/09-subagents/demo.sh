#!/usr/bin/env bash
# Hands-off run of the whole Lesson 9 lab, for rehearsal or a screen capture
# fallback. For the live recording, type the commands yourself (see README.md).
#
#   ./demo.sh             run every step, pausing for Enter between steps
#   ./demo.sh --auto      run every step without pausing
#   ./demo.sh --no-review skip Demo 3 (reviewer on a fresh Session)
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

auto=0; review=1
for a in "$@"; do
  [[ "$a" == "--auto" ]] && auto=1
  [[ "$a" == "--no-review" ]] && review=0
done
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Demo 1 · Apply the specialists, then the coordinator"
run kubectl apply -f specialists.yaml || exit 1
run kubectl apply -f coordinator.yaml || exit 1
run kubectl wait agent/"$COORDINATOR" -n "$NS" --for=condition=Ready --timeout=5m || exit 1
./conditions.sh
pause

step "Demo 2 · Watch Handoff stick to the Session"
export HANDOFF_SESSION_ID=$(./new-session.sh) || exit 1
cmd 'export HANDOFF_SESSION_ID=$(./new-session.sh)   # '"$HANDOFF_SESSION_ID"
printf '%s\n' "$HANDOFF_SESSION_ID" > .session-id-handoff
run kagent agent invoke --session "$HANDOFF_SESSION_ID" \
  --task "The checkout service is returning 503s. Investigate." || exit 1
pause
run kagent agent invoke --session "$HANDOFF_SESSION_ID" \
  --task "Who are you? Answer with just your label." || exit 1
pause

if [[ $review -eq 1 ]]; then
  step "Demo 3 · Reach the reviewer on a new Session"
  export REVIEW_SESSION_ID=$(./new-session.sh) || exit 1
  cmd 'export REVIEW_SESSION_ID=$(./new-session.sh)   # '"$REVIEW_SESSION_ID"
  printf '%s\n' "$REVIEW_SESSION_ID" > .session-id-review
  run kagent agent invoke --session "$REVIEW_SESSION_ID" \
    --task "Review this conclusion: 503s are caused by DNS." || exit 1
  pause
fi

./verify.sh
