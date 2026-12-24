#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

if kind get clusters 2>/dev/null | grep -qx "${CLUSTER_NAME}"; then
  log "kind cluster ${CLUSTER_NAME} exists"
else
  log "Creating kind cluster ${CLUSTER_NAME}"
  kind create cluster --name "${CLUSTER_NAME}" --image "${KIND_NODE_IMAGE}" \
    --config "${LAB_ROOT}/manifests/kind-cluster.yaml" --wait 120s
fi
kc cluster-info >/dev/null
for ns in "${KAGENT_NS}" "${POC_NS}" "${KEYCLOAK_NS}" ate-system; do
  kc create namespace "${ns}" --dry-run=client -o yaml | kc apply -f - >/dev/null
done
echo "namespaces: ${KAGENT_NS} ${POC_NS} ${KEYCLOAK_NS} ate-system"
