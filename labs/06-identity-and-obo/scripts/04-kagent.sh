#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

[[ -n "${KAGENT_LICENSE_KEY}" && -n "${AGENTGATEWAY_LICENSE_KEY}" ]] || {
  echo "KAGENT_LICENSE_KEY or AGENTGATEWAY_LICENSE_KEY is empty" >&2
  exit 1
}
[[ -x "${KAGENT_CLI}" ]] || { echo "no kagent CLI at ${KAGENT_CLI}; run make prereqs" >&2; exit 1; }

log "kagent install ${KAGENT_VERSION}"
envsubst < "${LAB_ROOT}/values/kagent.yaml" > "${OUT_DIR}/kagent-values.yaml"
envsubst < "${LAB_ROOT}/values/substrate.yaml" > "${OUT_DIR}/substrate-values.yaml"
cat > "${OUT_DIR}/kagent-cli.yaml" <<EOF
install:
  kagent:
    valuesFiles: ["${OUT_DIR}/kagent-values.yaml"]
  substrate:
    valuesFiles: ["${OUT_DIR}/substrate-values.yaml"]
EOF
(umask 077 && kind get kubeconfig --name "${CLUSTER_NAME}" > "${OUT_DIR}/kubeconfig")
KUBECONFIG="${OUT_DIR}/kubeconfig" OPENAI_API_KEY="${OPENAI_API_KEY:-unused-by-this-lab}" \
  "${KAGENT_CLI}" --config "${OUT_DIR}/kagent-cli.yaml" -n "${KAGENT_NS}" --timeout 20m \
  install --provider OpenAI

kc -n ate-system rollout restart deploy/atenet-egress deploy/atenet-router
for deploy in ate-api-server ate-controller atenet-router atenet-egress ate-idp-server; do
  kc -n ate-system rollout status "deploy/${deploy}" --timeout=600s
done
kc -n "${KAGENT_NS}" rollout status deploy/kagent-controller --timeout=900s

log "Trusting the lab CA"
bash "${LAB_ROOT}/scripts/trust-ca.sh" ate-system atenet-egress agentgateway
bash "${LAB_ROOT}/scripts/trust-ca.sh" "${KAGENT_NS}" kagent-controller controller

desired="$(kc -n "${KAGENT_NS}" get workerpool/kagent-default -o jsonpath='{.spec.replicas}')"
kc -n "${KAGENT_NS}" wait workerpool/kagent-default --for=jsonpath="{.status.readyReplicas}=${desired}" --timeout=600s
kc -n ate-system rollout restart deploy/ate-controller
kc -n ate-system rollout status deploy/ate-controller --timeout=180s
kc -n "${KAGENT_NS}" get svc kagent-credential-provider
