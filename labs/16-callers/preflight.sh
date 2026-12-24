#!/usr/bin/env bash
# Lesson 16 preflight. Run before you hit record. Read-only: it changes nothing.
# Needs a Ready my-first-agent and svc/kagent-controller in namespace kagent.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Tools"
need kubectl curl jq || rc=1

step "Cluster"
if ctx=$(kubectl config current-context 2>/dev/null) && kubectl get ns "$NS" >/dev/null 2>&1; then
  ok "context $ctx, namespace $NS reachable"
else
  fail "cannot reach namespace $NS with the current kubeconfig"; exit 1
fi

step "Prerequisites"
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  r=$(agent_ready || true)
  if [[ "$r" == "True" ]]; then
    ok "agent/$AGENT is Ready=True"
  else
    fail "agent/$AGENT exists but Ready=${r:-unknown}. Wait for Ready=True first."; rc=1
  fi
else
  fail "agent/$AGENT is missing in namespace $NS. Complete Lesson 1 first."; rc=1
fi

if kubectl get svc "$CONTROLLER_SVC" -n "$NS" >/dev/null 2>&1; then
  ok "svc/$CONTROLLER_SVC exists in namespace $NS"
else
  fail "svc/$CONTROLLER_SVC is missing in namespace $NS"; rc=1
fi

step "Local port-forward ($CONTROLLER_HOST:$CONTROLLER_PORT)"
if port_forward_reachable; then
  ok "port-forward already reachable at $BASE_URL"
else
  say "  (not running yet — start ./port-forward.sh in Ghostty pane 1 before Demo 1)"
fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
