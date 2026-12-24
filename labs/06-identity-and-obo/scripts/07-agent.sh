#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

log "Applying the demo Agent"
envsubst < "${LAB_ROOT}/manifests/agent.yaml" | kc apply -f -

log "Waiting for ${AGENT_NAME} to become Ready"
if ! kc -n "${KAGENT_NS}" wait "agent/${AGENT_NAME}" --for=condition=Ready --timeout=900s; then
  kc -n "${KAGENT_NS}" get agent "${AGENT_NAME}" -o yaml | sed -n '/^status:/,$p'
  exit 1
fi
kc -n "${KAGENT_NS}" get agent,agenttemplate,remotemcpserver,enterpriseremotemcpserver,modelconfig
