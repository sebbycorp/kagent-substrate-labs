#!/usr/bin/env bash
# Pre-flight check before recording Lesson 6 (enterprise OBO lab).
# Does not print tokens or license keys.
set -euo pipefail
source "$(dirname "$0")/env.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }

for bin in kubectl jq curl; do
  command -v "$bin" >/dev/null 2>&1 || fail "missing required tool: $bin"
done

kubectl config get-contexts "${KUBE_CONTEXT}" >/dev/null 2>&1 \
  || fail "kube context '${KUBE_CONTEXT}' not found (run 'make up' first)"

ready="$(kc -n "${KAGENT_NS}" get agent "${AGENT_NAME}" \
  -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)"
[[ "${ready}" == "True" ]] || fail "Agent ${KAGENT_NS}/${AGENT_NAME} is not Ready (status=${ready:-missing})"

for dep in whoami-plain whoami-passthrough whoami-obo; do
  avail="$(kc -n "${POC_NS}" get deploy "${dep}" \
    -o jsonpath='{.status.availableReplicas}' 2>/dev/null || true)"
  [[ "${avail:-0}" -ge 1 ]] || fail "Deployment ${POC_NS}/${dep} has no available replicas"
done

curl -fsS --max-time 3 \
  "http://localhost:${KEYCLOAK_LOCAL_PORT}/realms/${KEYCLOAK_REALM}/.well-known/openid-configuration" \
  >/dev/null 2>&1 || fail "Keycloak not reachable on localhost:${KEYCLOAK_LOCAL_PORT} (run 'make pf')"

code="$(curl -sS --max-time 3 -o /dev/null -w '%{http_code}' \
  "http://localhost:${CONTROLLER_LOCAL_PORT}/" 2>/dev/null || true)"
[[ -n "${code}" && "${code}" != "000" ]] \
  || fail "kagent controller not reachable on localhost:${CONTROLLER_LOCAL_PORT} (run 'make pf')"

echo "Preflight passed."
echo "  context:    ${KUBE_CONTEXT}"
echo "  agent:      ${KAGENT_NS}/${AGENT_NAME} (Ready=True)"
echo "  keycloak:   http://localhost:${KEYCLOAK_LOCAL_PORT}/realms/${KEYCLOAK_REALM}"
echo "  controller: http://localhost:${CONTROLLER_LOCAL_PORT}"
