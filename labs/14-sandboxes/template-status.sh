#!/usr/bin/env bash
# Prints SandboxTemplate status alongside the Helm guestImage install setting.
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Helm guestImage ($RELEASE in $NS)"
gi=$(guest_image_value)
if [[ -n "$gi" ]]; then
  ok "config.sandboxes.guestImage = $gi"
else
  warn "config.sandboxes.guestImage is UNSET (templates will fail with PreparationFailed)"
fi

step "SandboxTemplate/$TEMPLATE ($NS)"
if ! json=$(kubectl get sandboxtemplate "$TEMPLATE" -n "$NS" -o json 2>/dev/null); then
  warn "sandboxtemplate/$TEMPLATE not found"
  exit 1
fi

img=$(printf '%s' "$json" | jq -r '.spec.workload.image // "?"')
pool=$(printf '%s' "$json" | jq -r '.spec.substrate.workerPoolRef.name // "?"')
snap=$(printf '%s' "$json" | jq -r '.spec.substrate.snapshotPolicy.location // "?"')
r_stat=$(printf '%s' "$json" | jq -r '[.status.conditions[]? | select(.type=="Ready")][0].status // "Unknown"')
r_reas=$(printf '%s' "$json" | jq -r '[.status.conditions[]? | select(.type=="Ready")][0].reason // "-"')
r_msg=$(printf '%s' "$json" | jq -r '[.status.conditions[]? | select(.type=="Ready")][0].message // ""')

say "  image:          $img"
say "  workerPoolRef:  $pool"
say "  snapshotPolicy: $snap"
say "  Ready:          $r_stat (reason: $r_reas)"
[[ -n "$r_msg" ]] && say "  message:        $r_msg"

if [[ "$r_stat" == "True" ]]; then
  ok "sandboxtemplate/$TEMPLATE is Ready"
else
  fail "sandboxtemplate/$TEMPLATE is not Ready"
  exit 1
fi
