# Pinned names and versions for the lesson 6 lab.
# Sourced by every script. Override a value from the environment when you need to.

LAB_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export LAB_ROOT

: "${CLUSTER_NAME:=kagent-obo}"
: "${KUBE_CONTEXT:=kind-${CLUSTER_NAME}}"
: "${KIND_NODE_IMAGE:=kindest/node:v1.37.0}"

: "${KAGENT_VERSION:=2026.12.1}"
: "${KAGENT_CLI_URL:=https://storage.googleapis.com/enterprise-kagent-binaries/v${KAGENT_VERSION}}"

: "${AGENTGATEWAY_IMAGE:=us-docker.pkg.dev/solo-public/enterprise-agentgateway/agentgateway-enterprise:2026.12.0}"
: "${AGW_CHART_VERSION:=v2026.12.2}"
: "${AGW_CHART_REPO:=oci://us-docker.pkg.dev/solo-public/enterprise-agentgateway/charts}"
: "${AGW_NS:=agentgateway-system}"
: "${GATEWAY_API_VERSION:=v1.7.0}"

: "${KAGENT_LICENSE_KEY:=}"
: "${AGENTGATEWAY_LICENSE_KEY:=}"

: "${KEYCLOAK_IMAGE:=quay.io/keycloak/keycloak:26.4.2}"
: "${KEYCLOAK_NS:=keycloak}"
: "${KEYCLOAK_HOST:=keycloak-obo.localhost}"
: "${KEYCLOAK_REALM:=obo-poc}"
: "${KEYCLOAK_ISSUER:=http://${KEYCLOAK_HOST}:8080/realms/${KEYCLOAK_REALM}}"
: "${KEYCLOAK_LOCAL_PORT:=8080}"

: "${POC_NS:=obo-poc}"
: "${POC_IMAGE:=localhost/learn-agent-substrate-obo:dev}"
: "${STS_HOST:=enterprise-agentgateway.${AGW_NS}.svc}"
: "${STS_ISSUER:=http://enterprise-agentgateway.${AGW_NS}.svc.cluster.local:7777}"
: "${STS_TOKEN_URL:=http://${STS_HOST}:7777/oauth2/token}"
: "${TOKEN_EXCHANGE_NAME:=sts}"

: "${KAGENT_NS:=kagent}"
: "${CONTROLLER_LOCAL_PORT:=18083}"
: "${UI_LOCAL_PORT:=18090}"
: "${AGENT_NAME:=obo-demo}"

export CLUSTER_NAME KUBE_CONTEXT KIND_NODE_IMAGE KAGENT_VERSION KAGENT_CLI_URL \
  AGENTGATEWAY_IMAGE AGW_CHART_VERSION AGW_CHART_REPO AGW_NS GATEWAY_API_VERSION \
  KAGENT_LICENSE_KEY AGENTGATEWAY_LICENSE_KEY KEYCLOAK_IMAGE KEYCLOAK_NS KEYCLOAK_HOST \
  KEYCLOAK_REALM KEYCLOAK_ISSUER KEYCLOAK_LOCAL_PORT POC_NS POC_IMAGE STS_HOST \
  STS_ISSUER STS_TOKEN_URL TOKEN_EXCHANGE_NAME KAGENT_NS CONTROLLER_LOCAL_PORT \
  UI_LOCAL_PORT AGENT_NAME

BIN_DIR="${LAB_ROOT}/.bin"
OUT_DIR="${LAB_ROOT}/.out"
KAGENT_CLI="${BIN_DIR}/kagent-${KAGENT_VERSION}"
export BIN_DIR OUT_DIR KAGENT_CLI
mkdir -p "${BIN_DIR}" "${OUT_DIR}"

kc() { kubectl --context "${KUBE_CONTEXT}" "$@"; }
hc() { helm --kube-context "${KUBE_CONTEXT}" "$@"; }
log() { printf '\n==> %s\n' "$*"; }
