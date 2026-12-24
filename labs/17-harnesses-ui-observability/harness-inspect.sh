#!/usr/bin/env bash
# Lesson 17 Demo 1: Read-only summary of my-first-harness.
# Confirms engine (kagent: {}), digest-pinned image, WorkerPool, snapshotLocation,
# and optional 1.1 capacity/capability controls without patching anything.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Inspecting harness/$HARNESS in namespace $NS (read-only)"
hj=$(harness_json)
if [[ -z "$hj" ]]; then
  fail "harness/$HARNESS not found in namespace $NS"
  exit 1
fi

printf '%s' "$hj" | jq -r '
  {
    name: .metadata.name,
    namespace: .metadata.namespace,
    generation: .metadata.generation,
    engine: (
      if .spec.kagent != null then "kagent: {}"
      elif .spec.codex != null then "codex"
      elif .spec.claude != null then "claude"
      elif .spec.byo != null then "byo"
      else "UNSET" end
    ),
    image: (.spec.image // .spec.workloadImage // "not set"),
    digestPinned: ((.spec.image // .spec.workloadImage // "") | contains("@sha256:")),
    workerPool: (.spec.workerPool // .spec.workerPoolRef.name // "not set"),
    snapshotLocation: (.spec.snapshotLocation // .spec.snapshotLocationRef.name // "not set"),
    resourcesCpu: (.spec.resources.cpu // "install default"),
    resourcesMemory: (.spec.resources.memory // "install default"),
    capabilitiesAdd: (.spec.securityContext.capabilities.add // []),
    capabilitiesDrop: (.spec.securityContext.capabilities.drop // [])
  } | to_entries[] | "  \(.key): \(.value)"
'

echo
ok "Read-only inspection complete. Do NOT patch $HARNESS (an edit builds a new revision)."
