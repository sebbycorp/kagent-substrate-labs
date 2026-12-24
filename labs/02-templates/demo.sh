#!/usr/bin/env bash
# Hands-off run of the whole Lesson 2 lab, for rehearsal or a screen capture
# fallback. For the live recording, type the commands yourself (see README.md).
# Starts from the lesson 1 state and leaves the beta template applied.
#
#   ./demo.sh            run every step, pausing for Enter between steps
#   ./demo.sh --auto     run every step without pausing
#   ./demo.sh --broken   also run the optional broken-include demo
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
auto=0; broken=0
for a in "$@"; do [[ "$a" == "--auto" ]] && auto=1; [[ "$a" == "--broken" ]] && broken=1; done
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

if [[ -z "${SESSION_ID:-}" && -f "$L1_DIR/.session-id" ]]; then export SESSION_ID=$(cat "$L1_DIR/.session-id"); fi
printf '%s\n' "$(ready_rev)" > .prev-revision

step "Demo 1 · Apply the ConfigMap and the alpha template"
run kubectl apply -f prompts.yaml || exit 1
run kubectl apply -f agenttemplate.yaml || exit 1
./revisions.sh --wait 180 || exit 1
pause

step "Demo 2 · Ask each Session for the course token"
if [[ -n "${SESSION_ID:-}" ]]; then ./token.sh lesson1; else warn "SESSION_ID not set, skipping the lesson 1 Session"; fi
pause
export NEW_SESSION_ID=$(./new-session.sh) || exit 1
cmd 'export NEW_SESSION_ID=$(./new-session.sh)   # '"$NEW_SESSION_ID"
printf '%s\n' "$NEW_SESSION_ID" > .session-id-alpha
./token.sh alpha
pause
run kubectl apply -f agenttemplate-beta.yaml || exit 1
./revisions.sh --wait 180 || exit 1
pause
export BETA_SESSION_ID=$(./new-session.sh) || exit 1
cmd 'export BETA_SESSION_ID=$(./new-session.sh)'
printf '%s\n' "$BETA_SESSION_ID" > .session-id-beta
./token.sh beta
./token.sh alpha
pause

if [[ $broken -eq 1 ]]; then
  step "Demo 3 · Break the include on purpose"
  run kubectl apply -f agenttemplate-broken.yaml || exit 1
  sleep 5
  ./conditions.sh
  run kubectl apply -f agenttemplate-beta.yaml || exit 1
  ./revisions.sh --wait 180 || exit 1
  pause
fi

./verify.sh --chat
printf '\n%sLeave my-first-agent Ready on the beta template for Lesson 3.%s\n' "$C_DIM" "$C_OFF"
