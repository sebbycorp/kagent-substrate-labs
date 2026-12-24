#!/usr/bin/env bash
# Lesson 4, demo 1: read the sandbox class off the pool. Read-only.
# Prints the WorkerPool YAML, the sandboxClasses list on its own, the pool row,
# the SandboxConfigs, gvisor-default, and the pool's sandbox class status.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "The WorkerPool"
run kubectl get workerpool "$POOL" -n "$NS" -o yaml

step "spec.sandboxClasses on its own (a list, even with one entry)"
cmd "kubectl get workerpool $POOL -n $NS -o jsonpath='{.spec.sandboxClasses}' | jq"
kubectl get workerpool "$POOL" -n "$NS" -o jsonpath='{.spec.sandboxClasses}' | jq .

step "The pool row: SANDBOXCONFIG and RESOLVED"
run kubectl get workerpools -n "$NS"

step "SandboxConfigs (cluster-scoped)"
run kubectl get sandboxconfigs

step "gvisor-default"
run kubectl get sandboxconfig "$SANDBOXCONFIG" -o yaml

step "status.sandboxClasses on the pool"
cmd "kubectl get workerpool $POOL -n $NS -o jsonpath='{.status.sandboxClasses}' | jq"
kubectl get workerpool "$POOL" -n "$NS" -o jsonpath='{.status.sandboxClasses}' | jq .
