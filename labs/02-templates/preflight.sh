#!/usr/bin/env bash
# Lesson 2 preflight. Run before you hit record. Read-only: it changes nothing.
# Lesson 2 starts from the end of lesson 1: my-first-agent Ready, and SESSION_ID
# is the Session created in lesson 1.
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

step "Lesson 1 resources"
for spec in "harness $HARNESS" "agenttemplate $TEMPLATE" "agent $AGENT"; do
  set -- $spec
  if kubectl get "$1" "$2" -n "$NS" >/dev/null 2>&1; then ok "$1/$2 exists"; else fail "$1/$2 is missing. Do lesson 1 first (../01-declare-the-agent)."; rc=1; fi
done
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  st=$(ready_status || true)
  if [[ "$st" == "True" ]]; then ok "$AGENT Ready=True"; else fail "$AGENT Ready=${st:-UNKNOWN}. Wait for Ready before recording."; rc=1; fi
  revisions | sed 's/^/  /'
  say "  template is: $(template_state)"
fi

step "Lesson 1 Session"
sid="${SESSION_ID:-}"
[[ -z "$sid" && -f "$L1_DIR/.session-id" ]] && sid=$(cat "$L1_DIR/.session-id")
if [[ -z "$sid" ]]; then
  warn "SESSION_ID is not set. export SESSION_ID=\$(cat ../01-declare-the-agent/.session-id), or create one on the lesson 1 template."
elif [[ -z "${SESSION_ID:-}" ]]; then
  warn "SESSION_ID is not exported, but lesson 1 saved $sid. Run: export SESSION_ID=$sid"
else
  ok "SESSION_ID=$sid"
fi
if [[ -n "$sid" ]] && kagent agent session get "$sid" >/dev/null 2>&1; then ok "the Session answers kagent agent session get"; elif [[ -n "$sid" ]]; then warn "could not read Session $sid with kagent agent session get"; fi

step "ModelConfig"
if kubectl get modelconfig default-model-config -n "$NS" >/dev/null 2>&1; then ok "default-model-config exists"; else fail "default-model-config is missing"; rc=1; fi

step "Manifests"
for f in prompts.yaml agenttemplate.yaml agenttemplate-beta.yaml agenttemplate-broken.yaml; do
  if kubectl apply --dry-run=server -f "$f" >/dev/null 2>/tmp/l2-dryrun.err; then
    ok "$f passes server dry-run"
  else
    fail "$f failed server dry-run:"; sed 's/^/    /' /tmp/l2-dryrun.err; rc=1
  fi
done

step "Leftovers from a previous take"
left=""
kubectl get configmap "$PROMPTS" -n "$NS" >/dev/null 2>&1 && left="$left configmap/$PROMPTS"
kubectl get agent "$INLINE_AGENT" -n "$NS" >/dev/null 2>&1 && left="$left agent/$INLINE_AGENT"
ts=$(template_state)
[[ "$ts" != "lesson1" && "$ts" != "missing" ]] && left="$left template=$ts"
if [[ -n "$left" ]]; then warn "found:$left. Run ./reset.sh to go back to the lesson 1 state."; else ok "none, lesson 1 state"; fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
