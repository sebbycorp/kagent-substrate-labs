#!/usr/bin/env bash
# Send one A2A message as a Keycloak user and print the reply.
# Usage: ask.sh <user> "<prompt>" [--new]
set -euo pipefail
source "$(dirname "$0")/../env.sh"

user="${1:?user}"
prompt="${2:?prompt}"
ctx_file="${OUT_DIR}/context-${user}"
[[ "${3:-}" == "--new" ]] && rm -f "${ctx_file}"
context="$(cat "${ctx_file}" 2>/dev/null || true)"

token="$(bash "${LAB_ROOT}/scripts/token.sh" "${user}")"
url="http://localhost:${CONTROLLER_LOCAL_PORT}/agents/${KAGENT_NS}/${AGENT_NAME}"
uuid() { od -An -N16 -tx1 /dev/urandom | tr -d ' \n'; }

rpc() {
  curl -fsS "${url}" -H "Authorization: Bearer ${token}" -H 'A2A-Version: 1.0' \
    -H 'Content-Type: application/json' -d "$1"
}

message="$(jq -n --arg id "$(uuid)" --arg text "${prompt}" --arg ctx "${context}" \
  '{messageId: $id, role: "ROLE_USER", parts: [{text: $text}]} + (if $ctx == "" then {} else {contextId: $ctx} end)')"
request="$(jq -n --arg id "$(uuid)" --argjson message "${message}" \
  '{jsonrpc: "2.0", id: $id, method: "SendMessage", params: {message: $message}}')"

echo "--> ${user}: ${prompt}${context:+  (session ${context})}" >&2
response="$(rpc "${request}")"
if jq -e .error >/dev/null <<<"${response}"; then
  jq .error <<<"${response}" >&2
  exit 1
fi

task() { jq '.result.task // .result' <<<"$1"; }
state() { jq -r '.status.state // empty' <<<"$1"; }
current="$(task "${response}")"
task_id="$(jq -r '.id // empty' <<<"${current}")"
for _ in $(seq 1 "${ASK_TIMEOUT:-120}"); do
  case "$(state "${current}")" in
    *SUBMITTED*|*WORKING*) ;;
    *) break ;;
  esac
  sleep 1
  token="$(bash "${LAB_ROOT}/scripts/token.sh" "${user}")"
  response="$(rpc "$(jq -n --arg id "$(uuid)" --arg task "${task_id}" '{jsonrpc: "2.0", id: $id, method: "GetTask", params: {id: $task}}')")"
  current="$(task "${response}")"
done

context="$(jq -r '.contextId // empty' <<<"${current}")"
[[ -n "${context}" ]] && echo "${context}" > "${ctx_file}"
echo "<-- $(state "${current}")  session=${context}" >&2
reply="$(jq -r '[.artifacts[]?.parts[]?.text // empty] | join("\n")' <<<"${current}")"
[[ -n "${reply}" ]] || reply="$(jq -r '[.status.message.parts[]?.text // empty] | join("\n")' <<<"${current}")"
echo "${reply}"
