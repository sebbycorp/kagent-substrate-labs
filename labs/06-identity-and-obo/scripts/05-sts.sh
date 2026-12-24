#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

[[ -n "${AGENTGATEWAY_LICENSE_KEY}" ]] || { echo "AGENTGATEWAY_LICENSE_KEY is empty" >&2; exit 1; }

log "Gateway API CRDs ${GATEWAY_API_VERSION}"
kc apply --server-side -f "https://github.com/kubernetes-sigs/gateway-api/releases/download/${GATEWAY_API_VERSION}/standard-install.yaml" >/dev/null

log "enterprise-agentgateway ${AGW_CHART_VERSION}"
hc upgrade --install enterprise-agentgateway-crds "${AGW_CHART_REPO}/enterprise-agentgateway-crds" \
  --version "${AGW_CHART_VERSION}" -n "${AGW_NS}" --create-namespace --wait
envsubst < "${LAB_ROOT}/values/agentgateway.yaml" > "${OUT_DIR}/agentgateway-values.yaml"
chmod 600 "${OUT_DIR}/agentgateway-values.yaml"
hc upgrade --install enterprise-agentgateway "${AGW_CHART_REPO}/enterprise-agentgateway" \
  --version "${AGW_CHART_VERSION}" -n "${AGW_NS}" -f "${OUT_DIR}/agentgateway-values.yaml" --wait --timeout 10m
kc -n "${AGW_NS}" rollout status deploy/enterprise-agentgateway --timeout=300s

proxy="/api/v1/namespaces/${AGW_NS}/services/http:enterprise-agentgateway:7777/proxy"
kc get --raw "${proxy}/.well-known/openid-configuration" | jq '{issuer, jwks_uri, token_endpoint}'
keys="$(kc get --raw "${proxy}/.well-known/jwks.json" | jq '.keys | length')"
[[ "${keys}" -gt 0 ]] || { echo "the STS publishes no signing keys" >&2; exit 1; }
echo "signing keys published: ${keys}"
