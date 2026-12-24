#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/../env.sh"

log "Checking tools"
missing=0
for tool in docker kind kubectl helm envsubst openssl jq curl; do
  if ! command -v "$tool" >/dev/null; then
    echo "missing: $tool"
    missing=1
  fi
done
[[ $missing == 0 ]] || { echo "Install the missing tools and rerun." >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is not running." >&2; exit 1; }
echo "ok"

log "License keys"
missing=0
for key in KAGENT_LICENSE_KEY AGENTGATEWAY_LICENSE_KEY; do
  if [[ -z "${!key}" ]]; then
    echo "missing: ${key}"
    missing=1
  fi
done
[[ $missing == 0 ]] || { echo "Export both enterprise license keys and rerun." >&2; exit 1; }
echo "ok"

log "kagent CLI ${KAGENT_VERSION}"
if [[ ! -x "${KAGENT_CLI}" ]]; then
  os="$(uname -s | tr '[:upper:]' '[:lower:]')"
  arch="$(uname -m)"
  case "${arch}" in x86_64) arch=amd64 ;; aarch64) arch=arm64 ;; esac
  file="kagent-${os}-${arch}"
  tmp="$(mktemp -d)"
  trap 'rm -rf "${tmp}"' EXIT
  curl -fsSL -o "${tmp}/${file}" "${KAGENT_CLI_URL}/${file}"
  curl -fsSL -o "${tmp}/${file}.sha256" "${KAGENT_CLI_URL}/${file}.sha256"
  (cd "${tmp}" && if command -v sha256sum >/dev/null; then sha256sum -c "${file}.sha256"; else shasum -a 256 -c "${file}.sha256"; fi)
  install -m 0755 "${tmp}/${file}" "${KAGENT_CLI}"
fi
"${KAGENT_CLI}" version
