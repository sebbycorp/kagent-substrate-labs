#!/usr/bin/env bash
# Check that Lesson 4 can point at the three things on the recap slide.
# Read-only: it changes nothing on the cluster.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
rc=0

step "1 · The class on the pool"
run kubectl get workerpools -n "$NS"
classes=$(kubectl get workerpool "$POOL" -n "$NS" -o jsonpath='{range .spec.sandboxClasses[*]}{.name}{" "}{.configRef.name}{end}' 2>/dev/null)
if [[ "$classes" == "gvisor gvisor-default" ]]; then ok "spec.sandboxClasses: gvisor, configRef gvisor-default"; else fail "spec.sandboxClasses: ${classes:-empty}"; rc=1; fi

step "2 · The SandboxConfig behind it"
run kubectl get sandboxconfig "$SANDBOXCONFIG"
cls=$(kubectl get sandboxconfig "$SANDBOXCONFIG" -o jsonpath='{.spec.sandboxClass}' 2>/dev/null)
[[ "$cls" == "gvisor" ]] && ok "CLASS $cls" || { fail "CLASS ${cls:-missing}"; rc=1; }
resolved=$(kubectl get workerpool "$POOL" -n "$NS" -o jsonpath='{.status.sandboxClasses[0].conditions[?(@.type=="Resolved")].status}' 2>/dev/null)
[[ "$resolved" == "True" ]] && ok "RESOLVED True" || { fail "RESOLVED ${resolved:-unknown}. See troubleshooting.md."; rc=1; }

step "3 · An allowed call in the gateway log"
log=$(kubectl logs -n "$EGRESS_NS" "deploy/$EGRESS_DEPLOY" -c "$EGRESS_CONTAINER" --tail=200 2>&1)
rows=$(printf '%s\n' "$log" | grep -E 'http\.host' || true)
if [[ -z "$rows" ]]; then
  warn "no line with http.host in the last 200 lines. Run ./invoke.sh, then verify again."
else
  printf '%s\n' "$rows" | tail -5 | cut -c1-220 | sed 's/^/  /'
  if printf '%s\n' "$rows" | grep -qE '"?http\.status"?[=:]\s*"?403'; then warn "a 403 is in the log. Check http.host on that line."; else ok "http.host lines present, none with status 403"; fi
fi

step "EgressPoliciesApplied"
epa=$(kubectl get agent "$AGENT" -n "$NS" -o jsonpath='{range .status.conditions[?(@.type=="EgressPoliciesApplied")]}{.status}{" "}{.reason}{end}' 2>/dev/null)
[[ "$epa" == "True Applied" ]] && ok "EgressPoliciesApplied=True Applied" || warn "EgressPoliciesApplied=${epa:-not set}"
[[ "$(ready_status || true)" == "True" ]] && ok "$AGENT Ready=True" || { fail "$AGENT is not Ready"; rc=1; }

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 4 checks passed."; else fail "Some checks failed."; fi
exit $rc
