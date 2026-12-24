#!/usr/bin/env bash
# Wait for agent/release-writer in namespace kagent to report Ready=True.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

timeout="${1:-5m}"
step "Wait for agent/$AGENT Ready=True (timeout $timeout)"
run kubectl wait "agent/$AGENT" -n "$NS" --for=condition=Ready "--timeout=$timeout"
ok "agent/$AGENT is Ready (compiled — remember, the Worker pulls the OCI image on first invoke)"
