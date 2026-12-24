#!/usr/bin/env bash
# Reset Lesson 11 objects for a clean retake: memory-agent (Agent + AgentTemplate),
# memory-harness, embedding-model-config, and the Sessions this lesson created.
# Never touches my-first-harness, my-first-agent, or Sessions from earlier lessons.
#
#   ./reset.sh                 delete Lesson 11 objects and tracked Sessions
#   ./reset.sh --check         only show current state
#   ./reset.sh --keep-sessions keep Sessions created by this lesson
#   ./reset.sh --keep-models   keep embedding-model-config
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

state() {
  step "Lesson 11 state in $NS"
  for r in "agent $AGENT" "agenttemplate $TEMPLATE" "harness $HARNESS" "modelconfig $EMBED_CFG"; do
    if kubectl get $r -n "$NS" >/dev/null 2>&1; then say "  ${r/ //}: present"; else say "  ${r/ //}: absent"; fi
  done
  [[ -f "$STATE_DIR/session-ids-created" ]] && say "  Sessions tracked: $(sort -u "$STATE_DIR/session-ids-created" | tr '\n' ' ')"
  detect_db
  say "  recording mode: $DB_MODE"
}

keep_sessions=0; keep_models=0
for a in "$@"; do
  case "$a" in
    --check) state; exit 0 ;;
    --keep-sessions) keep_sessions=1 ;;
    --keep-models) keep_models=1 ;;
  esac
done

step "Remove Lesson 11 Agent, AgentTemplate, and memory Harness"
run kubectl delete agent "$AGENT" -n "$NS" --ignore-not-found
run kubectl delete agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found
run kubectl delete harness "$HARNESS" -n "$NS" --ignore-not-found
if [[ $keep_models -eq 0 ]]; then
  run kubectl delete modelconfig "$EMBED_CFG" -n "$NS" --ignore-not-found
fi

if [[ $keep_sessions -eq 0 && -f "$STATE_DIR/session-ids-created" ]]; then
  step "Delete Sessions created by this lesson"
  for id in $(sort -u "$STATE_DIR/session-ids-created"); do
    cmd "kagent agent session delete $id"
    kagent agent session delete "$id" >/dev/null 2>&1 && ok "deleted $id" || warn "could not delete $id (already gone?)"
  done
fi

rm -rf "$STATE_DIR"

echo
left=0
for r in "agent $AGENT" "agenttemplate $TEMPLATE" "harness $HARNESS"; do
  kubectl get $r -n "$NS" >/dev/null 2>&1 && left=1
done
if [[ $left -eq 0 ]]; then
  ok "clean. Ready for a fresh Lesson 11 take (my-first-harness and earlier Sessions untouched)."
else
  fail "Lesson 11 objects still present"; state; exit 1
fi
say "  ${C_DIM}In your shell, also run: unset MEMORY_SESSION_A MEMORY_SESSION_B; clear${C_OFF}"
