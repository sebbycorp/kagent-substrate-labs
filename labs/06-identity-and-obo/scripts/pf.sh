#!/usr/bin/env bash
# Usage: pf.sh start|stop|status
set -euo pipefail
source "$(dirname "$0")/../env.sh"

PID_FILE="${OUT_DIR}/port-forwards.pid"

stop() {
  [[ -f "${PID_FILE}" ]] || return 0
  while read -r pid; do kill "${pid}" 2>/dev/null || true; done < "${PID_FILE}"
  rm -f "${PID_FILE}"
}

forward() {
  local ns="$1" target="$2" ports="$3"
  kubectl --context "${KUBE_CONTEXT}" -n "${ns}" port-forward "${target}" "${ports}" >"${OUT_DIR}/pf-${target//\//-}.log" 2>&1 &
  echo $! >> "${PID_FILE}"
}

case "${1:-start}" in
  start)
    stop
    forward "${KEYCLOAK_NS}" svc/keycloak "${KEYCLOAK_LOCAL_PORT}:8080"
    forward "${KAGENT_NS}" svc/kagent-controller "${CONTROLLER_LOCAL_PORT}:8083"
    forward "${KAGENT_NS}" svc/kagent-ui "${UI_LOCAL_PORT}:8080"
    for _ in $(seq 1 30); do
      if curl -fsS "http://localhost:${KEYCLOAK_LOCAL_PORT}/realms/${KEYCLOAK_REALM}/.well-known/openid-configuration" >/dev/null 2>&1; then
        echo "Keycloak   http://localhost:${KEYCLOAK_LOCAL_PORT}"
        echo "kagent API http://localhost:${CONTROLLER_LOCAL_PORT}"
        echo "kagent UI  http://localhost:${UI_LOCAL_PORT}  (sign in as alice or bob, password: password)"
        exit 0
      fi
      sleep 1
    done
    echo "port-forwards did not come up; see ${OUT_DIR}/pf-*.log" >&2
    exit 1
    ;;
  stop) stop ;;
  status) [[ -f "${PID_FILE}" ]] && ps -p "$(paste -sd, "${PID_FILE}")" || echo "not running" ;;
  *) echo "usage: $0 start|stop|status" >&2; exit 1 ;;
esac
