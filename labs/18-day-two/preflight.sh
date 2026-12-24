#!/usr/bin/env bash
# Preflight checks before recording Lesson 18 (Day-two Sessions).
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

bad=0

step "Checking CLI tools"
need kubectl kagent jq || bad=1

step "Checking cluster and namespace $NS"
if kubectl get namespace "$NS" >/dev/null 2>&1; then
  ok "namespace $NS is reachable"
else
  fail "cannot reach namespace $NS (check kubeconfig / context)"
  bad=1
fi

step "Checking course prerequisites"
if exists agent "$AGENT"; then
  st="$(ready_status "$AGENT")"
  if [[ "$st" == "True" ]]; then
    ok "agent/$AGENT is Ready (desired=$(desired_rev "$AGENT"), latest=$(latest_rev "$AGENT"))"
  else
    fail "agent/$AGENT exists but Ready=$st (expected True)"
    bad=1
  fi
else
  fail "agent/$AGENT not found in $NS (complete Lesson 1 first)"
  bad=1
fi

if exists agenttemplate "$TEMPLATE"; then
  ok "agenttemplate/$TEMPLATE exists"
else
  fail "agenttemplate/$TEMPLATE not found in $NS"
  bad=1
fi

if exists harness "$HARNESS"; then
  ok "harness/$HARNESS exists"
else
  fail "harness/$HARNESS not found in $NS"
  bad=1
fi

if exists workerpool "$POOL"; then
  ok "workerpool/$POOL is in place"
else
  warn "workerpool/$POOL not found in $NS (check your Agent Substrate install)"
fi

if [[ $bad -ne 0 ]]; then
  fail "Preflight failed. Fix the items above before recording."
  exit 1
fi

ok "Preflight passed."
