#!/usr/bin/env bash
# Lesson 1 preflight. Run before you hit record. Read-only: it changes nothing.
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

step "WorkerPool"
if out=$(kubectl get workerpools -n "$NS" 2>&1); then
  say "$out" | sed 's/^/  /'
  if kubectl get workerpool kagent-default -n "$NS" >/dev/null 2>&1; then ok "kagent-default exists"; else fail "kagent-default WorkerPool is missing"; rc=1; fi
else
  fail "cannot list WorkerPools: $out"; rc=1
fi

step "ModelConfig"
if kubectl get modelconfig default-model-config -n "$NS" >/dev/null 2>&1; then
  ok "default-model-config exists"
  kubectl get modelconfig default-model-config -n "$NS" 2>/dev/null | sed 's/^/  /'
else
  fail "default-model-config is missing. Finish the install with a model provider key."; rc=1
fi

step "Installed Harnesses (for reference)"
kubectl get harness -n "$NS" 2>&1 | sed 's/^/  /'

step "Manifests"
for f in harness.yaml agenttemplate.yaml agent.yaml; do
  if kubectl apply --dry-run=server -f "$f" >/dev/null 2>/tmp/l1-dryrun.err; then
    ok "$f passes server dry-run"
  else
    fail "$f failed server dry-run:"; sed 's/^/    /' /tmp/l1-dryrun.err; rc=1
  fi
done

step "Leftovers from a previous take"
left=$(kubectl get agent "$AGENT" -n "$NS" --ignore-not-found -o name; kubectl get agenttemplate "$TEMPLATE" -n "$NS" --ignore-not-found -o name; kubectl get harness "$HARNESS" -n "$NS" --ignore-not-found -o name)
if [[ -n "$left" ]]; then warn "found: $(echo $left). Run ./reset.sh before recording."; else ok "none, clean start"; fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
