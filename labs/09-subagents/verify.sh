#!/usr/bin/env bash
# Lesson 9 verification. Read-only unless --chat is passed.
#   ./verify.sh         check templates, coordinator Agent, and conditions
#   ./verify.sh --chat  also invoke HANDOFF_SESSION_ID (or a fresh Session) to
#                       confirm RESEARCHER: sticks across two turns
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

chat=0
for a in "$@"; do [[ "$a" == "--chat" ]] && chat=1; done

rc=0
step "Specialist templates"
for t in "$RESEARCHER" "$REVIEWER"; do
  if kubectl get agenttemplate "$t" -n "$NS" >/dev/null 2>&1; then
    ok "agenttemplate/$t exists"
  else
    fail "agenttemplate/$t is missing"; rc=1
  fi
  if kubectl get agent "$t" -n "$NS" >/dev/null 2>&1; then
    warn "agent/$t exists (specialists should not need an Agent of their own)"
  fi
done

step "Coordinator"
for k in agenttemplate agent; do
  if kubectl get "$k" "$COORDINATOR" -n "$NS" >/dev/null 2>&1; then
    ok "$k/$COORDINATOR exists"
  else
    fail "$k/$COORDINATOR is missing"; rc=1
  fi
done

if kubectl get agent "$COORDINATOR" -n "$NS" >/dev/null 2>&1; then
  for c in Accepted ResolvedRefs Compatible Ready; do
    st=$(condition "$c" status || true)
    if [[ "$st" == "True" ]]; then
      ok "$c=True"
    elif [[ -n "$st" ]]; then
      fail "$c=$st ($(condition "$c" reason): $(condition "$c" message))"; rc=1
    fi
  done
fi

if [[ $chat -eq 1 && $rc -eq 0 ]]; then
  step "Handoff check (two turns on one Session)"
  sid="${HANDOFF_SESSION_ID:-}"
  if [[ -z "$sid" && -f .session-id-handoff ]]; then sid=$(cat .session-id-handoff); fi
  if [[ -z "$sid" ]]; then
    sid=$(./new-session.sh) || { fail "could not create Session"; exit 1; }
    printf '%s\n' "$sid" > .session-id-handoff
  fi
  r1=$(kagent agent invoke --session "$sid" --task "The checkout service is returning 503s. Investigate." 2>&1 || true)
  if [[ "$r1" == *"RESEARCHER"* ]]; then ok "Turn 1 labeled RESEARCHER"; else fail "Turn 1 did not contain RESEARCHER: $r1"; rc=1; fi
  r2=$(kagent agent invoke --session "$sid" --task "Who are you? Answer with just your label." 2>&1 || true)
  if [[ "$r2" == *"RESEARCHER"* ]]; then ok "Turn 2 stayed with RESEARCHER (Handoff stuck)"; else fail "Turn 2 did not contain RESEARCHER: $r2"; rc=1; fi
fi

echo
if [[ $rc -eq 0 ]]; then ok "Verification passed."; else fail "Verification found problems above."; fi
exit $rc
