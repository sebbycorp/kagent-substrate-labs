#!/usr/bin/env bash
# Check that Lesson 2 ended in the state the recap slide describes.
# Read-only on the cluster, except that --chat asks the Sessions for the token.
#
#   ./verify.sh          ConfigMap, beta template, revisions match, Ready
#   ./verify.sh --chat   also ask $BETA_SESSION_ID and $NEW_SESSION_ID for the token
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
rc=0
CHAT=0; [[ "${1:-}" == "--chat" ]] && CHAT=1

step "ConfigMap fragment"
if kubectl get configmap "$PROMPTS" -n "$NS" >/dev/null 2>&1; then
  ok "configmap/$PROMPTS exists"
  kubectl get configmap "$PROMPTS" -n "$NS" -o jsonpath='{.data.response-format}' | sed 's/^/    /'; echo
else
  fail "configmap/$PROMPTS is missing. Apply prompts.yaml."; rc=1
fi
inc=$(kubectl get agenttemplate "$TEMPLATE" -n "$NS" -o jsonpath='{.spec.systemPrompt}' 2>/dev/null)
[[ "$inc" == *'include "course-prompts/response-format"'* ]] && ok "template includes course-prompts/response-format" || { fail "template does not include course-prompts/response-format"; rc=1; }

step "Template"
ts=$(template_state)
case "$ts" in
  beta) ok "beta template applied (token BETA-19)" ;;
  broken) fail "the broken template is still applied. Run: kubectl apply -f agenttemplate-beta.yaml"; rc=1 ;;
  *) fail "template is $ts, expected beta"; rc=1 ;;
esac

step "Revisions"
revisions | sed 's/^/  /'
d=$(desired_rev); r=$(ready_rev)
if [[ -n "$d" && "$d" == "$r" ]]; then ok "desiredRevision and latestSuccessfulRevision match"; else fail "desired and ready differ"; rc=1; fi

step "Agent conditions"
conditions | sed 's/^/  /'
[[ "$(ready_status || true)" == "True" ]] && ok "Ready=True" || { fail "Ready is not True"; rc=1; }
[[ "$(condition ResolvedRefs status || true)" == "True" ]] && ok "ResolvedRefs=True" || { fail "ResolvedRefs is not True"; rc=1; }

if kubectl get agent "$INLINE_AGENT" -n "$NS" >/dev/null 2>&1; then warn "agent/$INLINE_AGENT exists (optional inline example). Delete it before lesson 5."; fi

ask() { # ask VAR EXPECTED LABEL
  local var="$1" want="$2" label="$3" id="${!1:-}"
  if [[ -z "$id" ]]; then warn "$var is not set, skipping $label"; return; fi
  cmd "kagent agent invoke --session \"\$$var\" --task \"What is the course token?\""
  local reply; reply=$(kagent agent invoke --session "$id" --task "What is the course token?" 2>&1)
  printf '%s\n' "$reply" | sed 's/^/    /'
  if printf '%s' "$reply" | grep -q "$want"; then ok "$label answers $want"
  elif [[ "$want" == "ALPHA-19" ]] && printf '%s' "$reply" | grep -q "BETA-19"; then fail "$label answered BETA-19. Was it upgraded with kagent agent session upgrade?"; rc=1
  else warn "$label did not contain $want. Read the reply; the digests and Session order are the proof."; fi
}

if [[ $CHAT -eq 1 ]]; then
  step "Token checks"
  ask BETA_SESSION_ID BETA-19 "the beta Session"
  ask NEW_SESSION_ID ALPHA-19 "the alpha Session"
fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 2 checks passed."; else fail "Some checks failed."; fi
exit $rc
