#!/usr/bin/env bash
# Lesson 4 preflight. Run before you hit record. Read-only: it changes nothing.
# Lesson 4 starts from the end of lesson 3: my-first-agent Ready, and one Session id.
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
    *'1.1.'*) ok "CLI reports 1.1.x" ;;
    *) warn "CLI does not report 1.1.x. Use the 1.1.0 CLI for this course." ;;
  esac
else
  warn "kagent version did not answer"
fi

step "Lesson 1 resources"
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  st=$(ready_status || true)
  if [[ "$st" == "True" ]]; then ok "$AGENT Ready=True"; else fail "$AGENT Ready=${st:-UNKNOWN}. Wait for Ready before recording."; rc=1; fi
else
  fail "agent/$AGENT is missing. Do lessons 1 and 2 first."; rc=1
fi

step "Session to use"
id=$(lab_session_id)
if [[ -z "$id" ]]; then
  fail 'no Session id. export LAB_SESSION_ID=$(./session-id.sh), or export SESSION_ID from lesson 1.'
  rc=1
else
  ok "Session id $id"
fi

step "kubectl-ate"
if ate_installed; then ok "kubectl-ate found ($(ate_version))"; else warn "kubectl-ate is not installed. Lesson 4 does not use it on camera."; fi

step "Sandbox class on the pool"
if kubectl get workerpool "$POOL" -n "$NS" >/dev/null 2>&1; then
  kubectl get workerpools -n "$NS" | sed 's/^/  /'
  classes=$(kubectl get workerpool "$POOL" -n "$NS" -o jsonpath='{range .spec.sandboxClasses[*]}{.name}{" "}{.configRef.name}{"\n"}{end}' 2>/dev/null)
  printf '%s\n' "$classes" | sed 's/^/  sandboxClasses: /'
  if printf '%s' "$classes" | grep -q '^gvisor gvisor-default'; then ok "spec.sandboxClasses: gvisor -> gvisor-default"; else warn "spec.sandboxClasses is not the default gvisor / gvisor-default. See troubleshooting.md."; fi
  resolved=$(kubectl get workerpool "$POOL" -n "$NS" -o jsonpath='{.status.sandboxClasses[0].conditions[?(@.type=="Resolved")].status}' 2>/dev/null)
  if [[ "$resolved" == "True" ]]; then ok "sandbox class Resolved=True"; else fail "sandbox class Resolved=${resolved:-UNKNOWN}. Stop and use troubleshooting.md."; rc=1; fi
else
  fail "workerpool/$POOL is missing"; rc=1
fi

step "SandboxConfig"
if kubectl get sandboxconfig "$SANDBOXCONFIG" >/dev/null 2>&1; then
  kubectl get sandboxconfigs | sed 's/^/  /'
  cls=$(kubectl get sandboxconfig "$SANDBOXCONFIG" -o jsonpath='{.spec.sandboxClass}')
  [[ "$cls" == "gvisor" ]] && ok "$SANDBOXCONFIG sandboxClass=gvisor" || warn "$SANDBOXCONFIG sandboxClass=$cls"
else
  fail "sandboxconfig/$SANDBOXCONFIG is missing"; rc=1
fi

step "Egress gateway"
if kubectl get deploy "$EGRESS_DEPLOY" -n "$EGRESS_NS" >/dev/null 2>&1; then
  ok "deploy/$EGRESS_DEPLOY in $EGRESS_NS"
  names=$(kubectl get deploy "$EGRESS_DEPLOY" -n "$EGRESS_NS" -o jsonpath='{.spec.template.spec.containers[*].name}')
  case " $names " in
    *" $EGRESS_CONTAINER "*) ok "container $EGRESS_CONTAINER" ;;
    *) warn "containers are: $names. Set EGRESS_CONTAINER to the gateway container." ;;
  esac
  if kubectl logs -n "$EGRESS_NS" "deploy/$EGRESS_DEPLOY" -c "$EGRESS_CONTAINER" --tail=1 >/dev/null 2>&1; then ok "can read the gateway log"; else warn "cannot read logs from deploy/$EGRESS_DEPLOY -c $EGRESS_CONTAINER"; fi
else
  fail "deploy/$EGRESS_DEPLOY is missing in $EGRESS_NS"; rc=1
fi

step "EgressPoliciesApplied"
epa=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{range .status.conditions[?(@.type=="EgressPoliciesApplied")]}{.status}{" "}{.reason}{end}' 2>/dev/null)
[[ "$epa" == "True Applied" ]] && ok "EgressPoliciesApplied=True Applied" || warn "EgressPoliciesApplied=${epa:-not set}"

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
