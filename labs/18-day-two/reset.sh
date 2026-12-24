#!/usr/bin/env bash
# Reset Lesson 18 state back to a clean pre-upgrade baseline on my-first-agent.
# Does NOT delete other lessons' resources (use ./cleanup-course.sh for full teardown).
set -euo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Cleaning up any previous Lesson 18 upgrade Session"
sid="$(load_session_id || true)"
if [[ -n "$sid" ]]; then
  cmd "kagent agent session delete $sid"
  kagent agent session delete "$sid" >/dev/null 2>&1 || true
  ok "deleted previous Session $sid"
fi
rm -f "$SESSION_FILE"

step "Restoring baseline prompt on agenttemplate/$TEMPLATE (pre-edit revision)"
kubectl apply -f - <<'EOF'
apiVersion: api.kagent.dev/v1alpha3
kind: AgentTemplate
metadata:
  name: my-first-template
  namespace: kagent
spec:
  description: My first kagent agent
  modelConfig:
    name: default-model-config
  systemPrompt: You are a concise, helpful assistant.
EOF

run kubectl wait "agent/$AGENT" -n "$NS" --for=condition=Ready --timeout=5m
ok "agent/$AGENT is Ready on baseline revision ($(latest_rev "$AGENT"))"
say "Reset complete. Ready to record Lesson 18."
