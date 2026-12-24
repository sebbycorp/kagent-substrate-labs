#!/usr/bin/env bash
# Print an access token for alice or bob. Pass --claims to print the decoded payload.
set -euo pipefail
source "$(dirname "$0")/../env.sh"

user="${1:-alice}"
token="$(curl -fsS "http://localhost:${KEYCLOAK_LOCAL_PORT}/realms/${KEYCLOAK_REALM}/protocol/openid-connect/token" \
  -d grant_type=password -d client_id=obo-cli -d "username=${user}" -d password=password -d scope=openid \
  | jq -r .access_token)"
[[ -n "${token}" && "${token}" != null ]] || { echo "no token for ${user}" >&2; exit 1; }

if [[ "${2:-}" == "--claims" ]]; then
  payload="$(cut -d. -f2 <<<"${token}" | tr '_-' '/+')"
  while (( ${#payload} % 4 )); do payload="${payload}="; done
  base64 -d <<<"${payload}" 2>/dev/null | jq '{iss, sub, preferred_username, aud, azp, scope, exp}'
else
  echo "${token}"
fi
