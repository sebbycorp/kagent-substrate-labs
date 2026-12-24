#!/usr/bin/env bash
# Lesson 5 preflight. Run before you hit record. Read-only: it changes nothing.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Tools"
need kubectl kagent jq || rc=1
if has_kubectl_ate; then
  ok "kubectl-ate plugin found"
else
  fail "kubectl-ate is not on PATH. Install it via ../03-look-under-it/install-ate.sh"
  rc=1
fi

step "Cluster"
if ctx=$(kubectl config current-context 2>/dev/null) && kubectl get ns "$NS" >/dev/null 2>&1; then
  ok "context $ctx, namespace $NS reachable"
else
  fail "cannot reach namespace $NS with the current kubeconfig"; exit 1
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

step "Agent & WorkerPool"
st=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{range .status.conditions[?(@.type=="Ready")]}{.status}{end}' 2>/dev/null || true)
if [[ "$st" == "True" ]]; then
  ok "$AGENT Ready=True"
else
  fail "$AGENT Ready=${st:-MISSING}. Fix it before recording (check lesson 2)."
  rc=1
fi

if kubectl get workerpool "$POOL" -n "$NS" >/dev/null 2>&1; then
  ok "workerpool/$POOL exists"
else
  fail "workerpool/$POOL is missing in namespace $NS"
  rc=1
fi

step "LAB_SESSION_ID"
if sid=$(resolve_session_id); then
  ok "resolved LAB_SESSION_ID=$sid"
  if [[ -z "${LAB_SESSION_ID:-}" ]]; then
    warn "Export it in BOTH terminals before recording: export LAB_SESSION_ID=$sid"
  fi
  if kagent agent session list 2>/dev/null | grep -q "$sid"; then
    ok "Session $sid appears in kagent agent session list"
  else
    fail "Session $sid not found in kagent agent session list"
    rc=1
  fi
  if has_kubectl_ate; then
    row=$(actor_row "$sid" || true)
    if [[ -n "$row" ]]; then
      ok "Actor row found: $row"
    else
      fail "Actor session-$sid not found in atespace $ATESPACE"
      rc=1
    fi
  fi
else
  fail "Could not resolve a Session ID. Export LAB_SESSION_ID from lesson 1 or 2."
  rc=1
fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
