#!/usr/bin/env bash
# Lesson 3 preflight. Run before you hit record. Read-only: it changes nothing.
# Lesson 3 starts from the end of lesson 2: my-first-agent Ready, and one
# Session from lesson 1 or 2.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

rc=0
step "Tools"
need kubectl kagent jq curl || rc=1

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
    *'1.1.'*) ok "CLI reports 1.1.x" ;;
    *) warn "CLI does not report 1.1.x. Use the 1.1.0 CLI for this course." ;;
  esac
else
  warn "kagent version did not answer"
fi

step "Lesson 1 and 2 resources"
for spec in "harness $HARNESS" "agent $AGENT"; do
  set -- $spec
  if kubectl get "$1" "$2" -n "$NS" >/dev/null 2>&1; then ok "$1/$2 exists"; else fail "$1/$2 is missing. Do lessons 1 and 2 first."; rc=1; fi
done
if kubectl get agent "$AGENT" -n "$NS" >/dev/null 2>&1; then
  st=$(ready_status || true)
  if [[ "$st" == "True" ]]; then ok "$AGENT Ready=True"; else fail "$AGENT Ready=${st:-UNKNOWN}. Wait for Ready before recording."; rc=1; fi
fi
if kubectl get agenttemplate my-first-template -n "$NS" -o jsonpath='{.spec.systemPrompt}' 2>/dev/null | grep -q 'BETA-19'; then
  ok "beta template applied (end of lesson 2)"
else
  warn "my-first-template is not the beta template. Lesson 3 still works, but lesson 2 ends on beta."
fi

step "Session to look at"
id=$(lab_session_id)
if [[ -z "$id" ]]; then
  fail 'no Session id. export LAB_SESSION_ID=$(./session-id.sh), or export SESSION_ID from lesson 1.'
  rc=1
else
  ok "Session id $id"
  if kagent agent session get "$id" >/dev/null 2>&1; then ok "the Session answers kagent agent session get"; else warn "could not read Session $id with kagent agent session get"; fi
fi

step "The where, on the Harness"
pool=$(harness_pool); snap=$(harness_snapshot)
[[ -n "$pool" ]] && ok "workerPoolRef.name = $pool" || { fail "spec.substrate.workerPoolRef.name is empty"; rc=1; }
[[ -n "$snap" ]] && ok "snapshotPolicy.location = $snap" || { fail "spec.substrate.snapshotPolicy.location is empty"; rc=1; }

step "WorkerPool"
if kubectl get workerpool "$POOL" -n "$NS" >/dev/null 2>&1; then
  kubectl get workerpools -n "$NS" | sed 's/^/  /'
  # Read DESIRED and READY from the printed table, so this works whatever the field names are.
  read -r desired ready <<< "$(kubectl get workerpools -n "$NS" --no-headers 2>/dev/null | awk -v p="$POOL" '$1 == p {print $2, $4}')"
  if [[ -n "$desired" && "$desired" == "$ready" ]]; then ok "$POOL READY ($ready) equals DESIRED ($desired)"; else warn "$POOL ready=${ready:-?} desired=${desired:-?}. See troubleshooting.md."; fi
else
  fail "workerpool/$POOL is missing"; rc=1
fi

step "kubectl-ate"
if ate_installed; then
  ok "kubectl-ate found at $(command -v kubectl-ate)"
  v=$(ate_version); say "  $v"
  case "$v" in *"$ATE_VERSION"*) ok "reports $ATE_VERSION" ;; *) warn "does not report $ATE_VERSION" ;; esac
  if out=$(kubectl ate get actors --atespace "$ATESPACE" 2>&1); then
    ok "kubectl ate get actors --atespace $ATESPACE answered ($(printf '%s\n' "$out" | grep -c 'session-') session- rows)"
    if [[ -n "$id" ]] && ! printf '%s\n' "$out" | awk -v n="session-$id" '$2 == n {f=1} END {exit !f}'; then
      warn "no Actor named session-$id yet. Invoke the Session once, then list again."
    fi
  else
    fail "kubectl ate get actors failed:"; printf '%s\n' "$out" | sed 's/^/    /'; rc=1
  fi
else
  warn "kubectl-ate is not installed. Run ./install-ate.sh before demo 3 (or on camera, in demo 3)."
fi

echo
if [[ $rc -eq 0 ]]; then ok "Preflight passed."; else fail "Preflight found problems above."; fi
exit $rc
