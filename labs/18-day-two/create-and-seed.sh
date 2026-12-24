#!/usr/bin/env bash
# Demo 1 (part 1): create UPGRADE_SESSION_ID on my-first-agent and seed CEDAR-18.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Create a Session on $AGENT"
cmd "kagent agent session create --agent $AGENT -o json | jq -r '.session.id'"
sid="$(kagent agent session create --agent "$AGENT" -o json | jq -r '.session.id')"
if [[ -z "$sid" || "$sid" == "null" ]]; then
  fail "failed to create Session on $AGENT"
  exit 1
fi
save_session_id "$sid"
ok "UPGRADE_SESSION_ID=$sid (saved to $SESSION_FILE)"

step "Seed the Session with the course word ($COURSE_WORD)"
run kagent agent invoke --session "$sid" --task "The course word is $COURSE_WORD. Repeat the course word."
