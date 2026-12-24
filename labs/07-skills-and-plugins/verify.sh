#!/usr/bin/env bash
# Verify Lesson 7 cluster state: release-writer Ready, digest-pinned OCI attached,
# and optional Session checks.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Check Agent $AGENT in $NS"
ready=$(ready_status)
if [[ "$ready" == "True" ]]; then
  ok "agent/$AGENT Ready=True"
else
  fail "agent/$AGENT Ready=${ready:-missing}"
  rc=1
fi

step "Check AgentTemplate $TEMPLATE OCI digest pin"
mode=$(template_mode)
if [[ "$mode" == "skill" ]]; then
  oci=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.skills[0].source.oci}' 2>/dev/null)
  if [[ "$oci" == *"@sha256:"* ]]; then ok "standalone skill pinned: $oci"; else fail "skill OCI not pinned: $oci"; rc=1; fi
elif [[ "$mode" == "plugin" ]]; then
  oci=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.plugins[0].source.oci}' 2>/dev/null)
  pskills=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.plugins[0].skills[*]}' 2>/dev/null)
  if [[ "$oci" == *"@sha256:"* ]]; then ok "plugin pinned: $oci"; else fail "plugin OCI not pinned: $oci"; rc=1; fi
  if [[ "$pskills" == *"release-notes"* ]]; then ok "plugin enables skill: $pskills"; else fail "release-notes not listed under plugins[].skills"; rc=1; fi
else
  fail "AgentTemplate $TEMPLATE has neither spec.skills nor spec.plugins"
  rc=1
fi

if [[ -f .session-id-skill ]]; then ok "skill Session recorded: $(cat .session-id-skill)"; fi
if [[ -f .session-id-plugin ]]; then ok "plugin Session recorded: $(cat .session-id-plugin)"; fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 7 verification passed."; else fail "Lesson 7 verification failed."; fi
exit $rc
