#!/usr/bin/env bash
# Hands-off run of the whole Lesson 12 lab, for rehearsal or a screen capture
# fallback. For the live recording, type the commands yourself (see README.md).
#
#   ./demo.sh            run every step, pausing for Enter between steps
#   ./demo.sh --auto     run every step without pausing
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

auto=0
for a in "$@"; do [[ "$a" == "--auto" ]] && auto=1; done
pause() { [[ $auto -eq 1 ]] && return; printf '\n%s[Enter] next step%s' "$C_DIM" "$C_OFF"; read -r _; }

./preflight.sh || { fail "fix preflight first"; exit 1; }
pause

step "Demo 1 · Apply structured-answer and wait for Ready"
run kubectl apply -f agenttemplate.yaml || exit 1
run kubectl apply -f agent.yaml || exit 1
run kubectl wait agent/structured-answer -n "$NS" --for=condition=Ready --timeout=5m || exit 1
./conditions.sh
pause

step "Demo 2 · Create a Session and invoke with 7 times 6"
export SCHEMA_SESSION_ID=$(./new-session.sh) || exit 1
cmd 'export SCHEMA_SESSION_ID=$(./new-session.sh)   # '"$SCHEMA_SESSION_ID"
./ask.sh "What is 7 times 6?" || exit 1
pause

./verify.sh --chat
