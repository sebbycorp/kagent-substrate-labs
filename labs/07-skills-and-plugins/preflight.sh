#!/usr/bin/env bash
# Check everything Lesson 7 needs before rolling camera.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0

step "Required CLI tools"
need kubectl kagent docker envsubst jq || rc=1

step "Docker buildx"
if docker buildx version >/dev/null 2>&1; then
  ok "$(docker buildx version 2>/dev/null | head -n1)"
else
  fail "docker buildx is not available"
  rc=1
fi

step "Registry environment variables"
check_repo_var SKILL_REPO "${SKILL_REPO:-}" || rc=1
check_repo_var PLUGIN_REPO "${PLUGIN_REPO:-}" || rc=1

step "OSS cluster and prerequisites in namespace $NS"
if kubectl cluster-info >/dev/null 2>&1; then
  ok "kubectl reaches cluster ($(kubectl config current-context 2>/dev/null || echo unknown))"
else
  fail "kubectl cannot reach the cluster"
  rc=1
fi

arch=$(node_arch)
if [[ -n "$arch" ]]; then
  ok "node architecture: linux/$arch"
else
  fail "could not determine node architecture from kubectl get nodes"
  rc=1
fi

if kubectl get harness "$HARNESS" -n "$NS" >/dev/null 2>&1; then
  ok "Harness $HARNESS present in $NS"
else
  fail "Harness $HARNESS not found in $NS (create it in Lesson 1 first)"
  rc=1
fi

if kubectl get modelconfig "$MODEL_CFG" -n "$NS" >/dev/null 2>&1; then
  ok "ModelConfig $MODEL_CFG present in $NS"
else
  warn "ModelConfig $MODEL_CFG not found in $NS (check cluster setup)"
fi

step "Skill and plugin source files"
for f in release-notes/Dockerfile release-notes/SKILL.md release-notes/scripts/group.sh          release-tools/Dockerfile release-tools/plugin.json release-tools/skills/release-notes/SKILL.md          agenttemplate-skill.yaml agenttemplate-plugin.yaml agent.yaml; do
  if [[ -f "$f" ]]; then ok "$f"; else fail "missing $f"; rc=1; fi
done

echo
if [[ $rc -eq 0 ]]; then
  ok "Preflight passed. Ready to record Lesson 7."
else
  fail "Preflight found issues above. Fix them before recording."
fi
exit $rc
