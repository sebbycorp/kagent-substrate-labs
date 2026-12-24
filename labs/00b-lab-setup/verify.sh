#!/usr/bin/env bash
# Check that the lab is ready for Lesson 1. Read-only.
#
#   ./verify.sh          check once
#   ./verify.sh --wait   wait up to 5 minutes for the WorkerPool first
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
rc=0

pool_counts() {
  kubectl get workerpool "$POOL" -n "$NS" -o json 2>/dev/null \
    | jq -r '[.status.readyReplicas // 0, .spec.replicas // 0] | @tsv' 2>/dev/null
}

step "Cluster"
ctx=$(kubectl config current-context 2>/dev/null || true)
if kubectl get ns "$NS" >/dev/null 2>&1; then ok "context ${ctx:-unknown}, namespace $NS reachable"; else fail "cannot reach namespace $NS"; exit 1; fi
node=$(kubectl get nodes -o jsonpath='{.items[0].status.nodeInfo.kubeletVersion}' 2>/dev/null)
[[ -n "$node" ]] && say "  node Kubernetes version: $node"

step "kagent CLI"
v=$(cli_version)
if [[ "v$v" == "$KAGENT_VERSION" ]]; then ok "kagent CLI $v"; else warn "kagent CLI reports ${v:-unknown}, expected ${KAGENT_VERSION#v}"; fi

if [[ "${1:-}" == "--wait" ]]; then
  step "Waiting for WorkerPool $POOL (up to 5 minutes)"
  end=$(( $(date +%s) + 300 ))
  while (( $(date +%s) < end )); do
    read -r r d <<<"$(pool_counts)"
    [[ -n "${d:-}" && "$d" != "0" && "$r" == "$d" ]] && break
    printf '  READY %s / DESIRED %s\n' "${r:-0}" "${d:-?}"
    sleep 10
  done
fi

step "WorkerPool $POOL"
kubectl get workerpools -n "$NS" 2>/dev/null | sed 's/^/  /'
read -r ready desired <<<"$(pool_counts)"
if [[ -n "${desired:-}" && "$desired" != "0" && "$ready" == "$desired" ]]; then
  ok "READY $ready = DESIRED $desired"
else
  fail "READY ${ready:-?} does not match DESIRED ${desired:-?}. Try ./verify.sh --wait, then read: kubectl get pods -n $NS"
  rc=1
fi

step "ModelConfig"
if kubectl get modelconfig default-model-config -n "$NS" >/dev/null 2>&1; then
  ok "default-model-config exists"
else
  fail "default-model-config is missing. Was OPENAI_API_KEY set during kagent install?"
  rc=1
fi

step "Pods in $NS"
kubectl get pods -n "$NS" 2>/dev/null | sed 's/^/  /'
bad=$(kubectl get pods -n "$NS" --no-headers 2>/dev/null | awk '$3 != "Running" && $3 != "Completed" {print $1}')
if [[ -z "$bad" ]]; then ok "all pods Running"; else warn "not Running yet: $(echo $bad)"; fi

echo
if [[ $rc -eq 0 ]]; then ok "Lab is ready for Lesson 1."; else fail "Lab is not ready yet."; fi
exit $rc
