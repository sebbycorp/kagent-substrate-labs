#!/usr/bin/env bash
# Lesson 9 preflight. Run before you hit record. Read-only: it changes nothing.
# Lesson 9 needs my-first-harness and default-model-config in namespace kagent.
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

step "Prerequisites"
if kubectl get harness "$HARNESS" -n "$NS" >/dev/null 2>&1; then
  ok "harness/$HARNESS exists"
else
  fail "harness/$HARNESS is missing. Run Lesson 1 first (../01-declare-the-agent)."; rc=1
fi
if kubectl get modelconfig default-model-config -n "$NS" >/dev/null 2>&1; then
  ok "modelconfig/default-model-config exists"
else
  fail "modelconfig/default-model-config is missing"; rc=1
fi

step "Manifests"
for f in specialists.yaml coordinator.yaml; do
  if kubectl apply --dry-run=server -f "$f" >/dev/null 2>/tmp/l9-dryrun.err; then
    ok "$f passes server dry-run"
  else
    fail "$f failed server dry-run:"; sed 's/^/    /' /tmp/l9-dryrun.err; rc=1
  fi
done

step "Leftovers from a previous take"
left=""
kubectl get agent "$COORDINATOR" -n "$NS" >/dev/null 2>&1 && left="$left agent/$COORDINATOR"
kubectl get agenttemplate "$COORDINATOR" -n "$NS" >/dev/null 2>&1 && left="$left agenttemplate/$COORDINATOR"
kubectl get agenttemplate "$RESEARCHER" -n "$NS" >/dev/null 2>&1 && left="$left agenttemplate/$RESEARCHER"
kubectl get agenttemplate "$REVIEWER" -n "$NS" >/dev/null 2>&1 && left="$left agenttemplate/$REVIEWER"
if [[ -n "$left" ]]; then
  warn "found:$left. Run ./reset.sh before recording a fresh take."
else
  ok "none, clean starting state"
fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
