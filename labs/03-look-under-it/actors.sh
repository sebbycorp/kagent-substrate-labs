#!/usr/bin/env bash
# Demo 3 helper: list the Actors in the kagent atespace and find the one for
# your Session, session-<LAB_SESSION_ID>.
#
#   ./actors.sh        list Actors, then show the row for your Session
#   ./actors.sh --all  also compare the Sessions saved by lessons 1 and 2
set -uo pipefail
cd "$(dirname "$0")"
source ./lib.sh

if ! ate_installed; then fail "kubectl-ate is not installed. Run ./install-ate.sh first."; exit 1; fi

run kubectl ate get actors --atespace "$ATESPACE"

id=$(lab_session_id)
echo
step "Your Session's Actor"
if [[ -z "$id" ]]; then warn 'no Session id found. export LAB_SESSION_ID=$(./session-id.sh)'; exit 1; fi
say "  looking for session-$id"
row=$(actor_row "$id")
if [[ -z "$row" ]]; then
  fail "no Actor named session-$id in atespace $ATESPACE. Check: kagent agent session list"
  exit 1
fi
actors_table | awk 'NR == 1' | sed 's/^/  /'
printf '  %s\n' "$row"
state=$(printf '%s\n' "$row" | awk '{print $4}')
worker=$(printf '%s\n' "$row" | awk '{print $5}')
tmpl=$(printf '%s\n' "$row" | awk '{print $3}')
[[ "$state" == "ACTOR_STATE_SUSPENDED" ]] && ok "STATE $state (between turns)" || warn "STATE $state (expected ACTOR_STATE_SUSPENDED between turns)"
[[ "$worker" == "<none>" ]] && ok "WORKER POD <none>: the suspended Actor holds no Worker" || warn "WORKER POD $worker (a turn may be in flight)"
[[ "$tmpl" == "$ATESPACE/my-first-agent-"* ]] && ok "TEMPLATE $tmpl" || warn "TEMPLATE $tmpl does not start with $ATESPACE/my-first-agent-"

if [[ "${1:-}" == "--all" ]]; then
  echo
  step "Template per Session (lesson 2's pin, in the TEMPLATE column)"
  # Prefer the ids exported in this shell; fall back to the ids lessons 1 and 2 saved.
  for pair in "lesson1:${SESSION_ID:-}|$L1_DIR/.session-id" "alpha:${NEW_SESSION_ID:-}|$L2_DIR/.session-id-alpha" "beta:${BETA_SESSION_ID:-}|$L2_DIR/.session-id-beta"; do
    label="${pair%%:*}"; rest="${pair#*:}"; sid="${rest%%|*}"; f="${rest#*|}"
    [[ -z "$sid" && -f "$f" ]] && sid=$(cat "$f")
    [[ -n "$sid" ]] || continue
    r=$(actor_row "$sid")
    if [[ -n "$r" ]]; then printf '  %-8s session-%s  %s\n' "$label" "$sid" "$(printf '%s\n' "$r" | awk '{print $3}')"
    else printf '  %-8s session-%s  (no Actor listed)\n' "$label" "$sid"; fi
  done
fi
