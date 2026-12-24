#!/usr/bin/env bash
# Delete the kind cluster '$CLUSTER' (default: kagent) so the next take starts clean.
# Leaves the kagent CLI installed.
#
#   ./reset.sh          delete the cluster
#   ./reset.sh --check  only say whether it exists
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if [[ "${1:-}" == "--check" ]]; then
  if cluster_exists; then say "kind cluster '$CLUSTER' exists"; else say "no kind cluster named '$CLUSTER'"; fi
  exit 0
fi

step "Deleting kind cluster '$CLUSTER'"
if cluster_exists; then
  run kind delete cluster --name "$CLUSTER" || { fail "kind delete cluster failed"; exit 1; }
else
  ok "nothing to delete"
fi
if cluster_exists; then fail "cluster '$CLUSTER' still exists"; exit 1; fi
ok "clean. Ready for a new take."
say "  ${C_DIM}In your shell: clear${C_OFF}"
