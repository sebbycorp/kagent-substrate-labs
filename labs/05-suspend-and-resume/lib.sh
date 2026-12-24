#!/usr/bin/env bash
# Shared helpers for the Lesson 5 demo scripts. Source this file; do not run it.
# Set DEMO_PLAIN=1 to turn colors off (for logs or CI).

NS="${NS:-kagent}"
ATESPACE="${ATESPACE:-kagent}"
AGENT="my-first-agent"
POOL="kagent-default"
L1_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../01-declare-the-agent" && pwd)"
L2_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../02-templates" && pwd)"
STATE_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/.baseline-version"

if [[ -t 1 && -z "${DEMO_PLAIN:-}" ]]; then
  C_PURPLE=$'\033[38;5;99m'; C_GREEN=$'\033[38;5;35m'; C_RED=$'\033[38;5;167m'
  C_DIM=$'\033[2m'; C_BOLD=$'\033[1m'; C_OFF=$'\033[0m'
else
  C_PURPLE=''; C_GREEN=''; C_RED=''; C_DIM=''; C_BOLD=''; C_OFF=''
fi

say()  { printf '%s\n' "$*"; }
step() { printf '\n%s▸ %s%s\n' "$C_PURPLE$C_BOLD" "$*" "$C_OFF"; }
ok()   { printf '  %s✓%s %s\n' "$C_GREEN" "$C_OFF" "$*"; }
warn() { printf '  %s!%s %s\n' "$C_RED" "$C_OFF" "$*"; }
fail() { printf '  %s✗%s %s\n' "$C_RED" "$C_OFF" "$*"; }
cmd()  { printf '%s$%s %s\n' "$C_PURPLE" "$C_OFF" "$*"; }

run() { cmd "$*"; "$@"; }

need() {
  local missing=0 t
  for t in "$@"; do
    if command -v "$t" >/dev/null 2>&1; then ok "$t found"; else fail "$t is not on PATH"; missing=1; fi
  done
  return $missing
}

has_kubectl_ate() {
  command -v kubectl-ate >/dev/null 2>&1 || kubectl plugin list 2>/dev/null | grep -q 'kubectl-ate'
}

resolve_session_id() {
  if [[ -n "${LAB_SESSION_ID:-}" ]]; then printf '%s' "$LAB_SESSION_ID"; return 0; fi
  if [[ -n "${BETA_SESSION_ID:-}" ]]; then printf '%s' "$BETA_SESSION_ID"; return 0; fi
  if [[ -n "${NEW_SESSION_ID:-}" ]]; then printf '%s' "$NEW_SESSION_ID"; return 0; fi
  if [[ -n "${SESSION_ID:-}" ]]; then printf '%s' "$SESSION_ID"; return 0; fi
  for f in "$L2_DIR/.beta-session-id" "$L2_DIR/.new-session-id" "$L1_DIR/.session-id"; do
    if [[ -f "$f" ]]; then
      local v; v=$(tr -d '[:space:]' < "$f")
      [[ -n "$v" ]] && { printf '%s' "$v"; return 0; }
    fi
  done
  if command -v kagent >/dev/null 2>&1 && command -v jq >/dev/null 2>&1; then
    local latest
    latest=$(kagent agent session list -o json 2>/dev/null       | jq -r --arg a "$AGENT" '[.sessions[]? | select(.agent.ref.name == $a)] | last | .id // empty' 2>/dev/null || true)
    [[ -n "$latest" ]] && { printf '%s' "$latest"; return 0; }
  fi
  return 1
}

# Print the single actor row matching session-$1 (without header)
actor_row() {
  local sid="$1"
  kubectl ate get actors --atespace "$ATESPACE" 2>/dev/null | awk -v name="session-$sid" '$1 == name { print; exit }'
}

# Parse columns by header name so kubectl-ate column order changes don't break parsing
actor_field() {
  local sid="$1" col="$2"
  kubectl ate get actors --atespace "$ATESPACE" 2>/dev/null | awk -v name="session-$sid" -v want="$col" '
    NR == 1 {
      # Normalize multi-word headers like WORKER POD and WORKER IPS
      line = $0
      gsub(/WORKER POD/, "WORKER_POD", line)
      gsub(/WORKER IPS/, "WORKER_IPS", line)
      n = split(line, h)
      for (i = 1; i <= n; i++) if (h[i] == want) idx = i
      next
    }
    $1 == name && idx > 0 { print $idx; exit }
  '
}
