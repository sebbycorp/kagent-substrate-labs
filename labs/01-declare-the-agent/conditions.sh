#!/usr/bin/env bash
# Print the Agent's conditions, one per line, in a readable order.
# Shows the full kubectl command first, so you can paste it yourself next time.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
printf '%s$%s %s\n' "$C_PURPLE" "$C_OFF" "kubectl get agent $AGENT -n $NS "'\'
printf '%s\n' "    -o jsonpath='{range .status.conditions[*]}{.type}{\"=\"}{.status}{\"  \"}{.reason}{\": \"}{.message}{\"\\n\"}{end}'"
conditions
