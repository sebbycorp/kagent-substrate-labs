#!/usr/bin/env bash
# Verify Lesson 6 enterprise cluster health.
set -euo pipefail
source "$(dirname "$0")/env.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }

ready="$(kc -n "${KAGENT_NS}" get agent "${AGENT_NAME}" \
  -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}' 2>/dev/null || true)"
[[ "${ready}" == "True" ]] || fail "Agent ${AGENT_NAME} not Ready"

for dep in whoami-plain whoami-passthrough whoami-obo; do
  avail="$(kc -n "${POC_NS}" get deploy "${dep}" \
    -o jsonpath='{.status.availableReplicas}' 2>/dev/null || true)"
  [[ "${avail:-0}" -ge 1 ]] || fail "Deployment ${dep} not available"
done

sts_avail="$(kc -n "${AGW_NS}" get deploy enterprise-agentgateway \
  -o jsonpath='{.status.availableReplicas}' 2>/dev/null || true)"
[[ "${sts_avail:-0}" -ge 1 ]] || fail "enterprise-agentgateway STS not available"

egress_avail="$(kc -n ate-system get deploy atenet-egress \
  -o jsonpath='{.status.availableReplicas}' 2>/dev/null || true)"
[[ "${egress_avail:-0}" -ge 1 ]] || fail "atenet-egress not available"

echo "PASS: Agent, whoami destinations, STS, and atenet-egress are Ready."
