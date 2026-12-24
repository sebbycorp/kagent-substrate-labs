#!/usr/bin/env bash
# Print incident-coordinator's status conditions one per line.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

cmd "kubectl get agent $COORDINATOR -n $NS -o jsonpath='{range .status.conditions[*]}{.type}{"="}{.status}{"  "}{.reason}{": "}{.message}{"\n"}{end}'"
conditions
