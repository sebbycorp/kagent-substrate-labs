#!/usr/bin/env bash
# Demo 1 helper: read the "where" off the Harness.
# Prints the full Harness YAML, then the two fields on their own.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

run kubectl get harness "$HARNESS" -n "$NS" -o yaml
echo
step "The two fields that say where"
cmd "kubectl get harness $HARNESS -n $NS -o jsonpath='{.spec.substrate.workerPoolRef.name}{\"\\n\"}{.spec.substrate.snapshotPolicy.location}{\"\\n\"}'"
pool=$(harness_pool); snap=$(harness_snapshot)
printf 'workerPoolRef.name         %s\n' "${pool:-(empty)}"
printf 'snapshotPolicy.location    %s\n' "${snap:-(empty)}"
