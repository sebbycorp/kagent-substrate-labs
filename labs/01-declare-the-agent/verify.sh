#!/usr/bin/env bash
# Check that Lesson 1 ended in the state the recap slide describes.
# Read-only, except that --chat sends two turns to the Session in $SESSION_ID.
#
#   ./verify.sh          resources exist, Agent Ready, all conditions True
#   ./verify.sh --chat   also run the two-turn memory check on $SESSION_ID
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
rc=0
CHAT=0; [[ "${1:-}" == "--chat" ]] && CHAT=1

step "The three resources"
for spec in "harness $HARNESS" "agenttemplate $TEMPLATE" "agent $AGENT"; do
  set -- $spec
  if kubectl get "$1" "$2" -n "$NS" >/dev/null 2>&1; then ok "$1/$2 exists"; else fail "$1/$2 is missing"; rc=1; fi
done

step "Agent conditions"
if ! kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  fail "$AGENT does not exist"; rc=1
else
  conditions | sed 's/^/  /'
  for c in Accepted ResolvedRefs Compatible Ready; do
    s=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath="{range .status.conditions[?(@.type==\"$c\")]}{.status}{end}")
    [[ "$s" == "True" ]] && ok "$c=True" || { fail "$c=${s:-missing}"; rc=1; }
  done
  msg=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.message}{end}')
  [[ "$msg" == *"golden snapshot is ready"* ]] && ok "Ready message: $msg" || warn "Ready message: ${msg:-none}"
fi

if [[ $CHAT -eq 1 ]]; then
  step "Session memory check"
  if [[ -z "${SESSION_ID:-}" ]]; then
    fail "SESSION_ID is not set. export SESSION_ID=\$(cat .session-id)"; rc=1
  else
    ok "SESSION_ID=$SESSION_ID"
    cmd 'kagent agent invoke --session "$SESSION_ID" --task "What is 2+2?"'
    kagent agent invoke --session "$SESSION_ID" --task "What is 2+2?"
    cmd 'kagent agent invoke --session "$SESSION_ID" --task "What did I just ask you?"'
    reply=$(kagent agent invoke --session "$SESSION_ID" --task "What did I just ask you?" 2>&1)
    printf '%s\n' "$reply"
    if printf '%s' "$reply" | grep -Eq '2 ?\+ ?2|two plus two'; then ok "the second reply refers to the first question"; else warn "could not confirm the reference automatically. Read the reply yourself."; fi
  fi
fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 1 checks passed."; else fail "Some checks failed."; fi
exit $rc
