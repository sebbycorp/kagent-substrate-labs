#!/usr/bin/env bash
# Lesson 3 only looks, so there is nothing to undo on the cluster.
# ./reset.sh shows the state and tells you what to clear in your shell.
# It never edits the WorkerPool, the Harness, the templates, or any Session.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Lesson 3 state in $NS (read-only)"
say "  $AGENT Ready=$(ready_status || true)"
say "  workerPoolRef.name = $(harness_pool)"
say "  snapshotPolicy.location = $(harness_snapshot)"
kubectl get workerpools -n "$NS" 2>&1 | sed 's/^/  /'
id=$(lab_session_id)
say "  Session to look at: ${id:-(none found)}"
if ate_installed && [[ -n "$id" ]]; then
  row=$(actor_row "$id")
  say "  Actor: ${row:-(session-$id not listed)}"
fi
echo
say "  ${C_DIM}Lesson 3 changes nothing, so a retake only needs: clear${C_OFF}"
say "  ${C_DIM}If my-first-agent is not Ready on beta, go back to lesson 2 and run ./verify.sh there.${C_OFF}"
