#!/usr/bin/env bash
# Verify Lesson 11.
# Live mode: memory-agent Ready, memory-harness has memory.modelConfigRef, two Sessions, and Session B answered Friday.
# Slide-first mode: confirms nothing was applied and my-first-harness has no memory block.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
detect_db

step "Database mode"
if [[ "$DB_MODE" == live ]]; then ok "LIVE MODE (vectorEnabled=$DB_VECTOR_ENABLED)"; else warn "SLIDE-FIRST MODE (vectorEnabled=$DB_VECTOR_ENABLED, bundled db=$DB_BUNDLED)"; fi

step "my-first-harness stays unchanged"
if kubectl get harness my-first-harness -n "$NS" >/dev/null 2>&1; then
  ref=$(kubectl get harness my-first-harness -n "$NS" -o jsonpath='{.spec.kagent.memory.modelConfigRef.name}' 2>/dev/null)
  if [[ -z "$ref" ]]; then ok "my-first-harness has no memory block"; else warn "my-first-harness has memory.modelConfigRef=$ref"; fi
fi

if [[ "$DB_MODE" != live ]]; then
  step "Slide-first: Lesson 11 objects should not be applied"
  applied=0
  for r in "agent $AGENT" "harness $HARNESS"; do
    if kubectl get $r -n "$NS" >/dev/null 2>&1; then warn "${r/ //} exists"; applied=1; else ok "${r/ //} not applied"; fi
  done
  echo
  ok "Slide-first check done. Healthy for slide-first: the lesson was taught from the slides and no Harness changed."
  exit 0
fi

step "Memory resources"
if kubectl get modelconfig "$EMBED_CFG" -n "$NS" >/dev/null 2>&1; then ok "modelconfig/$EMBED_CFG present"; else fail "modelconfig/$EMBED_CFG missing"; rc=1; fi
ref=$(harness_memory_ref)
if [[ "$ref" == "$EMBED_CFG" ]]; then
  ttl=$(kubectl get harness "$HARNESS" -n "$NS" -o jsonpath='{.spec.kagent.memory.ttlDays}' 2>/dev/null)
  ok "harness/$HARNESS memory.modelConfigRef=$ref ttlDays=${ttl:-default 15}"
else
  fail "harness/$HARNESS memory.modelConfigRef=${ref:-missing}"; rc=1
fi
href=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{.spec.harnessRef.name}' 2>/dev/null)
if [[ "$href" == "$HARNESS" ]]; then ok "agent/$AGENT uses harness/$HARNESS"; else fail "agent/$AGENT harnessRef=${href:-missing}"; rc=1; fi
ready=$(ready_status)
if [[ "$ready" == True ]]; then ok "agent/$AGENT Ready=True"; else fail "agent/$AGENT Ready=${ready:-missing}"; rc=1; fi

step "Two-Session check"
a=$(load_state session-a || true); b=$(load_state session-b || true)
if [[ -n "$a" ]]; then ok "MEMORY_SESSION_A=$a"; else fail "Session A not recorded (run ./session-a.sh)"; rc=1; fi
if [[ -n "$b" ]]; then ok "MEMORY_SESSION_B=$b"; else fail "Session B not recorded (run ./session-b.sh)"; rc=1; fi
if [[ -n "$a" && "$a" == "$b" ]]; then fail "Session A and Session B are the same Session"; rc=1; fi
ans=$(load_state session-b-answer || true)
if printf '%s' "$ans" | grep -qi friday; then
  ok "Session B answered with Friday"
else
  fail "Session B answer does not mention Friday"; rc=1
fi

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 11 verification passed: two Sessions on memory-agent, and the second answered with the Friday fact."; else fail "Lesson 11 verification failed."; fi
exit $rc
