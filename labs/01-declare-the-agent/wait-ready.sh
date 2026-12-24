#!/usr/bin/env bash
# Wait until my-first-agent reports Ready=True, then print its conditions.
#   ./wait-ready.sh            wait up to 180 seconds
#   ./wait-ready.sh 300        wait up to 300 seconds
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
timeout_s="${1:-180}"

step "Waiting for $AGENT to become Ready (up to ${timeout_s}s)"
start=$(date +%s)
last=""
while :; do
  st=$(ready_status || true)
  [[ -z "$st" ]] && st="UNKNOWN"
  if [[ "$st" != "$last" ]]; then
    printf '  %ss  Ready=%s\n' "$(( $(date +%s) - start ))" "$st"
    last="$st"
  fi
  [[ "$st" == "True" ]] && break
  if (( $(date +%s) - start >= timeout_s )); then
    fail "still Ready=$st after ${timeout_s}s. Read the conditions: the first False whose reason is not Blocked is the cause."
    conditions
    exit 1
  fi
  sleep 3
done
ok "Ready=True after $(( $(date +%s) - start ))s"
echo
conditions
