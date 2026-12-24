#!/usr/bin/env bash
# Reset Lesson 7 objects (release-writer Agent, AgentTemplate, and tracked Sessions).
# Leaves my-first-harness and Lesson 1-6 resources untouched.
#
#   ./reset.sh                 delete release-writer and tracked Sessions
#   ./reset.sh --check         only show current state
#   ./reset.sh --keep-sessions keep Sessions created by this lesson
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

state() {
  step "Lesson 7 state in $NS"
  say "  template mode: $(template_mode)"
  kubectl get agent "$AGENT" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
  kubectl get agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
  [[ -f .session-ids-created ]] && say "  Sessions tracked: $(sort -u .session-ids-created | tr '\n' ' ')"
}

if [[ "${1:-}" == "--check" ]]; then state; exit 0; fi

step "Remove Lesson 7 Agent and AgentTemplate"
run kubectl delete agent "$AGENT" -n "$NS" --ignore-not-found
run kubectl delete agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found

if [[ "${1:-}" != "--keep-sessions" && -f .session-ids-created ]]; then
  step "Delete Sessions created by this lesson"
  for id in $(sort -u .session-ids-created); do
    cmd "kagent agent session delete $id"
    kagent agent session delete "$id" >/dev/null 2>&1 && ok "deleted $id" || warn "could not delete $id (already gone?)"
  done
  rm -f .session-ids-created
fi

rm -f .skill-oci .plugin-oci .session-id-skill .session-id-plugin /tmp/commits.txt

echo
if ! kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1 && ! kubectl get agenttemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1; then
  ok "clean. Ready for a fresh Lesson 7 take (my-first-harness untouched)."
else
  fail "Lesson 7 objects still present"; state; exit 1
fi
say "  ${C_DIM}In your shell, also run: unset SKILL_OCI PLUGIN_OCI SKILL_SESSION_ID PLUGIN_SESSION_ID; clear${C_OFF}"
