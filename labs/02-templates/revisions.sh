#!/usr/bin/env bash
# Print desiredRevision and latestSuccessfulRevision on my-first-agent.
#   ./revisions.sh          print once
#   ./revisions.sh --wait   poll until they match and Ready is True (up to 180 s),
#                           and say whether the ready digest changed since the
#                           last --wait (stored in .prev-revision)
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if [[ "${1:-}" != "--wait" ]]; then
  printf '%s$%s %s\n' "$C_PURPLE" "$C_OFF" "kubectl get agent $AGENT -n $NS "'\'
  printf '%s\n' "    -o jsonpath='desired={.status.desiredRevision}{\"\\n\"}ready={.status.latestSuccessfulRevision}{\"\\n\"}'"
  revisions
  exit 0
fi

timeout_s="${2:-180}"
before="${PREV_REVISION:-$(cat .prev-revision 2>/dev/null || true)}"
step "Waiting for the new revision to be ready (up to ${timeout_s}s)"
start=$(date +%s); last=""
while :; do
  d=$(desired_rev); r=$(ready_rev); st=$(ready_status || true)
  line="desired=$(short "$d")  ready=$(short "$r")  Ready=${st:-UNKNOWN}"
  [[ "$line" != "$last" ]] && { printf '  %3ss  %s\n' "$(( $(date +%s) - start ))" "$line"; last="$line"; }
  if [[ -n "$d" && "$d" == "$r" && "$st" == "True" ]]; then break; fi
  if (( $(date +%s) - start >= timeout_s )); then
    fail "not settled after ${timeout_s}s. Read the conditions:"
    conditions
    exit 1
  fi
  sleep 3
done
echo
revisions
ok "desired and ready match, Ready=True"
if [[ -n "$before" ]]; then
  if [[ "$before" == "$r" ]]; then warn "ready digest is the same as before ($(short "$before")). Did the apply change anything?"
  else ok "ready digest changed: $(short "$before") -> $(short "$r")"; fi
fi
printf '%s\n' "$r" > .prev-revision
