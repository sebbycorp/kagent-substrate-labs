#!/usr/bin/env bash
# Hands-off run of the whole Lesson 1 lab, for rehearsal or a screen capture
# fallback. For the live recording, type the commands yourself (see README.md).
#
#   ./demo.sh            run every step, pausing for Enter between steps
#   ./demo.sh --auto     run every step without pausing
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
auto=0; [[ "${1:-}" == "--auto" ]] && auto=1
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Apply the three resources"
run kubectl apply -f harness.yaml || exit 1
run kubectl apply -f agenttemplate.yaml || exit 1
run kubectl apply -f agent.yaml || exit 1
pause

step "Is the Agent Ready?"
run kagent agent get "$AGENT"
./wait-ready.sh 180 || exit 1
pause

./session.sh || exit 1
export SESSION_ID=$(cat .session-id)
cmd 'export SESSION_ID='"$(cat .session-id)"
pause

step "Two turns on the same Session"
cmd 'kagent agent invoke --session "$SESSION_ID" --task "What is 2+2?"'
kagent agent invoke --session "$SESSION_ID" --task "What is 2+2?"
cmd 'kagent agent invoke --session "$SESSION_ID" --task "What did I just ask you?"'
kagent agent invoke --session "$SESSION_ID" --task "What did I just ask you?"
pause

./verify.sh
printf '\n%sLeave the resources and SESSION_ID in place for Lesson 2.%s\n' "$C_DIM" "$C_OFF"
