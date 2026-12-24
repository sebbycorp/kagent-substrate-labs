#!/usr/bin/env bash
# Add the lab CA to one container's trust roots. A later helm upgrade drops this patch.
set -euo pipefail
source "$(dirname "$0")/../env.sh"

NS="${1:?namespace}"
DEPLOYMENT="${2:?deployment}"
CONTAINER="${3:?container}"
ROOTS_IMAGE="alpine:3.21"

containers="$(kc get deploy "${DEPLOYMENT}" -n "${NS}" -o jsonpath='{.spec.template.spec.containers[*].name}')"
[[ " ${containers} " == *" ${CONTAINER} "* ]] || { echo "no ${CONTAINER} container in ${NS}/${DEPLOYMENT}" >&2; exit 1; }

ca_sha="$(kc get configmap lab-upstream-ca -n "${NS}" -o jsonpath='{.data.ca\.crt}' | openssl dgst -sha256 | awk '{print $NF}' | cut -c1-16)"
kc patch deploy "${DEPLOYMENT}" -n "${NS}" --type=strategic -p "$(cat <<EOF
{"spec": {"template": {
  "metadata": {"annotations": {"lesson6/ca-sha256": "${ca_sha}"}},
  "spec": {
    "initContainers": [{
      "name": "lab-roots", "image": "${ROOTS_IMAGE}",
      "command": ["sh", "-c", "cat /etc/ssl/certs/ca-certificates.crt /run/lab-ca/ca.pem > /roots/ca-certificates.crt"],
      "volumeMounts": [{"name": "lab-ca", "mountPath": "/run/lab-ca", "readOnly": true}, {"name": "lab-roots", "mountPath": "/roots"}]
    }],
    "containers": [{"name": "${CONTAINER}", "volumeMounts": [
      {"name": "lab-roots", "mountPath": "/etc/ssl/certs/ca-certificates.crt", "subPath": "ca-certificates.crt", "readOnly": true}
    ]}],
    "volumes": [
      {"name": "lab-ca", "configMap": {"name": "lab-upstream-ca", "items": [{"key": "ca.crt", "path": "ca.pem"}]}},
      {"name": "lab-roots", "emptyDir": {}}
    ]
  }
}}}
EOF
)"
kc rollout status deploy "${DEPLOYMENT}" -n "${NS}" --timeout=300s
