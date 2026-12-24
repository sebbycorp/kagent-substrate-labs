#!/usr/bin/env bash
# Demo 2 helper: read the WorkerPool and find its Worker Pods.
#   ./pool.sh            kubectl get workerpools, kubectl get pods, then the pool's Worker Pods
#   ./pool.sh --workers  also run kubectl ate get workers (ACTORS used/capacity per Worker)
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

run kubectl get workerpools -n "$NS"
echo
run kubectl get pods -n "$NS"
echo
step "Worker Pods of $POOL"
pods=$(kubectl get pods -n "$NS" -o jsonpath='{range .items[*]}{.metadata.name}{"  "}{.status.phase}{"\n"}{end}' 2>/dev/null | awk -v p="$POOL-" 'index($1, p) == 1')
if [[ -n "$pods" ]]; then printf '%s\n' "$pods" | sed 's/^/  /'; else say "  (none found with a name starting $POOL-)"; fi

if [[ "${1:-}" == "--workers" ]]; then
  echo
  if ate_installed; then run kubectl ate get workers; else warn "kubectl-ate is not installed. Run ./install-ate.sh first."; fi
fi
