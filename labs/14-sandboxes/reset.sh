#!/usr/bin/env bash
# Lesson 14 reset. Removes sandboxtemplate/python and any saved Sandbox ID so you
# can record a clean take. Leaves the kagent Helm release intact.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

step "Cleaning up Lesson 14 Sandbox resources"

if [[ -f "$STATE_FILE" ]]; then
  sid=$(cat "$STATE_FILE")
  if [[ -n "$sid" ]]; then
    if kagent sandbox delete "$sid" >/dev/null 2>&1; then
      ok "deleted leftover sandbox $sid"
    else
      warn "sandbox $sid was already gone (or could not be deleted)"
    fi
  fi
  rm -f "$STATE_FILE"
  ok "removed $STATE_FILE"
fi

if [[ -n "${SANDBOX_ID:-}" ]]; then
  kagent sandbox delete "$SANDBOX_ID" >/dev/null 2>&1 && ok "deleted sandbox $SANDBOX_ID" || true
fi

if kubectl get sandboxtemplate "$TEMPLATE" -n "$NS" >/dev/null 2>&1; then
  kubectl delete sandboxtemplate "$TEMPLATE" -n "$NS" --ignore-not-found >/dev/null
  ok "deleted sandboxtemplate/$TEMPLATE"
else
  ok "sandboxtemplate/$TEMPLATE already absent"
fi

say ""
say "Note: the kagent Helm release ($RELEASE) was left untouched."
say "If you also want to clear SANDBOX_ID in your shell, run: unset SANDBOX_ID"
