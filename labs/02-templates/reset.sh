#!/usr/bin/env bash
# Reset Lesson 2 between retakes: go back to the end of lesson 1.
#   - re-applies the lesson 1 template (plain prompt, no course token)
#   - deletes the course-prompts ConfigMap and the optional inline Agent
#   - deletes the Sessions this lesson created (never the lesson 1 Session)
#   - waits until my-first-agent is Ready on the lesson 1 revision
# Leaves my-first-agent, my-first-harness, and the lesson 1 Session in place.
#
#   ./reset.sh               reset to the lesson 1 state
#   ./reset.sh --check       only show the current state
#   ./reset.sh --keep-sessions   do not delete Sessions created by this lesson
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

state() {
  step "Lesson 2 state in $NS"
  say "  template is: $(template_state)"
  kubectl get configmap "$PROMPTS" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
  kubectl get agent "$INLINE_AGENT" -n "$NS" --ignore-not-found 2>&1 | sed 's/^/  /'
  revisions | sed 's/^/  /'
  say "  Ready=$(ready_status || true)"
  [[ -f .session-ids-created ]] && say "  Sessions created by this lesson: $(sort -u .session-ids-created | tr '\n' ' ')"
}

if [[ "${1:-}" == "--check" ]]; then state; exit 0; fi

step "Back to the lesson 1 template"
run kubectl apply -f "$L1_DIR/agenttemplate.yaml" || exit 1

step "Remove lesson 2 objects"
run kubectl delete configmap "$PROMPTS" -n "$NS" --ignore-not-found
run kubectl delete agent "$INLINE_AGENT" -n "$NS" --ignore-not-found

if [[ "${1:-}" != "--keep-sessions" && -f .session-ids-created ]]; then
  step "Delete Sessions created by this lesson"
  for id in $(sort -u .session-ids-created); do
    cmd "kagent agent session delete $id"
    kagent agent session delete "$id" >/dev/null 2>&1 && ok "deleted $id" || warn "could not delete $id (already gone?)"
  done
  rm -f .session-ids-created
fi
rm -f .session-id-alpha .session-id-beta .prev-revision

./revisions.sh --wait 180 || { fail "Agent did not settle on the lesson 1 revision"; exit 1; }
rm -f .prev-revision

echo
if [[ "$(template_state)" == "lesson1" ]] && ! kubectl get configmap "$PROMPTS" -n "$NS" >/dev/null 2>&1; then
  ok "clean. Lesson 1 state, ready for a new take."
else
  fail "still not in the lesson 1 state"; state; exit 1
fi
say "  ${C_DIM}In your shell, also run: unset NEW_SESSION_ID BETA_SESSION_ID; clear   (keep SESSION_ID)${C_OFF}"
