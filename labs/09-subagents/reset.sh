#!/usr/bin/env bash
# Reset Lesson 9 between retakes. Removes only the incident team resources
# and Sessions created by this lesson. Keeps my-first-harness and default-model-config.
#
#   ./reset.sh                 delete incident team + created Sessions
#   ./reset.sh --check         show current state without changing anything
#   ./reset.sh --keep-sessions delete cluster resources but leave Sessions alone
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

check=0; keep_sessions=0
for a in "$@"; do
  [[ "$a" == "--check" ]] && check=1
  [[ "$a" == "--keep-sessions" ]] && keep_sessions=1
done

step "Lesson 9 resources"
for spec in "agent $COORDINATOR" "agenttemplate $COORDINATOR" "agenttemplate $RESEARCHER" "agenttemplate $REVIEWER"; do
  set -- $spec
  if kubectl get "$1" "$2" -n "$NS" >/dev/null 2>&1; then
    if [[ $check -eq 1 ]]; then
      warn "$1/$2 present"
    else
      run kubectl delete "$1" "$2" -n "$NS" --ignore-not-found
      ok "deleted $1/$2"
    fi
  else
    ok "$1/$2 absent"
  fi
done

if [[ $keep_sessions -eq 0 && -f "$SESSIONS_FILE" ]]; then
  step "Lesson 9 Sessions"
  while IFS= read -r sid; do
    [[ -n "$sid" ]] || continue
    if [[ $check -eq 1 ]]; then
      warn "session $sid recorded"
    else
      if kagent agent session delete "$sid" >/dev/null 2>&1; then
        ok "deleted session $sid"
      else
        say "  (session $sid already gone or delete unsupported)"
      fi
    fi
  done < "$SESSIONS_FILE"
  [[ $check -eq 0 ]] && rm -f "$SESSIONS_FILE" .session-id-handoff .session-id-review
fi

if [[ $check -eq 0 ]]; then
  ok "Reset complete. Run ./preflight.sh before rolling camera."
fi
