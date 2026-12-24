#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

log "Resolving ${KEYCLOAK_HOST} inside the cluster"
corefile="$(kc -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}')"
rule="rewrite name exact ${KEYCLOAK_HOST} keycloak.${KEYCLOAK_NS}.svc.cluster.local"
if [[ "${corefile}" != *"${rule}"* ]]; then
  kc -n kube-system get configmap coredns -o json \
    | jq --arg rule "${rule}" '.data.Corefile |= sub("(?<indent> +)kubernetes cluster.local"; "\(.indent)\($rule)\n\(.indent)kubernetes cluster.local")' \
    | kc replace -f - >/dev/null
  kc -n kube-system rollout restart deploy/coredns >/dev/null
fi
kc -n kube-system rollout status deploy/coredns --timeout=120s

log "Deploying Keycloak"
kc -n "${KEYCLOAK_NS}" create configmap keycloak-realm \
  --from-file=obo-poc.json="${LAB_ROOT}/manifests/keycloak/realm-obo-poc.json" \
  --dry-run=client -o yaml | kc apply -f -
envsubst < "${LAB_ROOT}/manifests/keycloak/keycloak.yaml" | kc apply -f -
kc -n "${KEYCLOAK_NS}" rollout restart deploy/keycloak >/dev/null
kc -n "${KEYCLOAK_NS}" rollout status deploy/keycloak --timeout=600s

issuer="$(kc get --raw "/api/v1/namespaces/${KEYCLOAK_NS}/services/http:keycloak:http/proxy/realms/${KEYCLOAK_REALM}/.well-known/openid-configuration" | jq -r .issuer)"
echo "issuer: ${issuer}"
[[ "${issuer}" == "${KEYCLOAK_ISSUER}" ]] || { echo "expected ${KEYCLOAK_ISSUER}" >&2; exit 1; }
