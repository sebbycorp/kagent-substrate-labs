#!/usr/bin/env bash
# Lesson 14 end-of-lab verification.
# Read-only by default. Pass --smoke to also run a create -> python --version -> delete check.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

SMOKE=0
for arg in "$@"; do
  case "$arg" in
    --smoke) SMOKE=1 ;;
    *) fail "unknown flag: $arg"; exit 2 ;;
  esac
done

rc=0

step "1. Helm guestImage is set"
gi=$(guest_image_value)
if [[ -n "$gi" && "$gi" == *"@sha256:"* ]]; then
  ok "guestImage pinned: $gi"
elif [[ -n "$gi" ]]; then
  warn "guestImage set without digest: $gi"
else
  fail "config.sandboxes.guestImage is unset on release $RELEASE"
  rc=1
fi

step "2. SandboxTemplate/$TEMPLATE is Ready and listed"
r=$(template_ready)
if [[ "$r" == "True" ]]; then
  ok "sandboxtemplate/$TEMPLATE Ready=True"
else
  fail "sandboxtemplate/$TEMPLATE Ready=${r:-missing} (reason: $(template_reason))"
  rc=1
fi

if tpl_out=$(kagent sandbox templates 2>/dev/null) && printf '%s\n' "$tpl_out" | grep -qw "$TEMPLATE"; then
  ok "kagent sandbox templates lists '$TEMPLATE'"
else
  fail "kagent sandbox templates did not list '$TEMPLATE'"
  rc=1
fi

if [[ $SMOKE -eq 1 && $rc -eq 0 ]]; then
  step "3. Smoke test: create -> python --version -> delete"
  smoke_id=$(kagent sandbox create "$TEMPLATE" --request-id "$REQUEST_ID-verify" -o json | jq -r .id)
  if [[ -z "$smoke_id" || "$smoke_id" == "null" ]]; then
    fail "smoke create returned no id"
    rc=1
  else
    out=$(kagent sandbox exec "$smoke_id" -- python --version 2>&1)
    ec=$?
    say "  $out"
    if [[ $ec -eq 0 && "$out" == *"Python 3.13"* ]]; then
      ok "exec printed Python 3.13 with exit code 0"
    else
      fail "exec failed or did not print Python 3.13 (exit $ec)"
      rc=1
    fi
    if kagent sandbox delete "$smoke_id" >/dev/null 2>&1; then
      ok "smoke sandbox $smoke_id deleted"
    else
      fail "could not delete smoke sandbox $smoke_id"
      rc=1
    fi
  fi
else
  step "3. No leftover Sandbox tracked locally"
  if [[ -f "$STATE_FILE" ]]; then
    warn "$STATE_FILE still exists ($(cat "$STATE_FILE")) — make sure you ran kagent sandbox delete"
    rc=1
  else
    ok "no leftover $STATE_FILE (Sandbox cleaned up)"
  fi
fi

echo
if [[ $rc -eq 0 ]]; then
  ok "Lesson 14 verified."
else
  fail "Lesson 14 verification failed."
fi
exit $rc
