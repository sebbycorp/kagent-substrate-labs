#!/usr/bin/env bash
# Demonstrate cross-user session isolation: Bob tries to send a message in Alice's session.
set -euo pipefail
source "$(dirname "$0")/env.sh"

alice_ctx_file="${OUT_DIR}/context-alice"
[[ -s "${alice_ctx_file}" ]] || {
  echo "No saved Alice session in ${alice_ctx_file}. Run 'scripts/ask.sh alice \"call all tools\" --new' first." >&2
  exit 1
}
alice_ctx="$(cat "${alice_ctx_file}")"
bob_token="$(bash "${LAB_ROOT}/scripts/token.sh" bob)"
url="http://localhost:${CONTROLLER_LOCAL_PORT}/agents/${KAGENT_NS}/${AGENT_NAME}"
uuid() { od -An -N16 -tx1 /dev/urandom | tr -d ' \n'; }

request="$(jq -n --arg id "$(uuid)" --arg mid "$(uuid)" --arg ctx "${alice_ctx}" \
  '{jsonrpc:"2.0", id:$id, method:"SendMessage", params:{message:{messageId:$mid, role:"ROLE_USER", contextId:$ctx, parts:[{text:"call whoami_obo"}]}}}')"

echo "--> bob attempting to send to Alice's session (${alice_ctx})"
body_file="$(mktemp)"
trap 'rm -f "${body_file}"' EXIT
http_code="$(curl -sS -o "${body_file}" -w '%{http_code}' "${url}" \
  -H "Authorization: Bearer ${bob_token}" \
  -H 'A2A-Version: 1.0' \
  -H 'Content-Type: application/json' \
  -d "${request}")"

echo "<-- HTTP ${http_code}"
if jq -e . "${body_file}" >/dev/null 2>&1; then
  jq . "${body_file}"
else
  cat "${body_file}"
  echo
fi

if [[ "${http_code}" =~ ^4 ]] || jq -e '.error != null' "${body_file}" >/dev/null 2>&1; then
  echo "Confirmed: Bob was refused access to Alice's session."
  exit 0
fi

echo "UNEXPECTED: Bob was not refused!" >&2
exit 1
