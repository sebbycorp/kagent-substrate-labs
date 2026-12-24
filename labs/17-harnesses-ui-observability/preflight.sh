#!/usr/bin/env bash
# Lesson 17 preflight. Run before you hit record. Read-only: changes nothing.
# Requires Lesson 1's my-first-harness and my-first-agent. No OTLP collector required.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Tools"
need kubectl kagent jq || rc=1

step "Cluster"
if ctx=$(kubectl config current-context 2>/dev/null) && kubectl get ns "$NS" >/dev/null 2>&1; then
  ok "context $ctx, namespace $NS reachable"
else
  fail "cannot reach namespace $NS with the current kubeconfig"
  exit 1
fi

step "kagent CLI"
if v=$(kagent version 2>/dev/null); then
  say "  $v"
  case "$v" in
    *'"kagent_version":"1.1.'*|*'1.1.'*) ok "CLI reports 1.1.x" ;;
    *) warn "CLI does not report 1.1.x. Use the 1.1.0 CLI for this course." ;;
  esac
else
  warn "kagent version did not answer"
fi

step "Prerequisites from Lesson 1"
if hj=$(harness_json); then
  engine=$(printf '%s' "$hj" | jq -r '
    if .spec.kagent != null then "kagent"
    elif .spec.codex != null then "codex"
    elif .spec.claude != null then "claude"
    elif .spec.byo != null then "byo"
    else "none" end
  ')
  if [[ "$engine" == "kagent" ]]; then
    ok "harness/$HARNESS exists (engine=kagent)"
  else
    fail "harness/$HARNESS engine=$engine (expected kagent)"
    rc=1
  fi
else
  fail "harness/$HARNESS is missing. Complete Lesson 1 first."
  rc=1
fi

if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  st=$(agent_ready_status || true)
  if [[ "$st" == "True" ]]; then
    ok "agent/$AGENT exists (Ready=True)"
  else
    warn "agent/$AGENT exists but Ready=${st:-UNKNOWN}"
  fi
else
  fail "agent/$AGENT is missing. Complete Lesson 1 first."
  rc=1
fi

step "Dashboard port ($DASHBOARD_PORT)"
if command -v lsof >/dev/null 2>&1 && lsof -iTCP:"$DASHBOARD_PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  warn "port $DASHBOARD_PORT is already listening (run ./reset.sh if it is a stale dashboard)"
else
  ok "port $DASHBOARD_PORT is free for kagent dashboard"
fi

echo
if [[ $rc -eq 0 ]]; then
  ok "Preflight passed. Ready to record Lesson 17 (read-only Harness + UI tour)."
else
  fail "Preflight found problems above. Fix them before recording."
fi
exit $rc
