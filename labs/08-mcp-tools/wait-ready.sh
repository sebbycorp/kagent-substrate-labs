#!/usr/bin/env bash
# Wait for agent/cluster-reader to be Ready and verify desiredRevision == latestSuccessfulRevision.
source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

need_cmd kubectl

TIMEOUT="${WAIT_TIMEOUT:-5m}"

step "Waiting for Agent/$AGENT_NAME to become Ready (timeout $TIMEOUT)"
kubectl wait "agent/$AGENT_NAME" -n "$NS" --for=condition=Ready "--timeout=$TIMEOUT"

step "Checking revisions on Agent/$AGENT_NAME"
desired="$(kubectl get agent "$AGENT_NAME" -n "$NS" -o jsonpath='{.status.desiredRevision}')"
latest="$(kubectl get agent "$AGENT_NAME" -n "$NS" -o jsonpath='{.status.latestSuccessfulRevision}')"
ready="$(kubectl get agent "$AGENT_NAME" -n "$NS" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}')"

printf "  Ready:                    %s\n" "${ready:-unknown}"
printf "  desiredRevision:          %s\n" "${desired:-<none>}"
printf "  latestSuccessfulRevision: %s\n" "${latest:-<none>}"

if [[ -z "$desired" || "$desired" != "$latest" ]]; then
  die "Revisions do not match yet (desired='${desired}' vs latest='${latest}')."
fi

ok "Agent/$AGENT_NAME is Ready and current on revision $latest"
