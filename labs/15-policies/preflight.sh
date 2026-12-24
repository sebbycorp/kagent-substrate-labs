#!/usr/bin/env bash
# Lesson 15 preflight. Run before you hit record. Read-only: it changes nothing.
# Needs my-first-harness from Lesson 1 and the egress gateway from Lesson 4.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Tools"
need kubectl jq || rc=1
if command -v kagent >/dev/null 2>&1; then ok "kagent found (optional for this lesson)"; else say "  ${C_DIM}kagent CLI not found (optional: only the optional GitHub call uses it)${C_OFF}"; fi

step "Cluster"
if ctx=$(kubectl config current-context 2>/dev/null) && kubectl get ns "$NS" >/dev/null 2>&1; then
  ok "context $ctx, namespace $NS reachable"
else
  fail "cannot reach namespace $NS with the current kubeconfig"
  exit 1
fi

step "kagent controller"
if v=$(kubectl get deploy kagent-controller -n "$NS" -o jsonpath='{.spec.template.spec.containers[0].image}' 2>/dev/null) && [[ -n "$v" ]]; then
  ok "deploy/kagent-controller: $v"
else
  warn "could not read the kagent-controller image"
fi

step "Prerequisites from earlier lessons"
if exists harness "$HARNESS"; then ok "harness/$HARNESS exists"; else fail "harness/$HARNESS is missing. Complete Lesson 1 first."; rc=1; fi
if exists modelconfig default-model-config; then ok "modelconfig/default-model-config exists"; else fail "modelconfig/default-model-config is missing"; rc=1; fi
if kubectl get crd egresspolicies.api.kagent.dev >/dev/null 2>&1; then
  ok "EgressPolicy CRD is installed"
else
  warn "could not confirm the EgressPolicy CRD (needs permission to list CRDs, or kagent is older)"
fi

step "Egress gateway (for the optional log read)"
if kubectl get deploy "$EGRESS_DEPLOY" -n "$EGRESS_NS" >/dev/null 2>&1; then
  ok "deploy/$EGRESS_DEPLOY in $EGRESS_NS"
  names=$(kubectl get deploy "$EGRESS_DEPLOY" -n "$EGRESS_NS" -o jsonpath='{.spec.template.spec.containers[*].name}')
  case " $names " in
    *" $EGRESS_CONTAINER "*) ok "container $EGRESS_CONTAINER" ;;
    *) warn "containers are: $names. Set EGRESS_CONTAINER to the gateway container." ;;
  esac
else
  warn "deploy/$EGRESS_DEPLOY is missing in $EGRESS_NS. The lab still works; only ./egress-log.sh needs it."
fi

step "Manifests"
for f in egresspolicy.yaml agenttemplate.yaml agent.yaml; do
  if err=$(kubectl apply --dry-run=server -f "$f" 2>&1 >/dev/null); then
    ok "$f passes server dry-run"
  else
    fail "$f failed server dry-run:"
    printf '%s\n' "$err" | sed 's/^/    /'
    rc=1
  fi
done
if grep -q "origin: $ORIGIN$" egresspolicy.yaml; then ok "egresspolicy.yaml origin is $ORIGIN (no path)"; else fail "egresspolicy.yaml origin is not $ORIGIN"; rc=1; fi

step "Leftovers from a previous take"
left=""
exists agent "$AGENT" && left="$left agent/$AGENT"
exists agenttemplate "$TEMPLATE" && left="$left agenttemplate/$TEMPLATE"
exists egresspolicy "$POLICY" && left="$left egresspolicy/$POLICY"
if [[ -n "$left" ]]; then
  warn "found:$left. Run ./reset.sh before recording a fresh take."
else
  ok "none, ready for a clean take"
fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
