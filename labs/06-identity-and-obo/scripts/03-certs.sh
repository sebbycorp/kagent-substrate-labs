#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

CA_DIR="${OUT_DIR}/ca"
mkdir -p "${CA_DIR}"
if [[ ! -f "${CA_DIR}/ca.crt" ]]; then
  log "Creating the lab CA"
  openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 365 \
    -subj "/CN=learn-agent-substrate lesson 6 CA" -keyout "${CA_DIR}/ca.key" -out "${CA_DIR}/ca.crt" \
    -addext "basicConstraints=critical,CA:TRUE" -addext "keyUsage=critical,keyCertSign,cRLSign" 2>/dev/null
fi

for dest in passthrough obo plain; do
  host="whoami-${dest}.${POC_NS}.svc.cluster.local"
  if [[ ! -f "${CA_DIR}/${dest}.crt" ]]; then
    openssl req -new -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes \
      -subj "/CN=${host}" -keyout "${CA_DIR}/${dest}.key" -out "${CA_DIR}/${dest}.csr" 2>/dev/null
    cat > "${CA_DIR}/${dest}.ext" <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=serverAuth
subjectAltName=DNS:${host},DNS:whoami-${dest}.${POC_NS}.svc,DNS:whoami-${dest}.${POC_NS},DNS:whoami-${dest}
EOF
    openssl x509 -req -in "${CA_DIR}/${dest}.csr" -CA "${CA_DIR}/ca.crt" -CAkey "${CA_DIR}/ca.key" -CAcreateserial \
      -days 365 -extfile "${CA_DIR}/${dest}.ext" -out "${CA_DIR}/${dest}.crt" 2>/dev/null
  fi
  kc -n "${POC_NS}" create secret tls "whoami-${dest}-tls" --cert="${CA_DIR}/${dest}.crt" --key="${CA_DIR}/${dest}.key" \
    --dry-run=client -o yaml | kc apply -f - >/dev/null
  echo "certificate for ${host}"
done

for ns in ate-system "${KAGENT_NS}"; do
  kc -n "${ns}" create configmap lab-upstream-ca --from-file=ca.crt="${CA_DIR}/ca.crt" \
    --dry-run=client -o yaml | kc apply -f - >/dev/null
done
