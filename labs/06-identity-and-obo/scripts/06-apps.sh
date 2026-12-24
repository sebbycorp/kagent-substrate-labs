#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

log "Building ${POC_IMAGE}"
docker build -q -t "${POC_IMAGE}" "${LAB_ROOT}/apps"
kind load docker-image "${POC_IMAGE}" --name "${CLUSTER_NAME}"

log "Deploying the whoami destinations and the scripted model"
envsubst < "${LAB_ROOT}/manifests/apps.yaml" | kc apply -f -
for dest in passthrough obo plain; do
  DEST="${dest}" envsubst '${DEST} ${POC_NS} ${POC_IMAGE} ${KEYCLOAK_ISSUER} ${STS_ISSUER}' \
    < "${LAB_ROOT}/manifests/whoami.yaml" | kc apply -f -
done
kc -n "${POC_NS}" rollout restart deploy >/dev/null
for deploy in mock-llm whoami-passthrough whoami-obo whoami-plain; do
  kc -n "${POC_NS}" rollout status "deploy/${deploy}" --timeout=300s
done
