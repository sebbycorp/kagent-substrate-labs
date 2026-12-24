#!/usr/bin/env bash
# Interactive presenter driver for Lesson 7 (Demos 1, 2, and 3).
# Pass --auto to run all steps without pausing (useful for rehearsal or CI).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

AUTO=0
[[ "${1:-}" == "--auto" ]] && AUTO=1

pause() {
  [[ $AUTO -eq 1 ]] && return 0
  printf '
%s[Enter for next step · Ctrl-C to stop]%s ' "$C_DIM" "$C_OFF"
  read -r _
}

step "Demo 1 · Local script test, build skill OCI, and apply"
./test-script.sh
pause

source ./build-skill.sh
pause

cmd "envsubst < agenttemplate-skill.yaml | kubectl apply -f -"
envsubst < agenttemplate-skill.yaml | kubectl apply -f -
run kubectl apply -f agent.yaml
./wait-ready.sh
pause

step "Demo 2 · Create a Session and test the standalone skill"
SKILL_SESSION_ID=$(./new-session.sh skill)
export SKILL_SESSION_ID
ok "SKILL_SESSION_ID=$SKILL_SESSION_ID"
./invoke-notes.sh "$SKILL_SESSION_ID"
pause

./ask-skills.sh "$SKILL_SESSION_ID"
pause

step "Demo 3 · Build plugin OCI, reapply template, and verify a new Session"
source ./build-plugin.sh
pause

cmd "envsubst < agenttemplate-plugin.yaml | kubectl apply -f -"
envsubst < agenttemplate-plugin.yaml | kubectl apply -f -
./wait-ready.sh
pause

PLUGIN_SESSION_ID=$(./new-session.sh plugin)
export PLUGIN_SESSION_ID
ok "PLUGIN_SESSION_ID=$PLUGIN_SESSION_ID"
./ask-skills.sh "$PLUGIN_SESSION_ID"
pause

./verify.sh
