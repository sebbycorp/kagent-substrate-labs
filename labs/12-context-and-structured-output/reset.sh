#!/usr/bin/env bash
# Reset Lesson 12 between retakes:
#   - deletes agent/structured-answer and agenttemplate/structured-answer
#   - deletes Sessions recorded in .session-ids-created
# Leaves my-first-harness, default-model-config, and earlier lessons untouched.
#
#   ./reset.sh                 reset to a clean pre-lesson-12 state
#   ./reset.sh --check         only show current Lesson 12 state
#   ./reset.sh --keep-sessions do not delete Sessions created by this lesson
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

state() {
  step "Lesson 12 state in $NS"
  kubectl get agent "$AGENT" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
  kubectl get agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
  [[ -f .session-ids-created ]] && say "  Sessions created by this lesson: $(sort -u .session-ids-created | tr '\n' ' ')"
}

if [[ "${1:-}" == "--check" ]]; then state; exit 0; fi

step "Remove Lesson 12 objects"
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
rm -f .session-id-schema .last-reply.json

echo
if ! kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1 && ! kubectl get agenttemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1; then
  ok "clean. Ready for a new Lesson 12 take."
else
  fail "Lesson 12 resources still exist"; state; exit 1
fi
say "  ${C_DIM}In your shell, also run: unset SCHEMA_SESSION_ID; clear${C_OFF}"
