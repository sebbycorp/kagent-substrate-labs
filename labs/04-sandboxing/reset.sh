#!/usr/bin/env bash
# Lesson 4 only reads the pool, so there is nothing to undo on the cluster.
# ./reset.sh shows the state and clears the local invoke timestamp.
# It never edits the WorkerPool, the SandboxConfig, the Harness, or any Session.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rm -f .invoke-start
step "Lesson 4 state in $NS (read-only)"
say "  $AGENT Ready=$(ready_status || true)"
kubectl get workerpools -n "$NS" 2>&1 | sed 's/^/  /'
kubectl get sandboxconfigs 2>&1 | sed 's/^/  /'
say "  Session to use: $(lab_session_id)"
echo
say "  ${C_DIM}Lesson 4 changes nothing on the pool, so a retake only needs: clear${C_OFF}"
say "  ${C_DIM}Leave the pool on gVisor for lesson 5.${C_OFF}"
