#!/usr/bin/env bash
# Lesson 14 preflight. Run before you hit record. Read-only: it changes nothing.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Tools"
need helm kubectl kagent jq || rc=1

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

step "Helm release ($RELEASE in $NS)"
if helm status "$RELEASE" -n "$NS" >/dev/null 2>&1; then
  ok "helm release $RELEASE is present in $NS"
  gi=$(guest_image_value)
  if [[ -n "$gi" ]]; then
    ok "config.sandboxes.guestImage is already set ($gi)"
  else
    warn "config.sandboxes.guestImage is unset — Demo 1 will set it via helm upgrade"
  fi
else
  fail "helm release $RELEASE not found in namespace $NS (this lesson needs Helm access)"
  rc=1
fi

step "Files and manifest dry-run"
if [[ -f sandbox-values.yaml ]]; then
  ok "sandbox-values.yaml present"
else
  fail "sandbox-values.yaml missing"
  rc=1
fi

if [[ -f sandboxtemplate.yaml ]]; then
  if kubectl apply --dry-run=server -f sandboxtemplate.yaml >/dev/null 2>/tmp/l14-dryrun.err; then
    ok "sandboxtemplate.yaml passes server dry-run"
  else
    fail "sandboxtemplate.yaml failed server dry-run:"
    sed 's/^/    /' /tmp/l14-dryrun.err
    rc=1
  fi
else
  fail "sandboxtemplate.yaml missing"
  rc=1
fi

step "Leftovers from a previous take"
left=""
kubectl get sandboxtemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1 && left="$left sandboxtemplate/$TEMPLATE"
[[ -f "$STATE_FILE" ]] && left="$left $STATE_FILE($(cat "$STATE_FILE"))"
if [[ -n "$left" ]]; then
  warn "found:$left. Run ./reset.sh before recording a fresh take."
else
  ok "none, ready for a clean take"
fi

echo
if [[ $rc -eq 0 ]]; then
  ok "Preflight passed."
else
  fail "Preflight found problems above."
fi
exit $rc
