#!/usr/bin/env bash
# Check that Lesson 3 can point at the three things on the recap slide.
# Read-only: it changes nothing on the cluster.
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh
rc=0

step "1 · The pool name and the snapshot URL, on the Harness"
pool=$(harness_pool); snap=$(harness_snapshot)
[[ -n "$pool" ]] && ok "workerPoolRef.name = $pool" || { fail "workerPoolRef.name is empty"; rc=1; }
[[ -n "$snap" ]] && ok "snapshotPolicy.location = $snap" || { fail "snapshotPolicy.location is empty"; rc=1; }

step "2 · The WorkerPool row"
run kubectl get workerpools -n "$NS"
line=$(kubectl get workerpools -n "$NS" --no-headers 2>/dev/null | awk -v p="${pool:-$POOL}" '$1 == p')
if [[ -z "$line" ]]; then
  fail "no WorkerPool named ${pool:-$POOL}"; rc=1
else
  read -r _ desired replicas ready sandbox resolved _ <<< "$line"
  [[ "$desired" == "$ready" ]] && ok "READY $ready equals DESIRED $desired" || { fail "READY $ready does not equal DESIRED $desired (REPLICAS $replicas)"; rc=1; }
  [[ "$resolved" == "True" ]] && ok "SANDBOXCONFIG $sandbox, RESOLVED True" || warn "SANDBOXCONFIG $sandbox, RESOLVED $resolved (lesson 4)"
fi
workers=$(kubectl get pods -n "$NS" -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null | awk -v p="${pool:-$POOL}-" 'index($1, p) == 1' | wc -l)
[[ "$workers" -ge 1 ]] && ok "$workers Worker Pod(s) with a name starting ${pool:-$POOL}-" || warn "no Worker Pod named ${pool:-$POOL}-..."

step "3 · One Actor whose name contains your Session id"
id=$(lab_session_id)
if [[ -z "$id" ]]; then
  fail 'no Session id. export LAB_SESSION_ID=$(./session-id.sh)'; rc=1
elif ! ate_installed; then
  fail "kubectl-ate is not installed. Run ./install-ate.sh."; rc=1
else
  row=$(actor_row "$id")
  if [[ -z "$row" ]]; then fail "no Actor named session-$id in atespace $ATESPACE"; rc=1
  else
    printf '  %s\n' "$row"
    state=$(printf '%s\n' "$row" | awk '{print $4}')
    worker=$(printf '%s\n' "$row" | awk '{print $5}')
    [[ "$state" == "ACTOR_STATE_SUSPENDED" ]] && ok "STATE $state" || warn "STATE $state"
    [[ "$worker" == "<none>" ]] && ok "WORKER POD <none>" || warn "WORKER POD $worker"
  fi
fi

step "Agent"
[[ "$(ready_status || true)" == "True" ]] && ok "$AGENT Ready=True" || { fail "$AGENT is not Ready"; rc=1; }

echo
if [[ $rc -eq 0 ]]; then ok "Lesson 3 checks passed."; else fail "Some checks failed."; fi
exit $rc
